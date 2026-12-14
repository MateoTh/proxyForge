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
