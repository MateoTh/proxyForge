// FT-130 L2: the forge flow in English (Preview, Forging, Done, printings,
// zoom, tokens, custom designs, deck export and import). Glossary:
// specs/active/FT-130 § Glossaire.
import 'package:flutter/foundation.dart';

import '../../features/forge/domain/color_correction.dart';
import '../../features/forge/domain/crop_frame.dart';
import '../../features/forge/domain/design_library.dart';
import '../../features/forge/domain/game/card_format.dart';
import '../../features/forge/domain/models/card_language.dart';
import '../../features/forge/domain/models/design.dart';
import '../../features/forge/domain/models/forge_failure.dart';
import '../../features/forge/domain/models/forge_settings.dart';
import '../../features/forge/domain/models/pdf_document.dart';
import '../../features/forge/domain/models/print_plan.dart';
import '../../features/forge/domain/models/print_settings.dart';
import '../../features/forge/domain/models/printing.dart';
import '../../features/forge/domain/models/related_part.dart';
import '../../features/forge/domain/mpc/mpc_filters.dart';
import '../../features/forge/domain/pipeline/forge_event.dart';
import '../../features/forge/presentation/cubit/forge_state.dart';
import '../../features/forge/presentation/game_copy.dart';
import '../flow_strings.dart';

/// “1 copy”, “4 copies”.
String _copies(int n) => n == 1 ? '1 copy' : '$n copies';

String _cards(int n) => n == 1 ? '1 card' : '$n cards';

String _tokens(int n) => n == 1 ? '1 token' : '$n tokens';

