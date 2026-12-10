import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../features/forge/presentation/widgets/card_tile.dart'
    show ThumbnailImage;

/// Lit les octets d'une image gardée (magasin disque, cache du web).
typedef KeptImageLoader = Future<Uint8List> Function(Uri url);

/// Une image qui ne s'affiche que depuis un magasin local (FT-118) : les
/// octets viennent de [load], qui ne demande l'image à sa source qu'une
/// fois ; jamais de `NetworkImage`. Deux images de même URL et de même
/// magasin sont égales : le cache d'images de Flutter ne les décode qu'une
/// fois.
class KeptImage extends ImageProvider<KeptImage> {
  const KeptImage(this.url, this.load);

  final Uri url;
  final KeptImageLoader load;

  @override
  Future<KeptImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(KeptImage key, ImageDecoderCallback decode) =>
      MultiFrameImageStreamCompleter(
        codec: _codec(decode),
        scale: 1,
        debugLabel: '$url',
      );

  Future<ui.Codec> _codec(ImageDecoderCallback decode) async =>
      decode(await ui.ImmutableBuffer.fromUint8List(await load(url)));

  @override
  bool operator ==(Object other) =>
      other is KeptImage && other.url == url && other.load == load;

  @override
  int get hashCode => Object.hash(url, load);

  @override
  String toString() => 'KeptImage($url)';
}

/// Le fournisseur de vignettes d'un magasin.
ThumbnailImage keptThumbnail(KeptImageLoader load) =>
    (Uri url) => KeptImage(url, load);
