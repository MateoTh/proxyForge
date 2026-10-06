import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/token_print/domain/models/mono_bitmap.dart';
import 'package:proxyforge/features/token_print/domain/ticket_series.dart';

MonoBitmap _ticket(int height, {bool black = false}) {
  final b = MonoBitmap(384, height);
  if (black) b.pixels.fillRange(0, b.pixels.length, 1);
  return b;
}

int _rowBlack(MonoBitmap b, int y) => [
  for (var x = 0; x < b.width; x++)
    if (b.isBlack(x, y)) x,
].length;

/// EN-003 AC-5 : plusieurs tickets en une seule bande.
void main() {
  group('EN-003 AC-5 — série', () {
    test('AC-5 - three tickets, two cut lines', () {
      final strip = stackTickets([
        _ticket(536, black: true),
        _ticket(536, black: true),
        _ticket(536, black: true),
      ]);

      expect(strip.width, 384);
      expect(strip.height, 3 * 536 + 2 * 24);
      for (final start in [536, 536 + 24 + 536]) {
        final rows = [
          for (var y = start; y < start + 24; y++) _rowBlack(strip, y),
        ];
        expect(rows.where((n) => n > 0), hasLength(2), reason: 'gap at $start');
        expect(rows[11], inExclusiveRange(100, 300), reason: 'dashed');
        expect(rows[12], rows[11]);
      }
      expect(_rowBlack(strip, 536 + 24), 384, reason: 'next ticket starts');
    });

    test('AC-5 - a single ticket is returned as is', () {
      final one = _ticket(536, black: true);

      final strip = stackTickets([one]);

      expect(strip.height, 536);
      expect(strip.pixels, one.pixels);
    });

    test('AC-5 - empty list or other width is refused', () {
      expect(() => stackTickets(const []), throwsArgumentError);
      expect(
        () => stackTickets([_ticket(536), MonoBitmap(200, 536)]),
        throwsArgumentError,
      );
    });
  });
}
