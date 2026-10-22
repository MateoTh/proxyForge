import 'cat_printer_protocol.dart';

/// Famille d'imprimante d'après son annonce BLE (EN-002 AC-7).
enum PrinterFamily {
  /// Protocole `CatPrinterProtocol`.
  catGbMx,

  /// Mini imprimante connue, autre protocole (MXW01) : non prise en charge.
  unsupported,
  unknown;

  static const List<String> knownNames = [
    'GB01', 'GB02', 'GB03', 'GT01', //
    'MX05', 'MX06', 'MX08', 'MX09', 'MX10', 'MX11', //
    'YT01',
    // Reçu le 2026-10-22 : annonce le service af30.
    'PD01',
  ];

  static PrinterFamily classify(String name, Iterable<String> serviceUuids) {
    final n = name.trim().toUpperCase();
    if (n.startsWith('MXW')) return unsupported;
    if (knownNames.any(n.startsWith)) return catGbMx;
    for (final uuid in serviceUuids) {
      final u = uuid.trim().toLowerCase();
      for (final service in CatPrinterProtocol.serviceUuids) {
        if (u == service || u == service.substring(4, 8)) return catGbMx;
      }
    }
    return unknown;
  }
}
