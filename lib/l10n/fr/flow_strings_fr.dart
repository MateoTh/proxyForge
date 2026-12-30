// FT-130 : le français du lot flow délègue au code français déplacé tel
// quel (I1).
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

import 'package:flutter/foundation.dart';

import '../flow_strings.dart';
import 'formats_fr.dart' as f0;
import 'token_print_formats_fr.dart' as f4;
import 'mobile_formats_fr.dart' as f1;
import 'deck_transfer_formats_fr.dart' as f2;
import 'web_formats_fr.dart' as f3;

mixin FlowStringsFr implements FlowStrings {
  @override
  String cardLanguageLabel(CardLanguage language) => language.label;
  @override
  String cardLanguageAdjective(CardLanguage language) => language.adjective;
  @override
  String cardLanguageIn(CardLanguage language) => language.inLabel;
  @override
  String languageProgressLabel(CardLanguage language, int done, int total) =>
      f0.languageProgressLabel(language, done, total);
  @override
  String preferredLanguageHint(CardLanguage language) =>
      f0.preferredLanguageHint(language);
  @override
  String get upscaleSkippedTitle => 'Upscale ignoré';
  @override
  String get noOtherPrintingsTooltip => "Pas d'autres impressions connues";
  @override
  String get previewBackLabel => 'Retour';
  @override
  String languageSelectorTooltip(CardLanguage language, String? suffix) =>
      '${f0.languageSelectorLabel} : ${language.label}'
      '${suffix == null ? '' : ' $suffix'}';

  @override
  String get addBackLabel => f0.addBackLabel;
  @override
  String get alreadyDuplexLabel => f0.alreadyDuplexLabel;
  @override
  String applyAllLabel(int total) => f0.applyAllLabel(total);
  @override
  String get applyAllSemantics => f0.applyAllSemantics;
  @override
  String applyAllShort(int total) => f0.applyAllShort(total);
  @override
  String get backPickerNoneCaption => f0.backPickerNoneCaption;
  @override
  String get backPickerNoneLabel => f0.backPickerNoneLabel;
  @override
  String backPickerTitle(String name) => f0.backPickerTitle(name);
  @override
  String blendDetail(
    String model,
    Scale scale,
    int percent, {
    int? done,
    int? total,
  }) => f0.blendDetail(model, scale, percent, done: done, total: total);
  @override
  String busyWithLabel(String frontName) => f0.busyWithLabel(frontName);
  @override
  String cacheHitsDetail(int cacheHits) => f0.cacheHitsDetail(cacheHits);
  @override
  String get categoryApplied => f0.categoryApplied;
  @override
  String get categoryAppliedNote => f0.categoryAppliedNote;
  @override
  String get categoryDesigns => f0.categoryDesigns;
  @override
  String get categoryLoading => f0.categoryLoading;
  @override
  String get categoryPrintings => f0.categoryPrintings;
  @override
  String get categoryThisCopy => f0.categoryThisCopy;
  @override
  String categoryToggleLabel(String title, {required bool collapsed}) =>
      f0.categoryToggleLabel(title, collapsed: collapsed);
  @override
  String get changeBackLabel => f0.changeBackLabel;
  @override
  String? changedArtworksLabel(int n) => f0.changedArtworksLabel(n);
  @override
  String colorPresetLabel(ColorPreset preset) => f0.colorPresetLabel(preset);
  @override
  String copiesCount(int n) => f0.copiesCount(n);
  @override
  String get copyDecklistShortLabel => f0.copyDecklistShortLabel;
  @override
  String get copyNavPrefix => f0.copyNavPrefix;
  @override
  String copyNavSuffix(int total) => f0.copyNavSuffix(total);
  @override
  String get copyNextLabel => f0.copyNextLabel;
  @override
  String get copyPrevLabel => f0.copyPrevLabel;
  @override
  String copyTileLabel(String name, int index) => f0.copyTileLabel(name, index);
  @override
  String get counterCards => f0.counterCards;
  @override
  String get counterImages => f0.counterImages;
  @override
  String cropBackDrop(String cardName) => f0.cropBackDrop(cardName);
  @override
  String cropBackNote(String code) => f0.cropBackNote(code);
  @override
  String get cropBackTab => f0.cropBackTab;
  @override
  String get cropCancelLabel => f0.cropCancelLabel;
  @override
  String cropConfirmLabel(int n) => f0.cropConfirmLabel(n);
  @override
  String get cropDragHint => f0.cropDragHint;
  @override
  String cropFileLine(String fileName, int width, int height) =>
      f0.cropFileLine(fileName, width, height);
  @override
  String get cropFrontTab => f0.cropFrontTab;
  @override
  String get cropMobileHint => f0.cropMobileHint;
  @override
  String get cropNameLabel => f0.cropNameLabel;
  @override
  String get cropPickFile => f0.cropPickFile;
  @override
  String cropStatus(
    CropFrame frame, {
    required bool upscale,
    CardFormat format = CardFormat.magic,
  }) => f0.cropStatus(frame, upscale: upscale, format: format);
  @override
  String get cropTitle => f0.cropTitle;
  @override
  String get cropUseLabel => f0.cropUseLabel;
  @override
  String get cropZoomLabel => f0.cropZoomLabel;
  @override
  String get decklistCopiedLabel => f0.decklistCopiedLabel;
  @override
  String get decklistCopiedToast => f0.decklistCopiedToast;
  @override
  String deleteDesignBody(
    Design design, {
    required int usage,
    required String code,
    GameCopy copy = GameCopy.magic,
  }) => f0.deleteDesignBody(design, usage: usage, code: code, copy: copy);
  @override
  String deleteDesignTitle(String name) => f0.deleteDesignTitle(name);
  @override
  String designCountTooltip(int n) => f0.designCountTooltip(n);
  @override
  String get designDeleteLabel => f0.designDeleteLabel;
  @override
  String designNameErrorLabel(DesignNameError error) =>
      f0.designNameErrorLabel(error);
  @override
  String designNoticeLabel(DesignNotice notice) => f0.designNoticeLabel(notice);
  @override
  String get designRenameLabel => f0.designRenameLabel;
  @override
  String get designReplaceLabel => f0.designReplaceLabel;
  @override
  String designUsageLabel(int copies) => f0.designUsageLabel(copies);
  @override
  String get designsCardsGroup => f0.designsCardsGroup;
  @override
  String get designsCloseLabel => f0.designsCloseLabel;
  @override
  String get designsEmptyText => f0.designsEmptyText;
  @override
  String get designsEmptyTitle => f0.designsEmptyTitle;
  @override
  String get designsFooterNote => f0.designsFooterNote;
  @override
  String designsForCardLabel(int n, String cardName) =>
      f0.designsForCardLabel(n, cardName);
  @override
  String get designsLabel => f0.designsLabel;
  @override
  String designsPrintingsMeta(int designs, int printings) =>
      f0.designsPrintingsMeta(designs, printings);
  @override
  String get designsTitle => f0.designsTitle;
  @override
  String dfcFlipLabel({required bool flipped}) =>
      f0.dfcFlipLabel(flipped: flipped);
  @override
  String get doneEditDecklistLabel => f0.doneEditDecklistLabel;
  @override
  String doneFileDetail({required int cards, required int bytes}) =>
      f0.doneFileDetail(cards: cards, bytes: bytes);
  @override
  String doneSheetCaption(int page, PdfDocumentKind kind) =>
      f0.doneSheetCaption(page, kind);
  @override
  String get doneStatusLabel => f0.doneStatusLabel;
  @override
  String downloadDetail(int done, int total, int cacheHits) =>
      f0.downloadDetail(done, total, cacheHits);
  @override
  String downloadDoneDetail(int total) => f0.downloadDoneDetail(total);
  @override
  String get dropOnPanelHint => f0.dropOnPanelHint;
  @override
  String dropOnPanelLabel(String cardName) => f0.dropOnPanelLabel(cardName);
  @override
  String dropOnTileLabel(String cardName) => f0.dropOnTileLabel(cardName);
  @override
  String get estimatingLabel => f0.estimatingLabel;
  @override
  String fallbackPanelNote(String code, CardLanguage language) =>
      f0.fallbackPanelNote(code, language);
  @override
  String get fallbackReason => f0.fallbackReason;
  @override
  String fallbackReasonWith(String? alternative, CardLanguage language) =>
      f0.fallbackReasonWith(alternative, language);
  @override
  String fallbackTooltip(CardLanguage language, String code) =>
      f0.fallbackTooltip(language, code);
  @override
  String fallbacksHint(CardLanguage language) => f0.fallbacksHint(language);
  @override
  String fallbacksLabel(int n) => f0.fallbacksLabel(n);
  @override
  String get fallbacksTitle => f0.fallbacksTitle;
  @override
  String filterArtistLabel({required bool illustrator}) =>
      f0.filterArtistLabel(illustrator: illustrator);
  @override
  String get filterClearAllLabel => f0.filterClearAllLabel;
  @override
  String get filterClearLabel => f0.filterClearLabel;
  @override
  String filterCount(int shown, int total, {required bool filtered}) =>
      f0.filterCount(shown, total, filtered: filtered);
  @override
  String get filterFullArtLabel => f0.filterFullArtLabel;
  @override
  String filterSearchHint(String kind) => f0.filterSearchHint(kind);
  @override
  String filterSetActive(String code) => f0.filterSetActive(code);
  @override
  String get filterSetLabel => f0.filterSetLabel;
  @override
  String get filtersEmptyAction => f0.filtersEmptyAction;
  @override
  String filtersEmptyBody(String name, int active) =>
      f0.filtersEmptyBody(name, active);
  @override
  String get filtersEmptyTitle => f0.filtersEmptyTitle;

  // FT-138 : section « MPC Autofill ».
  @override
  String get mpcTitle => f0.mpcTitle;
  @override
  String get mpcSubtitle => f0.mpcSubtitle;
  @override
  String get mpcSource => f0.mpcSource;
  @override
  String get mpcReminder => f0.mpcReminder;
  @override
  String get mpcSearching => f0.mpcSearching;
  @override
  String get mpcSearchingMeta => f0.mpcSearchingMeta;
  @override
  String get mpcResolutionLabel => f0.mpcResolutionLabel;
  @override
  String mpcResolutionActive(int dpi) => f0.mpcResolutionActive(dpi);
  @override
  String mpcResolutionOption(int dpi) => f0.mpcResolutionOption(dpi);
  @override
  String get mpcCreatorLabel => f0.mpcCreatorLabel;
  @override
  String get mpcCreatorSearch => f0.mpcCreatorSearch;
  @override
  String get mpcNoAlteredLabel => f0.mpcNoAlteredLabel;
  @override
  String get mpcNoAlteredTip => f0.mpcNoAlteredTip;
  @override
  String get mpcAlteredChip => f0.mpcAlteredChip;
  @override
  String mpcSortLabel(MpcSort sort) => f0.mpcSortLabel(sort);
  @override
  String mpcSortOption(MpcSort sort) => f0.mpcSortOption(sort);
  @override
  String mpcNumber(int n) => f0.mpcNumber(n);
  @override
  String mpcCount(int shown, int total, {required bool filtered}) =>
      f0.mpcCount(shown, total, filtered: filtered);
  @override
  String mpcDpi(int dpi) => f0.mpcDpi(dpi);
  @override
  String get mpcMoreLabel => f0.mpcMoreLabel;
  @override
  String mpcMoreCount(int shown, int total) => f0.mpcMoreCount(shown, total);
  @override
  String get mpcEmptyTitle => f0.mpcEmptyTitle;
  @override
  String mpcEmptyBody(String card) => f0.mpcEmptyBody(card);
  @override
  String get mpcFilteredTitle => f0.mpcFilteredTitle;
  @override
  String mpcFilteredBody(String card) => f0.mpcFilteredBody(card);
  @override
  String get mpcFilteredAction => f0.mpcFilteredAction;
  @override
  String get mpcUnavailableTitle => f0.mpcUnavailableTitle;
  @override
  String get mpcUnavailableBody => f0.mpcUnavailableBody;
  @override
  String get mpcRefusedBody => f0.mpcRefusedBody;
  @override
  String mpcUnavailableHere(int n) => f0.mpcUnavailableHere(n);
  @override
  String get mpcImageMissing => f0.mpcImageMissing;
  @override
  String get mpcRetry => f0.mpcRetry;
  @override
  String get mpcZoomImage => f0.mpcZoomImage;
  @override
  String get mpcZoomSemanticLabel => f0.mpcZoomSemanticLabel;
  @override
  String get mpcZoomPrevLabel => f0.mpcZoomPrevLabel;
  @override
  String get mpcZoomNextLabel => f0.mpcZoomNextLabel;
  @override
  String get mpcZoomUseLabel => f0.mpcZoomUseLabel;
  @override
  String get mpcZoomReturnLabel => f0.mpcZoomReturnLabel;
  @override
  String get mpcZoomStep => f0.mpcZoomStep;
  @override
  String mpcZoomCount(int i, int n) => f0.mpcZoomCount(i, n);
  @override
  String mpcZoomResolution(int dpi) => f0.mpcZoomResolution(dpi);
  @override
  String formatBytes(int bytes) => f0.formatBytes(bytes);
  @override
  String failureTitle(ForgeFailure failure) => f0.failureTitle(failure);
  @override
  String failureBody(ForgeFailure failure, {GameCopy copy = GameCopy.magic}) =>
      f0.failureBody(failure, copy: copy);
  @override
  String? frameLabel(Printing p) => f0.frameLabel(p);
  @override
  String? frameLabelOf({
    required List<String> frameEffects,
    required String? borderColor,
    required bool promo,
    bool fullArt = false,
  }) => f0.frameLabelOf(
    frameEffects: frameEffects,
    borderColor: borderColor,
    promo: promo,
    fullArt: fullArt,
  );
  @override
  String get importDesignHint => f0.importDesignHint;
  @override
  String get importDesignLabel => f0.importDesignLabel;
  @override
  String get importFilesHint => f0.importFilesHint;
  @override
  String get importFilesLabel => f0.importFilesLabel;
  @override
  String get importFromPhotos => f0.importFromPhotos;
  @override
  String get importPhotosHint => f0.importPhotosHint;
  @override
  String inputDisplayName(DecklistInput input) => f0.inputDisplayName(input);
  @override
  String keepPrintingLabel(String code) => f0.keepPrintingLabel(code);
  @override
  String languageAppliedMessage(PreviewUndo undo) =>
      f0.languageAppliedMessage(undo);
  @override
  String get languageSelectorLabel => f0.languageSelectorLabel;
  @override
  String get languagesFailed => f0.languagesFailed;
  @override
  String get languagesLoading => f0.languagesLoading;
  @override
  String get languagesRetryLabel => f0.languagesRetryLabel;
  @override
  String get lowResChip => f0.lowResChip;
  @override
  String lowResMobileInset(CardLanguage language, String code) =>
      f0.lowResMobileInset(language, code);
  @override
  String get lowResMobileLabel => f0.lowResMobileLabel;
  @override
  String get lowResShort => f0.lowResShort;
  @override
  String lowResTooltip(CardLanguage language) => f0.lowResTooltip(language);
  @override
  String missingDesignBarText(String name) => f0.missingDesignBarText(name);
  @override
  String get missingDesignImportLabel => f0.missingDesignImportLabel;
  @override
  String get missingDesignTitle => f0.missingDesignTitle;
  @override
  String missingDesignsCount(int n) => f0.missingDesignsCount(n);
  @override
  String missingDesignsLabel(
    int n, {
    required String code,
    GameCopy copy = GameCopy.magic,
  }) => f0.missingDesignsLabel(n, code: code, copy: copy);
  @override
  String modifiedLabel(int count) => f0.modifiedLabel(count);
  @override
  String get noBackLabel => f0.noBackLabel;
  @override
  String get notFoundNote => f0.notFoundNote;
  @override
  String get notInLanguageChip => f0.notInLanguageChip;
  @override
  String get onlyLanguageSuffix => f0.onlyLanguageSuffix;
  @override
  String parseDetail(int lineCount, int cardCount) =>
      f0.parseDetail(lineCount, cardCount);
  @override
  String pdfDetail(int done, int total) => f0.pdfDetail(done, total);
  @override
  String get persoLabel => f0.persoLabel;
  @override
  String get preferredLanguageLabel => f0.preferredLanguageLabel;
  @override
  String get preferredLanguageSuffix => f0.preferredLanguageSuffix;
  @override
  String get previewPreferredLanguage => f0.previewPreferredLanguage;
  @override
  String previewPrintColorsDetail(PrintSettings print) =>
      f0.previewPrintColorsDetail(print);
  @override
  String get previewPrintColorsFooter => f0.previewPrintColorsFooter;
  @override
  String get previewPrintColorsLabel => f0.previewPrintColorsLabel;
  @override
  String get printInEnglishLabel => f0.printInEnglishLabel;
  @override
  String printLanguagesCaption(String code) => f0.printLanguagesCaption(code);
  @override
  String printingsMeta(int count) => f0.printingsMeta(count);
  @override
  String get printingsRetry => f0.printingsRetry;
  @override
  String get printingsUnavailableBody => f0.printingsUnavailableBody;
  @override
  String get printingsUnavailableTitle => f0.printingsUnavailableTitle;
  @override
  String remainingLabel(Duration? remaining) => f0.remainingLabel(remaining);
  @override
  String resolveDetail(int uniqueCount, int batchIndex, int batchCount) =>
      f0.resolveDetail(uniqueCount, batchIndex, batchCount);
  @override
  String resolvedDetail(int found, int notFound) =>
      f0.resolvedDetail(found, notFound);
  @override
  String revealLabel(TargetPlatform platform, {bool isWeb = false}) =>
      f0.revealLabel(platform, isWeb: isWeb);
  @override
  String get seeLabel => f0.seeLabel;
  @override
  String sheetFillText(SheetFill f) => f0.sheetFillText(f);
  @override
  String sheetsLabel(int n) => f0.sheetsLabel(n);
  @override
  String stepTitle(ForgeStep step, {GameCopy copy = GameCopy.magic}) =>
      f0.stepTitle(step, copy: copy);
  @override
  String get tokenCheckAllLabel => f0.tokenCheckAllLabel;
  @override
  String tokenCountSuffix(int count) => f0.tokenCountSuffix(count);
  @override
  String tokenDetectedMeta(int detected, int printed) =>
      f0.tokenDetectedMeta(detected, printed);
  @override
  String get tokenDetecting => f0.tokenDetecting;
  @override
  String get tokenHintExample => f0.tokenHintExample;
  @override
  String get tokenHintLead => f0.tokenHintLead;
  @override
  String get tokenHintMiddle => f0.tokenHintMiddle;
  @override
  String get tokenHintSection => f0.tokenHintSection;
  @override
  String get tokenHintTail => f0.tokenHintTail;
  @override
  String? tokenKindLabel(CardKind kind) => f0.tokenKindLabel(kind);
  @override
  String tokenModeLabel(TokenMode mode) => f0.tokenModeLabel(mode);
  @override
  String tokenSectionMeta({
    required int tokens,
    required int pairs,
    required bool duplex,
  }) => f0.tokenSectionMeta(tokens: tokens, pairs: pairs, duplex: duplex);
  @override
  String get tokenSectionTitle => f0.tokenSectionTitle;
  @override
  String get tokenUncheckAllLabel => f0.tokenUncheckAllLabel;
  @override
  String get undoLabel => f0.undoLabel;

  // FT-140 : recherche d'une carte à l'accueil.
  @override
  String get cardSearchHint => 'Chercher une carte';
  @override
  String get cardSearchLabel => 'Chercher une carte à ajouter';
  @override
  String get cardSearchLoading => 'Recherche…';
  @override
  String cardInDeckLabel(int copies) => 'dans le deck · $copies';
  @override
  String get cardSearchBrowse => 'parcourir';
  @override
  String get cardSearchAdd => 'ajouter';
  @override
  String get cardSearchClose => 'fermer';
  @override
  String get enterKeyLabel => 'Entrée';
  @override
  String get escapeKeyLabel => 'Échap';
  @override
  String get cardSearchEmptyTitle => 'Aucune carte ne correspond';
  @override
  String cardSearchEmptyDetail(String game, String query) =>
      'Aucune carte $game ne commence par « $query ». Vérifiez '
      "l'orthographe ; le nom peut être en anglais.";
  @override
  String get cardSearchFailedTitle => 'Recherche indisponible';
  @override
  String get cardSearchFailedDetail =>
      'Vérifiez la connexion. Vous pouvez toujours taper ou coller la carte '
      'dans la liste.';
  @override
  String cardSearchAnnouncement(int cards, String current) =>
      '$cards ${cards > 1 ? 'cartes' : 'carte'}. $current';
  @override
  String cardAddedMessage(
    String card, {
    required bool added,
    required int copies,
  }) => added ? '$card ajoutée' : '$card : $copies exemplaires';
  @override
  String undoMessage(PreviewUndo undo) => f0.undoMessage(undo);
  @override
  String get unknownFrameTooltip => f0.unknownFrameTooltip;
  @override
  String unrecognizedNote(int line) => f0.unrecognizedNote(line);
  @override
  String upscaleRunDetail(Scale scale, {int? blendPercent}) =>
      f0.upscaleRunDetail(scale, blendPercent: blendPercent);
  @override
  String upscaleSkippedLead(UpscaleSkipReason reason) =>
      f0.upscaleSkippedLead(reason);
  @override
  String warningsSummary({
    required int unrecognized,
    required int notFound,
    int freeSlots = 0,
    int mpcArts = 0,
  }) => f0.warningsSummary(
    unrecognized: unrecognized,
    notFound: notFound,
    freeSlots: freeSlots,
    mpcArts: mpcArts,
  );
  @override
  String get webRevealLabel => f0.webRevealLabel;
  @override
  String get zoomBackLabel => f0.zoomBackLabel;
  @override
  String zoomCardCount(int i, int n) => f0.zoomCardCount(i, n);
  @override
  String get zoomChangeLabel => f0.zoomChangeLabel;
  @override
  String get zoomEscapeCard => f0.zoomEscapeCard;
  @override
  String get zoomEscapeKey => f0.zoomEscapeKey;
  @override
  String get zoomEscapePrinting => f0.zoomEscapePrinting;
  @override
  String get zoomFailedLabel => f0.zoomFailedLabel;
  @override
  String get zoomFrontLabel => f0.zoomFrontLabel;
  @override
  String get zoomHighRes => f0.zoomHighRes;
  @override
  String zoomIllustration(String artist) => f0.zoomIllustration(artist);
  @override
  String get zoomLoadingLabel => f0.zoomLoadingLabel;
  @override
  String get zoomLowRes => f0.zoomLowRes;
  @override
  String zoomNextLabel({required bool printings}) =>
      f0.zoomNextLabel(printings: printings);
  @override
  String zoomOtherFace({required bool backShown, required String name}) =>
      f0.zoomOtherFace(backShown: backShown, name: name);
  @override
  String zoomPersoPrinting(String design) => f0.zoomPersoPrinting(design);
  @override
  String zoomPrevLabel({required bool printings}) =>
      f0.zoomPrevLabel(printings: printings);
  @override
  String zoomPrintingCount(int i, int n) => f0.zoomPrintingCount(i, n);
  @override
  String get zoomPrintingSemanticLabel => f0.zoomPrintingSemanticLabel;
  @override
  String get zoomReturnLabel => f0.zoomReturnLabel;
  @override
  String get zoomSelectedLabel => f0.zoomSelectedLabel;
  @override
  String get zoomSemanticLabel => f0.zoomSemanticLabel;
  @override
  String get zoomStepCard => f0.zoomStepCard;
  @override
  String get zoomStepPrinting => f0.zoomStepPrinting;
  @override
  String get zoomUseLabel => f0.zoomUseLabel;
  @override
  String get copyShortLabel => f1.copyShortLabel;
  @override
  String get downloadPdfLabel => f1.downloadPdfLabel;
  @override
  String get downloadPdfsLabel => f1.downloadPdfsLabel;
  @override
  String ignoredCardLabel(String name) => f1.ignoredCardLabel(name);
  @override
  String languageFieldLabel(
    CardLanguage language, {
    bool only = false,
    bool preferred = false,
  }) => f1.languageFieldLabel(language, only: only, preferred: preferred);
  @override
  String get mobileCopyHint => f1.mobileCopyHint;
  @override
  String mobileCopyNav(int index, int total) => f1.mobileCopyNav(index, total);
  @override
  String mobileDeckTitle(DecklistInput input) => f1.mobileDeckTitle(input);
  @override
  String mobilePreviewFooter(int modified, {int fallbacks = 0}) =>
      f1.mobilePreviewFooter(modified, fallbacks: fallbacks);
  @override
  String mobilePreviewSheetSubtitle(
    SheetFill fill, {
    CardLanguage language = CardLanguage.en,
    LanguageProgress? progress,
  }) => f1.mobilePreviewSheetSubtitle(
    fill,
    language: language,
    progress: progress,
  );
  @override
  String mobilePreviewFreeFooter(int free, {int fallbacks = 0}) =>
      f1.mobilePreviewFreeFooter(free, fallbacks: fallbacks);
  @override
  String get copiesStepperLabel => f0.copiesStepperLabel;
  @override
  String copiesStepperSemantics(int count) => f0.copiesStepperSemantics(count);
  @override
  String get addCopyLabel => f0.addCopyLabel;
  @override
  String get removeCopyLabel => f0.removeCopyLabel;
  @override
  String get removeFromDeckLabel => f0.removeFromDeckLabel;
  @override
  String get removeFromDeckOnlyCard => f0.removeFromDeckOnlyCard;
  @override
  String get sidesToPrintLabel => 'Côtés à imprimer';
  static String _sides(TwoSidedPrint value) => switch (value) {
    TwoSidedPrint.front => 'avant',
    TwoSidedPrint.back => 'arrière',
    TwoSidedPrint.both => 'les deux',
  };
  @override
  String sidesPerSetting(TwoSidedPrint deck) =>
      'Selon le réglage (${_sides(deck)})';
  @override
  String sidesPerSettingShort(TwoSidedPrint deck) =>
      'Réglage (${_sides(deck)})';
  @override
  String get sidesPerSettingShortest => 'Réglage';
  @override
  String sidesScope(int copies) =>
      copies > 1 ? 'pour cet exemplaire' : 'pour cette carte';
  @override
  String sidesScopeSentence(int copies) => 'Vaut ${sidesScope(copies)}.';
  @override
  String sidesSemantics(TwoSidedPrint? value, TwoSidedPrint deck, int copies) =>
      '$sidesToPrintLabel : '
      '${value == null ? sidesPerSetting(deck) : _sides(value)}, '
      '${sidesScope(copies)}';
  @override
  String sidesCount(TwoSidedPrint value, int count) => switch (value) {
    TwoSidedPrint.front => '$count avant',
    TwoSidedPrint.back => '$count arrière',
    TwoSidedPrint.both => '$count deux côtés',
  };
  @override
  String sidesMark(TwoSidedPrint value) => switch (value) {
    TwoSidedPrint.front => 'Avant seul',
    TwoSidedPrint.back => 'Arrière seul',
    TwoSidedPrint.both => 'Deux côtés',
  };
  @override
  String sheetCountLabel(int cards, int sheets) =>
      f0.sheetCountLabel(cards, sheets);
  @override
  String freeSlotsLabel(int free) => f0.freeSlotsLabel(free);
  @override
  String previewFooterCount(SheetFill fill) => f0.previewFooterCount(fill);
  @override
  String mobilePreviewSubtitle(
    int unique,
    int total, {
    CardLanguage language = CardLanguage.en,
    LanguageProgress? progress,
    int tokens = 0,
  }) => f1.mobilePreviewSubtitle(
    unique,
    total,
    language: language,
    progress: progress,
    tokens: tokens,
  );
  @override
  String get mobileRunningHelp => f1.mobileRunningHelp;
  @override
  String get mobileTokenHintLead => f1.mobileTokenHintLead;
  @override
  String get newDecklistLabel => f1.newDecklistLabel;
  @override
  String pageLabel(PrintPlan plan, int index) => f1.pageLabel(plan, index);
  @override
  String get previewTitle => f1.previewTitle;
  @override
  String get printingsFailedMeta => f1.printingsFailedMeta;
  @override
  String get printingsLoadingMeta => f1.printingsLoadingMeta;
  @override
  String get sharePdfLabel => f1.sharePdfLabel;
  @override
  String get sharePdfsLabel => f1.sharePdfsLabel;
  @override
  String get sheetFillSectionTitle => f1.sheetFillSectionTitle;
  @override
  String get unrecognizedSectionTitle => f1.unrecognizedSectionTitle;
  @override
  String get warningsLabel => f1.warningsLabel;
  @override
  String get conflictApplyAll => f2.conflictApplyAll;
  @override
  String get conflictCancel => f2.conflictCancel;
  @override
  String get conflictConfirm => f2.conflictConfirm;
  @override
  String conflictFooter(int n) => f2.conflictFooter(n);
  @override
  String get conflictKeepHint => f2.conflictKeepHint;
  @override
  String conflictKeepImpossible(String cardName) =>
      f2.conflictKeepImpossible(cardName);
  @override
  String get conflictKeepTitle => f2.conflictKeepTitle;
  @override
  String get conflictMine => f2.conflictMine;
  @override
  String conflictMineDetail(DateTime createdAt) =>
      f2.conflictMineDetail(createdAt);
  @override
  String get conflictNameBracket => f2.conflictNameBracket;
  @override
  String get conflictNameEmpty => f2.conflictNameEmpty;
  @override
  String conflictNameTaken(String name) => f2.conflictNameTaken(name);
  @override
  String get conflictNewNameLabel => f2.conflictNewNameLabel;
  @override
  String conflictRenameFollows(String name) => f2.conflictRenameFollows(name);
  @override
  String get conflictRenameHint => f2.conflictRenameHint;
  @override
  String get conflictRenameShort => f2.conflictRenameShort;
  @override
  String get conflictRenameTitle => f2.conflictRenameTitle;
  @override
  String conflictReplaceHint(String name) => f2.conflictReplaceHint(name);
  @override
  String get conflictReplaceShort => f2.conflictReplaceShort;
  @override
  String get conflictReplaceTitle => f2.conflictReplaceTitle;
  @override
  String get conflictTextMany => f2.conflictTextMany;
  @override
  String conflictTextOne(String name) => f2.conflictTextOne(name);
  @override
  String get conflictTheirs => f2.conflictTheirs;
  @override
  String conflictTitleMany(int n) => f2.conflictTitleMany(n);
  @override
  String get conflictTitleOne => f2.conflictTitleOne;
  @override
  String designsPersoCount(int n) => f2.designsPersoCount(n);
  @override
  String get exportCopyHint => f2.exportCopyHint;
  @override
  String get exportCopyTitle => f2.exportCopyTitle;
  @override
  String exportDoneText(DeckExportDone done, {required bool isWeb}) =>
      f2.exportDoneText(done, isWeb: isWeb);
  @override
  String get exportMenuLabel => f2.exportMenuLabel;
  @override
  String get exportMenuTooltip => f2.exportMenuTooltip;
  @override
  String exportRefusedText(List<String> names) => f2.exportRefusedText(names);
  @override
  String get exportRunningLabel => f2.exportRunningLabel;
  @override
  String get exportTextHint => f2.exportTextHint;
  @override
  String exportTextTitle({required bool isWeb}) =>
      f2.exportTextTitle(isWeb: isWeb);
  @override
  String exportZipHint(int designs) => f2.exportZipHint(designs);
  @override
  String exportZipTitle({required bool isWeb}) =>
      f2.exportZipTitle(isWeb: isWeb);
  @override
  String get importCancelLabel => f2.importCancelLabel;
  @override
  String importErrorMessage(DeckImportFailed failed, {required bool isWeb}) =>
      f2.importErrorMessage(failed, isWeb: isWeb);
  @override
  String importErrorTitle(DeckImportFailed failed) =>
      f2.importErrorTitle(failed);
  @override
  String importNoticeText(
    DeckImportNotice notice, {
    String? gameName,
    String? fromName,
  }) => f2.importNoticeText(notice, gameName: gameName, fromName: fromName);
  @override
  String get importReadingDetail => f2.importReadingDetail;
  @override
  String importReadingTitle(String fileName) => f2.importReadingTitle(fileName);
  @override
  String get nothingChanged => f2.nothingChanged;
  @override
  String removeDesignsLabel(int n) => f2.removeDesignsLabel(n);
  @override
  String get seeDesignsLabel => f2.seeDesignsLabel;
  @override
  String get webDecklistTitle => f3.webDecklistTitle;
  @override
  String webDownloadPdfLabel(int pdfs) => f3.webDownloadPdfLabel(pdfs);
  @override
  String get webOpenInTabLabel => f3.webOpenInTabLabel;
  @override
  String get webPrintReminderLead => f3.webPrintReminderLead;
  @override
  String get webPrintReminderStrong => f3.webPrintReminderStrong;
  @override
  String webPrintReminderTail(Duplex duplex) => f3.webPrintReminderTail(duplex);
  @override
  String get webRunNote => f3.webRunNote;
  @override
  String get cancelLabel => f4.cancelLabel;
  @override
  String get retryLabel => f4.retryLabel;
}
