import 'package:flutter/widgets.dart';

import '../domain/models/card_language.dart';
import '../domain/models/deck_entry.dart';
import '../domain/models/print_settings.dart' show TwoSidedPrint;
import 'cubit/forge_state.dart' show ArtCategory;

/// Clés stables pour les tests widget.
abstract final class ForgeKeys {
  static const decklistField = Key('forge.decklistField');
  static const forgeButton = Key('forge.forgeButton');
  static const cancelButton = Key('forge.cancelButton');
  static const settingsClose = Key('forge.settingsClose');
  static const settingsScrim = Key('forge.settingsScrim');
  static const previewButton = Key('forge.previewButton');

  // FT-092 — Repos desktop recomposé
  static const reposLeft = Key('forge.repos.left');

  // Écran En cours desktop (FT-096).
  static const runLeft = Key('forge.run.left');
  static const runCounter = Key('forge.run.counter');
  static const runBar = Key('forge.run.bar');
  static const runGrid = Key('forge.run.grid');
  static Key runStep(Object step) => Key('forge.run.step.$step');

  // Écran Terminé desktop (FT-097).
  static const newDecklist = Key('forge.done.newDecklist');
  static const copiedToast = Key('forge.done.copiedToast');
  // FT-098 : Aperçu desktop recomposé.
  static const previewBar = Key('forge.preview.bar');
  static const previewLanguage = Key('forge.preview.language');
  static const previewBack = Key('forge.preview.back');
  static const printingsPanel = Key('forge.printings.panel');
  static const printingsHeader = Key('forge.printings.header');
  static const printingsNote = Key('forge.printings.note');
  static const zoomColumn = Key('forge.zoom.column');
  static Key cardQty(CardKey key) => Key('forge.card.${key.value}.qty');
  static Key printingImage(CardKey key) =>
      Key('forge.printing.${key.value}.image');
  static const doneWarningsBar = Key('forge.done.warningsBar');
  static const doneWarningsPanel = Key('forge.done.warningsPanel');
  static const doneSlotImage = Key('forge.done.slot.image');
  static const doneSlotEmpty = Key('forge.done.slot.empty');
  static Key doneSheet(int index) => Key('forge.done.sheet.$index');
  static const dropZone = Key('forge.dropZone');
  static const scaleSegmented = Key('forge.scaleSegmented');
  static const decklistNotice = Key('forge.repos.decklistNotice');
  static const engineNotice = Key('forge.repos.engineNotice');
  static const upscaleOffNotice = Key('forge.repos.upscaleOffNotice');

  /// FT-109 : temps restant sur la ligne Upscale.
  static const stepEta = Key('forge.running.stepEta');
  static const sheet = Key('forge.sheet');
  static const sheetLabel = Key('forge.sheet.label');
  static const sheetLegend = Key('forge.sheet.legend');
  static const printingsClose = Key('forge.printingsClose');

  // FT-012
  static Key segment(Object value) => Key('forge.segment.$value');
  static const paperMenu = Key('forge.paperMenu');
  static const backImageButton = Key('forge.backImageButton');
  static const backImageClear = Key('forge.backImageClear');

  /// Primaire du Terminé à plusieurs PDF (C4) : révèle le dossier ; sur le
  /// web, télécharge tous les fichiers (QA EN-005).
  static const revealAll = Key('forge.revealAll');
  static const openPdf = Key('forge.openPdf');

  // FT-052
  static const copyDecklist = Key('forge.copyDecklist');

  // FT-054 — un « Ouvrir » par PDF quand le plan est scindé
  static Key openPdfAt(int index) => Key('forge.openPdf.$index');

  // FT-032 — Réglages v2
  /// FT-132 : ligne d'un groupe dans la liste des Réglages.
  static Key settingsGroup(Object group) => Key('forge.settings.group.$group');
  static const settingsGroupList = Key('forge.settings.groupList');
  static const settingsDetailTitle = Key('forge.settings.detailTitle');
  static const clearCacheButton = Key('forge.settings.clearCache');

