import 'dart:ui' show Brightness;

import 'package:flutter/painting.dart';

/// L'unique ombre de Forge (FT-091, `--sh` du bloc de tokens) : réservée aux
/// éléments qui flottent (dialogues, menus, feuilles, panneau des réglages,
/// infobulles).
abstract final class ForgeShadow {
  static const _dark = [
    BoxShadow(
      color: Color.fromRGBO(0, 0, 0, .45),
      offset: Offset(0, 10),
      blurRadius: 30,
    ),
  ];
  static const _light = [
    BoxShadow(
      color: Color.fromRGBO(20, 17, 13, .18),
      offset: Offset(0, 10),
      blurRadius: 30,
    ),
  ];

  static List<BoxShadow> of(Brightness brightness) =>
      brightness == Brightness.dark ? _dark : _light;

  /// FT-128 (MA11) : ombre courte d'une vignette survolée (page 16 :
  /// `0 8px 16px`, `rgba(0, 0, 0, .55)` en sombre, `rgba(20, 17, 13, .18)`
  /// en clair). Seule exception à « l'unique ombre », pour un survol.
  static BoxShadow hoverOf(Brightness brightness) => BoxShadow(
    color: brightness == Brightness.dark
        ? const Color.fromRGBO(0, 0, 0, .55)
        : const Color.fromRGBO(20, 17, 13, .18),
    offset: const Offset(0, 8),
    blurRadius: 16,
  );
}
