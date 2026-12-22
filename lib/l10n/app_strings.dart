import 'package:flutter/widgets.dart';

import 'flow_strings.dart';
import 'layout_strings.dart';
import 'settings_strings.dart';
import 'token_print_strings.dart';
import '../features/forge/domain/game/card_format.dart';
import '../features/forge/domain/game/game_id.dart';
import '../features/forge/domain/models/decklist_parse_result.dart';
import '../features/forge/domain/models/display_language.dart';
import '../features/forge/domain/models/print_settings.dart';
import '../features/forge/presentation/game_copy.dart';
import 'app_strings_en.dart';
import 'app_strings_fr.dart';
import 'app_strings_scope.dart';

/// Textes de l'interface, une implémentation par langue (FT-130, A1).
///
/// `AppStringsFr` reprend le français de l'app **au caractère près** ;
/// `AppStringsEn` en est la traduction. L'interface est abstraite : un texte
/// absent d'une langue empêche la compilation (AC-6). Elle grandit lot
/// après lot (L0 à L4).
abstract interface class AppStrings
    implements FlowStrings, SettingsStrings, TokenPrintStrings, LayoutStrings {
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

  // --- L1 : accueils, sélecteur de jeu, textes des jeux -------------------

  /// Titre de l'accueil, première et dernière ligne ; le nom du jeu est
  /// entre les deux.
  String get gameTitleLead;
  String get gameTitleAccent;

  /// La bulle du premier lancement.
  String get gameIntroTitle;
  String get gameIntroBody;
  String get gameIntroDismiss;

  /// Libellé du sélecteur de jeu pour les lecteurs d'écran.
  String gamePickerLabel(GameId game);

  /// La liste est d'un autre jeu ; un autre jeu la lit mieux.
  String wrongGameLine(GameId current, GameId other);
  String backToGameLabel(GameId game);
  String get clearFieldLabel;
  String otherGameLine(GameId game);
  String switchToGameLabel(GameId game);

  /// Phrases composées de `GameCopy` (crédit, source contactée, mention…).
  String gameCredit(GameCopy copy);
  String gameOnlySource(GameCopy copy);
  String gameMentionLong(GameCopy copy);
  String gameMentionShort(GameCopy copy);
  String gameResolveStep(GameCopy copy);
  String gameRevertLabel(GameCopy copy);
  String gameNotFoundTitle(GameCopy copy);
  String gameNotFoundTitleOne(GameCopy copy);

  /// Accueil desktop et web.
  String get webHeroLine;
  List<String> webStepsLineFor(GameCopy copy);
  List<String> desktopStepsLineFor(GameCopy copy);
  String get webDropLead;
  String dropExtensions(String decklistExtension);
  String get deckDropJoiner;
  String get dropHoverTitle;
  String dropHoverHint(String decklistExtension);
  String get webChooseFileLabel;
  String get webTryExampleLabel;
  String get webTryExampleShortLabel;
  String get webExampleLoaded;
  String get webExampleLoadedMobile;
  String get webClearLabel;
  String get webNoCardRecognized;
  String webCountLine(DecklistParseResult result);
  String webSheetSlug(PrintSettings print, {CardFormat format});
  String cutLayoutLabel(CutLayout layout);
  String get changeArtworksLabel;
  String get scaleLabel;
  String get noCardRecognizedLead;
  String get noCardRecognizedHelp;
  ({String lead, String detail})? unrecognizedNotice(
    List<UnrecognizedLine> lines,
  );
  String recognizedCardsLabel(int count);

  /// Barre du web.
  String get windowsDownloadLabel;
  String get windowsDownloadTooltip;
  String get homeButtonLabel;

  /// Accueil et Repos du téléphone.
  String get pasteLabel;
  String get forgeLabel;
  String? mobileUnrecognizedLabel(List<UnrecognizedLine> lines);
  String get deckFlowTitle;
  String get deckFlowSubtitle;
  String get tokensFlowTitle;
  String get tokensFlowSubtitle;
  String get lastUsedPrinterSuffix;
  String get noAssociatedPrinter;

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