/// 63:88, 63.5:88 — the game's card ratio.
String _ratio(CardFormat format) {
  String mm(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toString();
  return '${mm(format.widthMm)}:${mm(format.heightMm)}';
}

String _signed(int value) => value == 0 ? '0' : '+$value';

mixin FlowStringsEn implements FlowStrings {
  // --- Card languages -----------------------------------------------------

  @override
  String cardLanguageLabel(CardLanguage language) => switch (language) {
    CardLanguage.en => 'English',
    CardLanguage.fr => 'French',
    CardLanguage.de => 'German',
    CardLanguage.it => 'Italian',
    CardLanguage.es => 'Spanish',
    CardLanguage.pt => 'Portuguese',
    CardLanguage.ja => 'Japanese',
    CardLanguage.ko => 'Korean',
    CardLanguage.ru => 'Russian',
    CardLanguage.zhs => 'Simplified Chinese',
    CardLanguage.zht => 'Traditional Chinese',
  };

  @override
  String cardLanguageAdjective(CardLanguage language) =>
      cardLanguageLabel(language);

  @override
  String cardLanguageIn(CardLanguage language) =>
      'in ${cardLanguageLabel(language)}';

  @override
  String languageSelectorTooltip(CardLanguage language, String? suffix) =>
      'Language: ${cardLanguageLabel(language)}'
      '${suffix == null ? '' : ' $suffix'}';

  @override
  String languageProgressLabel(CardLanguage language, int done, int total) =>
      '${cardLanguageLabel(language)} $done / $total';
  @override
  String preferredLanguageHint(CardLanguage language) =>
      '(${cardLanguageLabel(language)})';
  @override
  String get upscaleSkippedTitle => 'Upscale skipped';
  @override
  String get noOtherPrintingsTooltip => 'No other known printings';
  @override
  String get previewBackLabel => 'Back';

  // --- Tokens, backs ------------------------------------------------------

  @override
  String get addBackLabel => 'Add a back';
  @override
  String get alreadyDuplexLabel => 'Already double-sided';
  @override
  String applyAllLabel(int total) => 'Apply to all $total copies';
  @override
  String get applyAllSemantics => 'Apply to all copies';
  @override
  String applyAllShort(int total) => 'All $total';
  @override
  String get backPickerNoneCaption => 'single-sided';
  @override
  String get backPickerNoneLabel => 'None';
  @override
  String backPickerTitle(String name) => 'On the back of $name';

  // --- Forging ------------------------------------------------------------

  @override
  String blendDetail(
    String model,
    Scale scale,
    int percent, {
    int? done,
    int? total,
  }) {
    final base = '$model, ${scale.label} · illustration $percent%';
    if (done == null || total == null) return base;
    final current = total == 0 ? 0 : (done + 1).clamp(0, total);
    return '$base · $current / $total';
  }

  @override
  String busyWithLabel(String frontName) => 'on the back of $frontName';
  @override
  String cacheHitsDetail(int cacheHits) => '$cacheHits from the cache';

  // --- Printings panel ----------------------------------------------------

  @override
  String get categoryApplied => 'Already applied';
  @override
  String get categoryAppliedNote => 'to the other copies';
  @override
  String get categoryDesigns => 'Custom designs';
  @override
  String get categoryLoading => 'loading…';
  @override
  String get categoryPrintings => 'Printings';
  @override
  String get categoryThisCopy => 'This copy';
  @override
  String categoryToggleLabel(String title, {required bool collapsed}) =>
      '${collapsed ? 'Expand' : 'Collapse'} $title';
  @override
  String get changeBackLabel => 'Change the back';
  @override
  String? changedArtworksLabel(int n) => switch (n) {
    <= 0 => null,
    1 => '1 artwork changed: the decklist has been updated.',
    _ => '$n artworks changed: the decklist has been updated.',
  };
  @override
  String colorPresetLabel(ColorPreset preset) => switch (preset) {
    ColorPreset.neutral => 'Neutral',
    ColorPreset.bright => 'Bright',
    ColorPreset.vivid => 'Vivid',
    ColorPreset.custom => 'Custom',
  };
  @override
  String copiesCount(int n) => _copies(n);
  @override
  String get copyDecklistShortLabel => 'Copy the decklist';
  @override
  String get copyNavPrefix => 'Copy ';
  @override
  String copyNavSuffix(int total) => ' of $total';
  @override
  String get copyNextLabel => 'Next copy';
  @override
  String get copyPrevLabel => 'Previous copy';
  @override
  String copyTileLabel(String name, int index) => '$name, copy ${index + 1}';
  @override
  String get counterCards => 'cards';
  @override
  String get counterImages => 'images';

  // --- Cropping a custom design -------------------------------------------

  @override
  String cropBackDrop(String cardName) => 'Drop the back of $cardName';
  @override
  String cropBackNote(String code) =>
      'Optional. Without a custom back, the second face stays the one of '
      '$code.';
  @override
  String get cropBackTab => 'Back';
  @override
  String get cropCancelLabel => 'Cancel';
  @override
  String cropConfirmLabel(int n) => n > 0 ? 'Save and apply to $n' : 'Save';
  @override
  String get cropDragHint =>
      'Drag the image inside the frame. Solid line: the cut. Dotted line: '
      'the safe area.';
  @override
  String cropFileLine(String fileName, int width, int height) =>
      '$fileName · $width × $height · '
      '${width > height
          ? 'landscape'
          : width < height
          ? 'portrait'
          : 'square'}';
  @override
  String get cropFrontTab => 'Front';
  @override
  String get cropMobileHint => 'Pinch to zoom · drag to move';
  @override
  String get cropNameLabel => 'Name in My designs';
  @override
  String get cropPickFile => 'Choose a file…';
  @override
  String cropStatus(
    CropFrame frame, {
    required bool upscale,
    CardFormat format = CardFormat.magic,
  }) {
    final ratio = _ratio(format);
    final r = frame.rect;
    final px = '${r.width} × ${r.height} px';
    if (frame.isSmall) {
      final rec = frame.recommended;
      return 'Small image: $px, about ${frame.ppi} ppi. Recommended: '
          '${rec.width} × ${rec.height} px (300 ppi) or more. '
          '${upscale ? 'The upscale makes up for it in part; you can still use it.' : 'Without upscale on mobile, it will print blurry.'}';
    }
    if (!frame.needsCrop) {
      return 'Already at $ratio, ${frame.ppi} ppi: nothing to crop.';
    }
    final what = frame.image.width > frame.image.height
        ? 'Landscape cropped'
        : 'Cropped';
    return '$what to $ratio: $px usable, about ${frame.ppi} ppi.'
        '${upscale ? ' The ×2 upscale will do the rest.' : ''}';
  }

  @override
  String get cropTitle => 'Crop the image';
  @override
  String get cropUseLabel => 'Use';
  @override
  String get cropZoomLabel => 'Zoom';

  // --- Decklist copy, custom designs --------------------------------------

  @override
  String get decklistCopiedLabel => 'Decklist copied';
  @override
  String get decklistCopiedToast =>
      'Decklist copied — paste it into Moxfield, Archidekt…';
  @override
  String deleteDesignBody(
    Design design, {
    required int usage,
    required String code,
    GameCopy copy = GameCopy.magic,
  }) {
    const scope = 'The image will be removed from My designs for every deck.';
    if (usage == 0) return scope;
    return 'It is used by ${_copies(usage)} of ${design.cardName} in this '
        'deck. They will go back to the ${copy.source} printing $code. $scope';
  }

  @override
  String deleteDesignTitle(String name) => 'Delete “$name”?';
  @override
  String designCountTooltip(int n) => n == 1
      ? '1 custom design for this card — open it to see it'
      : '$n custom designs for this card — open it to see them';
  @override
  String get designDeleteLabel => 'Delete';
  @override
  String designNameErrorLabel(DesignNameError error) => switch (error) {
    DesignNameError.empty => 'Give the design a name.',
    DesignNameError.bracket => 'The name can’t contain square brackets.',
    DesignNameError.taken => 'This name is already taken in My designs.',
  };
  @override
  String designNoticeLabel(DesignNotice notice) => switch (notice) {
    DesignNotice.unreadable => 'Unreadable image: choose a PNG or JPEG file.',
    DesignNotice.saveFailed => 'Couldn’t save the image to My designs.',
  };
  @override
  String get designRenameLabel => 'Rename';
  @override
  String get designReplaceLabel => 'Replace the image…';
  @override
  String designUsageLabel(int copies) =>
      copies == 0 ? 'Not in this deck' : 'In this deck · ×$copies';
  @override
  String get designsCardsGroup => 'Card images';
  @override
  String get designsCloseLabel => 'Close';
  @override
  String get designsEmptyText =>
      'Open a card in the Preview and choose “Import an image”. Imported '
      'images stay here for all your decks.';
  @override
  String get designsEmptyTitle => 'No design yet';
  @override
  String get designsFooterNote =>
      'Imported images stay here for all your decks.';
  @override
  String designsForCardLabel(int n, String cardName) => switch (n) {
    0 => 'No design for $cardName',
    1 => '1 design for $cardName',
    _ => '$n designs for $cardName',
  };
  @override
  String get designsLabel => 'My designs';
  @override
  String designsPrintingsMeta(int designs, int printings) => designs == 0
      ? printingsMeta(printings)
      : '$designs ${designs == 1 ? 'design' : 'designs'} · '
            '${printingsMeta(printings)}';
  @override
  String get designsTitle => 'My designs';
  @override
  String dfcFlipLabel({required bool flipped}) =>
      flipped ? 'Show the front' : 'Show the back';

  // --- Done ---------------------------------------------------------------

  @override
  String get doneEditDecklistLabel => 'Edit the decklist';
  @override
  String doneFileDetail({required int cards, required int bytes}) =>
      ' · ${_cards(cards)} · ${formatBytes(bytes)}';
  @override
  String doneSheetCaption(int page, PdfDocumentKind kind) => switch (kind) {
    PdfDocumentKind.single => 'p. $page',
    PdfDocumentKind.duplex => 'double-sided · p. $page',
    PdfDocumentKind.simplex => 'front · p. $page',
  };
  @override
  String get doneStatusLabel => 'Done';
  @override
  String downloadDetail(int done, int total, int cacheHits) =>
      '$done / $total images ($cacheHits from the cache)';
  @override
  String downloadDoneDetail(int total) => '$total / $total images';
  @override
  String get dropOnPanelHint =>
      'PNG or JPEG · cropped at the next step if needed';
  @override
  String dropOnPanelLabel(String cardName) =>
      'Drop the image: it becomes a printing of $cardName';
  @override
  String dropOnTileLabel(String cardName) => 'Drop for $cardName';
  @override
  String get estimatingLabel => 'Estimating…';

  // --- Card language fallbacks --------------------------------------------

  @override
  String fallbackPanelNote(String code, CardLanguage language) =>
      '$code doesn’t exist ${cardLanguageIn(language)}: the card stays in '
      'English. Printings marked ${language.tag} exist '
      '${cardLanguageIn(language)}.';
  @override
  String get fallbackReason => 'This printing only exists in English.';
  @override
  String fallbackReasonWith(String? alternative, CardLanguage language) =>
      alternative == null
      ? fallbackReason
      : '$fallbackReason · $alternative exists ${cardLanguageIn(language)}.';
  @override
  String fallbackTooltip(CardLanguage language, String code) =>
      'No ${cardLanguageAdjective(language)} printing for $code — the card '
      'stays in English.';
  @override
  String fallbacksHint(CardLanguage language) =>
      'Open a card to choose a printing that exists '
      '${cardLanguageIn(language)}.';
  @override
  String fallbacksLabel(int n) =>
      n == 1 ? '1 left in English' : '$n left in English';
  @override
  String get fallbacksTitle => 'Left in English';

  // --- Filters ------------------------------------------------------------

  @override
  String filterArtistLabel({required bool illustrator}) =>
      illustrator ? 'Illustrator' : 'Artist';
  @override
  String get filterClearAllLabel => 'Clear all';
  @override
  String get filterClearLabel => 'Remove this filter';
  @override
  String filterCount(int shown, int total, {required bool filtered}) {
    String n(int x) => x == 1 ? '$x printing' : '$x printings';
    return filtered ? '${n(shown)} of $total' : n(total);
  }

  @override
  String get filterFullArtLabel => 'Full art';

  /// [kind] is the French word the filter bar passes (`extension`,
  /// `artiste`, `illustrateur`).
  @override
  String filterSearchHint(String kind) => switch (kind) {
    'extension' => 'Search for a set',
    'illustrateur' => 'Search for an illustrator',
    _ => 'Search for an artist',
  };
  @override
  String filterSetActive(String code) => 'Set: ${code.toUpperCase()}';
  @override
  String get filterSetLabel => 'Set';
  @override
  String get filtersEmptyAction => 'Remove the filters';
  @override
  String filtersEmptyBody(String name, int active) => active > 1
      ? 'No printing of $name matches these $active filters.'
      : 'No printing of $name matches this filter.';
  @override
  String get filtersEmptyTitle => 'No printing matches';

  // --- MPC Autofill (FT-138) ----------------------------------------------

  @override
  String get mpcTitle => 'MPC Autofill';
  @override
  String get mpcSubtitle => 'community art, high resolution';
  @override
  String get mpcSource => 'Community images, via MPC Autofill';
  @override
  String get mpcReminder =>
      'Already high resolution: these images aren’t upscaled.';
  @override
  String get mpcSearching => 'Searching the catalog…';
  @override
  String get mpcSearchingMeta => 'searching…';
  @override
  String get mpcResolutionLabel => 'Minimum resolution';
  @override
  String mpcResolutionActive(int dpi) => 'Resolution: ${mpcDpi(dpi)} and up';
  @override
  String mpcResolutionOption(int dpi) => '${mpcDpi(dpi)} and up';
  @override
  String get mpcCreatorLabel => 'Creator';
  @override
  String get mpcCreatorSearch => 'Search creators';
  @override
  String get mpcNoAlteredLabel => 'No altered art';
  @override
  String get mpcNoAlteredTip =>
      'Leaves out images tagged “Custom Art”. Many images have no tag.';
  @override
  String get mpcAlteredChip => 'Altered art';
  @override
  String mpcSortLabel(MpcSort sort) =>
      'Sort: ${mpcSortOption(sort).toLowerCase()}';
  @override
  String mpcSortOption(MpcSort sort) => switch (sort) {
    MpcSort.catalog => 'Catalog',
    MpcSort.resolution => 'Resolution',
    MpcSort.creator => 'Creator',
  };
  @override
  String mpcNumber(int n) =>
      '$n'.replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');
  @override
  String mpcCount(int shown, int total, {required bool filtered}) {
    final images = total == 1 ? 'image' : 'images';
    return filtered
        ? '${mpcNumber(shown)} of ${mpcNumber(total)} $images'
        : '${mpcNumber(total)} $images';
  }

  @override
  String mpcDpi(int dpi) => '${mpcNumber(dpi)} dpi';
  @override
  String get mpcMoreLabel => 'Show more';
  @override
  String mpcMoreCount(int shown, int total) =>
      '${mpcNumber(shown)} of ${mpcNumber(total)}';
  @override
  String get mpcEmptyTitle => 'No image for this card';
  @override
  String mpcEmptyBody(String card) =>
      'The community catalog has nothing for $card.';
  @override
  String get mpcFilteredTitle => 'No matching image';
  @override
  String mpcFilteredBody(String card) =>
      'No image of $card matches these filters.';
  @override
  String get mpcFilteredAction => 'Clear filters';
  @override
  String get mpcUnavailableTitle => 'Catalog unavailable';
  @override
  String get mpcUnavailableBody =>
      'MPC Autofill isn’t responding right now. Printings and your designs '
      'are still available; the card keeps its art.';
  @override
  String get mpcRefusedBody =>
      'MPC Autofill is refusing requests for now. The app won’t send any more '
      'until you reopen it. Printings and your designs are still available; '
      'the card keeps its art.';
  @override
  String mpcUnavailableHere(int n) => n == 1
      ? "1 MPC Autofill art isn't available here: the card's printing is used "
            'instead.'
      : "$n MPC Autofill arts aren't available here: the card's printing is "
            'used instead.';
  @override
  String get mpcImageMissing => 'Image not downloaded';
  @override
  String get mpcRetry => 'Try again';
  @override
  String get mpcZoomImage => 'Image: MPC Autofill';
  @override
  String get mpcZoomSemanticLabel => 'Enlarge — doesn’t apply the image';
  @override
  String get mpcZoomPrevLabel => 'Previous image';
  @override
  String get mpcZoomNextLabel => 'Next image';
  @override
  String get mpcZoomUseLabel => 'Use this image';
  @override
  String get mpcZoomReturnLabel => 'Back to images';
  @override
  String get mpcZoomStep => 'change image';
  @override
  String mpcZoomCount(int i, int n) => 'image $i / $n';
  @override
  String mpcZoomResolution(int dpi) => '$mpcZoomImage · ${mpcDpi(dpi)}';

  /// A8: decimal point, KB/MB/GB, normal space.
  @override
  String failureTitle(ForgeFailure failure) => switch (failure) {
    SourceUnreachable(:final source) => 'Can’t reach $source',
    NoCardRecognized() => 'No card recognized',
    MpcImageFailed() => 'MPC Autofill image not downloaded',
    OutputWriteFailed() => 'Couldn’t write the file',
  };

  @override
  String failureBody(
    ForgeFailure failure, {
    GameCopy copy = GameCopy.magic,
  }) => switch (failure) {
    SourceUnreachable(:final host, :final attempts, :final timeoutSeconds) =>
      '$host didn’t answer after $attempts attempts ($timeoutSeconds s '
          'timeout). Check your network connection, then try again.',
    NoCardRecognized(:final lineCount) =>
      '${lineCount == 1 ? 'The only line read doesn’t' : 'None of the $lineCount lines read'} '
          'match the expected format'
          '${copy == GameCopy.magic ? ' “1 Card name (SET) 123”' : ', for example ${copy.lineExample}'}'
          '. Nothing was sent to ${copy.source}.',
    MpcImageFailed(:final card, :final creator) =>
      'The image for $card ($creator) isn’t available right now. Images '
          'already received are kept. Try again later or pick another art.',
    OutputWriteFailed(:final path, :final reason) =>
      'The file $path could not be written: $reason.',
  };

  @override
  String formatBytes(int bytes) {
    if (bytes < 1000000000) return '${(bytes / 1000000).round()} MB';
    return '${(bytes / 1000000000).toStringAsFixed(1)} GB';
  }

  @override
  String? frameLabel(Printing p) => frameLabelOf(
    frameEffects: p.frameEffects,
    borderColor: p.borderColor,
    promo: p.promo,
    fullArt: p.fullArt,
  );
  @override
  String? frameLabelOf({
    required List<String> frameEffects,
    required String? borderColor,
    required bool promo,
    bool fullArt = false,
  }) {
    if (frameEffects.contains('inverted')) return 'Inverted frame';
    if (frameEffects.contains('extendedart')) return 'Extended art';
    if (borderColor == 'borderless') return 'Borderless';
    if (frameEffects.contains('enchanted')) return 'Enchanted';
    if (frameEffects.contains('epic')) return 'Epic';
    if (frameEffects.contains('iconic')) return 'Iconic';
    if (fullArt) return filterFullArtLabel;
    if (promo) return 'Promo';
    return null;
  }

  // --- Importing an image -------------------------------------------------

  @override
  String get importDesignHint => 'PNG or JPEG, or drop it here';
  @override
  String get importDesignLabel => 'Import an image';
  @override
  String get importFilesHint => 'PNG or JPEG';
  @override
  String get importFilesLabel => 'Files';
  @override
  String get importFromPhotos => 'Photo library';
  @override
  String get importPhotosHint => 'A photo or a saved image';
  @override
  String inputDisplayName(DecklistInput input) => switch (input) {
    FileDecklist(:final name) => name,
    PastedDecklist() => 'Pasted decklist',
    NoDecklist() => '',
  };
  @override
  String keepPrintingLabel(String code) => 'Keep $code';
  @override
  String languageAppliedMessage(PreviewUndo undo) {
    final inLabel = undo.language == null
        ? 'in ${undo.name}'
        : cardLanguageIn(undo.language!);
    final rest = undo.fallbacks == 0
        ? ''
        : ', ${fallbacksLabel(undo.fallbacks)}';
    return '${undo.name} applied: ${_cards(undo.qty)} $inLabel$rest';
  }

  @override
  String get languageSelectorLabel => 'Language';
  @override
  String get languagesFailed => 'Languages unavailable';
  @override
  String get languagesLoading => 'Loading…';
  @override
  String get languagesRetryLabel => 'Retry';
  @override
  String get lowResChip => 'Low res';
  @override
  String lowResMobileInset(CardLanguage language, String code) =>
      '${cardLanguageAdjective(language)} image of $code in low resolution. '
      'Without upscale on mobile, it will print blurry.';
  @override
  String get lowResMobileLabel => 'Low res';
  @override
  String get lowResShort => 'low res';
  @override
  String lowResTooltip(CardLanguage language) =>
      '${cardLanguageAdjective(language)} image in low resolution — the '
      'upscale makes up for it in part.';
  @override
  String missingDesignBarText(String name) =>
      '“$name” is no longer in My designs.';
  @override
  String get missingDesignImportLabel => 'Import the image…';
  @override
  String get missingDesignTitle => 'Missing image';
  @override
  String missingDesignsCount(int n) =>
      n == 1 ? '1 missing image' : '$n missing images';
  @override
  String missingDesignsLabel(
    int n, {
    required String code,
    GameCopy copy = GameCopy.magic,
  }) => n == 1
      ? '1 missing image — Forge will use $code'
      : '$n missing images — Forge will use ${copy.source}';
  @override
  String modifiedLabel(int count) => switch (count) {
    0 => '',
    1 => '1 card changed',
    _ => '$count cards changed',
  };
  @override
  String get noBackLabel => 'None — single-sided';
  @override
  String get notFoundNote => 'missing from the PDF';
  @override
  String get notInLanguageChip => 'EN only';
  @override
  String get onlyLanguageSuffix => '· only language';
  @override
  String parseDetail(int lineCount, int cardCount) =>
      '$lineCount ${lineCount == 1 ? 'line' : 'lines'}, ${_cards(cardCount)}';
  @override
  String pdfDetail(int done, int total) => 'PDF · $done / $total images';
  @override
  String get persoLabel => 'Custom';
  @override
  String get preferredLanguageLabel => 'Preferred language';
  @override
  String get preferredLanguageSuffix => '· preferred';
  @override
  String get previewPreferredLanguage => 'Preferred language';
  @override
  String previewPrintColorsDetail(PrintSettings print) {
    final c = print.colorCorrection;
    return '${colorPresetLabel(print.colorPreset)} · '
        '${_signed(c.midtones)} · ${_signed(c.vibrance)}%';
  }

  @override
  String get previewPrintColorsFooter => 'Thumbnails in print colors';
  @override
  String get previewPrintColorsLabel => 'Print colors';
  @override
  String get printInEnglishLabel => 'Print in English';
  @override
  String printLanguagesCaption(String code) => 'Languages of $code';
  @override
  String printingsMeta(int count) =>
      count == 1 ? '$count printing' : '$count printings';
  @override
  String get printingsRetry => 'Retry';
  @override
  String get printingsUnavailableBody =>
      'Check the connection. The card keeps its current printing.';
  @override
  String get printingsUnavailableTitle => 'Printings unavailable';
  @override
  String remainingLabel(Duration? remaining) {
    if (remaining == null) return estimatingLabel;
    if (remaining < const Duration(minutes: 1)) return 'less than a minute';
    final minutes = (remaining.inSeconds / 60).round();
    if (minutes < 60) return 'about $minutes min';
    final m = (minutes % 60).toString().padLeft(2, '0');
    return 'about ${minutes ~/ 60} h $m';
  }

  @override
  String resolveDetail(int uniqueCount, int batchIndex, int batchCount) =>
      '$uniqueCount unique cards, batch $batchIndex/$batchCount';
  @override
  String resolvedDetail(int found, int notFound) {
    final base = '$found found';
    if (notFound == 0) return base;
    return '$base, $notFound not found';
  }

  @override
  String revealLabel(TargetPlatform platform, {bool isWeb = false}) => isWeb
      ? webRevealLabel
      : platform == TargetPlatform.windows
      ? 'Show in Explorer'
      : 'Show in Finder';
  @override
  String get seeLabel => 'See';
  @override
  String sheetFillText(SheetFill f) {
    final sheets = f.sheets == 1
        ? '1 ${f.paper} sheet'
        : '${f.sheets} ${f.paper} sheets';
    final free = f.free == 1 ? '1 free slot' : '${f.free} free slots';
    final where = f.sheets == 1 ? '' : ' on the last one';
    return '${_cards(f.cards)}, $sheets of ${f.perSheet} slots: $free$where. '
        'Add ${_cards(f.free)} to fill it.';
  }

  @override
  String sheetsLabel(int n) => n == 1 ? '$n sheet' : '$n sheets';
  @override
  String stepTitle(ForgeStep step, {GameCopy copy = GameCopy.magic}) =>
      switch (step) {
        ForgeStep.parse => 'Reading the decklist',
        ForgeStep.resolve => copy.resolveStep,
        ForgeStep.download => 'Downloading',
        ForgeStep.upscale => 'Upscale',
        ForgeStep.pdf => 'Laying out the PDF',
      };

  // --- Tokens -------------------------------------------------------------

  @override
  String get tokenCheckAllLabel => 'Check all';
  @override
  String tokenCountSuffix(int count) => switch (count) {
    0 => '',
    _ => ' · ${_tokens(count)}',
  };
  @override
  String tokenDetectedMeta(int detected, int printed) =>
      '$detected detected · $printed to print';
  @override
  String get tokenDetecting => 'Detecting…';
  @override
  String get tokenHintExample => '2 Treasure (TAFR) 15';
  @override
  String get tokenHintLead =>
      'Add your own tokens to the decklist under a line ';
  @override
  String get tokenHintMiddle => ', for example ';

  /// The decklist parser reads `// Tokens` as well as `// Jetons`.
  @override
  String get tokenHintSection => '// Tokens';
  @override
  String get tokenHintTail => '. Tokens stay in English.';
  @override
  String? tokenKindLabel(CardKind kind) => switch (kind) {
    CardKind.card || CardKind.token => null,
    CardKind.emblem => 'Emblem',
    CardKind.dungeon => 'Dungeon',
    CardKind.helper => 'Helper',
  };
  @override
  String tokenModeLabel(TokenMode mode) => switch (mode) {
    TokenMode.single => 'Single-sided',
    TokenMode.duplex => 'Double-sided',
  };
  @override
  String tokenSectionMeta({
    required int tokens,
    required int pairs,
    required bool duplex,
  }) {
    final base = _tokens(tokens);
    if (!duplex || pairs == 0) return base;
    return '$base · ${pairs == 1 ? '1 double-sided card' : '$pairs double-sided cards'}';
  }

  @override
  String get tokenSectionTitle => 'Tokens';
  @override
  String get tokenUncheckAllLabel => 'Uncheck all';

  // --- Undo banner --------------------------------------------------------

  @override
  String get undoLabel => 'Undo';

  // FT-140 : recherche d'une carte à l'accueil.
  @override
  String get cardSearchHint => 'Search a card';
  @override
  String get cardSearchLabel => 'Search a card to add';
  @override
  String get cardSearchLoading => 'Searching…';
  @override
  String cardInDeckLabel(int copies) => 'in deck · $copies';
  @override
  String get cardSearchBrowse => 'browse';
  @override
  String get cardSearchAdd => 'add';
  @override
  String get cardSearchClose => 'close';
  @override
  String get enterKeyLabel => 'Enter';
  @override
  String get escapeKeyLabel => 'Esc';
  @override
  String get cardSearchEmptyTitle => 'No card matches';
  @override
  String cardSearchEmptyDetail(String game, String query) =>
      'No $game card starts with “$query”. Check the spelling.';
  @override
  String get cardSearchFailedTitle => 'Search unavailable';
  @override
  String get cardSearchFailedDetail =>
      'Check your connection. You can still type or paste the card in the '
      'list.';
  @override
  String cardSearchAnnouncement(int cards, String current) =>
      '$cards ${cards > 1 ? 'cards' : 'card'}. $current';
  @override
  String cardAddedMessage(
    String card, {
    required bool added,
    required int copies,
  }) => added ? '$card added' : '$card: $copies copies';
  @override
  String undoMessage(PreviewUndo undo) => switch (undo.kind) {
    PreviewUndoKind.merged => 'Groups merged: ${undo.qty} × ${undo.code}',
    PreviewUndoKind.designImported =>
      '${undo.name} applied to ${_copies(undo.qty)} · added to My designs',
    PreviewUndoKind.designApplied =>
      '${undo.name} applied to ${_copies(undo.qty)}',
    PreviewUndoKind.languageApplied => languageAppliedMessage(undo),
    PreviewUndoKind.appliedToAll =>
      '${undo.code} applied to all ${undo.qty} copies of ${undo.name}',
    PreviewUndoKind.removed => '${undo.name} removed from the deck',
  };

  // --- FT-134 : copies and removal in the panel ---------------------------

  @override
  String get copiesStepperLabel => 'Copies';
  @override
  String copiesStepperSemantics(int count) => 'Copies: $count';
  @override
  String get addCopyLabel => 'Add a copy';
  @override
  String get removeCopyLabel => 'Remove a copy';
  @override
  String get removeFromDeckLabel => 'Remove from deck';
  @override
  String get removeFromDeckOnlyCard => 'It’s the only card in the deck';
  @override
  String get sidesToPrintLabel => 'Sides to print';
  static String _sides(TwoSidedPrint value) => switch (value) {
    TwoSidedPrint.front => 'front',
    TwoSidedPrint.back => 'back',
    TwoSidedPrint.both => 'both',
  };
  @override
  String sidesPerSetting(TwoSidedPrint deck) => 'Per setting (${_sides(deck)})';
  @override
  String sidesPerSettingShort(TwoSidedPrint deck) =>
      'Setting (${_sides(deck)})';
  @override
  String get sidesPerSettingShortest => 'Setting';
  @override
  String sidesScope(int copies) =>
      copies > 1 ? 'for this copy' : 'for this card';
  @override
  String sidesScopeSentence(int copies) =>
      copies > 1 ? 'Applies to this copy.' : 'Applies to this card.';
  @override
  String sidesSemantics(TwoSidedPrint? value, TwoSidedPrint deck, int copies) =>
      '$sidesToPrintLabel: '
      '${value == null ? sidesPerSetting(deck) : _sides(value)}, '
      '${sidesScope(copies)}';
  @override
  String sidesCount(TwoSidedPrint value, int count) => switch (value) {
    TwoSidedPrint.front => '$count front',
    TwoSidedPrint.back => '$count back',
    TwoSidedPrint.both => '$count both sides',
  };
  @override
  String sidesMark(TwoSidedPrint value) => switch (value) {
    TwoSidedPrint.front => 'Front only',
    TwoSidedPrint.back => 'Back only',
    TwoSidedPrint.both => 'Both sides',
  };
  @override
  String sheetCountLabel(int cards, int sheets) =>
      '${_cards(cards)} · ${sheets == 1 ? '1 sheet' : '$sheets sheets'}';
  @override
  String freeSlotsLabel(int free) =>
      free == 1 ? '1 free slot' : '$free free slots';
  @override
  String previewFooterCount(SheetFill fill) =>
      '${sheetCountLabel(fill.cards, fill.sheets)} · ${freeSlotsLabel(fill.free)}';
  @override
  String mobilePreviewSheetSubtitle(
    SheetFill fill, {
    CardLanguage language = CardLanguage.en,
    LanguageProgress? progress,
  }) {
    final lang = progress != null
        ? ' · ${cardLanguageLabel(progress.language)} '
              '${progress.done} / ${progress.total}'
        : language == CardLanguage.en
        ? ''
        : ' · ${language.tag}';
    return '${sheetCountLabel(fill.cards, fill.sheets)}$lang';
  }

  @override
  String mobilePreviewFreeFooter(int free, {int fallbacks = 0}) {
    final base = freeSlotsLabel(free);
    return fallbacks == 0 ? base : '$base · ${fallbacksLabel(fallbacks)}';
  }

  @override
  String get unknownFrameTooltip => 'Unrecognized frame: full upscale';
  @override
  String unrecognizedNote(int line) => 'line $line · ignored';
  @override
  String upscaleRunDetail(Scale scale, {int? blendPercent}) =>
      blendPercent == null
      ? scale.label
      : '${scale.label} · illustration $blendPercent%';
  @override
  String upscaleSkippedLead(UpscaleSkipReason reason) => switch (reason) {
    UpscaleSkipReason.failed =>
      'the upscale engine failed, the PDF contains the raw images ',
    UpscaleSkipReason.notInstalled =>
      'Upscale engine unavailable, the PDF contains the raw images ',
    UpscaleSkipReason.skippedByUser =>
      'Upscale turned off in the settings, the PDF contains the raw images ',
  };
  @override
  String warningsSummary({
    required int unrecognized,
    required int notFound,
    int freeSlots = 0,
    int mpcArts = 0,
  }) {
    final parts = <String>[
      if (unrecognized == 1) '1 line not recognized',
      if (unrecognized > 1) '$unrecognized lines not recognized',
      if (notFound == 1) '1 card not found',
      if (notFound > 1) '$notFound cards not found',
      if (mpcArts == 1) '1 MPC Autofill art unavailable',
      if (mpcArts > 1) '$mpcArts MPC Autofill arts unavailable',
      if (freeSlots == 1) '1 free slot',
      if (freeSlots > 1) '$freeSlots free slots',
    ];
    return parts.join(', ');
  }

  @override
  String get webRevealLabel => 'Download';

  // --- Zoom ---------------------------------------------------------------

  @override
  String get zoomBackLabel => 'Back';
  @override
  String zoomCardCount(int i, int n) => 'card $i / $n';
  @override
  String get zoomChangeLabel => 'Change printing';
  @override
  String get zoomEscapeCard => 'close';
  @override
  String get zoomEscapeKey => 'Esc';
  @override
  String get zoomEscapePrinting => 'close, without applying anything';
  @override
  String get zoomFailedLabel => 'HD image unavailable — thumbnail shown';
  @override
  String get zoomFrontLabel => 'Front';
  @override
  String get zoomHighRes => 'High-resolution image';
  @override
  String zoomIllustration(String artist) => 'Illustration: $artist';
  @override
  String get zoomLoadingLabel => 'Loading the HD image…';
  @override
  String get zoomLowRes => 'Low-resolution image';
  @override
  String zoomNextLabel({required bool printings}) =>
      printings ? 'Next printing' : 'Next card';
  @override
  String zoomOtherFace({required bool backShown, required String name}) =>
      backShown ? 'Front: $name' : 'Back: $name';
  @override
  String zoomPersoPrinting(String design) => '$persoLabel · $design';
  @override
  String zoomPrevLabel({required bool printings}) =>
      printings ? 'Previous printing' : 'Previous card';
  @override
  String zoomPrintingCount(int i, int n) => 'printing $i / $n';
  @override
  String get zoomPrintingSemanticLabel =>
      'Enlarge — doesn’t apply the printing';
  @override
  String get zoomReturnLabel => 'Back to printings';
  @override
  String get zoomSelectedLabel => 'Selected';
  @override
  String get zoomSemanticLabel => 'Enlarge';
  @override
  String get zoomStepCard => 'change card';
  @override
  String get zoomStepPrinting => 'change printing';
  @override
  String get zoomUseLabel => 'Use this printing';

  // --- Phone --------------------------------------------------------------

  @override
  String get copyShortLabel => 'Copy';
  @override
  String get downloadPdfLabel => 'Download the PDF';
  @override
  String get downloadPdfsLabel => 'Download the PDFs';
  @override
  String ignoredCardLabel(String name) => '$name — card ignored';
  @override
  String languageFieldLabel(
    CardLanguage language, {
    bool only = false,
    bool preferred = false,
  }) => only
      ? '${cardLanguageLabel(language)} (only language)'
      : preferred
      ? '${cardLanguageLabel(language)} (preferred)'
      : cardLanguageLabel(language);
  @override
  String get mobileCopyHint => 'tap a copy to choose it';
  @override
  String mobileCopyNav(int index, int total) => 'Copy $index / $total';
  @override
  String mobileDeckTitle(DecklistInput input) => switch (input) {
    FileDecklist(:final name) =>
      name.contains('.') ? name.substring(0, name.lastIndexOf('.')) : name,
    _ => 'Deck proxies',
  };
  @override
  String mobilePreviewFooter(int modified, {int fallbacks = 0}) {
    final base = modified == 0
        ? 'Tap a card to change its artwork'
        : modifiedLabel(modified);
    return fallbacks == 0 ? base : '$base · ${fallbacksLabel(fallbacks)}';
  }

  @override
  String mobilePreviewSubtitle(
    int unique,
    int total, {
    CardLanguage language = CardLanguage.en,
    LanguageProgress? progress,
    int tokens = 0,
  }) {
    final lang = progress != null
        ? ' · ${cardLanguageLabel(progress.language)} '
              '${progress.done} / ${progress.total}'
        : language == CardLanguage.en
        ? ''
        : ' · ${language.tag}';
    return '${_cards(unique)} · ${_copies(total)}$lang'
        '${tokenCountSuffix(tokens)}';
  }

  @override
  String get mobileRunningHelp => 'Keep the app open until the forge ends.';
  @override
  String get mobileTokenHintLead =>
      'Tokens stay in English. Add your own to the decklist under a line ';
  @override
  String get newDecklistLabel => 'New decklist';
  @override
  String pageLabel(PrintPlan plan, int index) {
    final duplex = plan.duplexPageCount;
    final sheet = index < duplex
        ? index ~/ 2 + 1
        : duplex ~/ 2 + (index - duplex) + 1;
    final side = plan.pages[index].side == PageSide.back ? 'Back' : 'Front';
    return '$side $sheet';
  }

  @override
  String get previewTitle => 'Card preview';
  @override
  String get printingsFailedMeta => 'Printings unavailable';
  @override
  String get printingsLoadingMeta => 'Loading the printings…';
  @override
  String get sharePdfLabel => 'Share the PDF';
  @override
  String get sharePdfsLabel => 'Share the PDFs';
  @override
  String get sheetFillSectionTitle => 'Last sheet not full';
  @override
  String get unrecognizedSectionTitle => 'Lines not recognized';
  @override
  String get warningsLabel => 'Warnings';

  // --- Web ----------------------------------------------------------------

  @override
  String get webDecklistTitle => 'Decklist';
  @override
  String webDownloadPdfLabel(int pdfs) =>
      pdfs > 1 ? 'Download the PDFs' : 'Download the PDF';
  @override
  String get webOpenInTabLabel => 'Open in a tab';
  @override
  String get webPrintReminderLead => 'Print at ';
  @override
  String get webPrintReminderStrong => '100%';
  @override
  String webPrintReminderTail(Duplex duplex) {
    final edge = switch (duplex) {
      Duplex.off => '',
      Duplex.longEdge => '; double-sided on the long edge',
      Duplex.shortEdge => '; double-sided on the short edge',
    };
    return ', without scaling$edge. First print? Print the calibration sheet '
        'first (Settings).';
  }

  @override
  String get webRunNote =>
      'Keep this tab open: everything happens in your browser.';
  @override
  String get cancelLabel => 'Cancel';
  @override
  String get retryLabel => 'Retry';
}
