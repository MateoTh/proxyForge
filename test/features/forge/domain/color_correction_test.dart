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

    test('Control values', () {
      expect(
        apply(const ColorCorrection(midtones: 15, vibrance: 25), 128, 128, 128),
        (140, 140, 140),
      );
      expect(
        apply(const ColorCorrection(midtones: 15, vibrance: 25), 160, 100, 80),
        (176, 112, 89),
      );
      expect(apply(const ColorCorrection(vibrance: 25), 160, 100, 80), (
        166,
        99,
        76,
      ));
      expect(
        apply(const ColorCorrection(midtones: 15, vibrance: 10), 160, 100, 80),
        (173, 112, 91),
      );
      expect(
        apply(const ColorCorrection(midtones: 20, vibrance: 15), 160, 100, 80),
        (177, 116, 94),
      );
    });

    test('Vibrance spares greys and pure colours', () {
      const c = ColorCorrection(vibrance: 40);
      expect(apply(c, 255, 0, 0), (255, 0, 0));
      expect(apply(c, 90, 90, 90), (90, 90, 90));
      const vivid = ColorCorrection(midtones: 15, vibrance: 25);
      expect(apply(vivid, 0, 0, 0), (0, 0, 0));
      expect(apply(vivid, 255, 255, 255), (255, 255, 255));
    });

    test('RGBA buffers keep their alpha', () {
      final data = Uint8List.fromList([160, 100, 80, 7]);
      const ColorCorrection(
        midtones: 15,
        vibrance: 25,
      ).applyRgb(data, channels: 4);
      expect(data, [176, 112, 89, 7]);
    });

    test('0xRRGGBB colours go through the same computation', () {
      const c = ColorCorrection(midtones: 15, vibrance: 25);
      expect(c.applyRgbInt(0xA06450), 0xB07059);
      expect(ColorCorrection.neutral.applyRgbInt(0xD4AF37), 0xD4AF37);
    });

    test('Values are clamped and rounded to the step of 5', () {
      expect(
        ColorCorrection.clamped(midtones: 42, vibrance: -3),
        const ColorCorrection(midtones: 30, vibrance: 0),
      );
      expect(
        ColorCorrection.clamped(midtones: 17, vibrance: 23),
        const ColorCorrection(midtones: 15, vibrance: 25),
      );
    });

    test('Summary reads like the mockup', () {
      expect(ColorCorrection.neutral.summary, '0 · 0 %');
      expect(
        const ColorCorrection(midtones: 15, vibrance: 10).summary,
        '+15 · +10 %',
      );
    });
  });

  group('ColorPreset — FT-060 AC-1', () {
    test('Fixed presets carry their values, custom has none', () {
      expect(ColorPreset.neutral.fixed, ColorCorrection.neutral);
      expect(
        ColorPreset.bright.fixed,
        const ColorCorrection(midtones: 15, vibrance: 10),
      );
      expect(
        ColorPreset.vivid.fixed,
        const ColorCorrection(midtones: 15, vibrance: 25),
      );
      expect(ColorPreset.custom.fixed, isNull);
    });
  });
}
