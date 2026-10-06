import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/token_print/domain/dither.dart';

Uint8List _flat(int value, int w, int h) =>
    Uint8List(w * h)..fillRange(0, w * h, value);

/// EN-002 AC-3 : tramage d'une image en niveaux de gris vers des points.
void main() {
  const w = 64;
  const h = 64;

  group('EN-002 AC-3 — tramage', () {
    for (final mode in DitherMode.values) {
      test(
        'AC-3 - $mode: pure white prints nothing, pure black everything',
        () {
          final white = dither(_flat(255, w, h), w, h, mode: mode);
          final black = dither(_flat(0, w, h), w, h, mode: mode);

          expect(white.width, w);
          expect(white.height, h);
          expect(white.blackCount, 0);
          expect(black.blackCount, w * h);
        },
      );
    }

    test('AC-3 - Floyd-Steinberg keeps a mid gray around half the dots', () {
      final bitmap = dither(
        _flat(128, w, h),
        w,
        h,
        mode: DitherMode.floydSteinberg,
      );

      final ratio = bitmap.blackCount / (w * h);
      expect(ratio, inInclusiveRange(0.4, 0.6));
    });

    test('AC-3 - Atkinson is lighter than Floyd-Steinberg on light gray', () {
      final atkinson = dither(_flat(200, w, h), w, h);
      final floyd = dither(
        _flat(200, w, h),
        w,
        h,
        mode: DitherMode.floydSteinberg,
      );

      expect(atkinson.blackCount, greaterThan(0));
      expect(atkinson.blackCount, lessThan(floyd.blackCount));
    });

    test('AC-3 - threshold: black below 128', () {
      final luma = Uint8List.fromList([0, 127, 128, 255]);

      final bitmap = dither(luma, 4, 1, mode: DitherMode.threshold);

      expect(
        [for (var x = 0; x < 4; x++) bitmap.isBlack(x, 0)],
        [true, true, false, false],
      );
    });

    test('AC-3 - size mismatch is refused', () {
      expect(() => dither(Uint8List(10), 4, 4), throwsArgumentError);
    });
  });
}
