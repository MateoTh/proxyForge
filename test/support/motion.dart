import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// FT-128 : outils de test des micro-animations.

/// Le système demande « moins de mouvement », par l'un des deux drapeaux
/// de Flutter : `reduceMotion` (iOS, web) ou `disableAnimations` (Android,
/// web). Retiré à la fin du test.
void setReducedMotion(
  WidgetTester tester, {
  bool reduceMotion = false,
  bool disableAnimations = false,
}) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      FakeAccessibilityFeatures(
        reduceMotion: reduceMotion,
        disableAnimations: disableAnimations,
      );
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

/// Les deux façons de demander « moins de mouvement », pour tester chaque
/// version réduite deux fois (R1).
const reducedMotionVariants = <String, ({bool reduce, bool disable})>{
  'reduceMotion': (reduce: true, disable: false),
  'disableAnimations': (reduce: false, disable: true),
};

/// Lit [read] aux instants [at] (comptés depuis l'appel), au pas de temps :
/// une pompe par instant, dans l'ordre croissant.
Future<List<T>> sampleAt<T>(
  WidgetTester tester, {
  required List<Duration> at,
  required T Function() read,
}) async {
  final values = <T>[];
  var elapsed = Duration.zero;
  for (final t in at) {
    assert(t >= elapsed, 'instants croissants');
    await tester.pump(t - elapsed);
    elapsed = t;
    values.add(read());
  }
  return values;
}

/// L'élément d'un widget trouvé, pour lire un `InheritedWidget` au-dessus.
BuildContext contextOf(WidgetTester tester, Finder finder) =>
    tester.element(finder);

/// `ms(150)` : une durée en millisecondes, pour des tables d'instants
/// lisibles.
Duration ms(int value) => Duration(milliseconds: value);

/// Vignettes décodées tout de suite (sans réseau) : chaque adresse donne sa
/// propre image, prête à la première image. [pending] : adresses dont le
/// décodage n'aboutit jamais.
class SyncThumbs {
  SyncThumbs(this.image, {this.pending = const {}});

  final ui.Image image;
  final Set<Uri> pending;

  /// À créer une fois par test : `await SyncThumbs.create(tester)`.
  static Future<SyncThumbs> create(
    WidgetTester tester, {
    Set<Uri> pending = const {},
  }) async {
    final image = await tester.runAsync(
      () => createTestImage(width: 4, height: 4),
    );
    return SyncThumbs(image!, pending: pending);
  }

  ImageProvider call(Uri url) =>
      pending.contains(url) ? _NeverImage(url) : _SyncImage(url, image);
}

class _SyncImage extends ImageProvider<_SyncImage> {
  const _SyncImage(this.url, this.image);

  final Uri url;
  final ui.Image image;

  @override
  Future<_SyncImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(_SyncImage key, ImageDecoderCallback decode) =>
      OneFrameImageStreamCompleter(
        SynchronousFuture(ImageInfo(image: image.clone())),
      );

  @override
  bool operator ==(Object other) => other is _SyncImage && other.url == url;

  @override
  int get hashCode => url.hashCode;
}

class _NeverImage extends ImageProvider<_NeverImage> {
  const _NeverImage(this.url);

  final Uri url;

  @override
  Future<_NeverImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    _NeverImage key,
    ImageDecoderCallback decode,
  ) => OneFrameImageStreamCompleter(Completer<ImageInfo>().future);

  @override
  bool operator ==(Object other) => other is _NeverImage && other.url == url;

  @override
  int get hashCode => url.hashCode;
}