  /// FT-132 R3 : ligne « Détail » des traits aux cartes (repliée) et
  /// légende du bloc déplié ; compteurs − / + de longueur et d'épaisseur.
  static const cardMarkDetail = Key('forge.settings.cardMarkDetail');
  static const cardMarkLengthMinus = Key('forge.settings.cardMarkLength.minus');
  static const cardMarkLengthPlus = Key('forge.settings.cardMarkLength.plus');
  static const cardMarkWidthMinus = Key('forge.settings.cardMarkWidth.minus');
  static const cardMarkWidthPlus = Key('forge.settings.cardMarkWidth.plus');
  static Key backPreset(Object preset) => Key('forge.back.$preset');
  static const backNone = Key('forge.back.none');

  // FT-043
  static const settingsSkipUpscale = Key('forge.settings.skipUpscale');

  // FT-057 — planche de calibrage
  static const calibrationButton = Key('forge.settings.calibration');

  // FT-060 — onglet Rendu, couleur d'impression
  static const colorMidtones = Key('forge.color.midtones');

  /// FT-063 : curseur « Upscale de l'illustration ».
  static const illustrationUpscale = Key('forge.illustration.upscale');
  static const colorVibrance = Key('forge.color.vibrance');
  static const colorSheetButton = Key('forge.color.sheet');
  static const previewPrintColors = Key('forge.preview.printColors');

  // FT-022 — section Jetons
  static const tokenCheckAll = Key('forge.tokens.checkAll');
  static const tokenUncheckAll = Key('forge.tokens.uncheckAll');
  static const backPickerClose = Key('forge.backPicker.close');
  static const backPickerNone = Key('forge.backPicker.none');

  /// Identifiant d'une tuile de jeton : recto + dos (`solo` sans dos).
  static String tokenTile(CardKey front, CardKey? back) =>
      '${front.value}.${back?.value ?? 'solo'}';

  // FT-065 — répartition des exemplaires
  static const undoButton = Key('forge.undo');

  // FT-122 : l'éventail et l'en-tête des exemplaires.
  static Key copyFan(String groupId) => Key('forge.copies.$groupId');
  static Key copyTile(String groupId, int index) =>
      Key('forge.copies.$groupId.$index');
  static Key copyFlip(String groupId, int index) =>
      Key('forge.copies.$groupId.$index.flip');
  static Key copyModified(String groupId) =>
      Key('forge.copies.$groupId.modified');

  /// FT-122 ; FT-128 : plus de contour de 300 ms, la clé ne sert qu'aux
  /// tests qui vérifient son absence.
  static Key copyFlash(String groupId) => Key('forge.copies.$groupId.flash');

  /// FT-128 (MA1) : image d'un exemplaire, dans son fondu, et l'image
  /// qu'elle remplace (présente le temps du fondu).
  static Key copyArt(String groupId, int index) =>
      Key('forge.copies.$groupId.$index.art');
  static Key copyArtPrevious(String groupId, int index) =>
      Key('forge.copies.$groupId.$index.art.previous');

  /// FT-128 (MA4) : contour d'accent d'un exemplaire, présent tant qu'il se
  /// voit.
  static Key copyOutline(String groupId, int index) =>
      Key('forge.copies.$groupId.$index.outline');

  /// FT-128 (MA2) : montée du panneau (desktop) ou de la feuille
  /// (téléphone), son fondu en moins de mouvement, et le voile.
  static const panelSlide = Key('forge.panel.slide');
  static const panelFade = Key('forge.panel.fade');
  static const panelScrim = Key('forge.panel.scrim');

  /// FT-128 (MA4) : glissement et fondu de la bande d'arts.
  static const stripSlide = Key('forge.strip.slide');
  static const stripFade = Key('forge.strip.fade');

  /// FT-128 (MA8) : montée, fondu et filet du bandeau « Annuler ».
  static const toastSlide = Key('forge.toast.slide');
  static const toastFade = Key('forge.toast.fade');
  static const undoFilet = Key('forge.undo.filet');

  /// FT-128 (MA11) : levée, ombre et appui d'une vignette de la bande.
  static Key tileLift(CardKey key) => Key('forge.tile.${key.value}.lift');
  static Key tileShadow(CardKey key) => Key('forge.tile.${key.value}.shadow');
  static Key tilePress(CardKey key) => Key('forge.tile.${key.value}.press');
  static Key copyDrop(String groupId, int index) =>
      Key('forge.copies.$groupId.$index.drop');
  static const copyPrev = Key('forge.copies.prev');
  static const copyNext = Key('forge.copies.next');
  static const applyAll = Key('forge.copies.applyAll');
  static Key applyAllOn(CardKey printing) =>
      Key('forge.copies.applyAll.${printing.value}');
  static const printingsSeparator = Key('forge.printings.separator');

