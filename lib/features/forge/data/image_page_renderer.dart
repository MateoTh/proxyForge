import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../domain/models/print_plan.dart';
import '../domain/ports/page_renderer.dart';

typedef ReadFile = Uint8List Function(String path);

/// Vignettes des pages (FT-046) : composition d'une page du plan en pixels,
/// même logique que `NativePdfWriter._content` — tuile de fond perdu à sa
/// couleur, image de la carte redimensionnée dans `card` (tournée de 180° si
/// l'emplacement est `upsideDown`, FT-056), emplacement vide non dessiné —,
/// dans un isolate.
class ImagePageRenderer implements PageRenderer {
  const ImagePageRenderer();

  @override
  Future<Uint8List> render(PrintPlan plan, int page, {required int widthPx}) =>
      Isolate.run(
        () => renderPageBytes(
          plan,
          page,
          widthPx: widthPx,
          read: (path) => File(path).readAsBytesSync(),
        ),
      );
}

/// Cœur pur (testable sans isolate ni disque) : PNG RGB de [widthPx] de
/// large, hauteur au ratio du papier, fond blanc.
Uint8List renderPageBytes(
  PrintPlan plan,
  int page, {
  required int widthPx,
  required ReadFile read,
}) {
  final g = plan.grid;
  final scale = widthPx / g.pageWidth;
  final heightPx = (g.pageHeight * scale).round();
  final out = img.Image(width: widthPx, height: heightPx, numChannels: 3);
  img.fill(out, color: img.ColorRgb8(255, 255, 255));

  int px(double mm) => (mm * scale).round();
  final decoded = <String, img.Image>{};

  for (final s in plan.pages[page].slots) {
    final path = s.imagePath;
    if (path == null) continue;
    final rgb = s.bleedColor.rgb;
    final color = img.ColorRgb8(
      (rgb >> 16) & 0xFF,
      (rgb >> 8) & 0xFF,
      rgb & 0xFF,
    );
    if (g.bleed > 0) {
      img.fillRect(
        out,
        x1: px(s.tile.x),
        y1: px(s.tile.y),
        x2: px(s.tile.right) - 1,
        y2: px(s.tile.bottom) - 1,
        color: color,
      );
    }
    final x = px(s.card.x);
    final y = px(s.card.y);
    final w = px(s.card.right) - x;
    final h = px(s.card.bottom) - y;
    if (w <= 0 || h <= 0) continue;
    // Les coins arrondis transparents de Scryfall prennent la couleur de
    // bordure, comme dans le PDF (`flattenBytes`).
    img.fillRect(out, x1: x, y1: y, x2: x + w - 1, y2: y + h - 1, color: color);
    final source = decoded.putIfAbsent(path, () => _decode(read(path)));
    final resized = img.copyResize(
      source,
      width: w,
      height: h,
      interpolation: img.Interpolation.average,
    );
    // FT-056 : dos tête en bas dans sa case, comme dans le PDF.
    final placed = s.upsideDown ? img.copyRotate(resized, angle: 180) : resized;
    img.compositeImage(out, placed, dstX: x, dstY: y);
  }
  return Uint8List.fromList(img.encodePng(out));
}

img.Image _decode(Uint8List bytes) {
  final image = img.decodeImage(bytes);
  if (image == null) throw const FormatException('image illisible');
  return image.convert(format: img.Format.uint8, numChannels: 4);
}
