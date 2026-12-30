// FT-130 : textes du lot flow (généré, puis relu).
import '../features/forge/domain/color_correction.dart';
import '../features/forge/domain/crop_frame.dart';
import '../features/forge/domain/design_library.dart';
import '../features/forge/domain/game/card_format.dart';
import '../features/forge/domain/models/card_language.dart';
import '../features/forge/domain/models/design.dart';
import '../features/forge/domain/models/forge_failure.dart';
import '../features/forge/domain/models/forge_settings.dart';
import '../features/forge/domain/models/pdf_document.dart';
import '../features/forge/domain/models/print_plan.dart';
import '../features/forge/domain/models/print_settings.dart';
import '../features/forge/domain/models/printing.dart';
import '../features/forge/domain/models/related_part.dart';
import '../features/forge/domain/mpc/mpc_filters.dart';
import '../features/forge/domain/pipeline/forge_event.dart';
import '../features/forge/presentation/cubit/forge_state.dart';
import '../features/forge/presentation/game_copy.dart';

import 'package:flutter/foundation.dart';

abstract interface class FlowStrings {
  /// Nom d'une langue des cartes (« Anglais »), son adjectif (« anglaise »)
  /// et « en anglais ».
  String cardLanguageLabel(CardLanguage language);
  String cardLanguageAdjective(CardLanguage language);
  String cardLanguageIn(CardLanguage language);

  /// « Français 34 / 83 » : la langue préférée en cours d'application.
  String languageProgressLabel(CardLanguage language, int done, int total);

  /// « (Français) » à côté de « Langue préférée ».
  String preferredLanguageHint(CardLanguage language);

  /// Titre de l'avertissement « Upscale ignoré » (Terminé, desktop).
  String get upscaleSkippedTitle;

  /// Bulle de la tuile sans autre impression.
  String get noOtherPrintingsTooltip;

  /// « Retour » de l'Aperçu desktop.
  String get previewBackLabel;

  /// Bulle du sélecteur « Langue » réduit : « Langue : Anglais · préférée ».
  String languageSelectorTooltip(CardLanguage language, String? suffix);

  String get addBackLabel;
  String get alreadyDuplexLabel;
  String applyAllLabel(int total);
  String get applyAllSemantics;
  String applyAllShort(int total);
  String get backPickerNoneCaption;
  String get backPickerNoneLabel;
  String backPickerTitle(String name);
  String blendDetail(
    String model,
    Scale scale,
    int percent, {
    int? done,
    int? total,
  });
  String busyWithLabel(String frontName);
  String cacheHitsDetail(int cacheHits);
  String get categoryApplied;
  String get categoryAppliedNote;
  String get categoryDesigns;
  String get categoryLoading;
  String get categoryPrintings;
  String get categoryThisCopy;
  String categoryToggleLabel(String title, {required bool collapsed});
  String get changeBackLabel;
  String? changedArtworksLabel(int n);
  String colorPresetLabel(ColorPreset preset);
  String copiesCount(int n);
  String get copyDecklistShortLabel;
  String get copyNavPrefix;
  String copyNavSuffix(int total);
  String get copyNextLabel;
  String get copyPrevLabel;
  String copyTileLabel(String name, int index);
  String get counterCards;
  String get counterImages;
  String cropBackDrop(String cardName);
  String cropBackNote(String code);
  String get cropBackTab;
  String get cropCancelLabel;
  String cropConfirmLabel(int n);
  String get cropDragHint;
  String cropFileLine(String fileName, int width, int height);
  String get cropFrontTab;
  String get cropMobileHint;
  String get cropNameLabel;
  String get cropPickFile;
  String cropStatus(
    CropFrame frame, {
    required bool upscale,
    CardFormat format = CardFormat.magic,
  });
  String get cropTitle;
  String get cropUseLabel;
  String get cropZoomLabel;
  String get decklistCopiedLabel;
  String get decklistCopiedToast;
  String deleteDesignBody(
    Design design, {
    required int usage,
    required String code,
    GameCopy copy = GameCopy.magic,
  });
  String deleteDesignTitle(String name);
  String designCountTooltip(int n);
  String get designDeleteLabel;
  String designNameErrorLabel(DesignNameError error);
  String designNoticeLabel(DesignNotice notice);
  String get designRenameLabel;
  String get designReplaceLabel;
  String designUsageLabel(int copies);
  String get designsCardsGroup;
  String get designsCloseLabel;
  String get designsEmptyText;
  String get designsEmptyTitle;
  String get designsFooterNote;
  String designsForCardLabel(int n, String cardName);
  String get designsLabel;
  String designsPrintingsMeta(int designs, int printings);
  String get designsTitle;
  String dfcFlipLabel({required bool flipped});
  String get doneEditDecklistLabel;
  String doneFileDetail({required int cards, required int bytes});
  String doneSheetCaption(int page, PdfDocumentKind kind);
  String get doneStatusLabel;
  String downloadDetail(int done, int total, int cacheHits);
  String downloadDoneDetail(int total);
  String get dropOnPanelHint;
  String dropOnPanelLabel(String cardName);
  String dropOnTileLabel(String cardName);
  String get estimatingLabel;
  String fallbackPanelNote(String code, CardLanguage language);
  String get fallbackReason;
  String fallbackReasonWith(String? alternative, CardLanguage language);
  String fallbackTooltip(CardLanguage language, String code);
  String fallbacksHint(CardLanguage language);
  String fallbacksLabel(int n);
  String get fallbacksTitle;
  String filterArtistLabel({required bool illustrator});
  String get filterClearAllLabel;
  String get filterClearLabel;
  String filterCount(int shown, int total, {required bool filtered});
  String get filterFullArtLabel;
  String filterSearchHint(String kind);
  String filterSetActive(String code);
  String get filterSetLabel;
  String get filtersEmptyAction;
  String filtersEmptyBody(String name, int active);
  String get filtersEmptyTitle;

