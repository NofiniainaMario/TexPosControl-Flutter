// lib/bluetooth/bluetooth_service.dart

import 'dart:async';
import 'dart:typed_data';
import 'package:flutter_classic_bluetooth/flutter_classic_bluetooth.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/bluetooth_device.dart';

class BluetoothService {
  final FlutterClassicBluetooth _bluetooth = FlutterClassicBluetooth();
  StreamSubscription<BtcDevice>? _scanSubscription;
  BtcConnection? _connection;
  List<BluetoothDevice> _devices = [];
  StreamController<String>? _dataController;
  bool _isConnected = false;

  List<BluetoothDevice> get devices => _devices;
  bool get isConnected => _isConnected;

  // Vérifier et demander les permissions
  Future<bool> requestPermissions() async {
  final scan = await Permission.bluetoothScan.request();
  final connect = await Permission.bluetoothConnect.request();

  if (!scan.isGranted || !connect.isGranted) {
    return false;
  }

  return true;
}

  // Vérifier si le Bluetooth est activé
 Future<bool> isBluetoothEnabled() async {
  try {
    final enabled = await _bluetooth.isEnabled();
    print("Bluetooth activé : $enabled");
    return enabled;
  } catch (e) {
    print("Erreur isBluetoothEnabled : $e");
    return false;
  }
}

  // Scanner les appareils
  Future<List<BluetoothDevice>> scanDevices() async {
  _devices.clear();

  if (!await requestPermissions()) {
    print("Permission refusée");
    return [];
  }

  if (!await isBluetoothEnabled()) {
    print("Bluetooth désactivé");
    return [];
  }

  try {
    final devices = await _bluetooth.scan(
      timeout: const Duration(seconds: 8),
    );

    print("Nombre d'appareils trouvés : ${devices.length}");

    for (final device in devices) {
      print("-------------------------");
      print("Nom     : ${device.name}");
      print("Adresse : ${device.address}");

      final bluetoothDevice = BluetoothDevice(
        name: device.name ?? "Sans nom",
        address: device.address,
      );

      _devices.add(bluetoothDevice);
    }
  } catch (e) {
    print("Erreur de scan : $e");
  }

  return _devices;
}

  // Se connecter à un appareil
  Future<bool> connectToDevice(BluetoothDevice device) async {
    try {
      _connection = await _bluetooth.connect(address: device.address);
      
      if (_connection == null) return false;
      
      _isConnected = true;
      
      _dataController = StreamController<String>();
      
      _connection!.input!.listen(
        (Uint8List data) {
          final String received = String.fromCharCodes(data);
          if (_dataController != null && !_dataController!.isClosed) {
            _dataController!.add(received);
          }
          print('Données reçues: $received');
        },
        onDone: () {
          print('Connexion fermée');
          _isConnected = false;
          _dataController?.close();
          _dataController = null;
        },
        onError: (error) {
          print('Erreur de réception: $error');
          _isConnected = false;
        },
      );

      return true;
    } catch (e) {
      print('Erreur de connexion: $e');
      _connection = null;
      _isConnected = false;
      return false;
    }
  }

  // Déconnecter un appareil
  Future<void> disconnectDevice() async {
    try {
      await _connection?.close();
      _connection = null;
      _isConnected = false;
      _dataController?.close();
      _dataController = null;
    } catch (e) {
      print('Erreur de déconnexion: $e');
    }
  }

  // Envoyer des données
  Future<bool> sendData(String data) async {
    try {
      print("Envoi : $data");

      if (_connection == null || !_isConnected) {
      print("Pas connecté");
      return false;
      }
      await _connection!.output!.add(Uint8List.fromList(data.codeUnits),);
      return true;

    } catch (e) {
      print('Erreur d\'envoi: $e');
      return false;
    }
  }

  // ✅ AJOUTER CETTE MÉTHODE sendCommand
  Future<bool> sendCommand(String command) async {
    return await sendData('$command\n');
  }

  // Recevoir des données (stream)
  Stream<String> receiveData() {
    // ignore: prefer_conditional_assignment
    if (_dataController == null) {
      _dataController = StreamController<String>();
    }
    return _dataController!.stream;
  }

  // Nettoyer les ressources
  void dispose() {
    _scanSubscription?.cancel();
    _dataController?.close();
    _connection?.close();
  }
}