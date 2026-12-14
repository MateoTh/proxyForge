import 'dart:ui' show Brightness;

import 'package:flutter/painting.dart';

import 'forge_colors.dart';

/// L'unique ombre de Forge (FT-091, `--sh` du bloc de tokens) : réservée aux
/// éléments qui flottent (dialogues, menus, feuilles, panneau des réglages,
/// infobulles).
///
/// FT-128 (Q5) : la couleur vient de [ForgeColors.shadow], qui se fond avec
/// le thème (MA14) ; les écrans lisent [ofColors] avec les couleurs du
/// contexte, jamais la luminosité (elle bascule à mi-fondu).
abstract final class ForgeShadow {
  static List<BoxShadow> ofColors(ForgeColors c) => [
    BoxShadow(color: c.shadow, offset: const Offset(0, 10), blurRadius: 30),
  ];

  /// Au repos : `rgba(0, 0, 0, .45)` en sombre, `rgba(20, 17, 13, .18)` en
  /// clair.
  static List<BoxShadow> of(Brightness brightness) => ofColors(
    brightness == Brightness.dark ? ForgeColors.dark : ForgeColors.light,
  );

  /// FT-128 (MA11) : ombre courte d'une vignette survolée (page 16 :
  /// `0 8px 16px`, `rgba(0, 0, 0, .55)` en sombre, `rgba(20, 17, 13, .18)`
  /// en clair). Seule exception à « l'unique ombre », pour un survol.
  static BoxShadow hoverOfColors(ForgeColors c) => BoxShadow(
    color: c.hoverShadow,
    offset: const Offset(0, 8),
    blurRadius: 16,
  );

  static BoxShadow hoverOf(Brightness brightness) => hoverOfColors(
    brightness == Brightness.dark ? ForgeColors.dark : ForgeColors.light,
  );
}
