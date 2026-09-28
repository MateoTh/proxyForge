import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

import '../domain/image_cache_naming.dart';
import '../domain/models/card_face.dart';
import '../domain/models/deck_entry.dart';
import '../domain/models/forge_settings.dart';
import '../domain/models/illustration_box.dart';
import '../domain/ports/illustration_blender.dart';

/// Mélanges rangés à côté des upscales (FT-063) :
/// `<directory>/<version moteur>/<modèle>-x<facteur>-illu<n>-<table>/<clé>.png`.
/// Même racine et même segment de version que `DiskUpscaleCache` : ils sont
/// purgés, vidés et comptés avec eux. Écriture `.part` puis renommage.
class DiskIllustrationBlender implements IllustrationBlender {
  const DiskIllustrationBlender({required this.directory});

  final Directory directory;

  @override
  Future<String> blend({
    required CardKey key,
    required FaceSide side,
    required String rawPath,
    required String upscaledPath,
    required IllustrationBox box,
    required int percent,
    required String engine,
    required String model,
    required Scale scale,
  }) async {
    final file = File(
      p.join(
        directory.path,
        engine,
        '$model-x${scale.factor}-illu$percent-${IllustrationBox.tableVersion}',
        cacheFileName(key, side),
      ),
    );
    if (await file.exists() && await file.length() > 0) return file.path;
    final raw = await File(rawPath).readAsBytes();
    final up = await File(upscaledPath).readAsBytes();
    final bytes = await Isolate.run(
      () => blendIllustration(raw, up, box, percent),
    );
    await file.parent.create(recursive: true);
    final part = File('${file.path}.part');
    try {
      await part.writeAsBytes(bytes, flush: true);
      await part.rename(file.path);
    } catch (_) {
      if (await part.exists()) await part.delete();
      rethrow;
    }
    return file.path;
  }
}

/// Cœur pur (FT-063) : l'upscalée, dont les pixels de [box] valent
/// `originale × (1 − p) + upscalée × p` (p = [percent] / 100), l'originale
/// redimensionnée (bicubique) aux dimensions de l'upscalée. Hors de la boîte,
/// les pixels de l'upscalée sont intacts ; l'alpha est le sien. PNG. Lève
/// `FormatException` sur une image illisible.
Uint8List blendIllustration(
  Uint8List rawBytes,
  Uint8List upscaledBytes,
  IllustrationBox box,
  int percent,
) {
  final up = _rgba(upscaledBytes);
  final w = up.width;
  final h = up.height;
  final x0 = (box.x * w).round().clamp(0, w);
  final x1 = ((box.x + box.width) * w).round().clamp(0, w);
  final y0 = (box.y * h).round().clamp(0, h);
  final y1 = ((box.y + box.height) * h).round().clamp(0, h);
  // FT-069 : seule la zone de l'originale qui couvre la boîte (+ 2 px de
  // marge pour le noyau bicubique) est agrandie, à l'échelle upscalée /
  // originale — 3 × moins de pixels que l'image entière.
  final source = _rgba(rawBytes);
  final sx = w / source.width;
  final sy = h / source.height;
  final rx0 = ((x0 / sx).floor() - 2).clamp(0, source.width);
  final rx1 = ((x1 / sx).ceil() + 2).clamp(0, source.width);
  final ry0 = ((y0 / sy).floor() - 2).clamp(0, source.height);
  final ry1 = ((y1 / sy).ceil() + 2).clamp(0, source.height);
  final zone = img.copyResize(
    img.copyCrop(source, x: rx0, y: ry0, width: rx1 - rx0, height: ry1 - ry0),
    width: ((rx1 - rx0) * sx).round(),
    height: ((ry1 - ry0) * sy).round(),
    interpolation: img.Interpolation.cubic,
  );
  final ox = (rx0 * sx).round();
  final oy = (ry0 * sy).round();
  final zw = zone.width;
  final zh = zone.height;
  final t = percent.clamp(0, 100) / 100;
  final u = up.buffer.asUint8List();
  final o = zone.buffer.asUint8List();
  for (var y = y0; y < y1; y++) {
    final zy = (y - oy).clamp(0, zh - 1);
    for (var x = x0; x < x1; x++) {
      final zx = (x - ox).clamp(0, zw - 1);
      final i = (y * w + x) * 4;
      final j = (zy * zw + zx) * 4;
      for (var ch = 0; ch < 3; ch++) {
        u[i + ch] = (o[j + ch] * (1 - t) + u[i + ch] * t).round().clamp(0, 255);
      }
    }
  }
  // FT-069 : compression rapide (4,5 Mo contre 3,9 Mo, 5 × plus vite).
  return img.encodePng(up, level: 1);
}

/// Image décodée en RGBA 8 bits, contiguë.
img.Image _rgba(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) throw const FormatException('image illisible');
  if (decoded.format == img.Format.uint8 &&
      decoded.numChannels == 4 &&
      !decoded.hasPalette) {
    return decoded;
  }
  return decoded.convert(format: img.Format.uint8, numChannels: 4, alpha: 255);
}
