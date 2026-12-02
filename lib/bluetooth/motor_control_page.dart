// lib/bluetooth/motor_control_page.dart

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:TexPosControl/widgets/app_bars.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'bluetooth_service.dart';
import '../models/bluetooth_device.dart';
import 'package:file_picker/file_picker.dart';
import '../security/tpc_file_service.dart';
import 'package:TexPosControl/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MotorControlPage extends StatefulWidget {
  final BluetoothDevice device;
  final BluetoothService bluetoothService;
  final VoidCallback onDisconnected;
  final TPCFile? reusedFile;

  const MotorControlPage({
    super.key,
    required this.device,
    required this.bluetoothService,
    required this.onDisconnected,
    this.reusedFile,
  });

  @override
  State<MotorControlPage> createState() => MotorControlPageState();
}

class MotorControlPageState extends State<MotorControlPage> {
  // ===================== ÉTAT GÉNÉRAL =====================
  bool _isMotorRunning = false;
  bool _isConnected = false;
  String _motorStatus = 'Arrêté';
  String _receivedData = '';
  StreamSubscription? _dataSubscription;

  // ===================== ANGLE =====================
  double _angle = 0.0;
  double _angleAtStart = 0.0;
  double _targetAngle = double.infinity;

  Completer<void>? _zeroDoneCompleter;

  static const double _stepPerMm = 25.0;
  static const double _stepsPerDeg = 5.0;
  static const double _degPerSecPerMmPerSec = _stepPerMm / _stepsPerDeg;

  final TextEditingController _angleController = TextEditingController();

  double get _angleSpeedDegPerSec {
    final v =
        double.tryParse(_selectedSpeed.replaceAll(' mm/s', '').trim()) ?? 2.0;
    return v * _degPerSecPerMmPerSec;
  }

  // ===================== CIBLES X/Y =====================
  double _targetX = double.infinity;
  double _targetY = double.infinity;

  bool _isLoadingReused = false;
  bool _isFixed = false;

  bool get isMotorBluetooth {
    final name = widget.device.name.trim().toUpperCase();
    return name.contains('HC-05') ||
        name.contains('HC-06') ||
        name.contains('HC05') ||
        name.contains('HC06');
  }

