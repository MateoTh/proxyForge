import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import '../../domain/models/print_plan.dart';
import '../../domain/ports/page_renderer.dart';
import 'virtual_files.dart';

/// Vignettes des pages sur le web (FT-086 AC-4). Même géométrie que
/// `renderPageBytes` (FT-046) — fond blanc, tuile de fond perdu à la couleur
/// de bordure, rectangle de la carte rempli de cette couleur puis l'image
/// redimensionnée, tournée de 180° si `upsideDown` (FT-056), emplacement
/// vide non dessiné — mais dessinée avec `dart:ui` : le navigateur décode
/// les images, au lieu de `package:image` sur le fil principal (plusieurs
/// secondes par page). Les images viennent des fichiers virtuels ; une
/// image absente lève `VirtualFileNotFound`.
class WebPageRenderer implements PageRenderer {
  WebPageRenderer(this._files);

  final VirtualFiles _files;

  @override
  Future<Uint8List> render(
    PrintPlan plan,
    int page, {
    required int widthPx,
  }) async {
    final g = plan.grid;
    final scale = widthPx / g.pageWidth;
    final heightPx = (g.pageHeight * scale).round();
    int px(double mm) => (mm * scale).round();

    // L'enregistrement est toujours terminé, même si une image manque
    // (sinon l'enregistreur CanvasKit fuit).
    final recorder = ui.PictureRecorder();
    ui.Picture? picture;
    final canvas = ui.Canvas(recorder)
      ..drawRect(
        ui.Rect.fromLTWH(0, 0, widthPx.toDouble(), heightPx.toDouble()),
        ui.Paint()..color = const ui.Color(0xFFFFFFFF),
      );
    final decoded = <(String, int, int), ui.Image>{};
    try {
      for (final s in plan.pages[page].slots) {
        final path = s.imagePath;
        if (path == null) continue;
        final fill = ui.Paint()
          ..color = ui.Color(0xFF000000 | s.bleedColor.rgb);
        if (g.bleed > 0) {
          canvas.drawRect(
            ui.Rect.fromLTRB(
              px(s.tile.x).toDouble(),
              px(s.tile.y).toDouble(),
              px(s.tile.right).toDouble(),
              px(s.tile.bottom).toDouble(),
            ),
            fill,
          );
        }
        final x = px(s.card.x);
        final y = px(s.card.y);
        final w = px(s.card.right) - x;
        final h = px(s.card.bottom) - y;
        if (w <= 0 || h <= 0) continue;
        final dst = ui.Rect.fromLTWH(
          x.toDouble(),
          y.toDouble(),
          w.toDouble(),
          h.toDouble(),
        );
        // Les coins arrondis transparents de Scryfall prennent la couleur de
        // bordure, comme dans le PDF.
        canvas.drawRect(dst, fill);
        final image = decoded[(path, w, h)] ??= await _decode(
          _files.read(path),
          w,
          h,
        );
        final src = ui.Rect.fromLTWH(
          0,
          0,
          image.width.toDouble(),
          image.height.toDouble(),
        );
        final paint = ui.Paint()..filterQuality = ui.FilterQuality.medium;
        if (s.upsideDown) {
          canvas
            ..save()
            ..translate(dst.right, dst.bottom)
            ..rotate(math.pi)
            ..drawImageRect(
              image,
              src,
              ui.Rect.fromLTWH(0, 0, dst.width, dst.height),
              paint,
            )
            ..restore();
        } else {
          canvas.drawImageRect(image, src, dst, paint);
        }
      }
      picture = recorder.endRecording();
      final out = await picture.toImage(widthPx, heightPx);
      try {
        final data = await out.toByteData(format: ui.ImageByteFormat.png);
        if (data == null) throw StateError('vignette non encodée');
        return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      } finally {
        out.dispose();
      }
    } finally {
      (picture ?? recorder.endRecording()).dispose();
      for (final image in decoded.values) {
        image.dispose();
      }
    }
  }

  /// Décodage par le navigateur, directement à la taille de la case.
  static Future<ui.Image> _decode(
    Uint8List bytes,
    int width,
    int height,
  ) async {
    final codec = await ui.instantiateImageCodec(
      bytes,
      targetWidth: width,
      targetHeight: height,
    );
    try {
      return (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
  }
}