  // FT-138 : section « MPC Autofill ».
  String get mpcTitle;
  String get mpcSubtitle;
  String get mpcSource;
  String get mpcReminder;
  String get mpcSearching;
  String get mpcSearchingMeta;
  String get mpcResolutionLabel;
  String mpcResolutionActive(int dpi);
  String mpcResolutionOption(int dpi);
  String get mpcCreatorLabel;
  String get mpcCreatorSearch;
  String get mpcNoAlteredLabel;
  String get mpcNoAlteredTip;
  String get mpcAlteredChip;
  String mpcSortLabel(MpcSort sort);
  String mpcSortOption(MpcSort sort);

  /// Un nombre, milliers séparés.
  String mpcNumber(int n);
  String mpcCount(int shown, int total, {required bool filtered});
  String mpcDpi(int dpi);
  String get mpcMoreLabel;
  String mpcMoreCount(int shown, int total);
  String get mpcEmptyTitle;
  String mpcEmptyBody(String card);
  String get mpcFilteredTitle;
  String mpcFilteredBody(String card);
  String get mpcFilteredAction;
  String get mpcUnavailableTitle;
  String get mpcUnavailableBody;
  String get mpcRefusedBody;
  String mpcUnavailableHere(int n);
  String get mpcImageMissing;
  String get mpcRetry;
  String get mpcZoomImage;
  String get mpcZoomSemanticLabel;
  String get mpcZoomPrevLabel;
  String get mpcZoomNextLabel;
  String get mpcZoomUseLabel;
  String get mpcZoomReturnLabel;
  String get mpcZoomStep;
  String mpcZoomCount(int i, int n);
  String mpcZoomResolution(int dpi);

  String formatBytes(int bytes);

  /// FT-130 L4 : titre et texte d'une erreur bloquante (carte d'erreur).
  String failureTitle(ForgeFailure failure);
  String failureBody(ForgeFailure failure, {GameCopy copy = GameCopy.magic});
  String? frameLabel(Printing p);
  String? frameLabelOf({
    required List<String> frameEffects,
    required String? borderColor,
    required bool promo,
    bool fullArt = false,
  });
  String get importDesignHint;
  String get importDesignLabel;
  String get importFilesHint;
  String get importFilesLabel;
  String get importFromPhotos;
  String get importPhotosHint;
  String inputDisplayName(DecklistInput input);
  String keepPrintingLabel(String code);
  String languageAppliedMessage(PreviewUndo undo);
  String get languageSelectorLabel;
  String get languagesFailed;
  String get languagesLoading;
  String get languagesRetryLabel;
  String get lowResChip;
  String lowResMobileInset(CardLanguage language, String code);
  String get lowResMobileLabel;
  String get lowResShort;
  String lowResTooltip(CardLanguage language);
  String missingDesignBarText(String name);
  String get missingDesignImportLabel;
  String get missingDesignTitle;
  String missingDesignsCount(int n);
  String missingDesignsLabel(
    int n, {
    required String code,
    GameCopy copy = GameCopy.magic,
  });
  String modifiedLabel(int count);

  // --- FT-134 : exemplaires et retrait dans le panneau -------------------

  /// « Exemplaires » devant le compteur du panneau et de la feuille.
  String get copiesStepperLabel;

  /// Lecteur d'écran du compteur : « Exemplaires : 4 ».
  String copiesStepperSemantics(int count);

