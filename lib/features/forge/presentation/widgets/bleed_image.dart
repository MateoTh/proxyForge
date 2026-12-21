import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../domain/bleed_extension.dart';

/// Vignette de [inner] prolongée de [bleed] × sa largeur de chaque côté
/// (FT-131 AC-10) : même miroir et mêmes coins que le PDF
/// ([extendForBleed]), pour les feuilles de l'écran Terminé.
@immutable
class BleedImage extends ImageProvider<BleedImage> {
  const BleedImage(this.inner, {required this.bleed});

  final ImageProvider inner;

  /// Fond perdu / largeur de la carte (`PrintSlot.bleed`).
  final double bleed;

  @override
  Future<BleedImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture<BleedImage>(this);

  @override
  ImageStreamCompleter loadImage(BleedImage key, ImageDecoderCallback decode) =>
      OneFrameImageStreamCompleter(_load());

  Future<ImageInfo> _load() async {
    final card = await _resolve(inner);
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
      return ImageInfo(image: await _image(out));
    } finally {
      card.dispose();
    }
  }

  static Future<ui.Image> _resolve(ImageProvider provider) {
    final done = Completer<ui.Image>();
    final stream = provider.resolve(ImageConfiguration.empty);
    late final ImageStreamListener listener;
    listener = ImageStreamListener(
      (info, _) {
        stream.removeListener(listener);
        if (!done.isCompleted) done.complete(info.image.clone());
        info.dispose();
      },
      onError: (error, stack) {
        stream.removeListener(listener);
        if (!done.isCompleted) done.completeError(error, stack);
      },
    );
    stream.addListener(listener);
    return done.future;
  }

  static Future<ui.Image> _image(RgbaPixels pixels) async {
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

  @override
  bool operator ==(Object other) =>
      other is BleedImage && other.inner == inner && other.bleed == bleed;

  @override
  int get hashCode => Object.hash(inner, bleed);

  @override
  String toString() => 'BleedImage($inner, bleed: $bleed)';
}
