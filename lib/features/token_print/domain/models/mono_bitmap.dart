import 'dart:typed_data';

/// Image à deux niveaux, ligne par ligne : 1 = point noir (chauffé).
class MonoBitmap {
  MonoBitmap(this.width, this.height, [Uint8List? pixels])
    : pixels = pixels ?? Uint8List(width * height) {
    if (this.pixels.length != width * height) {
      throw ArgumentError('pixels: ${this.pixels.length} != $width × $height');
    }
  }

  final int width;
  final int height;
  final Uint8List pixels;

  bool isBlack(int x, int y) => pixels[y * width + x] != 0;

  void set(int x, int y, bool black) => pixels[y * width + x] = black ? 1 : 0;

  int get blackCount {
    var n = 0;
    for (final p in pixels) {
      n += p;
    }
    return n;
  }
}
