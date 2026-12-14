import 'package:flutter/widgets.dart';

/// FT-128 (MA5) : clés des animations de l'écran En cours.
abstract final class RunningMotionKeys {
  /// Opacité animée de la vignette [index] de la grille.
  static ValueKey<String> tileFade(int index) =>
      ValueKey('run-tile-fade-$index');

  /// Échelle animée de la vignette [index] de la grille.
  static ValueKey<String> tileScale(int index) =>
      ValueKey('run-tile-scale-$index');
}
