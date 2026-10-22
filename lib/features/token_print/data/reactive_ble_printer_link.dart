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

  static final List<Uuid> _services = [
    for (final u in CatPrinterProtocol.serviceUuids) Uuid.parse(u),
  ];

  /// (service, écriture, notifications) par ordre de préférence.
  static final List<(Uuid, Uuid, Uuid)> _layouts = [
    (
      Uuid.parse(CatPrinterProtocol.serviceUuid),
      Uuid.parse(CatPrinterProtocol.writeUuid),
      Uuid.parse(CatPrinterProtocol.notifyUuid),
    ),
    (
      Uuid.parse(CatPrinterProtocol.altServiceUuid),
      Uuid.parse(CatPrinterProtocol.altWriteUuid),
      Uuid.parse(CatPrinterProtocol.altNotifyUuid),
    ),
  ];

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
    // par un court scan ciblé sur les services de la famille (FT-072).
    final link = _ble
        .connectToAdvertisingDevice(
          id: device.id,
          withServices: _services,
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
      final (write, notify) = await _characteristics(device.id);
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

  /// Écriture et notifications, prises dans la table GATT réelle : service
  /// `ae30` ou `af30` ; caractéristiques attendues (`ae01` / `ae02`,
  /// `af01` / `af02`), sinon la première inscriptible sans réponse et la
  /// première notifiable du service.
  Future<(Characteristic, Characteristic)> _characteristics(
    String deviceId,
  ) async {
    final services = await _ble.getDiscoveredServices(deviceId);
    for (final (service, write, notify) in _layouts) {
      final found = [
        for (final s in services)
          if (s.id.expanded == service) s,
      ];
      if (found.isEmpty) continue;
      final chars = found.first.characteristics;
      Characteristic? pick(Uuid id, bool Function(Characteristic) ok) {
        for (final c in chars) {
          if (c.id.expanded == id && ok(c)) return c;
        }
        for (final c in chars) {
          if (ok(c)) return c;
        }
        return null;
      }

      final w = pick(write, (c) => c.isWritableWithoutResponse);
      final n = pick(notify, (c) => c.isNotifiable);
      if (w != null && n != null) {
        return (w, n);
      }
    }
    throw const PrinterFailure(PrinterFailureReason.connectFailed);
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