  /// FT-123 : catégories du panneau.
  static const thisCopy = Key('forge.category.thisCopy');
  static Key category(ArtCategory c) => Key('forge.category.${c.name}');
  static Key categoryToggle(ArtCategory c) =>
      Key('forge.category.${c.name}.toggle');
  static Key appliedArt(int i) => Key('forge.category.applied.$i');

  /// FT-128 (MA3) : repli d'une catégorie — la boîte qui se réduit à la
  /// bande de 36, le fondu de ses vignettes, celui de la bande repliée et
  /// le chevron qui fait son demi-tour.
  static Key categoryFold(ArtCategory c) =>
      Key('forge.category.${c.name}.fold');
  static Key categoryTiles(ArtCategory c) =>
      Key('forge.category.${c.name}.tiles');
  static Key categoryStrip(ArtCategory c) =>
      Key('forge.category.${c.name}.strip');
  static Key categoryChevron(ArtCategory c) =>
      Key('forge.category.${c.name}.chevron');

  /// FT-124 : ligne de filtres.
  static const filterBar = Key('forge.filters');
  static const filterFullArt = Key('forge.filters.fullArt');
  static const filterSet = Key('forge.filters.set');
  static const filterArtist = Key('forge.filters.artist');
  static const filterSetClear = Key('forge.filters.set.clear');
  static const filterArtistClear = Key('forge.filters.artist.clear');
  static const filterClearAll = Key('forge.filters.clearAll');
  static const filterCount = Key('forge.filters.count');

  /// FT-138 : section « MPC Autofill » ; [mpcStrip] : la bande du panneau.
  static const mpcStrip = Key('forge.mpc.strip');
  static Key mpcTile(String id) => Key('forge.mpc.$id');
  static Key mpcZoom(String id) => Key('forge.mpc.$id.zoom');
  static const mpcMore = Key('forge.mpc.more');
  static const mpcRetry = Key('forge.mpc.retry');
  static const mpcFace = Key('forge.mpc.face');
  static const mpcResolution = Key('forge.mpc.resolution');
  static const mpcResolutionClear = Key('forge.mpc.resolution.clear');
  static const mpcCreator = Key('forge.mpc.creator');
  static const mpcCreatorClear = Key('forge.mpc.creator.clear');
  static const mpcNoAltered = Key('forge.mpc.noAltered');
  static const mpcSort = Key('forge.mpc.sort');
  static const mpcClearAll = Key('forge.mpc.clearAll');

  // FT-134 : « Exemplaires », compteur et « Retirer du deck » du panneau.
  static const copiesDivider = Key('forge.copies.divider');
  static const copiesStepper = Key('forge.copies.stepper');
  static const copiesMinus = Key('forge.copies.minus');
  static const copiesPlus = Key('forge.copies.plus');
  static const removeFromDeck = Key('forge.copies.removeFromDeck');

  // FT-139 : « Côtés à imprimer » (`null` : « Selon le réglage »).
  static const sidesDivider = Key('forge.sides.divider');
  static const sidesMenu = Key('forge.sides.menu');
  static Key sidesOption(TwoSidedPrint? value) =>
      Key('forge.sides.option.${value?.name ?? 'setting'}');
  static const previewFooterCount = Key('forge.preview.footerCount');
  static const filterList = Key('forge.filters.list');
  static const filterSearch = Key('forge.filters.search');
  static Key filterOption(String value) => Key('forge.filters.option.$value');
  static const filtersEmpty = Key('forge.filters.empty');
  static const filtersEmptyClear = Key('forge.filters.empty.clear');

  // FT-079 — langue des cartes
  static Key cardLanguage(CardKey key) => Key('forge.card.${key.value}.lang');
  static Key cardLowRes(CardKey key) => Key('forge.card.${key.value}.lowres');
  static const fallbacksButton = Key('forge.fallbacks.button');
  static Key fallbackRow(CardKey key) => Key('forge.fallbacks.${key.value}');
  static const undoSecondary = Key('forge.undo.secondary');
  static const languageMenu = Key('forge.settings.language');
  static Key languageOption(CardLanguage l) =>
      Key('forge.settings.language.${l.code}');

