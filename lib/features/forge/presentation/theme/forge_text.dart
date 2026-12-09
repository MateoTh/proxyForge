import 'package:flutter/material.dart';

import 'forge_theme.dart';

/// Échelle typographique de la charte (FT-092, `refs/maquette`, page 1, TY
/// et bloc « Tokens ») : cinq tailles, aucune demi-taille. Les écrans
/// recomposés ne prennent que celles-ci (`forge_scale_guard_test.dart`).
abstract final class ForgeSize {
  /// Légende, slug mono.
  static const double caption = 12;

  /// Texte courant, libellés, boutons.
  static const double body = 14;

  /// Titre de panneau, étiquette de planche.
  static const double title = 20;

  /// Titre d'écran (Big Shoulders).
  static const double screen = 44;

  /// Héros : le chiffre géant d'un écran.
  static const double hero = 96;

  /// FT-105 : titre de l'accueil web (W1 à W4), hors de l'échelle de la
  /// charte ; la maquette le demande (96 le casserait en trois lignes).
  static const double webTitle = 84;

  /// Interligne du texte courant.
  static const double lineHeight = 1.45;

  /// Interligne du champ decklist.
  static const double fieldLineHeight = 1.7;
}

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