  void _toggleFix() {
    setState(() {
      _isFixed = !_isFixed;
    });

    final t = AppLocalizations.of(context)!;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(_isFixed ? t.positionFixed : t.positionUnfixed)),
    );
  }

  // ===================== CHARGEMENT FICHIER RÉUTILISÉ =====================
  Future<void> _loadReusedTPCFile() async {
    if (_isLoadingReused) return;
    _isLoadingReused = true;

    try {
      final tpcFile = widget.reusedFile;
      if (tpcFile == null) return;

      _fillFieldsFromReusedFile();

      int tries = 0;
      while (!widget.bluetoothService.isConnected && tries < 100) {
        await Future.delayed(const Duration(milliseconds: 100));
        tries++;
      }

      if (widget.bluetoothService.isConnected && !_isConnected) {
        if (mounted) setState(() => _isConnected = true);
      }

      if (!widget.bluetoothService.isConnected) return;
      if (!mounted) return;

      final data = tpcFile.data;

      final targetX =
          double.tryParse(
            (data['POSITION_X'] ?? '0')
                .replaceAll('mm', '')
                .trim()
                .replaceAll(',', '.'),
          ) ??
          0.0;

      final targetY =
          double.tryParse(
            (data['POSITION_Y'] ?? '0')
                .replaceAll('mm', '')
                .trim()
                .replaceAll(',', '.'),
          ) ??
          0.0;

      final targetAngle =
          double.tryParse(
            (data['ANGLE'] ?? '0')
                .replaceAll('°', '')
                .replaceAll('deg', '')
                .trim()
                .replaceAll(',', '.'),
          ) ??
          0.0;

      // ✅ FIX : ESORY NY RESET _positionX / _positionY
      // Ny _positionX sy _positionY marina no ampiasain'ny
      // _moveMotorToPosition mba kajy ny diff (fa tsy 0)

      const speedCommands = {
        "1 mm/s": "V01",
        "2 mm/s": "V02",
        "3 mm/s": "V03",
        "4 mm/s": "V04",
        "10 mm/s": "V10",
        "20 mm/s": "V20",
        "40 mm/s": "V40",
        "50 mm/s": "V50",
      };

      final vitesse = data['VITESSE'];
      if (vitesse != null && speedCommands.containsKey(vitesse)) {
        await _sendCommand(speedCommands[vitesse]!);
        if (mounted) {
          setState(() {
            _selectedSpeed = vitesse;
          });
        }
        await _saveSpeedCache(vitesse);

        await Future.delayed(const Duration(milliseconds: 150));
      }

      await Future.delayed(const Duration(milliseconds: 300));

      await _moveMotorToPosition(targetX, targetY);

      if (targetAngle.abs() > 0.01) {
        await _moveMotorToAngle(targetAngle);
      }
    } finally {
      _isLoadingReused = false;
    }
  }

  @override
  void didUpdateWidget(covariant MotorControlPage oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.reusedFile != null &&
        widget.reusedFile != oldWidget.reusedFile) {
      _fillFieldsFromReusedFile();

      // FIX : Miala ny setState reset _positionX / _positionY / _angle
      // Ny _loadReusedTPCFile no handray ny position avy amin'ny
      // _positionX / _positionY marina (avy amin'ny sync na cache)

      _loadReusedTPCFile();
    }

    if (widget.reusedFile == null && oldWidget.reusedFile != null) {
      _loadFormFieldsCache();
    }
  }


  void _fillFieldsFromReusedFile() {
    final tpcFile = widget.reusedFile;
    if (tpcFile == null) return;

    final data = tpcFile.data;

    _typeTissuController.text = data['TYPE_TISSU'] ?? '';
    _nombrePliagesController.text = data['NOMBRE_PLIAGES'] ?? '';

    final targetX =
        double.tryParse(
          (data['POSITION_X'] ?? '0')
              .replaceAll('mm', '')
              .trim()
              .replaceAll(',', '.'),
        ) ??
        0.0;

    final targetY =
        double.tryParse(
          (data['POSITION_Y'] ?? '0')
              .replaceAll('mm', '')
              .trim()
              .replaceAll(',', '.'),
        ) ??
        0.0;

    final angle =
        double.tryParse(
          (data['ANGLE'] ?? '0')
              .replaceAll('°', '')
              .replaceAll('deg', '')
              .trim()
              .replaceAll(',', '.'),
        ) ??
        0.0;

    if (mounted) {
      setState(() {
        _positionXController.text = '${targetX.toStringAsFixed(2)} mm';
        _positionYController.text = '${targetY.toStringAsFixed(2)} mm';
        _angleController.text = '${angle.toStringAsFixed(1)} °';
      });
    }
    // Tehirizina avy hatrany ny valeurs avy amin'ny fichier réutilisé.
    unawaited(_saveFormFieldsCache());
  }

  // ===================== MOUVEMENTS VERS POSITION =====================
  Future<void> _moveMotorToPosition(double targetX, double targetY) async {
    if (!mounted) return;
    final t = AppLocalizations.of(context)!;

    if (!widget.bluetoothService.isConnected) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(t.bluetoothNotConnected)));
      return;
    }

    if (!_isConnected && mounted) {
      setState(() => _isConnected = true);
    }

    // ✅ FIX : _positionX / _positionY no ampiasaina (fa tsy 0)
    double diffX = targetX - _positionX;
    double diffY = targetY - _positionY;

    if (diffX.abs() < 0.01 && diffY.abs() < 0.01) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Position déjà atteinte')));
      return;
    }

    if (diffX.abs() > 0.01) {
      if (diffX > 0) {
        await _motorRightTo(targetX);
      } else {
        await _motorLeftTo(targetX);
      }
    }

    if (diffY.abs() > 0.01) {
      if (diffY > 0) {
        await _motorUpTo(targetY);
      } else {
        await _motorDownTo(targetY);
      }
    }
  }

  Future<void> _moveMotorToAngle(double target) async {
    if (!mounted) return;
    _targetAngle = target;
    final diff = target - _angle;
    if (diff.abs() < 0.01) return;

    _startKeepAlive();
    _startPositionCalculation(
      diff > 0 ? 'ANGLE1' : 'ANGLE2',
      targetAngle: target,
    );
    await _sendCommand(diff > 0 ? 'ANGLE1' : 'ANGLE2');
    if (_positionReachedCompleter != null) {
      await _positionReachedCompleter!.future;
    }
  }

  // ===================== RETOUR À ZÉRO =====================
  Future<void> _moveToZero() async {
    if (!mounted) return;
    final t = AppLocalizations.of(context)!;

    if (!_isConnected) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(t.bluetoothNotConnected)));
      return;
    }

    final currentX = _positionX;
    final currentY = _positionY;
    final currentAngle = _angle;

    if (currentX.abs() <= 0.01 &&
        currentY.abs() <= 0.01 &&
        currentAngle.abs() <= 0.01) {
      setState(() {
        _positionX = 0.0;
        _positionY = 0.0;
        _angle = 0.0;
        _positionXController.text = '0.00 mm';
        _positionYController.text = '0.00 mm';
        _angleController.text = '0.0 °';
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(t.positionAlreadyZero)));
      return;
    }

    _stopPositionCalculation();
    await _sendCommand('OFF');
    await _sendCommand('OFF1');
    await _sendCommand('OFF3');

    if (mounted) {
      setState(() {
        _motorStatus = t.returningToZero;
        _isMotorRunning = true;
      });
    }

    // ===================== Y =====================
    if (currentY > 0.01) {
      _zeroDoneCompleter = Completer<void>();
      await _sendCommand('ZERO_Y:${currentY.toStringAsFixed(2)}');

      final speed =
          double.tryParse(_selectedSpeed.replaceAll(' mm/s', '').trim()) ?? 1.0;
      final timeoutMs = ((currentY / speed) * 1000 * 1.5 + 3000).round();

      bool done = false;
      try {
        await _zeroDoneCompleter!.future.timeout(
          Duration(milliseconds: timeoutMs),
        );
        done = true;
      } on TimeoutException {
        done = false;
      } catch (_) {
        done = false;
      }
      _zeroDoneCompleter = null;

      if (!mounted) return;
      if (done) {
        setState(() {
          _positionY = 0.0;
          _positionYController.text = '0.00 mm';
        });
      } else {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('${t.error}: ZERO_Y timeout')));
      }
    }

    // ===================== X =====================
    if (currentX > 0.01) {
      _zeroDoneCompleter = Completer<void>();
      await _sendCommand('ZERO_X:${currentX.toStringAsFixed(2)}');

      final speed =
          double.tryParse(_selectedSpeed.replaceAll(' mm/s', '').trim()) ?? 1.0;
      final timeoutMs = ((currentX / speed) * 1000 * 1.5 + 3000).round();

      bool done = false;
      try {
        await _zeroDoneCompleter!.future.timeout(
          Duration(milliseconds: timeoutMs),
        );
        done = true;
      } on TimeoutException {
        done = false;
      } catch (_) {
        done = false;
      }
      _zeroDoneCompleter = null;

      if (!mounted) return;
      if (done) {
        setState(() {
          _positionX = 0.0;
          _positionXController.text = '0.00 mm';
        });
      } else {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('${t.error}: ZERO_X timeout')));
      }
    }

    // ===================== ANGLE =====================
    if (currentAngle.abs() > 0.01) {
      _zeroDoneCompleter = Completer<void>();

      await _sendCommand('ZERO_Z:${currentAngle.toStringAsFixed(1)}');

      final speedAng = _angleSpeedDegPerSec;
      final timeoutMs = ((currentAngle.abs() / speedAng) * 1000 * 1.5 + 3000)
          .round();

      bool done = false;
      try {
        await _zeroDoneCompleter!.future.timeout(
          Duration(milliseconds: timeoutMs),
        );
        done = true;
      } on TimeoutException {
        done = false;
      } catch (_) {
        done = false;
      }
      _zeroDoneCompleter = null;

      if (!mounted) return;
      if (done) {
        setState(() {
          _angle = 0.0;
          _angleController.text = '0.0 °';
        });
      } else {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('${t.error}: ZERO_Z timeout')));
      }
    }

    await _sendCommand('OFF');
    await _sendCommand('OFF1');
    await _sendCommand('OFF3');

    if (mounted) {
      setState(() {
        _motorStatus = t.positionZero;
        _isMotorRunning = false;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(t.returnToZeroDone)));
    }
  }

  // ===================== COMPLETER =====================
  Completer<void>? _positionReachedCompleter;

  Future<void> _motorUpTo(double targetY) async {
    if (!mounted) return;
    final t = AppLocalizations.of(context)!;

    _startKeepAlive();
    _startPositionCalculation('UP', targetY: targetY);
    await _sendCommand('UP');
    if (!mounted) return;
    setState(() {
      _isMotorRunning = true;
      _motorStatus = '${t.goingUp} → $targetY mm';
    });
    if (_positionReachedCompleter != null) {
      await _positionReachedCompleter!.future;
    }
  }

  Future<void> _motorDownTo(double targetY) async {
    if (!mounted) return;
    final t = AppLocalizations.of(context)!;

    _startKeepAlive();
    _startPositionCalculation('DOWN', targetY: targetY);
    await _sendCommand('DOWN');
    if (!mounted) return;
    setState(() {
      _isMotorRunning = true;
      _motorStatus = '${t.goingDown} → $targetY mm';
    });
    if (_positionReachedCompleter != null) {
      await _positionReachedCompleter!.future;
    }
  }

  Future<void> _motorRightTo(double targetX) async {
    if (!mounted) return;
    final t = AppLocalizations.of(context)!;

    _startKeepAlive();
    _startPositionCalculation('RIGHT', targetX: targetX);
    await _sendCommand('RIGHT');
    if (!mounted) return;
    setState(() {
      _isMotorRunning = true;
      _motorStatus = '${t.goingRight} → $targetX mm';
    });
    if (_positionReachedCompleter != null) {
      await _positionReachedCompleter!.future;
    }
  }

  Future<void> _motorLeftTo(double targetX) async {
    if (!mounted) return;
    final t = AppLocalizations.of(context)!;

    _startKeepAlive();
    _startPositionCalculation('LEFT', targetX: targetX);
    await _sendCommand('LEFT');
    if (!mounted) return;
    setState(() {
      _isMotorRunning = true;
      _motorStatus = '${t.goingLeft} → $targetX mm';
    });
    if (_positionReachedCompleter != null) {
      await _positionReachedCompleter!.future;
    }
  }

  // ===================== INITIALISATION =====================
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initialize();
    });
  }

  Future<void> _initialize() async {
    // Averina alaina ny vitesse farany voatahiry
    await _loadSpeedCache();

    await _loadPositionCache();

    // Averina alaina ny données ao amin'ny TextField
    await _loadFormFieldsCache();

    if (widget.reusedFile != null) {
      _fillFieldsFromReusedFile();
    }

    if (widget.bluetoothService.isConnected) {
      if (mounted) {
        setState(() {
          _isConnected = true;
          _motorStatus = 'Connecté - Moteur arrêté';
        });
      }
      _listenToData();
      await Future.delayed(const Duration(milliseconds: 200));
      // Averina alefa any amin'ny Arduino ny vitesse farany
      await _syncSpeedToDevice();
      // ✅ FIX : mandefa ny position ho an'ny Arduino
      await _syncPositionToDevice();
      // ✅ FIX : mamaky ny position avy amin'ny Arduino
      await _syncPositionFromDevice();
    } else {
      await _connectToDevice();
    }

    if (!mounted) return;

    if (widget.reusedFile != null) {
      await Future.delayed(const Duration(milliseconds: 100));
      await _loadReusedTPCFile();
    }
  }

  // ===================== ÉCOUTE BLUETOOTH =====================
  String _dataBuffer = '';
  String? _pendingPosX, _pendingPosY, _pendingPosA;

  void _onData(String data) {
    if (!mounted) return;

    _dataBuffer += data;

    while (_dataBuffer.contains('\n')) {
      final idx = _dataBuffer.indexOf('\n');
      final line = _dataBuffer.substring(0, idx).trim();
      _dataBuffer = _dataBuffer.substring(idx + 1);

      if (line.isEmpty) continue;
      setState(() => _receivedData = line);

      // SYNCHRONISATION POSITION
      if (line.startsWith('POS_X:')) {
        _pendingPosX = line.substring(6);
      } else if (line.startsWith('POS_Y:')) {
        _pendingPosY = line.substring(6);
      } else if (line.startsWith('POS_A:')) {
        _pendingPosA = line.substring(6);
      } else if (line == 'POS_END') {
        final x = double.tryParse(_pendingPosX ?? '') ?? 0.0;
        final y = double.tryParse(_pendingPosY ?? '') ?? 0.0;
        final a = double.tryParse(_pendingPosA ?? '') ?? 0.0;
        setState(() {
          _positionX = x;
          _positionY = y;
          _angle = a;
          _positionXController.text = '${x.toStringAsFixed(2)} mm';
          _positionYController.text = '${y.toStringAsFixed(2)} mm';
          _angleController.text = '${a.toStringAsFixed(1)} °';
        });
        unawaited(_savePositionCache());
        unawaited(_saveFormFieldsCache());
        _pendingPosX = _pendingPosY = _pendingPosA = null;
      } else if (line == 'POS_RESET_OK') {
        // ✅ FIX : mitantana POS_RESET_OK koa
        setState(() {
          _positionX = 0.0;
          _positionY = 0.0;
          _angle = 0.0;
          _positionXController.text = '0.00 mm';
          _positionYController.text = '0.00 mm';
          _angleController.text = '0.0 °';
        });

        unawaited(_savePositionCache());
        unawaited(_saveFormFieldsCache());
      } else if (line == 'SET_POS_OK') {
        // ✅ FIX : ny SET_POS tonga
        debugPrint('SET_POS_OK reçu');
      }

      if (line.contains('DONE_Y') ||
          line.contains('DONE_X') ||
          line.contains('DONE_Z')) {
        if (_zeroDoneCompleter != null && !_zeroDoneCompleter!.isCompleted) {
          _zeroDoneCompleter!.complete();
        }
      }
    }
  }

  // ===================== CACHE POSITION (Flutter) =====================
  // ✅ FIX : ny Flutter no mitahiry ny position (fa tsy ny EEPROM) sy champ ao TextField
  Future<void> _savePositionCache() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('last_pos_x', _positionX);
    await prefs.setDouble('last_pos_y', _positionY);
    await prefs.setDouble('last_pos_angle', _angle);
    await prefs.setString('last_device', widget.device.name);
  }

  // ===================== CACHE DES CHAMPS TEXTFIELD =====================
  // Clé unique arakaraka ny appareil Bluetooth
  
