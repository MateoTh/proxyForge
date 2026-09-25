import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/color_correction.dart';

void main() {
  (int, int, int) apply(ColorCorrection c, int r, int g, int b) {
    final data = Uint8List.fromList([r, g, b]);
    c.applyRgb(data);
    return (data[0], data[1], data[2]);
  }

  group('ColorCorrection — FT-060 AC-1', () {
    test('Neutral leaves every pixel unchanged', () {
      const c = ColorCorrection.neutral;
      expect(c.isNeutral, isTrue);
      for (final px in const [
        (0, 0, 0),
        (255, 255, 255),
        (160, 100, 80),
        (12, 250, 3),
        (128, 128, 128),
      ]) {
        expect(apply(c, px.$1, px.$2, px.$3), px);
      }
      expect(c.lut, List.generate(256, (i) => i));
    });

    test('The curve lifts midtones, black and white stay fixed', () {
      List<int> at(int t) => [
        for (final i in const [0, 64, 128, 192, 255])
          ColorCorrection(midtones: t).lut[i],
      ];
      expect(at(15), [0, 77, 140, 199, 255]);
      expect(at(30), [0, 88, 150, 205, 255]);
    });

    test('Control values (FT-062, curve on luminance)', () {
      for (final (t, v, input, output) in const [
        (15, 0, (160, 100, 80), (178, 111, 89)),
        (15, 15, (160, 100, 80), (182, 110, 87)),
        (15, 40, (160, 100, 80), (189, 109, 82)),
        (15, 40, (90, 140, 200), (89, 154, 231)),
        (0, 40, (160, 100, 80), (170, 98, 74)),
        (15, 15, (250, 220, 40), (255, 225, 37)),
        (30, 80, (160, 100, 80), (217, 116, 82)),
        (15, 40, (128, 128, 128), (140, 140, 140)),
      ]) {
        expect(
          apply(
            ColorCorrection(midtones: t, vibrance: v),
            input.$1,
            input.$2,
            input.$3,
          ),
          output,
          reason: '$t · $v $input',
        );
      }
    });

    test('Vibrance spares greys and pure colours, black and white fixed', () {
      const c = ColorCorrection(vibrance: 80);
      expect(apply(c, 255, 0, 0), (255, 0, 0));
      expect(apply(c, 90, 90, 90), (90, 90, 90));
      const vivid = ColorCorrection(midtones: 15, vibrance: 40);
      expect(apply(vivid, 255, 0, 0), (255, 0, 0));
      expect(apply(vivid, 0, 0, 0), (0, 0, 0));
      expect(apply(vivid, 255, 255, 255), (255, 255, 255));
    });

    test('FT-062 AC-1 - Lumineux raises saturation instead of washing out', () {
      // Illustration terne : un dégradé de couleurs peu saturées.
      final data = Uint8List.fromList([
        for (var i = 0; i < 64; i++) ...[90 + i, 70 + i ~/ 2, 60 + i ~/ 3],
      ]);
      (double, double) stats(Uint8List d) {
        var l = 0.0, s = 0.0;
        for (var k = 0; k < d.length; k += 3) {
          final r = d[k], g = d[k + 1], b = d[k + 2];
          l += .2126 * r + .7152 * g + .0722 * b;
          final mx = [r, g, b].reduce((a, b) => a > b ? a : b);
          final mn = [r, g, b].reduce((a, b) => a < b ? a : b);
          s += (mx - mn) / mx;
        }
        return (l, s);
      }

      final before = stats(data);
      final after = Uint8List.fromList(data);
      ColorPreset.bright.fixed!.applyRgb(after);
      final (l1, s1) = stats(after);
      expect(l1, greaterThan(before.$1));
      expect(s1, greaterThan(before.$2));
    });

    test('RGBA buffers keep their alpha', () {
      final data = Uint8List.fromList([160, 100, 80, 7]);
      const ColorCorrection(
        midtones: 15,
        vibrance: 40,
      ).applyRgb(data, channels: 4);
      expect(data, [189, 109, 82, 7]);
    });

    test('0xRRGGBB colours go through the same computation', () {
      const c = ColorCorrection(midtones: 15, vibrance: 40);
      expect(c.applyRgbInt(0xA06450), 0xBD6D52);
      expect(ColorPreset.bright.fixed!.applyRgbInt(0xD4AF37), 0xE0B835);
      expect(ColorCorrection.neutral.applyRgbInt(0xD4AF37), 0xD4AF37);
    });

    test('Values are clamped and rounded to the step of 5', () {
      expect(
        ColorCorrection.clamped(midtones: 42, vibrance: -3),
        const ColorCorrection(midtones: 30, vibrance: 0),
      );
      expect(ColorCorrection.maxVibrance, 80, reason: 'FT-062 AC-3');
      expect(
        ColorCorrection.clamped(midtones: 0, vibrance: 95),
        const ColorCorrection(vibrance: 80),
      );
      expect(
        ColorCorrection.clamped(midtones: 17, vibrance: 23),
        const ColorCorrection(midtones: 15, vibrance: 25),
      );
    });

    test('Summary reads like the mockup', () {
      expect(ColorCorrection.neutral.summary, '0 · 0 %');
      expect(
        const ColorCorrection(midtones: 15, vibrance: 15).summary,
        '+15 · +15 %',
      );
    });
  });

  group('ColorPreset — FT-060 AC-1', () {
    test('Fixed presets carry their values, custom has none', () {
      expect(ColorPreset.neutral.fixed, ColorCorrection.neutral);
      expect(
        ColorPreset.bright.fixed,
        const ColorCorrection(midtones: 15, vibrance: 15),
      );
      expect(
        ColorPreset.vivid.fixed,
        const ColorCorrection(midtones: 15, vibrance: 40),
      );
      expect(ColorPreset.custom.fixed, isNull);
    });
  });
}
