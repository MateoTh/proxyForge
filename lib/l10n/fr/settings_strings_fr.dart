// FT-130 : le français du lot settings délègue au code français déplacé tel
// quel (I1).
import '../../features/forge/domain/color_correction.dart';
import '../../features/forge/domain/game/card_format.dart';
import '../../features/forge/domain/models/cache_stats.dart';
import '../../features/forge/domain/models/print_settings.dart';
import '../../features/forge/presentation/cubit/forge_state.dart';
import '../../features/forge/presentation/game_copy.dart';
import '../settings_strings.dart';
import '../../features/forge/domain/sheet_texts.dart';
import 'sheet_texts_fr.dart';
import 'update_formats_fr.dart' as f9;
import 'formats_fr.dart' as f0;
import 'mobile_formats_fr.dart' as f1;
import 'web_formats_fr.dart' as f3;

mixin SettingsStringsFr implements SettingsStrings {
  @override
  String get backCustomLabel => f0.backCustomLabel;
  @override
  String get backCustomPickLabel => f0.backCustomPickLabel;
  @override
  String get backImageHelpNoDuplex => f0.backImageHelpNoDuplex;
  @override
  String get backNoneLabel => f0.backNoneLabel;
  @override
  String bleedLabel(Bleed bleed) => f0.bleedLabel(bleed);
  @override
  String get bundledEnginePath => f0.bundledEnginePath;
  @override
  String get cacheImagesTitle => f0.cacheImagesTitle;
  @override
  String get calibrationButtonLabel => f0.calibrationButtonLabel;
  @override
  String get calibrationHelp => f0.calibrationHelp;
  @override
  String get calibrationInlineHelp => f0.calibrationInlineHelp;
  @override
  String calibrationInlineNote(CalibrationStatus? status) =>
      f0.calibrationInlineNote(status);
  @override
  String calibrationNote(CalibrationStatus? status) =>
      f0.calibrationNote(status);
  @override
  String cardMarksLabel(CardMarks marks) => f0.cardMarksLabel(marks);
  @override
  String get cardMarksRowLabel => f0.cardMarksRowLabel;
  @override
  String get colorActiveNote => f0.colorActiveNote;
  @override
  String get colorGroupTitle => f0.colorGroupTitle;
  @override
  String get colorMidtonesLabel => f0.colorMidtonesLabel;
  @override
  String get colorNeutralNote => f0.colorNeutralNote;
  @override
  String colorNote(ColorPreset preset) => f0.colorNote(preset);
  @override
  String get colorSheetButtonLabel => f0.colorSheetButtonLabel;
  @override
  String get colorSheetHelp => f0.colorSheetHelp;
  @override
  String get colorSheetNoDeck => f0.colorSheetNoDeck;
  @override
  String colorSheetNote(ColorSheetStatus? status, {required bool hasDeck}) =>
      f0.colorSheetNote(status, hasDeck: hasDeck);
  @override
  String get colorVibranceLabel => f0.colorVibranceLabel;
  @override
  String get cutLayoutRowLabel => f0.cutLayoutRowLabel;
  @override
  String cutLayoutTooltip(CutLayout layout) => f0.cutLayoutTooltip(layout);
  @override
  String cutMarksLabel(CutMarks cutMarks) => f0.cutMarksLabel(cutMarks);
  @override
  String duplexEdgeLabel(Duplex duplex) => f0.duplexEdgeLabel(duplex);
  @override
  String? duplexFlipPhrase(
    PrintSettings print, {
    CardFormat format = CardFormat.magic,
  }) => f0.duplexFlipPhrase(print, format: format);
  @override
  String duplexLabel(Duplex duplex) => f0.duplexLabel(duplex);
  @override
  String get engineUnavailableLabel => f0.engineUnavailableLabel;
  @override
  String fullUpscaleCount(int n) => f0.fullUpscaleCount(n);
  @override
  String gridSlug(
    PrintSettings print, {
    CardFormat format = CardFormat.magic,
  }) => f0.gridSlug(print, format: format);
  @override
  String get illustrationGroupTitle => f0.illustrationGroupTitle;
  @override
  String get illustrationMaxLabel => f0.illustrationMaxLabel;
  @override
  String get illustrationMinLabel => f0.illustrationMinLabel;
  @override
  String get illustrationNote => f0.illustrationNote;
  @override
  String get illustrationOffNote => f0.illustrationOffNote;
  @override
  String get languageGroupTitle => f0.languageGroupTitle;
  @override
  String get mobileLanguageSheetNote => f0.mobileLanguageSheetNote;
  @override
  String get noPathLabel => f0.noPathLabel;
  @override
  String get preferredLanguageDefault => f0.preferredLanguageDefault;
  @override
  String get renderAfter => f0.renderAfter;
  @override
  String get renderBefore => f0.renderBefore;
  @override
  String get renderFailed => f0.renderFailed;
  @override
  String get renderNoDeck => f0.renderNoDeck;
  @override
  String? settingsPrintNote(
    PrintSettings print, {
    CardFormat format = CardFormat.magic,
  }) => f0.settingsPrintNote(print, format: format);
  @override
  String silhouetteNote(PaperSize paper) => f0.silhouetteNote(paper);
  @override
  String get silhouetteTemplatesNote => f0.silhouetteTemplatesNote;
  @override
  String get skipUpscaleLabel => f0.skipUpscaleLabel;
  @override
  String backDesignValue(PrintSettings print) => f1.backDesignValue(print);
  @override
  String get backRowTitle => f1.backRowTitle;
  @override
  String get bleedRowLabel => f1.bleedRowLabel;
  @override
  String bleedValueLabel(Bleed bleed) => f1.bleedValueLabel(bleed);
  @override
  String get cacheRowLabel => f1.cacheRowLabel;
  @override
  String cacheSizeValue(CacheStats? cache) => f1.cacheSizeValue(cache);
  @override
  String cacheSummary(CacheStats? cache) => f1.cacheSummary(cache);
  @override
  String get cacheUnknownLabel => f1.cacheUnknownLabel;
  @override
  String get cardsGroupTitle => f1.cardsGroupTitle;
  @override
  String get clearCacheLabel => f1.clearCacheLabel;
  @override
  String get cutMarksRowLabel => f1.cutMarksRowLabel;
  @override
  String duplexNote(
    PrintSettings print, {
    CardFormat format = CardFormat.magic,
  }) => f1.duplexNote(print, format: format);
  @override
  String get duplexRowLabel => f1.duplexRowLabel;
  @override
  String duplexValueLabel(Duplex duplex) => f1.duplexValueLabel(duplex);
  @override
  String get filesGroupTitle => f1.filesGroupTitle;
  @override
  String get mobileUpscaleLine => f1.mobileUpscaleLine;
  @override
  String get outputDirRowLabel => f1.outputDirRowLabel;
  @override
  String get paperRowLabel => f1.paperRowLabel;
  @override
  String get printGroupTitle => f1.printGroupTitle;
  @override
  String get webBrowserTabLabel => f3.webBrowserTabLabel;
  @override
  String webCacheLine(int images, int bytes) => f3.webCacheLine(images, bytes);
  @override
  String get webImagesKept => f3.webImagesKept;
  @override
  String get webImagesTitle => f3.webImagesTitle;
  @override
  String get webOnWebNote => f3.webOnWebNote;
  @override
  String get webOnWebTitle => f3.webOnWebTitle;
  @override
  String webSettingsKeptFor(GameCopy copy) => f3.webSettingsKeptFor(copy);
  @override
  String get webSettingsKeptTitle => f3.webSettingsKeptTitle;

  // --- Ajouts à la main (L3), français tel qu'à l'écran (I1) ---------------

  @override
  String backPresetLabel(BackPreset preset) => preset.label;
  @override
  SheetTexts get sheetTexts => const SheetTextsFr();
  @override
  String get engineTitle => 'Moteur d’upscale';
  @override
  String get outputDirTitle => 'Dossier de sortie';
  @override
  String get editPathLabel => 'Modifier…';
  @override
  String get aboutTitle => 'À propos';
  @override
  String get licensesLabel => 'Licences';
  @override
  String get engineCreditLine =>
      'Moteur d’upscale : upscayl-bin (AGPL-3.0) · modèles Real-ESRGAN (BSD-3).';
  @override
  String engineSourceLine(String url) => 'Code source du moteur : $url';
  @override
  String get upscaleOffLabel => f0.upscaleOffLabel;
  @override
  String get reactivateUpscaleLabel => f0.reactivateUpscaleLabel;
  @override
  String get continueWithoutUpscaleLabel => f0.continueWithoutUpscaleLabel;
  @override
  String percentText(String value) => '$value %';
  @override
  String colorSummary(ColorCorrection color) => color.summary;
  @override
  String updateAvailableLabel(String version) =>
      f9.updateAvailableLabel(version);
  @override
  String get updateDownloadLabel => f9.updateDownloadLabel;
  @override
  String get updateDismissLabel => f9.updateDismissLabel;
  @override
  String get updateInstallLabel => f9.updateInstallLabel;
  @override
  String updateDownloadingLabel(String version, String percent) =>
      f9.updateDownloadingLabel(version, percent);
  @override
  String get updateCancelLabel => f9.updateCancelLabel;
  @override
  String updateReadyLabel(String version) => f9.updateReadyLabel(version);
  @override
  String get updateRestartLabel => f9.updateRestartLabel;
  @override
  String get updateBlockedByForgeLabel => f9.updateBlockedByForgeLabel;
  @override
  String get updateBlockedByPreviewLabel => f9.updateBlockedByPreviewLabel;
  @override
  String get updateFailedLabel => f9.updateFailedLabel;
  @override
  String updateFailedAtLaunchLabel(String version) =>
      f9.updateFailedAtLaunchLabel(version);
  @override
  String get updateRetryLabel => f9.updateRetryLabel;
  @override
  String get updateManualLabel => f9.updateManualLabel;
  @override
  String updateDoneLabel(String version) => f9.updateDoneLabel(version);
  @override
  String get updateHideLabel => f9.updateHideLabel;

  // --- FT-132 ---------------------------------------------------------------

  @override
  String get settingsFamilyPrint => 'Cette impression';
  @override
  String get duplexGroupTitle => 'Recto-verso et dos';
  @override
  String get cardsIllustrationTitle => 'Cartes et illustration';
  @override
  String get filesEngineTitle => 'Fichiers et moteur';
  @override
  String dependsOnLayout(String layout) => 'Selon la disposition · $layout';
  @override
  String get cardMarksNote => 'Les petits traits aux coins de chaque carte.';
  @override
  String get silhouetteGreyNote =>
      'Repères d’angle lus par la machine : fond perdu et traits sont '
      'désactivés.';
  @override
  String get duplexAlignLegend => 'Alignement du recto-verso';
  @override
  String backSourceLabel({required bool custom}) =>
      custom ? 'Image choisie' : 'Dos intégrés';
  @override
  String paperLabel(PaperSize paper) =>
      '${paper.label} · ${_mmFr(paper.widthMm)} × ${_mmFr(paper.heightMm)} mm';
  @override
  String printSummary(PrintSettings print, String layout) =>
      print.cutLayout == CutLayout.silhouette
      ? '${print.paper.label} · $layout'
      : '${print.paper.label} · $layout · ${f1.bleedValueLabel(print.bleed)}';
  @override
  String duplexSummary(PrintSettings print) => print.duplex == Duplex.off
      ? f0.duplexLabel(print.duplex)
      : '${f0.duplexLabel(print.duplex)} · ${f1.backDesignValue(print)}';
  @override
  String cacheGroupSummary(CacheStats? cache) =>
      cache == null ? '—' : '${f0.formatBytes(cache.bytes)} de cache';
  @override
  String webImagesSummary(CacheStats? cache) =>
      cache == null ? '—' : '${f0.formatBytes(cache.bytes)} d’images';

  // --- FT-132 R3 ---------------------------------------------------------------
  @override
  String get cardMarkDetailRow => 'Détail';
  @override
  String get cardMarkDetailLegend => 'Détail des traits aux cartes';
  @override
  String get cardMarkPlacementRow => 'Placement';
  @override
  String cardMarkPlacementLabel(CardMarkPlacement placement) =>
      switch (placement) {
        CardMarkPlacement.outside => 'Dehors',
        CardMarkPlacement.inside => 'Dedans',
        CardMarkPlacement.both => 'Les deux',
      };
  @override
  String get cardMarkLengthRow => 'Longueur';
  @override
  String get cardMarkWidthRow => 'Épaisseur';
  @override
  String get cardMarkColorRow => 'Couleur';
  @override
  String cardMarkColorLabel(CardMarkColor color) => switch (color) {
    CardMarkColor.black => 'Noir',
    CardMarkColor.gray => 'Gris',
    CardMarkColor.white => 'Blanc',
  };
  @override
  String mmValue(double mm) => '${_decimalFr(mm)} mm';
  @override
  String cardMarkSummary(PrintSettings print) =>
      '${cardMarkPlacementLabel(print.cardMarkPlacement)} · '
      '${mmValue(print.cardMarkLength)} · ${mmValue(print.cardMarkWidth)} · '
      '${cardMarkColorLabel(print.cardMarkColor).toLowerCase()}';

  // --- FT-132 R4 ---------------------------------------------------------------
  @override
  String get twoSidedRow => 'Cartes à deux côtés';
  @override
  String twoSidedLabel(TwoSidedPrint value) => switch (value) {
    TwoSidedPrint.front => 'Avant',
    TwoSidedPrint.back => 'Arrière',
    TwoSidedPrint.both => 'Les deux',
  };
  @override
  String get twoSidedNote =>
      'Pour les cartes qui ont deux faces de jeu, comme Valki. Sans '
      'recto-verso, les deux faces sont imprimées côte à côte.';
}

/// « 2,5 », « 0,05 », « 6 » : deux décimales au plus, sans zéro final.
String _decimalFr(double v) => _decimalEn(v).replaceAll('.', ',');

String _decimalEn(double v) {
  final s = v.toStringAsFixed(2);
  return s.contains('.')
      ? s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '')
      : s;
}

/// « 210 », « 215,9 ».
String _mmFr(double mm) => mm == mm.roundToDouble()
    ? '${mm.toInt()}'
    : mm.toStringAsFixed(1).replaceAll('.', ',');
