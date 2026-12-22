import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import '../../domain/bleed_extension.dart';
import '../../domain/models/print_plan.dart';
import '../../domain/ports/page_renderer.dart';
import 'virtual_files.dart';

/// Vignettes des pages sur le web (FT-086 AC-4). Même géométrie que
/// `renderPageBytes` (FT-046) — fond blanc, image prolongée sur toute sa
/// tuile (FT-131), tournée de 180° si `upsideDown` (FT-056), emplacement
/// vide non dessiné — mais dessinée avec `dart:ui` : le navigateur décode
/// les images à la taille de la carte, au lieu de `package:image` sur le fil
/// principal (plusieurs secondes par page) ; seuls les pixels de la
/// vignette passent par [extendForBleed]. Les images viennent des fichiers
/// virtuels ; une image absente lève `VirtualFileNotFound`.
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
    final decoded = <(String, int, int, double), ui.Image>{};
    try {
      for (final s in plan.pages[page].slots) {
        final path = s.imagePath;
        if (path == null) continue;
        final w = px(s.card.right) - px(s.card.x);
        final h = px(s.card.bottom) - px(s.card.y);
        final dst = ui.Rect.fromLTRB(
          px(s.tile.x).toDouble(),
          px(s.tile.y).toDouble(),
          px(s.tile.right).toDouble(),
          px(s.tile.bottom).toDouble(),
        );
        if (w <= 0 || h <= 0 || dst.isEmpty) continue;
        final image = decoded[(path, w, h, s.bleed)] ??= await _decode(
          _files.read(path),
          w,
          h,
          s.bleed,
        );
        final src = ui.Rect.fromLTWH(
          0,
          0,
          image.width.toDouble(),
          image.height.toDouble(),
        );
        final paint = ui.Paint()..filterQuality = ui.FilterQuality.medium;
        // FT-137 (M4) : fond perdu coupé au milieu d'un écart trop petit.
        final clip = s.clip;
        canvas.save();
        if (clip != null) {
          canvas.clipRect(
            ui.Rect.fromLTRB(
              px(clip.x).toDouble(),
              px(clip.y).toDouble(),
              px(clip.right).toDouble(),
              px(clip.bottom).toDouble(),
            ),
          );
        }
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
        canvas.restore();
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

  /// Décodage par le navigateur, directement à la taille de la carte, puis
  /// prolongement de [bleed] × sa largeur (FT-131).
  static Future<ui.Image> _decode(
    Uint8List bytes,
    int width,
    int height,
    double bleed,
  ) async {
    final codec = await ui.instantiateImageCodec(
      bytes,
      targetWidth: width,
      targetHeight: height,
    );
    final ui.Image card;
    try {
      card = (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
    try {
      final data = await card.toByteData(
        format: ui.ImageByteFormat.rawStraightRgba,
      );
      if (data == null) throw StateError('pixels illisibles');
      final out = extendForBleed(
        RgbaPixels(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
          card.width,
          card.height,
        ),
        bleedPixels(card.width, bleed),
      );
      return await rgbaImage(out);
    } finally {
      card.dispose();
    }
  }
}

/// Pixels RGBA → `ui.Image`, sans encodage.
Future<ui.Image> rgbaImage(RgbaPixels pixels) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(pixels.bytes);
  final descriptor = ui.ImageDescriptor.raw(
    buffer,
    width: pixels.width,
    height: pixels.height,
    pixelFormat: ui.PixelFormat.rgba8888,
  );
  try {
    final codec = await descriptor.instantiateCodec();
    try {
      return (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
  } finally {
    descriptor.dispose();
    buffer.dispose();
  }
}
