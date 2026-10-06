import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/token_print/domain/cat_printer_protocol.dart';
import 'package:proxyforge/features/token_print/domain/models/mono_bitmap.dart';
import 'package:proxyforge/features/token_print/domain/models/thermal_settings.dart';

/// Une trame décodée : commande + données (CRC et bornes vérifiés).
typedef _Frame = ({int command, List<int> data});

/// Découpe un flux d'octets en trames, en vérifiant chaque en-tête, CRC et
/// octet de fin.
List<_Frame> _frames(List<int> bytes) {
  final out = <_Frame>[];
  var i = 0;
  while (i < bytes.length) {
    expect(bytes.sublist(i, i + 2), [0x51, 0x78], reason: 'header at $i');
    final command = bytes[i + 2];
    expect(bytes[i + 3], 0x00);
    final length = bytes[i + 4] | (bytes[i + 5] << 8);
    final data = bytes.sublist(i + 6, i + 6 + length);
    expect(bytes[i + 6 + length], CatPrinterProtocol.crc8(data));
    expect(bytes[i + 7 + length], 0xFF);
    out.add((command: command, data: data));
    i += 8 + length;
  }
  return out;
}

/// EN-002 AC-5 : protocole « cat printer » (refs/impression-thermique).
void main() {
  group('EN-002 AC-5 — CRC-8', () {
    final vectors = {
      [0x00]: 0x00,
      [0x32]: 0x9E,
      [0x30, 0x00]: 0xF9,
      [0x10]: 0x70,
      [0xAA, 0x55, 0x17, 0x38, 0x44, 0x5F, 0x5F, 0x5F, 0x44, 0x38, 0x2C]: 0xA1,
      [0xAA, 0x55, 0x17, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x17]: 0x11,
    };
    vectors.forEach((data, crc) {
      test('AC-5 - crc8($data) = 0x${crc.toRadixString(16)}', () {
        expect(CatPrinterProtocol.crc8(data), crc);
      });
    });
  });

  group('EN-002 AC-5 — trames', () {
    test('AC-5 - feed 48 dots', () {
      expect(CatPrinterProtocol.frame(0xA1, const [0x30, 0x00]), [
        0x51, 0x78, 0xA1, 0x00, 0x02, 0x00, 0x30, 0x00, 0xF9, 0xFF, //
      ]);
      expect(
        CatPrinterProtocol.feed(48),
        CatPrinterProtocol.frame(0xA1, const [0x30, 0x00]),
      );
    });

    test('AC-5 - flow control notifications', () {
      expect(
        CatPrinterProtocol.flowSignal(const [
          0x51, 0x78, 0xAE, 0x01, 0x01, 0x00, 0x10, 0x70, 0xFF, //
        ]),
        FlowSignal.pause,
      );
      expect(
        CatPrinterProtocol.flowSignal(const [
          0x51, 0x78, 0xAE, 0x01, 0x01, 0x00, 0x00, 0x00, 0xFF, //
        ]),
        FlowSignal.resume,
      );
      expect(
        CatPrinterProtocol.flowSignal(const [
          0x51, 0x78, 0xA3, 0x01, 0x03, 0x00, 0x00, 0x50, 0x20, 0x00, 0xFF, //
        ]),
        isNull,
      );
      expect(CatPrinterProtocol.flowSignal(const [0x01]), isNull);
    });
  });

  group('EN-002 AC-5 — encodage d\'un ticket', () {
    MonoBitmap twoRows() {
      final bitmap = MonoBitmap(CatPrinterProtocol.printWidth, 2);
      bitmap.set(0, 0, true);
      bitmap.set(9, 0, true);
      bitmap.set(383, 0, true);
      return bitmap;
    }

    test('AC-5 - command sequence', () {
      final frames = _frames(CatPrinterProtocol.encode(twoRows()));

      expect(frames.map((f) => f.command), [
        0xA3, 0xA4, 0xBD, 0xAF, 0xBE, 0xA9, 0xA6, //
        0xA2, 0xA2, //
        0xA6, 0xBD, 0xA1, 0xA3, //
      ]);
      expect(frames[1].data, [0x32]);
      expect(frames[2].data, [0x20]);
      expect(frames[3].data, [0xE0, 0x2E], reason: 'normal = 12000');
      expect(frames[6].data, [
        0xAA, 0x55, 0x17, 0x38, 0x44, 0x5F, 0x5F, 0x5F, 0x44, 0x38, 0x2C, //
      ]);
      expect(frames[9].data, [
        0xAA, 0x55, 0x17, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x17, //
      ]);
      expect(frames[10].data, [0x08]);
      expect(frames[11].data, [80, 0], reason: 'default feed = 80 dots');
    });

    test('AC-5 - bitmap rows: 48 bytes, LSB = leftmost pixel, 1 = black', () {
      final frames = _frames(CatPrinterProtocol.encode(twoRows()));
      final row0 = frames[7].data;
      final row1 = frames[8].data;

      expect(row0, hasLength(48));
      expect(row0[0], 0x01);
      expect(row0[1], 0x02);
      expect(row0[47], 0x80);
      expect(row0.sublist(2, 47), everyElement(0));
      expect(row1, List.filled(48, 0));
    });

    test('AC-5 - density and feed settings', () {
      final frames = _frames(
        CatPrinterProtocol.encode(
          twoRows(),
          const ThermalSettings(density: ThermalDensity.dark, feedAfter: 300),
        ),
      );

      expect(frames[3].data, [0x80, 0x3E], reason: 'dark = 16000');
      expect(frames[11].data, [0x2C, 0x01], reason: '300 dots');
      expect(ThermalDensity.light.energy, 8000);
    });

    test('AC-5 - other widths are refused', () {
      expect(
        () => CatPrinterProtocol.encode(MonoBitmap(200, 2)),
        throwsArgumentError,
      );
    });
  });
}
