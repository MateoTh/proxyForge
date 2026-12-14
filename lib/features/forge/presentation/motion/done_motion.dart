import 'package:flutter/widgets.dart';

/// FT-128 (MA6) : clés des animations de l'écran Terminé.
abstract final class DoneMotionKeys {
  /// Opacité de la planche [index].
  static ValueKey<String> sheetFade(int index) =>
      ValueKey('done-sheet-fade-$index');

  /// Glissement vers le haut de la planche [index].
  static ValueKey<String> sheetSlide(int index) =>
      ValueKey('done-sheet-slide-$index');

  /// La coche du statut, révélée par un `ClipRect`.
  static const check = ValueKey('done-check');

  /// Les boutons (desktop : ceux de l'en-tête ; téléphone : le pied).
  static const buttons = ValueKey('done-buttons');
}