String _formPreferenceKey(String field) {
  return 'form_${widget.device.name}_$field';
}

// Mitahiry ny valeurs rehetra aseho amin'ny formulaire.
Future<void> _saveFormFieldsCache() async {
  final prefs = await SharedPreferences.getInstance();

  await prefs.setString(
    _formPreferenceKey('type_tissu'),
    _typeTissuController.text,
  );

  await prefs.setString(
    _formPreferenceKey('nombre_pliages'),
    _nombrePliagesController.text,
  );

  await prefs.setString(
    _formPreferenceKey('position_x'),
    _positionXController.text,
  );

  await prefs.setString(
    _formPreferenceKey('position_y'),
    _positionYController.text,
  );

  await prefs.setString(
    _formPreferenceKey('angle'),
    _angleController.text,
  );

  await prefs.setString(
    _formPreferenceKey('vitesse'),
    _selectedSpeed,
  );
}

// Mamerina ny valeurs rehetra rehefa manokatra application.
Future<void> _loadFormFieldsCache() async {
  final prefs = await SharedPreferences.getInstance();

  final savedType = prefs.getString(
    _formPreferenceKey('type_tissu'),
  );

  final savedNombre = prefs.getString(
    _formPreferenceKey('nombre_pliages'),
  );

  final savedX = prefs.getString(
    _formPreferenceKey('position_x'),
  );

  final savedY = prefs.getString(
    _formPreferenceKey('position_y'),
  );

  final savedAngle = prefs.getString(
    _formPreferenceKey('angle'),
  );

  final savedSpeed = prefs.getString(
    _formPreferenceKey('vitesse'),
  );

  if (!mounted) return;

  setState(() {
    if (savedType != null) {
      _typeTissuController.text = savedType;
    }

    if (savedNombre != null) {
      _nombrePliagesController.text = savedNombre;
    }

    if (savedX != null) {
      _positionXController.text = savedX;
    }

    if (savedY != null) {
      _positionYController.text = savedY;
    }

    if (savedAngle != null) {
      _angleController.text = savedAngle;
    }

    if (savedSpeed != null) {
      _selectedSpeed = savedSpeed;
    }
  });
}


  // Mamerina mameno ireo Position X Y Angle rehefa manokatra ny pejy
  Future<void> _loadPositionCache() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getString('last_device') != widget.device.name) return;
    if (!mounted) return;
    setState(() {
      _positionX = prefs.getDouble('last_pos_x') ?? 0.0;
      _positionY = prefs.getDouble('last_pos_y') ?? 0.0;
      _angle = prefs.getDouble('last_pos_angle') ?? 0.0;
      _positionXController.text = '${_positionX.toStringAsFixed(2)} mm';
      _positionYController.text = '${_positionY.toStringAsFixed(2)} mm';
      _angleController.text = '${_angle.toStringAsFixed(1)} °';
    });
  }

  // ✅ FIX : _syncPositionFromDevice ho MÉTHODE an'ny classe
  Future<void> _syncPositionFromDevice() async {
    if (!widget.bluetoothService.isConnected) return;
    await _sendCommand('GET_POS');
    // ny _onData no handray ny POS_X / POS_Y / POS_A / POS_END
  }

  // ✅ FIX : _syncPositionToDevice — mandefa ny position ho an'ny Arduino
  Future<void> _syncPositionToDevice() async {
    if (!widget.bluetoothService.isConnected) return;
    await _sendCommand(
      'SET_POS:${_positionX.toStringAsFixed(2)}:'
      '${_positionY.toStringAsFixed(2)}:'
      '${_angle.toStringAsFixed(2)}',
    );
    // ny _onData no handray ny SET_POS_OK
  }

  void _listenToData() {
    _dataSubscription?.cancel();
    _dataSubscription = widget.bluetoothService.receiveData().listen(_onData);
  }

  Future<void> _connectToDevice() async {
    if (!mounted) return;
    // Vakina aloha ny vitesse farany voatahiry
    await _loadSpeedCache();

    if (!mounted) return;
    final t = AppLocalizations.of(context)!;

    if (!isMotorBluetooth) {
      setState(() {
        _isConnected = false;
        _motorStatus = t.notCompatible;
      });
      return;
    }

    setState(() => _motorStatus = t.connectionInProgress);

    bool success = await widget.bluetoothService.connectToDevice(widget.device);

    if (!mounted) return;

    if (success) {
      setState(() {
        _isConnected = true;
        _motorStatus = t.motorStoppedConnected;
      });
      _listenToData();
      await Future.delayed(const Duration(milliseconds: 200));
      // Averina alefa any amin'ny Arduino ny vitesse farany
      await _syncSpeedToDevice();
      // ✅ FIX : mandefa ny position ho an'ny Arduino
      await _syncPositionToDevice();
      // ✅ FIX : mamaky ny position avy amin'ny Arduino
      await _syncPositionFromDevice();
    } else {
      setState(() {
        _isConnected = false;
        _motorStatus = t.connectionError;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(t.connectionFailed)));
    }
  }

  Future<void> _sendCommand(String command) async {
    if (!mounted) return;
    final t = AppLocalizations.of(context)!;

    if (!widget.bluetoothService.isConnected) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(t.bluetoothNotConnected)));
      return;
    }

    if (!_isConnected && mounted) {
      setState(() => _isConnected = true);
    }

    bool success = await widget.bluetoothService.sendCommand(command);
    if (!success && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('${t.error}: $command')));
    }
  }

  // ===================== MOTEUR 1 (UP/DOWN) =====================
  int? _activePointer;
  String? _activeCommand;

  void _startMotor(int pointer, String command) {
    if (_activePointer != null) {
      _motorRelease();
      _activePointer = null;
      _activeCommand = null;
      return;
    }

    _activePointer = pointer;
    _activeCommand = command;

    if (command == 'UP') {
      _motorUpStart();
    } else if (command == 'DOWN') {
      _motorDownStart();
    }
  }

  void _stopMotor(int pointer) {
    if (_activePointer != pointer) return;
    _activePointer = null;
    _activeCommand = null;
    _motorRelease();
  }

  void _cancelMotor(int pointer) {
    if (_activePointer != pointer) return;
    _activePointer = null;
    _activeCommand = null;
    _motorRelease();
  }

  // ===================== HEARTBEAT BLUETOOTH =====================

  Timer? _keepAliveTimer;

  /// Mandefa signal isaky ny 500 ms mba tsy hahatonga
  /// ny Arduino hampihatra TIMEOUT rehefa mbola mandeha ny moteur.
  void _startKeepAlive() {
    _keepAliveTimer?.cancel();

    _keepAliveTimer = Timer.periodic(const Duration(milliseconds: 500), (
      timer,
    ) {
      if (!mounted || !widget.bluetoothService.isConnected) {
        timer.cancel();
        return;
      }

      // Signal tsy mampanova ny direction na ny vitesse.
      unawaited(widget.bluetoothService.sendCommand('KEEPALIVE'));
    });
  }

  /// Atsahatra ny Heartbeat rehefa mijanona ny moteur.
  void _stopKeepAlive() {
    _keepAliveTimer?.cancel();
    _keepAliveTimer = null;
  }

  // ===================== TIMER & CALCUL POSITION =====================
  Timer? _positionTimer;
  DateTime? _motorStartTime;
  String? _currentPositionCommand;

  double _positionX = 0.0;
  double _positionY = 0.0;

  final TextEditingController _positionXController = TextEditingController();
  final TextEditingController _positionYController = TextEditingController();

  double _positionXAtStart = 0.0;
  double _positionYAtStart = 0.0;

  // ✅ FIX : cache isaky ny 200ms (4 × 50ms) fa tsy 2s
  int _cacheTick = 0;

  void _startPositionCalculation(
    String command, {
    double? targetX,
    double? targetY,
    double? targetAngle,
  }) {
    if (_positionReachedCompleter != null &&
        !_positionReachedCompleter!.isCompleted) {
      _positionReachedCompleter!.complete();
    }

    _positionReachedCompleter = Completer<void>();

    _motorStartTime = DateTime.now();
    _currentPositionCommand = command;

    _targetAngle = targetAngle ?? double.infinity;
    _positionXAtStart = _positionX;
    _positionYAtStart = _positionY;
    _angleAtStart = _angle;

    _targetX = targetX ?? double.infinity;
    _targetY = targetY ?? double.infinity;

    _positionTimer?.cancel();
    _cacheTick = 0;

    _positionTimer = Timer.periodic(const Duration(milliseconds: 50), (timer) {
      if (_motorStartTime == null || _currentPositionCommand == null) return;

      final elapsed =
          DateTime.now().difference(_motorStartTime!).inMilliseconds / 1000.0;

      final speed =
          double.tryParse(_selectedSpeed.replaceAll(' mm/s', '').trim()) ?? 2.0;

      final distance = speed * elapsed;

      double newX = _positionXAtStart;
      double newY = _positionYAtStart;
      double newAngle = _angleAtStart;
      bool shoulStop = false;

      switch (_currentPositionCommand) {
        case 'UP':
          newY += distance;
          if (_targetY != double.infinity && newY >= _targetY) {
            newY = _targetY;
            shoulStop = true;
          }
          break;

        case 'DOWN':
          newY -= distance;
          if (newY <= 0.0) {
            newY = 0.0;
            shoulStop = true;
          }
          if (_targetY != double.infinity && newY <= _targetY) {
            newY = _targetY;
            shoulStop = true;
          }
          break;

        case 'RIGHT':
          newX += distance;
          if (_targetX != double.infinity && newX >= _targetX) {
            newX = _targetX;
            shoulStop = true;
          }
          break;

        case 'LEFT':
          newX -= distance;
          if (newX <= 0.0) {
            newX = 0.0;
            shoulStop = true;
          }
          if (_targetX != double.infinity && newX <= _targetX) {
            newX = _targetX;
            shoulStop = true;
          }
          break;

        case 'ANGLE1':
          newAngle += _angleSpeedDegPerSec * elapsed;
          if (_targetAngle != double.infinity && newAngle >= _targetAngle) {
            newAngle = _targetAngle;
            shoulStop = true;
          }
          break;

        case 'ANGLE2':
          newAngle -= _angleSpeedDegPerSec * elapsed;
          if (_targetAngle != double.infinity && newAngle <= _targetAngle) {
            newAngle = _targetAngle;
            shoulStop = true;
          }
          break;
      }

      if (mounted) {
        setState(() {
          _positionX = newX;
          _positionY = newY;
          _angle = newAngle;
          _positionXController.text = '${_positionX.toStringAsFixed(2)} mm';
          _positionYController.text = '${_positionY.toStringAsFixed(2)} mm';
          _angleController.text = '${_angle.toStringAsFixed(1)} °';
        });
      }

      // ✅ FIX : cache isaky ny 200ms (4 × 50ms) fa tsy 2s
      _cacheTick++;
      if (_cacheTick >= 4) {
      unawaited(_savePositionCache());
      unawaited(_saveFormFieldsCache());
      _cacheTick = 0;
}

      if (shoulStop) {
        if (_currentPositionCommand == 'UP' ||
            _currentPositionCommand == 'DOWN') {
          _motorRelease();
        } else if (_currentPositionCommand == 'ANGLE1' ||
            _currentPositionCommand == 'ANGLE2') {
          _motorReleaseAngle();
        } else {
          _motorReleasLR();
        }

        if (_positionReachedCompleter != null &&
            !_positionReachedCompleter!.isCompleted) {
          _positionReachedCompleter!.complete();
        }
      }
    });
  }

  void _stopPositionCalculation() {
    _positionTimer?.cancel();
    _positionTimer = null;
    _motorStartTime = null;
    _currentPositionCommand = null;
    _cacheTick = 0;
  }

  // ===================== MOTEUR 1 START =====================
  void _motorUpStart() {
    if (!mounted) return;
    final t = AppLocalizations.of(context)!;

    _startKeepAlive();
    _sendCommand('UP');
    _startPositionCalculation('UP');
    setState(() {
      _isMotorRunning = true;
      _motorStatus = t.goingUp;
    });
  }

  void _motorDownStart() {
    if (!mounted) return;
    final t = AppLocalizations.of(context)!;

    _startKeepAlive();
    _sendCommand('DOWN');
    _startPositionCalculation('DOWN');
    setState(() {
      _isMotorRunning = true;
      _motorStatus = t.goingDown;
    });
  }

  // ===================== MOTEUR 2 (LEFT/RIGHT) =====================
  int? _activePointerLR;
  String? _activeCommandLR;

  void _startMotorLR(int pointer, String command) {
    if (_activePointerLR != null) {
      _motorReleasLR();
      _activeCommandLR = null;
      _activePointerLR = null;
      return;
    }

    _activePointerLR = pointer;
    _activeCommandLR = command;

    if (command == 'RIGHT') {
      _motorRight();
    } else if (command == 'LEFT') {
      _motorLeft();
    }
  }

  void _motorRight() {
    if (!mounted) return;
    final t = AppLocalizations.of(context)!;

    _startKeepAlive();
    _sendCommand('RIGHT');
    _startPositionCalculation('RIGHT');
    setState(() {
      _isMotorRunning = true;
      _motorStatus = t.goingRight;
    });
  }

  void _motorLeft() {
    if (!mounted) return;
    final t = AppLocalizations.of(context)!;

    _startKeepAlive();
    _sendCommand('LEFT');
    _startPositionCalculation('LEFT');
    setState(() {
      _isMotorRunning = true;
      _motorStatus = t.goingLeft;
    });
  }

  void _stopMotorLR(int pointer) {
    if (_activePointerLR != pointer) return;
    _activePointerLR = null;
    _activeCommandLR = null;
    _motorReleasLR();
  }

  void _cancelMotorLR(int pointer) {
    if (_activePointerLR != pointer) return;
    _activePointerLR = null;
    _activeCommandLR = null;
    _motorReleasLR();
  }

  void _motorRelease() {
    if (!mounted) return;
    final t = AppLocalizations.of(context)!;

    _stopKeepAlive();
    _stopPositionCalculation();
    _sendCommand('OFF');
    _savePositionCache(); // ✅ FIX : cache isaky ny mijanona
    setState(() {
      _motorStatus = t.motorStopped;
      _isMotorRunning = false;
    });
  }

  void _motorReleasLR() {
    if (!mounted) return;
    final t = AppLocalizations.of(context)!;

    _stopKeepAlive();
    _stopPositionCalculation();
    _sendCommand('OFF1');
    _savePositionCache(); // ✅ FIX
    setState(() {
      _motorStatus = t.motorStopped;
      _isMotorRunning = false;
    });
  }

  // ===================== MOTEUR 3 (ANGLE) =====================
  int? _activePointerAngle;
  String? _activeCommandAngle;
  bool _isAngleRunning = false;

  void _startMotorAngle(int pointer, String command) {
    if (_activePointerAngle != null) {
      _motorReleaseAngle();
      _activeCommandAngle = null;
      _activePointerAngle = null;
      return;
    }

    _activePointerAngle = pointer;
    _activeCommandAngle = command;

    if (command == 'ANGLE1') {
      _motorAnglePlus();
    } else if (command == 'ANGLE2') {
      _motorAngleMinus();
    }
  }

  void _motorAnglePlus() {
    if (!mounted) return;

    _startKeepAlive();
    _sendCommand('ANGLE1');
    _startPositionCalculation('ANGLE1');
    setState(() {
      _isAngleRunning = true;
      _isMotorRunning = true;
      _motorStatus = 'Angle + → ${_angleSpeedDegPerSec.toStringAsFixed(1)} °/s';
    });
  }

  void _motorAngleMinus() {
    if (!mounted) return;

    _startKeepAlive();
    _sendCommand('ANGLE2');
    _startPositionCalculation('ANGLE2');
    setState(() {
      _isAngleRunning = true;
      _isMotorRunning = true;
      _motorStatus = 'Angle - → ${_angleSpeedDegPerSec.toStringAsFixed(1)} °/s';
    });
  }

  void _stopMotorAngle(int pointer) {
    if (_activePointerAngle != pointer) return;
    _activePointerAngle = null;
    _activeCommandAngle = null;
    _motorReleaseAngle();
  }

  void _cancelMotorAngle(int pointer) {
    if (_activePointerAngle != pointer) return;
    _activePointerAngle = null;
    _activeCommandAngle = null;
    _motorReleaseAngle();
  }

  void _motorReleaseAngle() {
    if (!mounted) return;
    final t = AppLocalizations.of(context)!;

    _stopKeepAlive();
    _stopPositionCalculation();
    _sendCommand('OFF3');
    _savePositionCache(); // ✅ FIX
    setState(() {
      _isAngleRunning = false;
      _isMotorRunning = false;
      _motorStatus =
          '${t.motorStopped} — Angle : ${_angle.toStringAsFixed(1)}°';
      _angleController.text = '${_angle.toStringAsFixed(1)} °';
    });
  }

  // ===================== VITESSE =====================
  String _selectedSpeed = "2 mm/s"; // vitesse pardefaut

  // si reconnecter la vitesse garde a la dernier vitesse
  String _speedPreferenceKey() {
    return 'last_speed_${widget.device.name}';
  }

  String? _speedToCommand(String speed) {
    const commands = {
      "1 mm/s": "V01",
      "2 mm/s": "V02",
      "3 mm/s": "V03",
      "4 mm/s": "V04",
      "10 mm/s": "V10",
      "20 mm/s": "V20",
      "40 mm/s": "V40",
      "50 mm/s": "V50",
    };
    return commands[speed];
  }

  Future<void> _saveSpeedCache(String speed) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_speedPreferenceKey(), speed);
  }

  Future<void> _loadSpeedCache() async {
    final prefs = await SharedPreferences.getInstance();

    const validSpeeds = [
      "1 mm/s",
      "2 mm/s",
      "3 mm/s",
      "4 mm/s",
      "10 mm/s",
      "20 mm/s",
      "40 mm/s",
      "50 mm/s",
    ];

    final savedSpeed = prefs.getString(_speedPreferenceKey());

    if (savedSpeed != null && validSpeeds.contains(savedSpeed) && mounted) {
      setState(() {
        _selectedSpeed = savedSpeed;
      });
    }
  }

  Future<void> _syncSpeedToDevice() async {
    if (!widget.bluetoothService.isConnected) return;

    final command = _speedToCommand(_selectedSpeed);
    if (command == null) return;

    await _sendCommand(command);
  }

  // plage pour choisir la vitesse
  Future<void> _showSpeedDialog() async {
    if (!mounted) return;
    final t = AppLocalizations.of(context)!;

    final speeds = {
      "1 mm/s": "V01",
      "2 mm/s": "V02",
      "3 mm/s": "V03",
      "4 mm/s": "V04",
      "10 mm/s": "V10",
      "20 mm/s": "V20",
      "40 mm/s": "V40",
      "50 mm/s": "V50",
    };

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(t.chooseSpeed),
          content: SizedBox(
            width: 250,
            child: ListView(
              shrinkWrap: true,
              children: speeds.entries.map((e) {
                return ListTile(
                  title: Text(e.key),
                  onTap: () async {
                    if (!widget.bluetoothService.isConnected) {
                      if (context.mounted) {
                        Navigator.pop(context);
                      }
                      return;
                    }

                    final success = await widget.bluetoothService.sendCommand(
                      e.value,
                    );

                    if (!success || !mounted) return;

                    setState(() {
                      if (_currentPositionCommand == 'ANGLE1' ||
                          _currentPositionCommand == 'ANGLE2') {
                        _angleAtStart = _angle;
                        _motorStartTime = DateTime.now();
                      }

                      if (_currentPositionCommand == 'UP' ||
                          _currentPositionCommand == 'DOWN') {
                        _positionYAtStart = _positionY;
                        _motorStartTime = DateTime.now();
                      }

                      if (_currentPositionCommand == 'RIGHT' ||
                          _currentPositionCommand == 'LEFT') {
                        _positionXAtStart = _positionX;
                        _motorStartTime = DateTime.now();
                      }

                      _selectedSpeed = e.key;
                    });

                    await _saveSpeedCache(e.key);
                    await _saveFormFieldsCache();

                    if (context.mounted) {
                      Navigator.pop(context);
                    }
                  },
                );
              }).toList(),
            ),
          ),
        );
      },
    );
  }

  // ===================== FICHIER TPC =====================
  final TextEditingController _typeTissuController = TextEditingController();
  final TextEditingController _nombrePliagesController =
      TextEditingController();
  final String _password = dotenv.env['TPC_PASSWORD'] ?? '';

  Future<void> _saveTPCFile() async {
    if (!mounted) return;
    final t = AppLocalizations.of(context)!;

    if (_typeTissuController.text.trim().isEmpty ||
        _nombrePliagesController.text.trim().isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(t.fillAllFields)));
      return;
    }

    final data = {
      'TYPE_TISSU': _typeTissuController.text,
      'NOMBRE_PLIAGES': _nombrePliagesController.text,
      'POSITION_X': _positionX.toStringAsFixed(2),
      'POSITION_Y': _positionY.toStringAsFixed(2),
      'ANGLE': _angle.toStringAsFixed(1),
      'VITESSE': _selectedSpeed,
    };

    final tpcService = TPCFileService();

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(t.saveFile),
        content: Text(t.saveInApp),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(t.custom),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(t.yes),
          ),
        ],
      ),
    );

    try {
      bool success;
      if (result == true) {
        success = await tpcService.saveTPCFile(data);
      } else {
        final tpcService = TPCFileService();
        final encrypted = await tpcService.encrytContent(
          _buildTPCContent(data),
        );
        final bytes = Uint8List.fromList(utf8.encode(encrypted));
        final outputFile = await FilePicker.platform.saveFile(
          dialogTitle: t.saveFile,
          fileName: 'texposcontrol.tpc',
          bytes: bytes,
        );

        success = outputFile != null;
      }

      if (success && mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(t.fileSaved)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('${t.error}: $e')));
      }
    }
  }

  Future<void> _updateTPCFile() async {
    if (!mounted) return;
    final t = AppLocalizations.of(context)!;

    final reused = widget.reusedFile;
    if (reused == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(t.noReusedFile)));
      return;
    }

    if (_typeTissuController.text.trim().isEmpty ||
        _nombrePliagesController.text.trim().isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(t.fillAllFields)));
      return;
    }

    final newData = {
      'TYPE_TISSU': _typeTissuController.text,
      'NOMBRE_PLIAGES': _nombrePliagesController.text,
      'POSITION_X': _positionX.toStringAsFixed(2),
      'POSITION_Y': _positionY.toStringAsFixed(2),
      'ANGLE': _angle.toStringAsFixed(1),
      'VITESSE': _selectedSpeed,
    };

    try {
      final tpcService = TPCFileService();
      final pathToUpdate = reused.filePath ?? reused.path;

      final success = await tpcService.updateTPCFile(pathToUpdate, newData);

      if (success && mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(t.fileUpdated)));

        reused.data
          ..clear()
          ..addAll(newData);
        reused.lastModified = DateTime.now();
      } else if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(t.updateFailed)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('${t.error}: $e')));
      }
    }
  }

  String _buildTPCContent(Map<String, String> data) {
    final buffer = StringBuffer();
    buffer.writeln('# Fichier de configuration TextPosControl');
    buffer.writeln('# Généré le ${DateTime.now().toIso8601String()}');
    buffer.writeln();

    data.forEach((key, value) {
      buffer.writeln('$key=$value');
    });

    return buffer.toString();
  }

  void reconnect() {
    if (!_isConnected) {
      _connectToDevice();
    }
  }

