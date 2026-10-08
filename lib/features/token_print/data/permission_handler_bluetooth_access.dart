import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';
import 'package:permission_handler/permission_handler.dart';

import '../domain/ports/bluetooth_access.dart';

/// Accès Bluetooth (FT-072). Android : `bluetoothScan` + `bluetoothConnect`
/// (12+), localisation si l'état BLE reste non autorisé (11 et avant).
/// iOS : aucune demande ici (macro `PERMISSION_BLUETOOTH` désactivée,
/// projet en Swift Package Manager) — CoreBluetooth demande seul au premier
/// usage ; l'état vient de `flutter_reactive_ble`. Passe-plat natif **non
/// testé** sans appareil (dette explicite).
class PermissionHandlerBluetoothAccess implements BluetoothAccess {
  PermissionHandlerBluetoothAccess({
    required this._ble,
    TargetPlatform? platform,
  }) : _platform = platform ?? defaultTargetPlatform;

  final FlutterReactiveBle _ble;
  final TargetPlatform _platform;

  static const Duration _statusTimeout = Duration(seconds: 4);

  @override
  Future<BluetoothAvailability> request() async {
    if (_platform == TargetPlatform.android) {
      final granted = await [
        Permission.bluetoothScan,
        Permission.bluetoothConnect,
      ].request();
      if (granted.values.any((s) => !s.isGranted)) {
        return BluetoothAvailability.denied;
      }
    }
    var availability = await _current();
    if (availability == BluetoothAvailability.denied &&
        _platform == TargetPlatform.android &&
        (await Permission.locationWhenInUse.request()).isGranted) {
      availability = await _current();
    }
    return availability;
  }

  Future<BluetoothAvailability> _current() async {
    try {
      final status = await _ble.statusStream
          .where((s) => s != BleStatus.unknown)
          .first
          .timeout(_statusTimeout);
      return _map(status) ?? BluetoothAvailability.unsupported;
    } on TimeoutException {
      return BluetoothAvailability.unsupported;
    }
  }

  @override
  Stream<BluetoothAvailability> get changes => _ble.statusStream
      .map(_map)
      .where((a) => a != null)
      .cast<BluetoothAvailability>()
      .distinct();

  @override
  Future<void> openSettings() async {
    await openAppSettings();
  }

  static BluetoothAvailability? _map(BleStatus status) => switch (status) {
    BleStatus.ready => BluetoothAvailability.ready,
    BleStatus.poweredOff ||
    BleStatus.locationServicesDisabled => BluetoothAvailability.off,
    BleStatus.unauthorized => BluetoothAvailability.denied,
    BleStatus.unsupported => BluetoothAvailability.unsupported,
    BleStatus.unknown => null,
  };
}
