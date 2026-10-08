import 'dart:async';

import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';

import '../domain/cat_printer_protocol.dart';
import '../domain/models/print_event.dart';
import '../domain/ports/printer_link.dart';

/// `PrinterLink` sur `flutter_reactive_ble` (BSD-3, iOS + Android). Passe-plat
/// d'I/O **non testé** sans appareil (EN-002, dette explicite) : à vérifier à
/// réception de l'imprimante.
class ReactiveBlePrinterLink implements PrinterLink {
  ReactiveBlePrinterLink({FlutterReactiveBle? ble})
    : _ble = ble ?? FlutterReactiveBle();

  final FlutterReactiveBle _ble;
  StreamSubscription<DiscoveredDevice>? _scan;

  static const Duration connectTimeout = Duration(seconds: 12);

  /// Scan préalable à la connexion (FT-072).
  static const Duration prescan = Duration(seconds: 5);

  /// MTU demandé (Android) ; iOS négocie seul et renvoie la valeur obtenue.
  static const int requestedMtu = 247;

  static final Uuid _service = Uuid.parse(CatPrinterProtocol.serviceUuid);
  static final Uuid _write = Uuid.parse(CatPrinterProtocol.writeUuid);
  static final Uuid _notify = Uuid.parse(CatPrinterProtocol.notifyUuid);

  @override
  Stream<List<PrinterDevice>> scan({
    Duration timeout = const Duration(seconds: 8),
  }) {
    final seen = <String, PrinterDevice>{};
    late final StreamController<List<PrinterDevice>> out;
    Timer? timer;
    Future<void> finish() async {
      timer?.cancel();
      await _scan?.cancel();
      _scan = null;
      if (!out.isClosed) await out.close();
    }

    out = StreamController<List<PrinterDevice>>(
      onListen: () {
        unawaited(_scan?.cancel());
        _scan = _ble
            .scanForDevices(
              withServices: const [],
              scanMode: ScanMode.lowLatency,
            )
            .listen(
              (d) {
                if (d.name.isEmpty && d.serviceUuids.isEmpty) return;
                seen[d.id] = PrinterDevice(
                  id: d.id,
                  name: d.name,
                  serviceUuids: [
                    for (final u in d.serviceUuids) u.expanded.toString(),
                  ],
                  rssi: d.rssi,
                );
                out.add(List.unmodifiable(seen.values));
              },
              onError: (Object e) {
                out.addError(e);
                unawaited(finish());
              },
            );
        timer = Timer(timeout, finish);
      },
      onCancel: finish,
    );
    return out.stream;
  }

  @override
  Future<void> stopScan() async {
    await _scan?.cancel();
    _scan = null;
  }

  @override
  Future<PrinterConnection> connect(PrinterDevice device) async {
    await stopScan();
    final ready = Completer<void>();
    final lost = Completer<void>();
    void fail() {
      if (!ready.isCompleted) {
        ready.completeError(
          const PrinterFailure(PrinterFailureReason.connectFailed),
        );
      } else if (!lost.isCompleted) {
        lost.complete();
      }
    }

    // iOS ne connaît un identifiant qu'après l'avoir vu au scan : on passe
    // par un court scan ciblé sur le service ae30 (FT-072).
    final link = _ble
        .connectToAdvertisingDevice(
          id: device.id,
          withServices: [_service],
          prescanDuration: prescan,
          connectionTimeout: connectTimeout,
        )
        .listen(
          (update) {
            switch (update.connectionState) {
              case DeviceConnectionState.connected:
                if (!ready.isCompleted) ready.complete();
              case DeviceConnectionState.disconnected:
                fail();
              case DeviceConnectionState.connecting:
              case DeviceConnectionState.disconnecting:
                break;
            }
          },
          onError: (Object _) => fail(),
          onDone: fail,
        );
    try {
      await ready.future.timeout(
        prescan + connectTimeout + const Duration(seconds: 3),
        onTimeout: () =>
            throw const PrinterFailure(PrinterFailureReason.connectFailed),
      );
      await _ble.discoverAllServices(device.id);
      final write = await _characteristic(device.id, _write);
      final notify = await _characteristic(device.id, _notify);
      var mtu = 23;
      try {
        mtu = await _ble.requestMtu(deviceId: device.id, mtu: requestedMtu);
      } on Object {
        // MTU par défaut : paquets de 20 octets.
      }
      return _ReactiveConnection(
        link: link,
        write: write,
        notify: notify,
        lost: lost,
        maxChunk: (mtu - 3).clamp(20, requestedMtu - 3),
      );
    } on Object catch (e) {
      await link.cancel();
      if (e is PrinterFailure) rethrow;
      throw const PrinterFailure(PrinterFailureReason.connectFailed);
    }
  }

  Future<Characteristic> _characteristic(String deviceId, Uuid id) async {
    final found = await _ble.resolve(
      QualifiedCharacteristic(
        characteristicId: id,
        serviceId: _service,
        deviceId: deviceId,
      ),
    );
    if (found.isEmpty) {
      throw const PrinterFailure(PrinterFailureReason.connectFailed);
    }
    return found.first;
  }
}

class _ReactiveConnection implements PrinterConnection {
  _ReactiveConnection({
    required this._link,
    required this._write,
    required Characteristic notify,
    required this._lost,
    required this.maxChunk,
  }) {
    _notifications = notify.subscribe().listen(
      _incoming.add,
      onError: (Object _) {},
    );
  }

  final StreamSubscription<ConnectionStateUpdate> _link;
  final Characteristic _write;
  final Completer<void> _lost;
  final _incoming = StreamController<List<int>>.broadcast();
  late final StreamSubscription<List<int>> _notifications;

  @override
  final int maxChunk;

  @override
  Stream<List<int>> get notifications => _incoming.stream;

  @override
  Future<void> get disconnected => _lost.future;

  @override
  Future<void> write(List<int> chunk) =>
      _write.write(chunk, withResponse: false);

  /// Annuler l'abonnement de connexion déconnecte l'appareil.
  @override
  Future<void> close() async {
    await _notifications.cancel();
    await _link.cancel();
    await _incoming.close();
  }
}
