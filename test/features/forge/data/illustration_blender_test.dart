import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:proxyforge/features/forge/data/illustration_blender.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/illustration_box.dart';

Uint8List png(int w, int h, int r, int g, int b) => img.encodePng(
  img.Image(width: w, height: h, numChannels: 4)
    ..clear(img.ColorRgba8(r, g, b, 255)),
);

const box = IllustrationBox(
  frame: '2015',
  x: 0.25,
  y: 0.25,
  width: 0.5,
  height: 0.5,
);

void main() {
  group('FT-063 AC-3 blendIllustration', () {
    // Originale 40 × 56 rouge sombre, upscalée ×2 (80 × 112) bleue.
    final raw = png(40, 56, 200, 20, 0);
    final up = png(80, 112, 0, 40, 250);

    img.Image decode(Uint8List bytes) => img.decodePng(bytes)!;

    test('Outside the box: the upscaled pixels, untouched', () {
      final out = decode(blendIllustration(raw, up, box, 30));
      expect(out.width, 80);
      expect(out.height, 112);
      for (final (x, y) in [(0, 0), (79, 111), (10, 60), (40, 20), (40, 90)]) {
        final px = out.getPixel(x, y);
        expect([px.r, px.g, px.b, px.a], [0, 40, 250, 255], reason: '$x,$y');
      }
    });

    test('Inside the box: original × (1 − p) + upscaled × p', () {
      final out = decode(blendIllustration(raw, up, box, 30));
      for (final (x, y) in [(20, 28), (40, 56), (59, 83)]) {
        final px = out.getPixel(x, y);
        expect(
          [px.r, px.g, px.b, px.a],
          [140, 26, 75, 255], // 0.7·200, 0.7·20 + 0.3·40, 0.3·250
          reason: '$x,$y',
        );
      }
    });

    test('0 % keeps the original inside the box', () {
      final px = decode(blendIllustration(raw, up, box, 0)).getPixel(40, 56);
      expect([px.r, px.g, px.b], [200, 20, 0]);
    });
  });

  test('FT-069 AC-2 - Resizing the box alone matches the whole image', () {
    // Originale non uniforme (dégradés croisés), upscalée ×2 unie.
    final rawImg = img.Image(width: 40, height: 56, numChannels: 4);
    for (final px in rawImg) {
      px
        ..r = (px.x * 6) % 256
        ..g = (px.y * 4) % 256
        ..b = (px.x * px.y) % 256
        ..a = 255;
    }
    final raw = img.encodePng(rawImg);
    final up = png(80, 112, 0, 40, 250);
    final out = img.decodePng(blendIllustration(raw, up, box, 0))!;
    final whole = img.copyResize(
      rawImg,
      width: 80,
      height: 112,
      interpolation: img.Interpolation.cubic,
    );
    for (var y = 28; y < 84; y++) {
      for (var x = 20; x < 60; x++) {
        final a = out.getPixel(x, y);
        final b = whole.getPixel(x, y);
        expect((a.r - b.r).abs(), lessThanOrEqualTo(1), reason: '$x,$y r');
        expect((a.g - b.g).abs(), lessThanOrEqualTo(1), reason: '$x,$y g');
        expect((a.b - b.b).abs(), lessThanOrEqualTo(1), reason: '$x,$y b');
      }
    }
    final outside = out.getPixel(5, 5);
    expect([outside.r, outside.g, outside.b], [0, 40, 250]);
  });

  group('FT-063 AC-3 DiskIllustrationBlender', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('proxyforge_illu_'));
    tearDown(() => dir.deleteSync(recursive: true));

    test(
      'Writes the blend once, next to the upscales, then reuses it',
      () async {
        final rawPath = p.join(dir.path, 'raw.png');
        final upPath = p.join(dir.path, 'up.png');
        File(rawPath).writeAsBytesSync(png(40, 56, 200, 20, 0));
        File(upPath).writeAsBytesSync(png(80, 112, 0, 40, 250));
        final blender = DiskIllustrationBlender(
          directory: Directory(p.join(dir.path, 'upscaled')),
        );
        Future<String> blend() => blender.blend(
          key: const CardKey('otj-211'),
          side: FaceSide.front,
          rawPath: rawPath,
          upscaledPath: upPath,
          box: box,
          percent: 30,
          engine: 'upscayl-bin-1',
          model: 'realesrgan-x4plus',
          scale: Scale.x2,
        );
        final first = await blend();
        expect(
          first,
          p.join(
            dir.path,
            'upscaled',
            'upscayl-bin-1',
            'realesrgan-x4plus-x2-illu30-v1',
            'otj-211.png',
          ),
        );
        final px = img
            .decodePng(File(first).readAsBytesSync())!
            .getPixel(40, 56);
        expect([px.r, px.g, px.b], [140, 26, 75]);
        expect(File('$first.part').existsSync(), isFalse);
        // Réutilisé : l'upscalée peut disparaître, le cache répond.
        File(upPath).deleteSync();
        expect(await blend(), first);
      },
    );
  });
}
