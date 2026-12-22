// FT-130 : textes du lot settings (généré, puis relu).
import '../features/forge/domain/color_correction.dart';
import '../features/forge/domain/game/card_format.dart';
import '../features/forge/domain/models/cache_stats.dart';
import '../features/forge/domain/models/print_settings.dart';
import '../features/forge/presentation/cubit/forge_state.dart';
import '../features/forge/presentation/game_copy.dart';

import '../features/forge/domain/sheet_texts.dart';

abstract interface class SettingsStrings {
  String get backCustomLabel;
  String get backCustomPickLabel;
  String get backImageHelpNoDuplex;
  String get backNoneLabel;
  String bleedLabel(Bleed bleed);
  String get bundledEnginePath;
  String get cacheImagesTitle;
  String get calibrationButtonLabel;
  String get calibrationHelp;
  String get calibrationInlineHelp;
  String calibrationInlineNote(CalibrationStatus? status);
  String calibrationNote(CalibrationStatus? status);
  String cardMarksLabel(CardMarks marks);
  String get cardMarksRowLabel;
  String get colorActiveNote;
  String get colorGroupTitle;
  String get colorMidtonesLabel;
  String get colorNeutralNote;
  String colorNote(ColorPreset preset);
  String get colorSheetButtonLabel;
  String get colorSheetHelp;
  String get colorSheetNoDeck;
  String colorSheetNote(ColorSheetStatus? status, {required bool hasDeck});
  String get colorVibranceLabel;
  String get cutLayoutRowLabel;
  String cutLayoutTooltip(CutLayout layout);
  String cutMarksLabel(CutMarks cutMarks);
  String duplexEdgeLabel(Duplex duplex);
  String? duplexFlipPhrase(
    PrintSettings print, {
    CardFormat format = CardFormat.magic,
  });
  String duplexLabel(Duplex duplex);
  String get engineUnavailableLabel;
  String fullUpscaleCount(int n);
  String gridSlug(PrintSettings print, {CardFormat format = CardFormat.magic});
  String get illustrationGroupTitle;
  String get illustrationMaxLabel;
  String get illustrationMinLabel;
  String get illustrationNote;
  String get illustrationOffNote;
  String get languageGroupTitle;
  String get mobileLanguageSheetNote;
  String get noPathLabel;
  String get preferredLanguageDefault;
  String get renderAfter;
  String get renderBefore;
  String get renderFailed;
  String get renderNoDeck;
  String? settingsPrintNote(
    PrintSettings print, {
    CardFormat format = CardFormat.magic,
  });
  String silhouetteNote(PaperSize paper);
  String get silhouetteTemplatesNote;
  String get skipUpscaleLabel;
  String backDesignValue(PrintSettings print);
  String get backRowTitle;
  String get bleedRowLabel;
  String bleedValueLabel(Bleed bleed);
  String get cacheRowLabel;
  String cacheSizeValue(CacheStats? cache);
  String cacheSummary(CacheStats? cache);
  String get cacheUnknownLabel;
  String get cardsGroupTitle;
  String get clearCacheLabel;
  String get cutMarksRowLabel;
  String duplexNote(
    PrintSettings print, {
    CardFormat format = CardFormat.magic,
  });
  String get duplexRowLabel;
  String duplexValueLabel(Duplex duplex);
  String get filesGroupTitle;
  String get mobileUpscaleLine;
  String get outputDirRowLabel;
  String get paperRowLabel;
  String get printGroupTitle;
  String get webBrowserTabLabel;
  String webCacheLine(int images, int bytes);
  String get webImagesKept;
  String get webImagesTitle;
  String get webOnWebNote;
  String get webOnWebTitle;
  String webSettingsKeptFor(GameCopy copy);
  String get webSettingsKeptTitle;

  // --- Ajouts à la main (L3) ----------------------------------------------

  /// Libellé d'un dos intégré (le domaine garde le français, I1).
  String backPresetLabel(BackPreset preset);

  /// Textes des planches couleur et de calibrage (Q1).
  SheetTexts get sheetTexts;

  String get engineTitle;
  String get outputDirTitle;
  String get editPathLabel;
  String get aboutTitle;
  String get licensesLabel;
  String get engineCreditLine;
  String engineSourceLine(String url);

  /// Avis sous la carte decklist (FT-107) : upscale désactivé, moteur
  /// indisponible.
  String get upscaleOffLabel;
  String get reactivateUpscaleLabel;
  String get continueWithoutUpscaleLabel;

  /// Pourcentages affichés (A8 : `40 %` en français, `40%` en anglais).
  String percentText(String value);
  String colorSummary(ColorCorrection color);

  /// Bandeau de mise à jour (FT-115, Windows).
  String updateAvailableLabel(String version);
  String get updateDownloadLabel;
  String get updateDismissLabel;

  /// Mise à jour en un clic (FT-135, Windows, version installée).
  String get updateInstallLabel;
  String updateDownloadingLabel(String version, String percent);
  String get updateCancelLabel;
  String updateReadyLabel(String version);
  String get updateRestartLabel;
  String get updateBlockedByForgeLabel;
  String get updateBlockedByPreviewLabel;
  String get updateFailedLabel;
  String updateFailedAtLaunchLabel(String version);
  String get updateRetryLabel;
  String get updateManualLabel;
  String updateDoneLabel(String version);
  String get updateHideLabel;
  // --- FT-132 : Réglages en liste puis détail ------------------------------

  /// Légende de la famille « Cette impression » ; l'autre famille reprend
  /// [appGroupTitle].
  String get settingsFamilyPrint;
  String get duplexGroupTitle;
  String get cardsIllustrationTitle;
  String get filesEngineTitle;

  /// « Selon la disposition · Massicot ».
  String dependsOnLayout(String layout);
  String get cardMarksNote;
  String get silhouetteGreyNote;
  String get duplexAlignLegend;

  /// Segmenté du dos : « Dos intégrés » ([custom] faux) / « Image choisie ».
  String backSourceLabel({required bool custom});

  /// Papier et format : « A4 · 210 × 297 mm ».
  String paperLabel(PaperSize paper);

  /// Résumés des lignes de groupe.
  String printSummary(PrintSettings print, String layout);
  String duplexSummary(PrintSettings print);
  String cacheGroupSummary(CacheStats? cache);
  String webImagesSummary(CacheStats? cache);

  // --- FT-132 R3 : détail des traits aux cartes -------------------------------

  String get cardMarkDetailRow;
  String get cardMarkDetailLegend;
  String get cardMarkPlacementRow;
  String cardMarkPlacementLabel(CardMarkPlacement placement);
  String get cardMarkLengthRow;
  String get cardMarkWidthRow;
  String get cardMarkColorRow;
  String cardMarkColorLabel(CardMarkColor color);

  /// Valeur d'un compteur : « 2,5 mm », « 0,05 mm ».
  String mmValue(double mm);

  /// Résumé de la ligne « Détail » : « Dehors · 2,5 mm · 0,1 mm · noir ».
  String cardMarkSummary(PrintSettings print);

  // --- FT-132 R4 : cartes à deux côtés ----------------------------------------

  String get twoSidedRow;
  String twoSidedLabel(TwoSidedPrint value);
  String get twoSidedNote;
}
