import 'dart:ui' show AccessibilityFeatures;

import 'package:flutter/widgets.dart';

/// FT-128 : le mouvement de l'app — les quatorze micro-animations de
/// `refs/micro-animations/` (le `.md` fait foi pour les durées et les
/// courbes) et le réglage système « moins de mouvement ».
abstract final class ForgeMotion {
  /// Courbe commune, amortie en sortie : `cubic-bezier(.2, .8, .2, 1)`.
  /// Elle ne dépasse jamais 1 : pas de rebond.
  static const Curve curve = Cubic(0.2, 0.8, 0.2, 1);

  /// Moins de mouvement : fondus de 100 ms au plus.
  static const Duration reduced = Duration(milliseconds: 100);

  // MA1 · Changement d'art en vague.
  static const Duration artFade = Duration(milliseconds: 150);
  static const Duration waveStep = Duration(milliseconds: 60);
  static const Duration waveCap = Duration(milliseconds: 600);

  // MA2 · Panneau du bas.
  static const Duration panel = Duration(milliseconds: 200);
  static const Duration sheet = Duration(milliseconds: 250);
  static const Duration panelOutlineLead = Duration(milliseconds: 50);

  // MA3 · Catégories repliables.
  static const Duration categoryTiles = Duration(milliseconds: 100);
  static const Duration categoryWidth = Duration(milliseconds: 200);
  static const Duration categoryTitle = Duration(milliseconds: 100);

  // MA4 · D'un exemplaire à l'autre.
  static const Duration copyLift = Duration(milliseconds: 200);
  static const double copyLiftDistance = 10;
  static const Duration strip = Duration(milliseconds: 250);
  static const double stripOffset = 14;
  static const double stripOpacityFrom = 0.3;

  // MA5 · La forge en cours.
  static const Duration runTile = Duration(milliseconds: 200);
  static const double runTileScaleFrom = 0.94;

  // MA6 · Terminé.
  static const Duration doneSheet = Duration(milliseconds: 250);
  static const Duration doneCascade = Duration(milliseconds: 120);
  static const Duration doneCheck = Duration(milliseconds: 350);
  static const Duration doneButtons = Duration(milliseconds: 250);

  // MA7 · Analyse de la decklist.
  static const Duration counterMax = Duration(seconds: 1);
  static const Duration shake = Duration(milliseconds: 300);
  static const double shakeAmplitude = 5;

  // MA8 · Toast avec décompte.
  static const Duration toast = Duration(milliseconds: 200);
  static const Duration undoCountdown = Duration(seconds: 6);

  // MA9 · Dépôt d'un fichier (respiration : 0,6 s aller, 0,6 s retour).
  static const Duration breathe = Duration(milliseconds: 600);
  static const Duration dropText = Duration(milliseconds: 200);

  // MA10 · Changement de jeu.
  static const Duration gameColors = Duration(milliseconds: 250);
  static const Duration strokesOut = Duration(milliseconds: 300);
  static const Duration strokesIn = Duration(milliseconds: 300);
  static const Duration strokesOverlap = Duration(milliseconds: 200);

  // MA11 · Survol d'une tuile (et appui au toucher).
  static const Duration hover = Duration(milliseconds: 150);
  static const double hoverLift = 3;
  static const double pressOpacity = 0.85;
  static const Duration pressIn = Duration(milliseconds: 100);
  static const Duration pressOut = Duration(milliseconds: 150);

  // MA12 · Bouton principal.
  static const double buttonScale = 0.96;
  static const Duration buttonDown = Duration(milliseconds: 80);
  static const Duration buttonUp = Duration(milliseconds: 200);

  // MA13 · Changement d'étape.
  static const double stepOffset = 16;
  static const Duration stepOut = Duration(milliseconds: 200);
  static const Duration stepIn = Duration(milliseconds: 200);
  static const Duration stepInDelay = Duration(milliseconds: 100);

  // MA14 · Changement de thème.
  static const Duration theme = Duration(milliseconds: 200);

  /// Les durées d'un geste (hors décompte de MA8 et demi-cycle de MA9,
  /// qui sont une information et une boucle).
  static const List<Duration> all = [
    artFade, waveStep, waveCap, panel, sheet, panelOutlineLead, //
    categoryTiles, categoryWidth, categoryTitle, copyLift, strip, //
    runTile, doneSheet, doneCascade, doneCheck, doneButtons, //
    counterMax, shake, toast, dropText, gameColors, strokesOut, //
    strokesIn, strokesOverlap, hover, pressIn, pressOut, buttonDown, //
    buttonUp, stepOut, stepIn, stepInDelay, theme, reduced,
  ];

  /// Moins de mouvement : l'un des drapeaux de Flutter (`reduceMotion` sur
  /// iOS et le web, `disableAnimations` sur Android et le web) ou le
  /// réglage lu par le runner (macOS, Windows).
  static bool reducedFrom(
    AccessibilityFeatures features, {
    bool system = false,
  }) => features.reduceMotion || features.disableAnimations || system;

  /// L'état « moins de mouvement » vu de [context] : [MotionScope] s'il y
  /// en a un, sinon les drapeaux de `MediaQuery`, sinon mouvement normal.
  static bool reducedOf(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<MotionScope>()
        ?.reduced;
    if (scope != null) return scope;
    return (MediaQuery.maybeReduceMotionOf(context) ?? false) ||
        (MediaQuery.maybeDisableAnimationsOf(context) ?? false);
  }

  /// [normal] en mouvement normal ; en moins de mouvement, un fondu de
  /// 100 ms au plus.
  static Duration pick(Duration normal, {required bool reduced}) =>
      reduced && normal > ForgeMotion.reduced ? ForgeMotion.reduced : normal;

  /// Contrôleur des quatorze : sa durée reste la sienne même quand Android
  /// (ou le web) demande de supprimer les animations — Flutter la
  /// réduirait sinon à 5 % (R1) ; la version réduite est choisie par
  /// l'animation elle-même.
  static AnimationController controller({
    required TickerProvider vsync,
    required Duration duration,
    Duration? reverseDuration,
    double value = 0,
  }) => AnimationController(
    vsync: vsync,
    duration: duration,
    reverseDuration: reverseDuration,
    value: value,
    animationBehavior: AnimationBehavior.preserve,
  );
}

/// Porte l'état « moins de mouvement » de l'app (calculé par
/// `ProxyforgeApp` avec le réglage natif de macOS et Windows) à toutes les
/// routes, dialogues compris.
class MotionScope extends InheritedWidget {
  const MotionScope({super.key, required this.reduced, required super.child});

  final bool reduced;

  @override
  bool updateShouldNotify(MotionScope oldWidget) =>
      reduced != oldWidget.reduced;
}