  // FT-130 — langue de l'app
  static const displayLanguageRow = Key('forge.settings.displayLanguage');

  // FT-080 — langue par carte
  static const languageSelector = Key('forge.printings.language');
  static const languageMenuPreferred = Key('forge.printings.language.pref');
  static Key languageMenuItem(CardLanguage l) =>
      Key('forge.printings.language.${l.code}');
  static const languagesRetry = Key('forge.printings.language.retry');
  static const languageNote = Key('forge.printings.language.note');
  static Key printingLanguage(CardKey key) =>
      Key('forge.printing.${key.value}.lang');
  static Key printingLowRes(CardKey key) =>
      Key('forge.printing.${key.value}.lowres');

  // FT-077 — Mes designs
  static const importDesign = Key('forge.designs.import');
  static Key designTile(String id) => Key('forge.designs.tile.$id');
  static const designsSeparator = Key('forge.designs.separator');
  static Key designCount(CardKey key) => Key('forge.card.${key.value}.designs');
  static Key cardDrop(CardKey key) => Key('forge.card.${key.value}.drop');
  static const printingsDrop = Key('forge.printings.drop');
  static const revertToScryfall = Key('forge.designs.revert');
  static const designsButton = Key('forge.designs.button');
  static Key designMenu(String id) => Key('forge.designs.menu.$id');
  static const cropName = Key('forge.crop.name');
  static const cropConfirm = Key('forge.crop.confirm');
  static const cropCancel = Key('forge.crop.cancel');
  static const cropBackPick = Key('forge.crop.backPick');

  // FT-099 — designs perso et jetons desktop
  static Key designImage(String id) => Key('forge.designs.tile.$id.image');
  static Key designRename(String id) => Key('forge.designs.$id.rename');
  static Key designReplace(String id) => Key('forge.designs.$id.replace');
  static Key designDelete(String id) => Key('forge.designs.$id.delete');
  static const designsClose = Key('forge.designs.close');
  static const cropZoomSlider = Key('forge.crop.zoom');
  static const missingDesignBar = Key('forge.missingDesign.bar');
  static const missingDesignImport = Key('forge.missingDesign.import');
  static const missingDesignKeep = Key('forge.missingDesign.keep');
  static const tokenSection = Key('forge.tokens');
  static const tokenHint = Key('forge.tokens.hint');
  static Key tokenQty(String tile) => Key('forge.token.$tile.qty');
  static Key tokenStepper(String tile) => Key('forge.token.$tile.stepper');
  static const backNoneFrame = Key('forge.backPicker.none.frame');

  /// FT-064 : badge ⧉ d'une tuile de l'Aperçu, qui montre le verso.
  static Key cardFlip(CardKey key) => Key('forge.card.${key.value}.flip');

  // FT-084 : voir une carte en grand.
  static Key cardZoom(CardKey key) => Key('forge.card.${key.value}.zoom');
  static Key printingZoom(CardKey key) =>
      Key('forge.printing.${key.value}.zoom');
  static const zoomView = Key('forge.zoom');
  static const zoomScrim = Key('forge.zoom.scrim');
  static const zoomClose = Key('forge.zoom.close');
  static const zoomPrev = Key('forge.zoom.prev');
  static const zoomNext = Key('forge.zoom.next');
  static const zoomChange = Key('forge.zoom.change');
  static const zoomUse = Key('forge.zoom.use');
  static const zoomReturn = Key('forge.zoom.return');
  static const zoomImage = Key('forge.zoom.image');

  /// FT-063 : badge ⓘ d'un cadre non reconnu.
  static Key cardFrameBadge(CardKey key) =>
      Key('forge.card.${key.value}.frame');
  static Key tokenCheckbox(String tile) => Key('forge.token.$tile.check');

