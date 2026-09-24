import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../../domain/color_correction.dart';

/// Image [inner] passée par la couleur d'impression (FT-060) : vignettes
/// `Après` de l'onglet Rendu et de l'Aperçu. Même calcul que le PDF
/// (`ColorCorrection.applyRgb`), appliqué aux pixels RGBA non prémultipliés.
@immutable
class CorrectedImage extends ImageProvider<CorrectedImage> {
  const CorrectedImage(this.inner, this.correction);

  final ImageProvider inner;
  final ColorCorrection correction;

  @override
  Future<CorrectedImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    CorrectedImage key,
    ImageDecoderCallback decode,
  ) => OneFrameImageStreamCompleter(_load());

  Future<ImageInfo> _load() async {
    final source = await _resolve(inner);
    try {
      final data = await source.toByteData(
        format: ui.ImageByteFormat.rawStraightRgba,
      );
      if (data == null) throw StateError('image illisible');
      final pixels = data.buffer.asUint8List();
      correction.applyRgb(pixels, channels: 4);
      final done = Completer<ui.Image>();
      ui.decodeImageFromPixels(
        pixels,
        source.width,
        source.height,
        ui.PixelFormat.rgba8888,
        done.complete,
      );
      return ImageInfo(image: await done.future);
    } finally {
      source.dispose();
    }
  }

  static Future<ui.Image> _resolve(ImageProvider provider) {
    final completer = Completer<ui.Image>();
    final stream = provider.resolve(ImageConfiguration.empty);
    late final ImageStreamListener listener;
    listener = ImageStreamListener(
      (info, _) {
        stream.removeListener(listener);
        completer.complete(info.image.clone());
        info.dispose();
      },
      onError: (error, stack) {
        stream.removeListener(listener);
        completer.completeError(error, stack);
      },
    );
    stream.addListener(listener);
    return completer.future;
  }

  @override
  bool operator ==(Object other) =>
      other is CorrectedImage &&
      other.inner == inner &&
      other.correction == correction;

  @override
  int get hashCode => Object.hash(inner, correction);
}
