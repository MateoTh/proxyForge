import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../../domain/color_correction.dart';

/// Image prête à être embarquée : JPEG + dimensions en pixels.
class FlatJpeg {
  const FlatJpeg(this.bytes, this.width, this.height);

  final Uint8List bytes;
  final int width;
  final int height;
}

typedef FlattenFn = Future<FlatJpeg> Function(
  String path,
  int rgb, {
  int quality,
  ColorCorrection color,
});

/// Lit [path] et l'aplatit sur la couleur `0xRRGGBB` [rgb] dans un isolate
/// (FT-011 AC-2) : les coins arrondis transparents de Scryfall deviennent la
/// couleur de bordure, jamais du blanc. Un JPEG source est rendu tel quel,
/// sauf s'il faut corriger sa couleur (FT-060) : il est alors décodé, corrigé
/// et réencodé. Lève `FileSystemException` (fichier) ou `FormatException`
/// (contenu).
Future<FlatJpeg> flattenToJpeg(
  String path,
  int rgb, {
  int quality = 92,
  ColorCorrection color = ColorCorrection.neutral,
}) async {
  final bytes = await File(path).readAsBytes();
  return Isolate.run(
    () => flattenBytes(bytes, rgb, quality: quality, color: color),
  );
}

/// Cœur pur, testable sans isolate. [color] s'applique après l'aplatissement :
/// un coin transparent prend la couleur de bordure, puis devient la couleur
/// de bordure corrigée — celle du fond perdu (FT-060).
FlatJpeg flattenBytes(
  Uint8List bytes,
  int rgb, {
  int quality = 92,
  ColorCorrection color = ColorCorrection.neutral,
}) {
  final decoder = img.findDecoderForData(bytes);
  if (decoder == null) {
    throw const FormatException('image illisible (format inconnu)');
  }
  if (decoder is img.JpegDecoder && color.isNeutral) {
    final info = decoder.startDecode(bytes);
    if (info == null) throw const FormatException('JPEG illisible');
    return FlatJpeg(bytes, info.width, info.height);
  }
  var decoded = decoder.decode(bytes);
  if (decoded == null) throw const FormatException('image illisible');
  if (decoded.format != img.Format.uint8 || decoded.hasPalette) {
    decoded = decoded.convert(
      format: img.Format.uint8,
      numChannels: decoded.hasAlpha ? 4 : 3,
    );
  }
  final out = img.Image(
    width: decoded.width,
    height: decoded.height,
    numChannels: 3,
  );
  final bgR = (rgb >> 16) & 0xFF;
  final bgG = (rgb >> 8) & 0xFF;
  final bgB = rgb & 0xFF;
  if (decoded.hasAlpha) {
    for (final px in decoded) {
      final a = px.a / 255;
      out.setPixelRgb(
        px.x,
        px.y,
        (px.r * a + bgR * (1 - a)).round(),
        (px.g * a + bgG * (1 - a)).round(),
        (px.b * a + bgB * (1 - a)).round(),
      );
    }
  } else {
    for (final px in decoded) {
      out.setPixelRgb(px.x, px.y, px.r, px.g, px.b);
    }
  }
  color.applyRgb(out.buffer.asUint8List());
  return FlatJpeg(
    Uint8List.fromList(img.encodeJpg(out, quality: quality)),
    decoded.width,
    decoded.height,
  );
}
