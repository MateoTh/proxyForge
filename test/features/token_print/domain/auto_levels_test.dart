import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/token_print/domain/auto_levels.dart';

/// EN-003 AC-4 : étirement du contraste avant le tramage.
void main() {
  group('EN-003 AC-4 — contraste', () {
    test('AC-4 - a 100..150 ramp stretches to 0..255', () {
      final luma = Uint8List.fromList([
        for (var i = 0; i < 1000; i++) 100 + i * 50 ~/ 999,
      ]);

      final out = autoLevels(luma);

      expect(out.reduce((a, b) => a < b ? a : b), lessThanOrEqualTo(2));
      expect(out.reduce((a, b) => a > b ? a : b), greaterThanOrEqualTo(253));
      expect(out.first, lessThanOrEqualTo(out.last));
    });

    test('AC-4 - a few extreme pixels do not block the stretch', () {
      final luma = Uint8List(1000)..fillRange(0, 1000, 120);
      for (var i = 0; i < 500; i++) {
        luma[i] = 140;
      }
      luma[0] = 0;
      luma[1] = 255;

      final out = autoLevels(luma);

      expect(out[2], 255, reason: '140 is the 99th percentile');
      expect(out[999], 0, reason: '120 is the 1st percentile');
    });

    test('AC-4 - uniform image is unchanged', () {
      final luma = Uint8List(100)..fillRange(0, 100, 90);

      expect(autoLevels(luma), luma);
    });
  });
}
