import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';

import 'images.dart';

/// Polices embarquées (FT-089, FT-091 : les contrôles de mise en page n'ont
/// de sens qu'avec les vraies métriques). Archivo, Martian Mono et Big
/// Shoulders Display, sous leur nom, comme dans `pubspec.yaml`.
Future<void> loadBundledFonts() async {
  for (final (family, file) in [
    ('Archivo', 'assets/fonts/Archivo-Variable.ttf'),
    ('Martian Mono', 'assets/fonts/MartianMono-Variable.ttf'),
    ('Big Shoulders Display', 'assets/fonts/BigShouldersDisplay-Variable.ttf'),
  ]) {
    final bytes = File(file).readAsBytesSync();
    await (FontLoader(
      family,
    )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
  }
}

/// `ThumbnailImage` qui note les URL demandées.
class ThumbLog {
  ThumbLog({this.fail = false, this.pending = false});

  final bool fail;

  /// Images qui n'arrivent jamais (chargement en cours).
  final bool pending;
  final List<Uri> urls = [];

  ImageProvider call(Uri url) {
    urls.add(url);
    if (pending) return const PendingImage();
    return fail ? const FailingImage() : MemoryImage(kTransparentImage);
  }
}

/// Image dont le téléchargement ne se termine pas.
class PendingImage extends ImageProvider<PendingImage> {
  const PendingImage();

  @override
  Future<PendingImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    PendingImage key,
    ImageDecoderCallback decode,
  ) => OneFrameImageStreamCompleter(Completer<ImageInfo>().future);

  @override
  bool operator ==(Object other) => other is PendingImage;

  @override
  int get hashCode => 1;
}

/// Image qui échoue tout de suite (FT-089 : l'`errorBuilder` doit être
/// exercé sous le temps simulé).
class FailingImage extends ImageProvider<FailingImage> {
  const FailingImage();

  @override
  Future<FailingImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    FailingImage key,
    ImageDecoderCallback decode,
  ) => OneFrameImageStreamCompleter(Future.error(StateError('offline')));

  @override
  bool operator ==(Object other) => other is FailingImage;

  @override
  int get hashCode => 0;
}
