import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:proxyforge/features/forge/data/image_edge_sampler.dart';
import 'package:proxyforge/features/forge/domain/models/border_color.dart';

/// FT-112 AC-6 : la couleur du fond perdu, lue sur le bord de l'image.
void main() {
  group('FT-112 AC-6 BorderColor.nearest', () {
    test('each colour of the palette is its own nearest', () {
      // FT-118 : `slate` (Yu-Gi-Oh!) est hors de la palette par défaut.
      for (final c in BorderColor.cardBorders) {
        expect(BorderColor.nearest(c.rgb), c, reason: c.name);
      }
    });

    test('Pokémon borders: yellow (old) and silver (Scarlet & Violet)', () {
      expect(BorderColor.nearest(0xF4D23C), BorderColor.yellow);
      expect(BorderColor.nearest(0xBEC3C6), BorderColor.silver);
      expect(BorderColor.nearest(0x101418), BorderColor.black);
      expect(BorderColor.nearest(0xF8F8F6), BorderColor.white);
    });
  });

  group('FT-112 AC-6 ImageEdgeSampler', () {
    /// Une carte 120 × 168 : bordure [border] de 8 px, intérieur sombre,
    /// coins transparents.
    Uint8List card(int border) {
      final image = img.Image(width: 120, height: 168, numChannels: 4);
      img.fill(image, color: img.ColorRgba8(20, 30, 40, 255));
      final c = img.ColorRgba8(
        (border >> 16) & 0xFF,
        (border >> 8) & 0xFF,
        border & 0xFF,
        255,
      );
      for (var y = 0; y < 168; y++) {
        for (var x = 0; x < 120; x++) {
          if (x < 8 || x >= 112 || y < 8 || y >= 160) image.setPixel(x, y, c);
        }
      }
      for (final (x, y) in [(0, 0), (1, 0), (0, 1), (119, 167)]) {
        image.setPixel(x, y, img.ColorRgba8(0, 0, 0, 0));
      }
      return img.encodePng(image);
    }

    test('a yellow border', () async {
      final sampler = ImageEdgeSampler(read: (_) async => card(0xF4D23C));
      expect(await sampler.sample('/a.png'), BorderColor.yellow);
    });

    test('a silver border', () async {
      final sampler = ImageEdgeSampler(read: (_) async => card(0xC4C6C8));
      expect(await sampler.sample('/a.png'), BorderColor.silver);
    });

    test('unreadable: no colour, the card keeps black', () async {
      final sampler = ImageEdgeSampler(read: (_) async => Uint8List(3));
      expect(await sampler.sample('/a.png'), isNull);
      final failing = ImageEdgeSampler(read: (_) async => throw Exception());
      expect(await failing.sample('/a.png'), isNull);
    });
  });
}
