import 'package:flutter/widgets.dart';

import '../features/forge/domain/models/display_language.dart';
import 'app_strings_en.dart';
import 'app_strings_fr.dart';
import 'app_strings_scope.dart';

/// Textes de l'interface, une implémentation par langue (FT-130, A1).
///
/// `AppStringsFr` reprend le français de l'app **au caractère près** ;
/// `AppStringsEn` en est la traduction. L'interface est abstraite : un texte
/// absent d'une langue empêche la compilation (AC-6). Elle grandit lot
/// après lot (L0 à L4).
abstract interface class AppStrings {
  /// La langue de ces textes.
  DisplayLanguage get language;

  // --- L0 : socle et réglage --------------------------------------------

  /// Titre du panneau Réglages (desktop, web) et de l'écran Réglages
  /// (téléphone, web étroit).
  String get settingsTitle;

  /// Libellé du réglage de la langue d'affichage (Q3).
  String get appLanguageLabel;

  /// Titre du groupe du réglage sur le téléphone (Q3).
  String get appGroupTitle;

  /// Les textes de la langue [language].
  static AppStrings forLanguage(DisplayLanguage language) => switch (language) {
    DisplayLanguage.fr => const AppStringsFr(),
    DisplayLanguage.en => const AppStringsEn(),
  };

  /// Les textes posés par la racine de l'app ; sans portée (tests qui
  /// montent un `MaterialApp` nu), le français (R2).
  static AppStrings of(BuildContext context) =>
      AppStringsScope.maybeOf(context) ?? const AppStringsFr();
}