@override
void dispose() {
  _stopKeepAlive();
  _stopPositionCalculation();

  unawaited(_savePositionCache());
  unawaited(_saveFormFieldsCache());

  _positionXController.dispose();
  _positionYController.dispose();
  _typeTissuController.dispose();
  _nombrePliagesController.dispose();
  _angleController.dispose();

  _dataSubscription?.cancel();
  _zeroDoneCompleter = null;

  super.dispose();
}

  // ===================== UI =====================
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBars.motorControl(
        context,
        isConnected: _isConnected,
        deviceName: widget.device.name,
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(10),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Listener(
                              onPointerDown: (event) =>
                                  _startMotor(event.pointer, 'DOWN'),
                              onPointerUp: (event) => _stopMotor(event.pointer),
                              onPointerCancel: (event) =>
                                  _cancelMotor(event.pointer),
                              child: ElevatedButton(
                                onPressed: _isFixed ? null : () {},
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFFF9800),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                ),
                                child: Text(
                                  t.down,
                                  style: const TextStyle(
                                    color: Color(0xffffffff),
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Listener(
                              onPointerDown: (event) =>
                                  _startMotor(event.pointer, 'UP'),
                              onPointerUp: (event) => _stopMotor(event.pointer),
                              onPointerCancel: (event) =>
                                  _cancelMotor(event.pointer),
                              child: ElevatedButton(
                                onPressed: _isFixed ? null : () {},
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF2196F3),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                ),
                                child: Text(
                                  t.up,
                                  style: const TextStyle(
                                    color: Color(0xffffffff),
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const Padding(padding: EdgeInsets.all(15)),

                      Row(
                        children: [
                          Expanded(
                            child: Listener(
                              behavior: HitTestBehavior.opaque,
                              onPointerDown: (event) =>
                                  _startMotorLR(event.pointer, 'LEFT'),
                              onPointerUp: (event) =>
                                  _stopMotorLR(event.pointer),
                              onPointerCancel: (event) =>
                                  _cancelMotorLR(event.pointer),
                              child: ElevatedButton(
                                onPressed: _isFixed ? null : () {},
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFFF9800),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                ),
                                child: Text(
                                  t.left,
                                  style: const TextStyle(
                                    color: Color(0xffffffff),
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Listener(
                              behavior: HitTestBehavior.opaque,
                              onPointerDown: (event) =>
                                  _startMotorLR(event.pointer, 'RIGHT'),
                              onPointerUp: (event) =>
                                  _stopMotorLR(event.pointer),
                              onPointerCancel: (event) =>
                                  _cancelMotorLR(event.pointer),
                              child: ElevatedButton(
                                onPressed: _isFixed ? null : () {},
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF2196F3),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                ),
                                child: Text(
                                  t.right,
                                  style: const TextStyle(
                                    color: Color(0xffffffff),
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const Padding(padding: EdgeInsets.all(15)),

                      Row(
                        children: [
                          Expanded(
                            child: Listener(
                              behavior: HitTestBehavior.opaque,
                              onPointerDown: (event) =>
                                  _startMotorAngle(event.pointer, 'ANGLE2'),
                              onPointerUp: (event) =>
                                  _stopMotorAngle(event.pointer),
                              onPointerCancel: (event) =>
                                  _cancelMotorAngle(event.pointer),
                              child: ElevatedButton(
                                onPressed: _isFixed ? null : () {},
                                style: ElevatedButton.styleFrom(
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                  backgroundColor: const Color(0xFFFF9800),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                ),
                                child: Text(
                                  t.angleMinus,
                                  style: const TextStyle(
                                    color: Color(0xffffffff),
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Listener(
                              behavior: HitTestBehavior.opaque,
                              onPointerDown: (event) =>
                                  _startMotorAngle(event.pointer, 'ANGLE1'),
                              onPointerUp: (event) =>
                                  _stopMotorAngle(event.pointer),
                              onPointerCancel: (event) =>
                                  _cancelMotorAngle(event.pointer),
                              child: ElevatedButton(
                                onPressed: _isFixed ? null : () {},
                                style: ElevatedButton.styleFrom(
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                  backgroundColor: const Color(0xFF2196F3),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                ),
                                child: Text(
                                  t.anglePlus,
                                  style: const TextStyle(
                                    color: Color(0xffffffff),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const Padding(padding: EdgeInsets.all(15)),

                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _typeTissuController,
                              onChanged: (_) {
                                _saveFormFieldsCache();
                              },
                              decoration: InputDecoration(
                                labelText: t.typeTissu,
                              ),
                            ),
                          ),
                          const SizedBox(width: 15),
                          Expanded(
                            child: TextField(
                              controller: _nombrePliagesController,
                              onChanged: (_) {
                                _saveFormFieldsCache();
                              },
                              decoration: InputDecoration(
                                labelText: t.nombrePliages,
                              ),
                            ),
                          ),
                        ],
                      ),

                      const Padding(padding: EdgeInsets.all(15)),

                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _angleController,
                              readOnly: true,
                              decoration: const InputDecoration(
                                labelText: 'Angle (°)',
                                suffixText: '°',
                              ),
                            ),
                          ),
                        ],
                      ),

                      const Padding(padding: EdgeInsets.all(15)),

                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _positionXController,
                              readOnly: true,
                              decoration: InputDecoration(
                                labelText: t.positionX,
                              ),
                            ),
                          ),
                          const SizedBox(width: 15),
                          Expanded(
                            child: TextField(
                              controller: _positionYController,
                              readOnly: true,
                              decoration: InputDecoration(
                                labelText: t.positionY,
                              ),
                            ),
                          ),
                        ],
                      ),

                      const Padding(padding: EdgeInsets.all(15)),

                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _isFixed ? null : _saveTPCFile,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF2196F3),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(5),
                                ),
                              ),
                              icon: const Icon(
                                Icons.save_as,
                                color: Color(0xffffffff),
                              ),
                              label: Text(
                                t.save,
                                style: const TextStyle(
                                  color: Color(0xffffffff),
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 15),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _toggleFix,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF2196F3),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(5),
                                ),
                              ),
                              icon: Icon(
                                _isFixed ? Icons.lock_open : Icons.push_pin,
                                color: const Color(0xffffffff),
                              ),
                              label: Text(
                                _isFixed ? t.unfix : t.fix,
                                style: const TextStyle(
                                  color: Color(0xffffffff),
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const Padding(padding: EdgeInsets.all(15)),

                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _isFixed ? null : _showSpeedDialog,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF2196F3),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(5),
                                ),
                              ),
                              icon: const Icon(
                                Icons.speed,
                                color: Color(0xffffffff),
                              ),
                              label: Text(
                                '${t.speed} : $_selectedSpeed',
                                style: const TextStyle(
                                  color: Color(0xffffffff),
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _isFixed ? null : _moveToZero,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF2196F3),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(5),
                                ),
                              ),
                              icon: const Icon(
                                Icons.undo,
                                color: Color(0xffffffff),
                              ),
                              label: Text(
                                t.backToZero,
                                style: const TextStyle(
                                  color: Color(0xffffffff),
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const Padding(padding: EdgeInsets.all(15)),

                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _isFixed ? null : _updateTPCFile,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF2196F3),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(5),
                                ),
                              ),
                              label: Text(
                                t.update,
                                style: const TextStyle(
                                  color: Color(0xffffffff),
                                  fontSize: 12,
                                ),
                              ),
                              icon: const Icon(
                                Icons.update,
                                color: Color(0xffffffff),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () {
                                if (!_isFixed) _disconnectAndGoBack();
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFFF0000),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(5),
                                ),
                              ),
                              icon: const Icon(
                                Icons.bluetooth_disabled,
                                color: Color(0xffffffff),
                              ),
                              label: Text(
                                t.disconnect,
                                style: const TextStyle(
                                  color: Color(0xffffffff),
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _disconnectAndGoBack() async {
    await _savePositionCache();
    await _saveFormFieldsCache();
    if (_isConnected) {
      await _sendCommand('OFF');
      await _sendCommand('OFF1');
      await _sendCommand('OFF3');
      await Future.delayed(const Duration(milliseconds: 100));

      await _dataSubscription?.cancel();
      await widget.bluetoothService.disconnectDevice();
    }
    widget.onDisconnected();
  }
}
