import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/token_print/domain/cat_printer_protocol.dart';
import 'package:proxyforge/features/token_print/domain/models/mono_bitmap.dart';
import 'package:proxyforge/features/token_print/domain/models/thermal_settings.dart';
import 'package:proxyforge/features/token_print/domain/series_layout.dart';
import 'package:proxyforge/features/token_print/domain/ticket_series.dart';

/// FT-072 AC-5 : quel ticket est en cours d'envoi, et fin propre.
void main() {
  group('FT-072 AC-5 — protocole', () {
    test('AC-5 - header and row frame lengths match the encoding', () {
      final empty = CatPrinterProtocol.encode(MonoBitmap(384, 0));
      final one = CatPrinterProtocol.encode(MonoBitmap(384, 1));

      expect(CatPrinterProtocol.rowFrameLength, 56);
      expect(one.length - empty.length, 56);
      expect(
        one.sublist(0, CatPrinterProtocol.headerLength),
        empty.sublist(0, CatPrinterProtocol.headerLength),
      );
      expect(one[CatPrinterProtocol.headerLength + 2], 0xA2);
    });

    test('AC-5 - abort tail: lattice end, speed, feed, state', () {
      final tail = CatPrinterProtocol.abortTail(
        const ThermalSettings(feedAfter: 48),
      );
      final empty = CatPrinterProtocol.encode(
        MonoBitmap(384, 0),
        const ThermalSettings(feedAfter: 48),
      );

      expect(tail, empty.sublist(CatPrinterProtocol.headerLength));
    });
  });

  group('FT-072 AC-5 — position dans la bande', () {
    const header = CatPrinterProtocol.headerLength;
    const row = CatPrinterProtocol.rowFrameLength;
    final layout = SeriesLayout(3);

    test('AC-5 - row ends: 536, then + 24 + 536', () {
      expect(layout.rowEnd(0), 536);
      expect(layout.rowEnd(1), 536 + seriesGap + 536);
      expect(layout.totalRows, 3 * 536 + 2 * seriesGap);
    });

    test('AC-5 - ticket being sent', () {
      expect(layout.ticketAt(0), 0);
      expect(layout.ticketAt(header + 535 * row), 0);
      expect(layout.ticketAt(header + 536 * row), 1, reason: 'gap → next');
      expect(layout.ticketAt(header + layout.rowEnd(1) * row), 2);
      expect(layout.ticketAt(1 << 30), 2);
    });

    test('AC-5 - an empty series is refused', () {
      expect(() => SeriesLayout(0), throwsArgumentError);
    });
  });
}
