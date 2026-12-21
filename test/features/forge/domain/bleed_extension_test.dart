import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/bleed_extension.dart';

/// FT-131 AC-1 et AC-2 : le fond perdu prolonge l'image en miroir, les coins
/// transparents prennent la couleur pleine du bord voisin de leur quart.
void main() {
  RgbaPixels image(
    int width,
    int height,
    (int, int, int, int) Function(int x, int y) color,
  ) {
    final bytes = Uint8List(width * height * 4);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final (r, g, b, a) = color(x, y);
        final i = (y * width + x) * 4;
        bytes
          ..[i] = r
          ..[i + 1] = g
          ..[i + 2] = b
          ..[i + 3] = a;
      }
    }
    return RgbaPixels(bytes, width, height);
  }

  (int, int, int, int) at(RgbaPixels p, int x, int y) {
    final i = (y * p.width + x) * 4;
    return (p.bytes[i], p.bytes[i + 1], p.bytes[i + 2], p.bytes[i + 3]);
  }

  // Pixel unique par position : r = x, g = y.
  (int, int, int, int) unique(int x, int y) => (x * 10, y * 10, 77, 255);

  group('AC-1 - Miroir', () {
    test('Le fond perdu est le reflet de la carte, sur chaque axe', () {
      final src = image(4, 3, unique);

      final out = extendForBleed(src, 2);

      expect((out.width, out.height), (8, 7));
      for (var y = 0; y < out.height; y++) {
        for (var x = 0; x < out.width; x++) {
          expect(at(out, x, y).$4, 255, reason: 'opaque en ($x, $y)');
        }
      }
      // Centre = source.
      for (var y = 0; y < 3; y++) {
        for (var x = 0; x < 4; x++) {
          expect(at(out, x + 2, y + 2), unique(x, y));
        }
      }
      // 1 px hors du bord gauche = colonne 0 ; 2 px = colonne 1.
      expect(at(out, 1, 2 + 1), unique(0, 1));
      expect(at(out, 0, 2 + 1), unique(1, 1));
      // Bord droit : 1 px hors = colonne 3 ; 2 px = colonne 2.
      expect(at(out, 6, 2), unique(3, 0));
      expect(at(out, 7, 2), unique(2, 0));
      // Bas : 1 px hors = rangée 2 ; 2 px = rangée 1.
      expect(at(out, 3, 5), unique(1, 2));
      expect(at(out, 3, 6), unique(1, 1));
      // Coin haut-gauche du fond perdu : reflet sur les deux axes.
      expect(at(out, 0, 0), unique(1, 1));
      expect(at(out, 1, 1), unique(0, 0));
      // Coin bas-droit.
      expect(at(out, 7, 6), unique(2, 1));
    });

    test('Sans fond perdu, la taille et les pixels sont gardés', () {
      final src = image(4, 3, unique);

      final out = extendForBleed(src, 0);

      expect((out.width, out.height), (4, 3));
      expect(out.bytes, src.bytes);
    });
  });

  group('AC-2 - Coins', () {
    // Carte 100 × 140 : bord de 10 px bleu, intérieur rouge ; coin
    // haut-gauche arrondi (rayon 5) transparent, liseré à demi transparent
    // et sombre, comme sur les PNG Scryfall.
    (int, int, int, int) card(int x, int y) {
      final dx = 5 - x, dy = 5 - y;
      if (x < 5 && y < 5) {
        final d2 = dx * dx + dy * dy;
        if (d2 > 30) return (0, 0, 0, 0);
        if (d2 > 20) return (20, 20, 20, 128);
      }
      final border = x < 10 || y < 10 || x >= 90 || y >= 130;
      return border ? (0, 0, 255, 255) : (255, 0, 0, 255);
    }

    test('Les pixels non opaques prennent la couleur pleine du bord', () {
      final src = image(100, 140, card);

      final out = extendForBleed(src, 5);

      for (var y = 0; y < 5; y++) {
        for (var x = 0; x < 5; x++) {
          expect(at(out, x + 5, y + 5), (
            0,
            0,
            255,
            255,
          ), reason: 'coin ($x, $y)');
        }
      }
      // Pixels opaques inchangés.
      expect(at(out, 5 + 50, 5 + 70), (255, 0, 0, 255));
      expect(at(out, 5 + 9, 5 + 1), (0, 0, 255, 255));
      // Le fond perdu du coin, reflet du coin rempli, est bleu aussi.
      expect(at(out, 0, 0), (0, 0, 255, 255));
    });

    test('Le liseré opaque assombri qui borde l’arrondi est rempli aussi', () {
      // 1000 × 1400 : coin transparent de 20 px, bordé d'un liseré opaque
      // sombre de 2 px (comme sur les PNG Scryfall), bord vert ensuite.
      final src = image(1000, 1400, (x, y) {
        if (x < 20 && y < 20) return (0, 0, 0, 0);
        if (x < 22 && y < 22) return (40, 40, 40, 255);
        return (0, 200, 0, 255);
      });

      final out = extendForBleed(src, 0);

      expect(at(out, 21, 21), (0, 200, 0, 255));
      expect(at(out, 20, 5), (0, 200, 0, 255));
      // Hors des coins, rien n'est touché.
      expect(at(out, 500, 700), (0, 200, 0, 255));
    });

    test('Chaque quart a la couleur de ses propres bords', () {
      // Moitié haute bleue, moitié basse verte, quatre coins transparents.
      final src = image(100, 140, (x, y) {
        final corner = (x < 4 || x >= 96) && (y < 4 || y >= 136);
        if (corner) return (0, 0, 0, 0);
        return y < 70 ? (0, 0, 255, 255) : (0, 255, 0, 255);
      });

      final out = extendForBleed(src, 0);

      expect(at(out, 0, 0), (0, 0, 255, 255));
      expect(at(out, 99, 0), (0, 0, 255, 255));
      expect(at(out, 0, 139), (0, 255, 0, 255));
      expect(at(out, 99, 139), (0, 255, 0, 255));
    });

    test('Un quart sans pixel opaque tombe sur le noir', () {
      final src = image(20, 28, (_, _) => (200, 200, 200, 0));

      final out = extendForBleed(src, 1);

      for (var i = 0; i < out.bytes.length; i += 4) {
        expect(out.bytes.sublist(i, i + 4), [0, 0, 0, 255]);
      }
    });
  });

  test('AC-1 - En RGB, mêmes pixels sans canal alpha', () {
    final src = image(4, 3, unique);

    final rgba = extendForBleed(src, 2);
    final rgb = extendForBleed(src, 2, rgb: true);

    expect(rgb.channels, 3);
    expect(rgb.bytes.length, 8 * 7 * 3);
    for (var i = 0; i < 8 * 7; i++) {
      expect(
        rgb.bytes.sublist(i * 3, i * 3 + 3),
        rgba.bytes.sublist(i * 4, i * 4 + 3),
      );
    }
  });

  test('AC-4 - Le fond perdu en pixels suit la largeur de l’image', () {
    expect(bleedPixels(745, 3 / 63), 35);
    expect(bleedPixels(1490, 3 / 63), 71);
    expect(bleedPixels(745, 0), 0);
  });
}
