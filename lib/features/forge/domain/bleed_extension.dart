import 'dart:typed_data';

/// Pixels RGBA 8 bits, rangée par rangée, sans marge.
class RgbaPixels {
  const RgbaPixels(this.bytes, this.width, this.height);

  /// `width × height × 4` octets : r, g, b, a.
  final Uint8List bytes;
  final int width;
  final int height;
}

/// Fond perdu en pixels d'une image de [width] px de large, pour une part
/// [fraction] = fond perdu / largeur de la carte (FT-131 AC-4).
int bleedPixels(int width, double fraction) => (width * fraction).round();

/// Image de [src] prolongée de [bleed] px de chaque côté (FT-131), opaque :
///
/// - AC-2 : tout pixel non opaque (coins arrondis transparents, et leur liseré
///   anticrénelé, sombre sur les PNG Scryfall) prend, en couleur pleine, la
///   moyenne des pixels opaques de son quart, prise le long des deux bords
///   juste après l'arrondi — de 7 % à 14 % de la largeur depuis le coin, sur
///   1,2 % de profondeur. Quart sans pixel opaque : noir.
/// - AC-1 : le fond perdu est le reflet de la carte autour de chaque bord ;
///   un pixel à d px dehors vaut le pixel à d − 1 px dedans, sur chaque axe.
///
/// Dart pur (FT-131) : partagé par le PDF, les vignettes et l'écran Terminé.
RgbaPixels extendForBleed(RgbaPixels src, int bleed) {
  final w = src.width;
  final h = src.height;
  final s = src.bytes;
  final corners = _cornerColors(src);
  final outW = w + 2 * bleed;
  final outH = h + 2 * bleed;
  final out = Uint8List(outW * outH * 4);

  int mirror(int v, int n) {
    if (v < 0) v = -v - 1;
    if (v >= n) v = 2 * n - 1 - v;
    return v.clamp(0, n - 1);
  }

  final xs = Int32List(outW);
  for (var x = 0; x < outW; x++) {
    xs[x] = mirror(x - bleed, w);
  }
  final halfW = w / 2;
  final halfH = h / 2;
  var o = 0;
  for (var y = 0; y < outH; y++) {
    final sy = mirror(y - bleed, h);
    final row = sy * w * 4;
    final top = sy < halfH ? 0 : 2;
    for (var x = 0; x < outW; x++) {
      final sx = xs[x];
      final i = row + sx * 4;
      if (s[i + 3] == 255) {
        out[o] = s[i];
        out[o + 1] = s[i + 1];
        out[o + 2] = s[i + 2];
      } else {
        final c = corners[top + (sx < halfW ? 0 : 1)];
        out[o] = (c >> 16) & 0xFF;
        out[o + 1] = (c >> 8) & 0xFF;
        out[o + 2] = c & 0xFF;
      }
      out[o + 3] = 255;
      o += 4;
    }
  }
  return RgbaPixels(out, outW, outH);
}

/// Couleur `0xRRGGBB` de chaque quart : haut-gauche, haut-droit, bas-gauche,
/// bas-droit.
List<int> _cornerColors(RgbaPixels src) {
  final w = src.width;
  final h = src.height;
  final s = src.bytes;
  final from = (w * 0.07).round().clamp(0, w ~/ 2);
  final to = (w * 0.14).round().clamp(from, w ~/ 2);
  final depth = (w * 0.012).round().clamp(1, h ~/ 2 < 1 ? 1 : h ~/ 2);
  final colors = <int>[];
  for (final (right, bottom) in [
    (false, false),
    (true, false),
    (false, true),
    (true, true),
  ]) {
    var r = 0, g = 0, b = 0, n = 0;
    void add(int x, int y) {
      if (x < 0 || y < 0 || x >= w || y >= h) return;
      final i = (y * w + x) * 4;
      if (s[i + 3] != 255) return;
      r += s[i];
      g += s[i + 1];
      b += s[i + 2];
      n++;
    }

    for (var d = from; d < to; d++) {
      for (var e = 0; e < depth; e++) {
        // Le long du bord horizontal, puis du bord vertical.
        add(right ? w - 1 - d : d, bottom ? h - 1 - e : e);
        add(right ? w - 1 - e : e, bottom ? h - 1 - d : d);
      }
    }
    colors.add(n == 0 ? 0 : (r ~/ n) << 16 | (g ~/ n) << 8 | (b ~/ n));
  }
  return colors;
}
