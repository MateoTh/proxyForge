// FT-130 L3 : l'anglais des Réglages (desktop, téléphone, web), de la mise
// à jour et des planches, écrit à la main (glossaire A4, typographie A8).
import '../../features/forge/domain/color_correction.dart';
import '../../features/forge/domain/game/card_format.dart';
import '../../features/forge/domain/models/cache_stats.dart';
import '../../features/forge/domain/models/print_plan.dart';
import '../../features/forge/domain/models/print_settings.dart';
import '../../features/forge/domain/print_planner.dart';
import '../../features/forge/domain/sheet_texts.dart';
import '../../features/forge/domain/silhouette_layout.dart';
import '../../features/forge/presentation/cubit/forge_state.dart';
import '../../features/forge/presentation/formats.dart' show fileNameOf;
import '../../features/forge/presentation/game_copy.dart';
import '../app_strings.dart';
import 'sheet_texts_en.dart';

mixin SettingsStringsEn implements AppStrings {
  // --- Impression -----------------------------------------------------------

  @override
  String get printGroupTitle => 'Print';
  @override
  String get paperRowLabel => 'Paper';
  @override
  String get bleedRowLabel => 'Bleed';
  @override
  String bleedLabel(Bleed bleed) =>
      bleed == Bleed.mm3 ? '3 mm' : '${bleed.mm.toInt()}';
  @override
  String bleedValueLabel(Bleed bleed) => '${bleed.mm.toInt()} mm';
  @override
  String get duplexRowLabel => 'Double-sided';
  @override
  String duplexLabel(Duplex duplex) => switch (duplex) {
    Duplex.off => 'Off',
    Duplex.longEdge => 'Long edge',
    Duplex.shortEdge => 'Short edge',
  };
  @override
  String duplexEdgeLabel(Duplex duplex) =>
      duplex == Duplex.shortEdge ? 'Short edge' : 'Long edge';
  @override
  String duplexValueLabel(Duplex duplex) =>
      duplex == Duplex.off ? 'No' : duplexEdgeLabel(duplex);
  @override
  String? duplexFlipPhrase(
    PrintSettings print, {
    CardFormat format = CardFormat.magic,
  }) {
    final hinge = PrintPlanner.hinge(
      PrintPlanner.grid(
        print.paper,
        print.bleed,
        layout: print.cutLayout,
        format: format,
      ).orientation,
      print.duplex,
    );
    if (hinge == null) return null;
    final edge = duplexEdgeLabel(print.duplex);
    return switch (hinge) {
      FlipHinge.horizontal =>
        '$edge: flips from the top (calendar), backs mirrored top/bottom',
      FlipHinge.vertical =>
        '$edge: flips from the side (book), backs mirrored left/right',
    };
  }

  @override
  String duplexNote(
    PrintSettings print, {
    CardFormat format = CardFormat.magic,
  }) {
    final phrase = duplexFlipPhrase(print, format: format);
    return phrase == null ? backImageHelpNoDuplex : '$phrase.';
  }

  @override
  String get cutMarksRowLabel => 'Cut marks';
  @override
  String cutMarksLabel(CutMarks cutMarks) => switch (cutMarks) {
    CutMarks.front => 'Front',
    CutMarks.none => 'None',
  };
  @override
  String get cardMarksRowLabel => 'Corner marks';
  @override
  String cardMarksLabel(CardMarks marks) => switch (marks) {
    CardMarks.none => 'None',
    CardMarks.straight => 'Straight',
    CardMarks.rounded => 'Rounded',
  };
  @override
  String get cutLayoutRowLabel => 'Cutting layout';
  @override
  String cutLayoutTooltip(CutLayout layout) => switch (layout) {
    CutLayout.guillotine => 'Tight grid. For a paper trimmer.',
    CutLayout.press =>
      'Two strips of four, spaced apart. Line at 1 cm to align the press.',
    CutLayout.silhouette =>
      'Silhouette registration marks, 4 × 2 per A4 or Letter. The machine '
          'cuts with the SCM template.',
  };
  @override
  String silhouetteNote(PaperSize paper) =>
      'Silhouette: registration marks on the front, template '
      '${SilhouetteLayout.templateName(paper)} (Silhouette Card Maker), '
      '“Cameo 5” machine in Studio.';
  @override
  String get silhouetteTemplatesNote =>
      'Templates: github.com/Alan-Cha/silhouette-card-maker, '
      'cutting_templates folder.';
  @override
  String? settingsPrintNote(
    PrintSettings print, {
    CardFormat format = CardFormat.magic,
  }) {
    final flip = duplexFlipPhrase(print, format: format);
    final silhouette = print.cutLayout == CutLayout.silhouette
        ? silhouetteNote(print.paper)
        : null;
    if (flip == null) return silhouette;
    if (silhouette != null) return '$flip · $silhouette';
    return '$flip.';
  }

  @override
  String gridSlug(PrintSettings print, {CardFormat format = CardFormat.magic}) {
    final g = PrintPlanner.grid(
      print.paper,
      print.bleed,
      layout: print.cutLayout,
      format: format,
    );
    final orientation = g.orientation == PageOrientation.portrait
        ? 'portrait'
        : 'landscape';
    final shape = g.split == SheetSplit.none
        ? '${g.columns} × ${g.rows}'
        : '2 × (${g.blockColumns} × ${g.blockRows})';
    return '${print.paper.label} $orientation · $shape → ${g.perPage} cards '
        'per sheet';
  }

  @override
  String get calibrationButtonLabel => 'Calibration sheet';
  @override
  String get calibrationHelp =>
      'Double-sided test sheet, no cards: print it to set up the machine.';
  @override
  String get calibrationInlineHelp =>
      'Checks the 100% scale and the double-sided alignment.';
  @override
  String calibrationInlineNote(CalibrationStatus? status) =>
      status == null ? calibrationInlineHelp : calibrationNote(status);
  @override
  String calibrationNote(CalibrationStatus? status) => switch (status) {
    null => calibrationHelp,
    CalibrationRunning() => 'Writing the sheet…',
    CalibrationReady(:final path) => 'Sheet written: ${fileNameOf(path)}',
    CalibrationFailed(:final reason) => 'Couldn’t write the sheet: $reason',
  };

  // --- Dos de carte ---------------------------------------------------------

  @override
  String get backRowTitle => 'Card backs';
  @override
  String get backCustomLabel => 'Custom';
  @override
  String get backCustomPickLabel => 'Custom…';
  @override
  String get backNoneLabel => 'None';
  @override
  String get backImageHelpNoDuplex =>
      'Without double-sided printing, no back is printed.';
  @override
  String backPresetLabel(BackPreset preset) => switch (preset) {
    BackPreset.classic => 'Official',
    BackPreset.classicPlain => 'Plain classic',
    BackPreset.proxy => 'Proxy',
  };
  @override
  String backDesignValue(PrintSettings print) {
    if (print.backPreset case final preset?) return backPresetLabel(preset);
    return print.backImagePath != null ? backCustomLabel : backNoneLabel;
  }

  // --- Langue des cartes ----------------------------------------------------

  @override
  String get languageGroupTitle => 'Card language';
  @override
  String get preferredLanguageDefault => 'default';
  @override
  String get mobileLanguageSheetNote =>
      'Cards already set by hand in the Preview don’t change.';
  @override
  String get cardsGroupTitle => 'Cards';

  // --- Rendu ----------------------------------------------------------------

  @override
  String get renderBefore => 'Before';
  @override
  String get renderAfter => 'After';
  @override
  String get renderNoDeck => 'Load a deck to see the preview.';
  @override
  String get renderFailed =>
      'Preview unavailable: no card from the deck could be loaded.';
  @override
  String get illustrationGroupTitle => 'Illustration upscale';
  @override
  String get illustrationMinLabel => 'Text only';
  @override
  String get illustrationMaxLabel => 'Whole card';
  @override
  String get illustrationNote =>
      'Text is always upscaled. Lowering this setting keeps the grain of the '
      'original image in the illustration.';
  @override
  String get illustrationOffNote => 'Upscale turned off in Files and engine.';
  @override
  String fullUpscaleCount(int n) =>
      n == 1 ? '1 card fully upscaled' : '$n cards fully upscaled';
  @override
  String get colorGroupTitle => 'Color';
  @override
  String get colorMidtonesLabel => 'Midtones';
  @override
  String get colorVibranceLabel => 'Vibrance';
  @override
  String get colorNeutralNote => 'Colors as they are.';
  @override
  String get colorActiveNote =>
      'Fixes dark prints. Don’t add a color correction in the printer driver: '
      'the two would add up.';
  @override
  String colorNote(ColorPreset preset) =>
      preset == ColorPreset.neutral ? colorNeutralNote : colorActiveNote;
  @override
  String get colorSheetButtonLabel => 'Color sheet';
  @override
  String get colorSheetHelp => 'Print, laminate, compare, then choose above.';
  @override
  String get colorSheetNoDeck => 'Load a deck: the sheet uses its first card.';
  @override
  String colorSheetNote(ColorSheetStatus? status, {required bool hasDeck}) =>
      switch (status) {
        null => hasDeck ? colorSheetHelp : colorSheetNoDeck,
        ColorSheetRunning(upscaling: true, :final scales) =>
          'Upscaling the sample card ($scales)…',
        ColorSheetRunning() => 'Writing the sheet…',
        ColorSheetReady(:final path) => 'Sheet written: ${fileNameOf(path)}',
        ColorSheetFailed(:final reason) => 'Couldn’t write the sheet: $reason',
      };
  @override
  SheetTexts get sheetTexts => const SheetTextsEn();

  // --- Installation ---------------------------------------------------------

  @override
  String get skipUpscaleLabel => 'Don’t upscale';
  @override
  String get engineUnavailableLabel => 'Upscale engine unavailable';
  @override
  String get bundledEnginePath => 'Built into the app';
  @override
  String get engineTitle => 'Upscale engine';
  @override
  String get outputDirTitle => 'Output folder';
  @override
  String get editPathLabel => 'Change…';
  @override
  String get noPathLabel => 'No path';
  @override
  String get cacheImagesTitle => 'Image cache';
  @override
  String get clearCacheLabel => 'Clear the cache';
  @override
  String get cacheUnknownLabel => 'Unknown';
  @override
  String cacheSizeValue(CacheStats? cache) =>
      cache == null ? cacheUnknownLabel : formatBytes(cache.bytes);
  @override
  String cacheSummary(CacheStats? cache) {
    if (cache == null) return cacheUnknownLabel;
    final images = cache.imageCount == 1
        ? '1 image'
        : '${cache.imageCount} images';
    return '${formatBytes(cache.bytes)} · $images';
  }

  @override
  String get aboutTitle => 'About';
  @override
  String get licensesLabel => 'Licenses';
  @override
  String get engineCreditLine =>
      'Upscale engine: upscayl-bin (AGPL-3.0) · Real-ESRGAN models (BSD-3).';
  @override
  String engineSourceLine(String url) => 'Engine source code: $url';

  // --- Téléphone ------------------------------------------------------------

  @override
  String get cacheRowLabel => 'Card images';
  @override
  String get filesGroupTitle => 'Files';
  @override
  String get outputDirRowLabel => 'Save PDFs to';
  @override
  String get mobileUpscaleLine =>
      'Upscale isn’t available on mobile: it stays exclusive to proxyforge '
      'Desktop.';

  // --- Web : Ce navigateur --------------------------------------------------

  @override
  String get webBrowserTabLabel => 'This browser';
  @override
  String get webSettingsKeptTitle => 'Settings';
  @override
  String webSettingsKeptFor(GameCopy copy) =>
      'Your settings and custom designs are kept in this browser. Nothing is '
      'sent elsewhere: ${copy.onlySource}';
  @override
  String get webImagesTitle => 'Images';
  @override
  String get webImagesKept => 'Kept for the visit';
  @override
  String webCacheLine(int images, int bytes) =>
      '$images images · ${formatBytes(bytes)}';
  @override
  String get webOnWebTitle => 'On the web';
  @override
  String get webOnWebNote =>
      'No upscale and no output folder: cards are printed at 745 × 1040 and '
      'the PDF downloads. Upscale ×2 to ×4 happens in proxyforge Desktop.';

  // --- Avis de l'accueil desktop (FT-107) ---------------------------------

  @override
  String get upscaleOffLabel => 'Upscale turned off';
  @override
  String get reactivateUpscaleLabel => 'Turn back on';
  @override
  String get continueWithoutUpscaleLabel => 'Continue without upscale';

  // --- Pourcentages (A8) ---------------------------------------------------

  @override
  String percentText(String value) => '$value%';
  @override
  String colorSummary(ColorCorrection color) {
    String signed(int v) => v == 0 ? '0' : '+$v';
    return '${signed(color.midtones)} · ${signed(color.vibrance)}%';
  }

  // --- Mise à jour (Windows) ------------------------------------------------

  @override
  String updateAvailableLabel(String version) =>
      'proxyforge $version is available';
  @override
  String get updateDownloadLabel => 'Download';
  @override
  String get updateDismissLabel => 'Skip this version';
  @override
  String get updateInstallLabel => 'Update';
  @override
  String updateDownloadingLabel(String version, String percent) =>
      'Downloading proxyforge $version… $percent';
  @override
  String get updateCancelLabel => 'Cancel';
  @override
  String updateReadyLabel(String version) => 'proxyforge $version is ready';
  @override
  String get updateRestartLabel => 'Restart';
  @override
  String get updateBlockedByForgeLabel =>
      'You can restart when the forge is done';
  @override
  String get updateBlockedByPreviewLabel =>
      'Export or finish your deck to restart';
  @override
  String get updateFailedLabel => 'The update didn’t go through';
  @override
  String updateFailedAtLaunchLabel(String version) =>
      'The update to $version didn’t go through';
  @override
  String get updateRetryLabel => 'Try again';
  @override
  String get updateManualLabel => 'Download the installer';
  @override
  String updateDoneLabel(String version) =>
      'proxyforge is up to date ($version)';
  @override
  String get updateHideLabel => 'Hide';

  // --- FT-132 ---------------------------------------------------------------

  @override
  String get settingsFamilyPrint => 'This print';
  @override
  String get duplexGroupTitle => 'Double-sided and backs';
  @override
  String get cardsIllustrationTitle => 'Cards and illustration';
  @override
  String get filesEngineTitle => 'Files and engine';
  @override
  String dependsOnLayout(String layout) => 'Depends on layout · $layout';
  @override
  String get cardMarksNote => 'The small marks at each card’s corners.';
  @override
  String get silhouetteGreyNote =>
      'Corner marks read by the machine: bleed and marks are turned off.';
  @override
  String get duplexAlignLegend => 'Double-sided alignment';
  @override
  String backSourceLabel({required bool custom}) =>
      custom ? 'Chosen image' : 'Built-in backs';
  @override
  String paperLabel(PaperSize paper) =>
      '${paper.label} · ${_mmEn(paper.widthMm)} × ${_mmEn(paper.heightMm)} mm';
  @override
  String printSummary(PrintSettings print, String layout) =>
      print.cutLayout == CutLayout.silhouette
      ? '${print.paper.label} · $layout'
      : '${print.paper.label} · $layout · ${bleedValueLabel(print.bleed)}';
  @override
  String duplexSummary(PrintSettings print) => print.duplex == Duplex.off
      ? duplexLabel(print.duplex)
      : '${duplexLabel(print.duplex)} · ${backDesignValue(print)}';
  @override
  String cacheGroupSummary(CacheStats? cache) =>
      cache == null ? '—' : '${formatBytes(cache.bytes)} cache';
  @override
  String webImagesSummary(CacheStats? cache) =>
      cache == null ? '—' : '${formatBytes(cache.bytes)} of images';

  // --- FT-132 R3 ---------------------------------------------------------------
  @override
  String get cardMarkDetailRow => 'Details';
  @override
  String get cardMarkDetailLegend => 'Corner mark details';
  @override
  String get cardMarkPlacementRow => 'Position';
  @override
  String cardMarkPlacementLabel(CardMarkPlacement placement) =>
      switch (placement) {
        CardMarkPlacement.outside => 'Outside',
        CardMarkPlacement.inside => 'Inside',
        CardMarkPlacement.both => 'Both',
      };
  @override
  String get cardMarkLengthRow => 'Length';
  @override
  String get cardMarkWidthRow => 'Thickness';
  @override
  String get cardMarkColorRow => 'Color';
  @override
  String cardMarkColorLabel(CardMarkColor color) => switch (color) {
    CardMarkColor.black => 'Black',
    CardMarkColor.gray => 'Gray',
    CardMarkColor.white => 'White',
  };
  @override
  String mmValue(double mm) => '${_decimalEn(mm)} mm';
  @override
  String cardMarkSummary(PrintSettings print) =>
      '${cardMarkPlacementLabel(print.cardMarkPlacement)} · '
      '${mmValue(print.cardMarkLength)} · ${mmValue(print.cardMarkWidth)} · '
      '${cardMarkColorLabel(print.cardMarkColor).toLowerCase()}';

  // --- FT-132 R4 ---------------------------------------------------------------
  @override
  String get twoSidedRow => 'Two-sided cards';
  @override
  String twoSidedLabel(TwoSidedPrint value) => switch (value) {
    TwoSidedPrint.front => 'Front',
    TwoSidedPrint.back => 'Back',
    TwoSidedPrint.both => 'Both',
  };
  @override
  String get twoSidedNote =>
      'For cards with two playable faces, like Valki. Without double-sided '
      'printing, both faces are printed side by side.';
}

/// “2.5”, “0.05”, “6”: at most two decimals, no trailing zero.
String _decimalEn(double v) {
  final s = v.toStringAsFixed(2);
  return s.contains('.')
      ? s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '')
      : s;
}

/// “210”, “215.9”.
String _mmEn(double mm) =>
    mm == mm.roundToDouble() ? '${mm.toInt()}' : mm.toStringAsFixed(1);
