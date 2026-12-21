import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../domain/bleed_extension.dart';
import '../domain/models/print_plan.dart';
import '../domain/ports/page_renderer.dart';

typedef ReadFile = Uint8List Function(String path);

/// Vignettes des pages (FT-046) : composition d'une page du plan en pixels,
/// même logique que le PDF (`writePdfDocument`) — image de la carte
/// prolongée sur toute sa tuile (FT-131), tournée de 180° si l'emplacement
/// est `upsideDown` (FT-056), emplacement vide non dessiné —, dans un
/// isolate.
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
  final extended = <(String, double), img.Image>{};

  for (final s in plan.pages[page].slots) {
    final path = s.imagePath;
    if (path == null) continue;
    final x = px(s.tile.x);
    final y = px(s.tile.y);
    final w = px(s.tile.right) - x;
    final h = px(s.tile.bottom) - y;
    if (w <= 0 || h <= 0) continue;
    final source = extended.putIfAbsent((
      path,
      s.bleed,
    ), () => _extend(read(path), s.bleed));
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

/// Image décodée, prolongée de [bleed] × sa largeur (FT-131), opaque.
img.Image _extend(Uint8List bytes, double bleed) {
  final image = img.decodeImage(bytes);
  if (image == null) throw const FormatException('image illisible');
  final rgba = image.convert(format: img.Format.uint8, numChannels: 4);
  final out = extendForBleed(
    RgbaPixels(
      rgba.getBytes(order: img.ChannelOrder.rgba),
      rgba.width,
      rgba.height,
    ),
    bleedPixels(rgba.width, bleed),
  );
  return img.Image.fromBytes(
    width: out.width,
    height: out.height,
    bytes: out.bytes.buffer,
    numChannels: 4,
  );
}