  /// FT-125 : identifiant de l'éventail du jeton [groupId] (case, compteur).
  static String tokenFanTile(String groupId) => 'fan-$groupId';
  static Key tokenPlus(String tile) => Key('forge.token.$tile.plus');
  static Key tokenMinus(String tile) => Key('forge.token.$tile.minus');
  static Key tokenBackAction(String tile) => Key('forge.token.$tile.back');
  static Key tokenImage(String tile) => Key('forge.token.$tile.image');
  static Key tokenFlip(String tile) => Key('forge.token.$tile.flip');
  static Key tokenDrop(String tile) => Key('forge.token.$tile.drop');
  static Key tokenCodes(String tile) => Key('forge.token.$tile.codes');
  static Key tokenPerso(String tile) => Key('forge.token.$tile.perso');
  static Key backChoice(CardKey key) => Key('forge.backPicker.${key.value}');

  // FT-089 : accueil web.
  static const webAppBar = Key('forge.web.appBar');
  static const webSettings = Key('forge.web.settings');

  /// FT-129 : la marque de la barre, bouton « Revenir à l'accueil ».
  static const webHome = Key('forge.web.home');

  /// FT-110 : lien « Version Windows » de la barre web.
  static const webWindowsDownload = Key('forge.web.windowsDownload');
  static const webDropTarget = Key('forge.web.dropTarget');
  static const webTryExample = Key('forge.web.tryExample');
  static const webChooseFile = Key('forge.web.chooseFile');
  static const webExampleStrip = Key('forge.web.exampleStrip');
  static const webClearExample = Key('forge.web.clearExample');
  static const webCountLine = Key('forge.web.countLine');
  static const webSteps = Key('forge.web.steps');
  static const webMention = Key('forge.web.mention');

  // FT-105 : accueils web recomposés.
  static const webTitle = Key('forge.web.title');
  static const webStrokes = Key('forge.web.strokes');
  static const webSheet = Key('forge.web.sheet');
  static const webSheetSlug = Key('forge.web.sheetSlug');
  static Key webSheetCell(int i) => Key('forge.web.sheetCell.$i');
  static const webDecklistHeader = Key('forge.web.decklistHeader');

  // FT-140 : recherche d'une carte à l'accueil.
  static const cardSearchBox = Key('forge.cardSearch.box');
  static const cardSearchField = Key('forge.cardSearch.field');
  static const cardSearchClear = Key('forge.cardSearch.clear');
  static const cardSearchList = Key('forge.cardSearch.list');
  static const cardSearchPreview = Key('forge.cardSearch.preview');
  static Key cardSearchRow(int i) => Key('forge.cardSearch.row.$i');
  static const cardSearchSkeleton = Key('forge.cardSearch.skeleton');
  static const cardSearchRetry = Key('forge.cardSearch.retry');
  static const cardSearchUndo = Key('forge.cardSearch.undo');

  /// La ligne de la carte ajoutée, dans la decklist.
  static const decklistHighlight = Key('forge.decklistHighlight');

  // FT-106 : forge, résultat et réglages web.
  static const webRunNote = Key('forge.web.runNote');
  static const webOpenInTab = Key('forge.web.openInTab');
  static const webPrintReminder = Key('forge.web.printReminder');

  // FT-121 : deck complet en ZIP.
  static const exportMenu = Key('forge.export.menu');
  static const exportCopy = Key('forge.export.copy');
  static const exportText = Key('forge.export.text');
  static const exportZip = Key('forge.export.zip');
  static const exportDoneBar = Key('forge.export.doneBar');
  static const exportReveal = Key('forge.export.reveal');
  static const exportDismiss = Key('forge.export.dismiss');
  static const exportRefusedBar = Key('forge.export.refusedBar');
  static const exportRemoveDesigns = Key('forge.export.removeDesigns');
  static const importNoticeBar = Key('forge.import.noticeBar');
  static const importSeeDesigns = Key('forge.import.seeDesigns');
  static const importNoticeDismiss = Key('forge.import.noticeDismiss');
  static const importDropHover = Key('forge.import.dropHover');
  static const importReading = Key('forge.import.reading');
  static const importCancel = Key('forge.import.cancel');
  static const importError = Key('forge.import.error');
  static const conflictDialog = Key('forge.conflict.dialog');
  static const conflictConfirm = Key('forge.conflict.confirm');
  static const conflictCancel = Key('forge.conflict.cancel');
  static Key conflictName(String design) => Key('forge.conflict.name.$design');
  static Key conflictChoice(String design, String choice) =>
      Key('forge.conflict.choice.$design.$choice');
  static Key conflictApplyAll(String choice) =>
      Key('forge.conflict.applyAll.$choice');
}
