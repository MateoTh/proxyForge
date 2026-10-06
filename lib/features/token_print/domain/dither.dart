import 'dart:typed_data';

import 'models/mono_bitmap.dart';

/// Tramage d'une illustration pour la tête thermique (EN-002).
enum DitherMode {
  /// Diffuse 6/8 de l'erreur : hautes lumières plus claires, contraste plus
  /// franc — retenu par défaut pour le papier thermique, qui bave.
  atkinson,
  floydSteinberg,

  /// Noir si luminance < 128.
  threshold,
}

/// [luma] : luminance 0 (noir) – 255 (blanc), [width] × [height], ligne par
/// ligne.
MonoBitmap dither(
  Uint8List luma,
  int width,
  int height, {
  DitherMode mode = DitherMode.atkinson,
}) {
  if (luma.length != width * height) {
    throw ArgumentError('luma: ${luma.length} != $width × $height');
  }
  final out = MonoBitmap(width, height);
  final value = Float64List.fromList([for (final v in luma) v.toDouble()]);
  void spread(int x, int y, double error) {
    if (x < 0 || x >= width || y >= height) return;
    value[y * width + x] += error;
  }

  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final i = y * width + x;
      final old = value[i];
      final black = old < 128;
      out.pixels[i] = black ? 1 : 0;
      final error = old - (black ? 0 : 255);
      switch (mode) {
        case DitherMode.threshold:
          break;
        case DitherMode.floydSteinberg:
          spread(x + 1, y, error * 7 / 16);
          spread(x - 1, y + 1, error * 3 / 16);
          spread(x, y + 1, error * 5 / 16);
          spread(x + 1, y + 1, error * 1 / 16);
        case DitherMode.atkinson:
          final e = error / 8;
          spread(x + 1, y, e);
          spread(x + 2, y, e);
          spread(x - 1, y + 1, e);
          spread(x, y + 1, e);
          spread(x + 1, y + 1, e);
          spread(x, y + 2, e);
      }
    }
  }
  return out;
}
