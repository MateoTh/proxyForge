import 'package:flutter/material.dart';

import 'forge_theme.dart';

/// Styles Forge (FT-091). Les axes variables sont posés explicitement :
/// `FontWeight` ne pilote l'axe `wght` que sous `flutter_tester`.
abstract final class ForgeText {
  /// Texte (Archivo) : 400 pour une valeur ou un texte courant, 700 pour un
  /// libellé ou un titre (invariant 4).
  static TextStyle ui(
    double size, {
    required Color color,
    FontWeight weight = FontWeight.w400,
    double height = 1.4,
  }) {
    assert(
      weight == FontWeight.w400 || weight == FontWeight.w700,
      'ForgeText.ui : 400 ou 700 seulement (FT-091), pas $weight',
    );
    return TextStyle(
      fontFamily: forgeFontFamily,
      fontSize: size,
      fontWeight: weight,
      fontVariations: [FontVariation('wght', weight.value.toDouble())],
      color: color,
      height: height,
    );
  }

  /// Données (Martian Mono condensée, `wdth` 75) : 400 ou 500.
  static TextStyle mono(
    double size, {
    required Color color,
    FontWeight weight = FontWeight.w400,
    double height = 1.4,
  }) => TextStyle(
    fontFamily: forgeMonoFamily,
    fontSize: size,
    fontWeight: weight,
    fontVariations: [
      FontVariation('wght', weight.value.toDouble()),
      const FontVariation('wdth', 75),
    ],
    color: color,
    height: height,
  );

  /// Affichage (Big Shoulders Display 800), pour le héros d'un écran
  /// (FT-092) : interligne 0,92, sans interlettrage.
  static TextStyle display(double size, {required Color color}) => TextStyle(
    fontFamily: forgeDisplayFamily,
    fontSize: size,
    fontWeight: FontWeight.w800,
    fontVariations: const [FontVariation('wght', 800)],
    color: color,
    height: 0.92,
    letterSpacing: 0,
  );
}