  /// Lecteur d'écran du « + » et du « − ».
  String get addCopyLabel;
  String get removeCopyLabel;

  /// « Retirer du deck », et son infobulle quand c'est la seule carte.
  String get removeFromDeckLabel;
  String get removeFromDeckOnlyCard;

  // --- FT-139 : côtés à imprimer, carte par carte ------------------------

  /// « Côtés à imprimer » (les valeurs : `twoSidedLabel`).
  String get sidesToPrintLabel;

  /// « Selon le réglage (les deux) », « Réglage (les deux) », « Réglage ».
  String sidesPerSetting(TwoSidedPrint deck);
  String sidesPerSettingShort(TwoSidedPrint deck);
  String get sidesPerSettingShortest;

  /// « pour cette carte », « pour cet exemplaire » s'il y en a plusieurs ;
  /// téléphone : « Vaut pour cette carte. ».
  String sidesScope(int copies);
  String sidesScopeSentence(int copies);

  /// Lecteur d'écran et infobulle du menu : libellé, valeur et portée.
  String sidesSemantics(TwoSidedPrint? value, TwoSidedPrint deck, int copies);

  /// Légende d'un éventail mélangé : « 1 arrière ».
  String sidesCount(TwoSidedPrint value, int count);

  /// Repère de la tuile : « Avant seul », « Arrière seul », « Deux côtés ».
  String sidesMark(TwoSidedPrint value);

  /// « 22 cartes · 3 planches » (Q1).
  String sheetCountLabel(int cards, int sheets);

  /// « 5 emplacements libres », « 0 emplacement libre » (Q1).
  String freeSlotsLabel(int free);

  /// Pied desktop : « 22 cartes · 3 planches · 5 emplacements libres ».
  String previewFooterCount(SheetFill fill);

  /// Sous-titre de l'Aperçu sur téléphone : « 22 cartes · 3 planches »,
  /// puis la langue (« · FR ») ou l'avancement de sa recherche (FT-079).
  String mobilePreviewSheetSubtitle(
    SheetFill fill, {
    CardLanguage language = CardLanguage.en,
    LanguageProgress? progress,
  });

  /// Pied de l'Aperçu sur téléphone : « 5 emplacements libres », puis les
  /// cartes restées en anglais (FT-079).
  String mobilePreviewFreeFooter(int free, {int fallbacks = 0});
  String get noBackLabel;
  String get notFoundNote;
  String get notInLanguageChip;
  String get onlyLanguageSuffix;
  String parseDetail(int lineCount, int cardCount);
  String pdfDetail(int done, int total);
  String get persoLabel;
  String get preferredLanguageLabel;
  String get preferredLanguageSuffix;
  String get previewPreferredLanguage;
  String previewPrintColorsDetail(PrintSettings print);
  String get previewPrintColorsFooter;
  String get previewPrintColorsLabel;
  String get printInEnglishLabel;
  String printLanguagesCaption(String code);
  String printingsMeta(int count);
  String get printingsRetry;
  String get printingsUnavailableBody;
  String get printingsUnavailableTitle;
  String remainingLabel(Duration? remaining);
  String resolveDetail(int uniqueCount, int batchIndex, int batchCount);
  String resolvedDetail(int found, int notFound);
  String revealLabel(TargetPlatform platform, {bool isWeb = false});
  String get seeLabel;
  String sheetFillText(SheetFill f);
  String sheetsLabel(int n);
  String stepTitle(ForgeStep step, {GameCopy copy = GameCopy.magic});
  String get tokenCheckAllLabel;
  String tokenCountSuffix(int count);
  String tokenDetectedMeta(int detected, int printed);
  String get tokenDetecting;
  String get tokenHintExample;
  String get tokenHintLead;
  String get tokenHintMiddle;
  String get tokenHintSection;
  String get tokenHintTail;
  String? tokenKindLabel(CardKind kind);
  String tokenModeLabel(TokenMode mode);
  String tokenSectionMeta({
    required int tokens,
    required int pairs,
    required bool duplex,
  });
  String get tokenSectionTitle;
  String get tokenUncheckAllLabel;
  String get undoLabel;

