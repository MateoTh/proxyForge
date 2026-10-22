import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/token_print/domain/printer_family.dart';

/// EN-002 AC-7 : famille d'imprimante d'après l'annonce BLE.
void main() {
  group('EN-002 AC-7 — famille', () {
    final cases = <(String, List<String>), PrinterFamily>{
      ('GB03', <String>[]): PrinterFamily.catGbMx,
      ('mx10', <String>[]): PrinterFamily.catGbMx,
      ('YT01-4F2A', <String>[]): PrinterFamily.catGbMx,
      ('', ['AE30']): PrinterFamily.catGbMx,
      ('Printer', ['0000ae30-0000-1000-8000-00805f9b34fb']):
          PrinterFamily.catGbMx,
      // Imprimante reçue le 2026-10-22 : PD01, service af30.
      ('PD01', ['0000af30-0000-1000-8000-00805f9b34fb']): PrinterFamily.catGbMx,
      ('', ['af30']): PrinterFamily.catGbMx,
      ('MXW01', ['ae30']): PrinterFamily.unsupported,
      ('mxw01-1', <String>[]): PrinterFamily.unsupported,
      ('JBL Flip 5', ['180f']): PrinterFamily.unknown,
      ('', <String>[]): PrinterFamily.unknown,
    };
    cases.forEach((advert, family) {
      test('AC-7 - "${advert.$1}" ${advert.$2} → $family', () {
        expect(PrinterFamily.classify(advert.$1, advert.$2), family);
      });
    });
  });
}
