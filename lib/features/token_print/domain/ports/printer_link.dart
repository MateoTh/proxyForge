import 'package:equatable/equatable.dart';

import '../printer_family.dart';

/// Une imprimante vue au scan BLE.
class PrinterDevice extends Equatable {
  const PrinterDevice({
    required this.id,
    required this.name,
    this.serviceUuids = const [],
    this.rssi,
  });

  /// Identifiant de la plateforme (adresse MAC Android, UUID iOS).
  final String id;
  final String name;
  final List<String> serviceUuids;
  final int? rssi;

  PrinterFamily get family => PrinterFamily.classify(name, serviceUuids);

  @override
  List<Object?> get props => [id, name, serviceUuids, rssi];
}

/// Port : transport BLE vers les mini imprimantes.
abstract interface class PrinterLink {
  /// Appareils vus pendant [timeout], la liste grossit à chaque annonce.
  Stream<List<PrinterDevice>> scan({
    Duration timeout = const Duration(seconds: 8),
  });

  Future<void> stopScan();

  /// Lève `PrinterFailure(connectFailed)` si l'appareil ou son service
  /// manque.
  Future<PrinterConnection> connect(PrinterDevice device);
}

/// Port : une connexion ouverte (écriture sans réponse, notifications).
abstract interface class PrinterConnection {
  /// Octets maximum par écriture (MTU − 3).
  int get maxChunk;

  Future<void> write(List<int> chunk);

  Stream<List<int>> get notifications;

  /// Se termine quand la liaison est perdue.
  Future<void> get disconnected;

  Future<void> close();
}