  // FT-140 : recherche d'une carte à l'accueil.
  String get cardSearchHint;
  String get cardSearchLabel;
  String get cardSearchLoading;
  String cardInDeckLabel(int copies);
  String get cardSearchBrowse;
  String get cardSearchAdd;
  String get cardSearchClose;
  String get enterKeyLabel;
  String get escapeKeyLabel;
  String get cardSearchEmptyTitle;
  String cardSearchEmptyDetail(String game, String query);
  String get cardSearchFailedTitle;
  String get cardSearchFailedDetail;
  String cardSearchAnnouncement(int cards, String current);
  String cardAddedMessage(
    String card, {
    required bool added,
    required int copies,
  });
  String undoMessage(PreviewUndo undo);
  String get unknownFrameTooltip;
  String unrecognizedNote(int line);
  String upscaleRunDetail(Scale scale, {int? blendPercent});
  String upscaleSkippedLead(UpscaleSkipReason reason);
  String warningsSummary({
    required int unrecognized,
    required int notFound,
    int freeSlots = 0,
    int mpcArts = 0,
  });
  String get webRevealLabel;
  String get zoomBackLabel;
  String zoomCardCount(int i, int n);
  String get zoomChangeLabel;
  String get zoomEscapeCard;
  String get zoomEscapeKey;
  String get zoomEscapePrinting;
  String get zoomFailedLabel;
  String get zoomFrontLabel;
  String get zoomHighRes;
  String zoomIllustration(String artist);
  String get zoomLoadingLabel;
  String get zoomLowRes;
  String zoomNextLabel({required bool printings});
  String zoomOtherFace({required bool backShown, required String name});
  String zoomPersoPrinting(String design);
  String zoomPrevLabel({required bool printings});
  String zoomPrintingCount(int i, int n);
  String get zoomPrintingSemanticLabel;
  String get zoomReturnLabel;
  String get zoomSelectedLabel;
  String get zoomSemanticLabel;
  String get zoomStepCard;
  String get zoomStepPrinting;
  String get zoomUseLabel;
  String get copyShortLabel;
  String get downloadPdfLabel;
  String get downloadPdfsLabel;
  String ignoredCardLabel(String name);
  String languageFieldLabel(
    CardLanguage language, {
    bool only = false,
    bool preferred = false,
  });
  String get mobileCopyHint;
  String mobileCopyNav(int index, int total);
  String mobileDeckTitle(DecklistInput input);
  String mobilePreviewFooter(int modified, {int fallbacks = 0});
  String mobilePreviewSubtitle(
    int unique,
    int total, {
    CardLanguage language = CardLanguage.en,
    LanguageProgress? progress,
    int tokens = 0,
  });
  String get mobileRunningHelp;
  String get mobileTokenHintLead;
  String get newDecklistLabel;
  String pageLabel(PrintPlan plan, int index);
  String get previewTitle;
  String get printingsFailedMeta;
  String get printingsLoadingMeta;
  String get sharePdfLabel;
  String get sharePdfsLabel;
  String get sheetFillSectionTitle;
  String get unrecognizedSectionTitle;
  String get warningsLabel;
  String get conflictApplyAll;
  String get conflictCancel;
  String get conflictConfirm;
  String conflictFooter(int n);
  String get conflictKeepHint;
  String conflictKeepImpossible(String cardName);
  String get conflictKeepTitle;
  String get conflictMine;
  String conflictMineDetail(DateTime createdAt);
  String get conflictNameBracket;
  String get conflictNameEmpty;
  String conflictNameTaken(String name);
  String get conflictNewNameLabel;
  String conflictRenameFollows(String name);
  String get conflictRenameHint;
  String get conflictRenameShort;
  String get conflictRenameTitle;
  String conflictReplaceHint(String name);
  String get conflictReplaceShort;
  String get conflictReplaceTitle;
  String get conflictTextMany;
  String conflictTextOne(String name);
  String get conflictTheirs;
  String conflictTitleMany(int n);
  String get conflictTitleOne;
  String designsPersoCount(int n);
  String get exportCopyHint;
  String get exportCopyTitle;
  String exportDoneText(DeckExportDone done, {required bool isWeb});
  String get exportMenuLabel;
  String get exportMenuTooltip;
  String exportRefusedText(List<String> names);
  String get exportRunningLabel;
  String get exportTextHint;
  String exportTextTitle({required bool isWeb});
  String exportZipHint(int designs);
  String exportZipTitle({required bool isWeb});
  String get importCancelLabel;
  String importErrorMessage(DeckImportFailed failed, {required bool isWeb});
  String importErrorTitle(DeckImportFailed failed);
  String importNoticeText(
    DeckImportNotice notice, {
    String? gameName,
    String? fromName,
  });
  String get importReadingDetail;
  String importReadingTitle(String fileName);
  String get nothingChanged;
  String removeDesignsLabel(int n);
  String get seeDesignsLabel;
  String get webDecklistTitle;
  String webDownloadPdfLabel(int pdfs);
  String get webOpenInTabLabel;
  String get webPrintReminderLead;
  String get webPrintReminderStrong;
  String webPrintReminderTail(Duplex duplex);
  String get webRunNote;
  String get cancelLabel;
  String get retryLabel;
}
