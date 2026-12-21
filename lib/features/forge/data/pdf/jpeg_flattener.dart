import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../../domain/bleed_extension.dart';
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
  double bleed, {
  int quality,
  ColorCorrection color,
});

/// Lit [path] et l'aplatit dans un isolate ([flattenBytes]). Lève
/// `FileSystemException` (fichier) ou `FormatException` (contenu).
Future<FlatJpeg> flattenToJpeg(
  String path,
  double bleed, {
  int quality = 92,
  ColorCorrection color = ColorCorrection.neutral,
}) async {
  final bytes = await File(path).readAsBytes();
  return Isolate.run(
    () => flattenBytes(bytes, bleed, quality: quality, color: color),
  );
}

/// Cœur pur, testable sans isolate (FT-131) : l'image est prolongée de
/// [bleed] × sa largeur de chaque côté, en miroir, ses pixels non opaques
/// (coins arrondis) remplis de la couleur pleine du bord voisin
/// ([extendForBleed]) ; puis [color] s'applique à toute l'image, fond perdu
/// compris (FT-060). Un JPEG sans fond perdu ni correction est rendu tel
/// quel : il n'a ni transparence ni bord à ajouter.
FlatJpeg flattenBytes(
  Uint8List bytes,
  double bleed, {
  int quality = 92,
  ColorCorrection color = ColorCorrection.neutral,
}) {
  final decoder = img.findDecoderForData(bytes);
  if (decoder == null) {
    throw const FormatException('image illisible (format inconnu)');
  }
  if (decoder is img.JpegDecoder && color.isNeutral && bleed <= 0) {
    final info = decoder.startDecode(bytes);
    if (info == null) throw const FormatException('JPEG illisible');
    return FlatJpeg(bytes, info.width, info.height);
  }
  var decoded = decoder.decode(bytes);
  if (decoded == null) throw const FormatException('image illisible');
  if (decoded.format != img.Format.uint8 ||
      decoded.hasPalette ||
      decoded.numChannels != 4) {
    decoded = decoded.convert(format: img.Format.uint8, numChannels: 4);
  }
  final extended = extendForBleed(
    RgbaPixels(
      decoded.getBytes(order: img.ChannelOrder.rgba),
      decoded.width,
      decoded.height,
    ),
    bleedPixels(decoded.width, bleed),
    rgb: true,
  );
  color.applyRgb(extended.bytes);
  final out = img.Image.fromBytes(
    width: extended.width,
    height: extended.height,
    bytes: extended.bytes.buffer,
    numChannels: 3,
  );
  return FlatJpeg(
    Uint8List.fromList(img.encodeJpg(out, quality: quality)),
    extended.width,
    extended.height,
  );
}
