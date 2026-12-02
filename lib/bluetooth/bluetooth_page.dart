// lib/bluetooth/bluetooth_page.dart

import 'dart:async';
import 'package:TexPosControl/security/tpc_file_service.dart';
import 'package:TexPosControl/widgets/app_bars.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:TexPosControl/l10n/app_localizations.dart';
import 'bluetooth_service.dart';
import '../models/bluetooth_device.dart';

class BluetoothPage extends StatefulWidget {
  final Function(BluetoothDevice, TPCFile?) onConnected;
  final TPCFile? reusedFile;

  const BluetoothPage({
    super.key,
    required this.onConnected,
    this.reusedFile,
  });

  @override
  State<BluetoothPage> createState() => _BluetoothPageState();
}

class _BluetoothPageState extends State<BluetoothPage> {
  final BluetoothService _bluetoothService = BluetoothService();
  List<BluetoothDevice> _devices = [];
  bool _isScanning = false;

  @override
  void initState() {
    super.initState();
    _checkBluetoothState();
  }

  Future<void> _checkBluetoothState() async {
    bool enabled = await _bluetoothService.isBluetoothEnabled();
    if (!enabled && mounted) {
      final t = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t.enableBluetooth)),
      );
    }
  }

  Future<void> _startScan() async {
    setState(() {
      _isScanning = true;
      _devices.clear();
    });

    try {
      PermissionStatus status = await Permission.location.request();
      if (status.isDenied) {
        if (mounted) {
          final t = AppLocalizations.of(context)!;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(t.locationPermissionRequired)),
          );
        }
        setState(() => _isScanning = false);
        return;
      }

      List<BluetoothDevice> devices = await _bluetoothService.scanDevices();
      if (!mounted) return;

      setState(() {
        _devices = devices;
        _isScanning = false;
      });

      if (_devices.isEmpty && mounted) {
        final t = AppLocalizations.of(context)!;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t.noBluetoothDeviceFound)),
        );
      }
    } catch (e) {
      if (!mounted) return;
      final t = AppLocalizations.of(context)!;
      setState(() => _isScanning = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${t.error}: $e')),
      );
    }
  }

  void _navigateToMotorControl(BluetoothDevice device) {
    widget.onConnected(device, widget.reusedFile);
  }

  @override
  void dispose() {
    _bluetoothService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBars.bluetooth(context),
      body: Column(
        children: [
          const SizedBox(height: 16),
          Expanded(
            child: _devices.isEmpty && !_isScanning
                ? _buildEmptyState(t)
                : _buildDeviceList(t),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isScanning ? null : _startScan,
        backgroundColor: const Color(0xFF2196F3),
        icon: _isScanning
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Icon(Icons.refresh, color: Colors.white),
        label: Text(
          _isScanning ? t.searching : t.refresh,
          style: const TextStyle(color: Colors.white),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
    );
  }

  Widget _buildDeviceList(AppLocalizations t) {
    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: _devices.length,
      itemBuilder: (context, index) {
        final device = _devices[index];
        final deviceName = device.name.toUpperCase();
        final isMotorBluetooth =
            deviceName.contains('HC-05') || deviceName.contains('HC-06');

        return Card(
          margin: const EdgeInsets.symmetric(vertical: 4),
          elevation: 2,
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: isMotorBluetooth
                  ? const Color(0xFF2196F3)
                  : const Color(0xFF616161),
              child: Icon(
                isMotorBluetooth
                    ? Icons.bluetooth
                    : Icons.bluetooth_disabled,
                color: const Color(0xffffffff),
              ),
            ),
            title: Text(
              device.name.isEmpty ? t.bluetoothDevice : device.name,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(device.address),
                const SizedBox(height: 3),
                Text(
                  isMotorBluetooth ? t.motorBluetooth : t.notCompatible,
                  style: TextStyle(
                    color: isMotorBluetooth
                        ? const Color(0xFF2196F3)
                        : const Color(0xFF616161),
                  ),
                ),
              ],
            ),
            trailing: const Icon(Icons.chevron_right, color: Colors.blue),
            onTap: () => _navigateToMotorControl(device),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState(AppLocalizations t) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.bluetooth_searching, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            t.noDeviceFound,
            style: TextStyle(fontSize: 18, color: Colors.grey[600]),
          ),
          const SizedBox(height: 8),
          Text(
            t.scanHint,
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }
}