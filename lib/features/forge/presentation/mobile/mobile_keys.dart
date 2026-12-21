import 'package:flutter/widgets.dart';

import '../../domain/color_correction.dart';
import '../../domain/models/card_language.dart';
import '../../domain/models/deck_entry.dart';
import '../../domain/models/display_language.dart';
import '../../domain/models/print_settings.dart';
import '../cubit/forge_state.dart';
import 'widgets/mobile_import_sheet.dart' show ImportSource;

/// Clés stables des écrans mobiles (FT-044) pour les tests widget.
abstract final class MobileKeys {
  static const decklistField = Key('mobile.decklistField');
  static const pasteButton = Key('mobile.paste');
  static const clearButton = Key('mobile.clear');

  /// FT-108 : lignes non reconnues sous la carte (app).
  static const unrecognizedLine = Key('mobile.unrecognizedLine');
  static const runGrid = Key('mobile.runGrid');
  static const forgeButton = Key('mobile.forge');
  static const settingsButton = Key('mobile.settings');

  /// FT-070 : chevron retour vers l'Accueil (Repos, coquille Jetons).
  static const homeBack = Key('mobile.homeBack');
  static const rowOutput = Key('mobile.row.output');

  /// Repos web : ligne Recto-verso ; Réglages (FT-103) : ligne Dos de carte.
  static const rowBack = Key('mobile.row.back');
  static const cancelButton = Key('mobile.cancel');
  static const retryButton = Key('mobile.retry');
  static const editButton = Key('mobile.edit');

  // FT-045 — Aperçu
  static const backButton = Key('mobile.back');
  static const previewForgeButton = Key('mobile.preview.forge');
  static const modifiedBadge = Key('mobile.card.modified');
  static const sheet = Key('mobile.sheet');
  static const sheetScrim = Key('mobile.sheet.scrim');
  static const sheetClose = Key('mobile.sheet.close');
  static const sheetButton = Key('mobile.sheet.button');
  static const sheetRetry = Key('mobile.sheet.retry');

  static Key cardTile(CardKey key) => Key('mobile.card.${key.value}');

  // FT-126 — feuille du choix des arts, exemplaire par exemplaire
  static const sheetCopyLabel = Key('mobile.sheet.copyLabel');
  static const sheetCopies = Key('mobile.sheet.copies');

  // FT-134 : la ligne « Exemplaires » de la feuille (QB6, QB7).
  static const sheetCopiesStepperRow = Key('mobile.sheet.copiesStepperRow');
  static const sheetCopiesStepper = Key('mobile.sheet.copiesStepper');
  static const sheetCopiesMinus = Key('mobile.sheet.copiesMinus');
  static const sheetCopiesPlus = Key('mobile.sheet.copiesPlus');
  static const sheetRemoveFromDeck = Key('mobile.sheet.removeFromDeck');
  static Key sheetCopy(int index) => Key('mobile.sheet.copy.$index');
  static const sheetBody = Key('mobile.sheet.body');
  static const sheetThisCopy = Key('mobile.sheet.thisCopy');
  static Key sheetCategory(ArtCategory c) => Key('mobile.sheet.cat.${c.name}');
  static Key sheetApplied(int index) => Key('mobile.sheet.applied.$index');

  /// FT-128 (MA3) : repli vertical d'une catégorie — son contenu qui se
  /// réduit jusqu'à la ligne de titre, le fondu de ses vignettes, le
  /// chevron (quart de tour) et le fondu de la grille des impressions.
  static Key sheetCategoryBody(ArtCategory c) =>
      Key('mobile.sheet.cat.${c.name}.body');
  static Key sheetCategoryTiles(ArtCategory c) =>
      Key('mobile.sheet.cat.${c.name}.tiles');
  static Key sheetCategoryChevron(ArtCategory c) =>
      Key('mobile.sheet.cat.${c.name}.chevron');
  static const sheetGridFade = Key('mobile.sheet.grid.fade');
  static const sheetApplyAll = Key('mobile.sheet.applyAll');

  // FT-065 — répartition des exemplaires
  static const undoButton = Key('mobile.undo');
  static Key variantTile(CardKey key) => Key('mobile.variant.${key.value}');

  // FT-079 — langue des cartes
  static Key cardLanguage(CardKey key) => Key('mobile.card.${key.value}.lang');
  static const rowLanguage = Key('mobile.settings.language');
  static Key languageOption(CardLanguage l) =>
      Key('mobile.settings.language.${l.code}');

  // FT-130 — langue de l'app
  static const rowDisplayLanguage = Key('mobile.settings.displayLanguage');
  static Key displayLanguageOption(DisplayLanguage l) =>
      Key('mobile.settings.displayLanguage.${l.code}');

  // FT-080 — langue par carte
  static const sheetLanguage = Key('mobile.sheet.language');
  static const sheetLanguageBack = Key('mobile.sheet.language.back');
  static const sheetLanguagePreferred = Key('mobile.sheet.language.pref');
  static Key sheetLanguageOption(CardLanguage l) =>
      Key('mobile.sheet.language.${l.code}');
  static const sheetLanguagesRetry = Key('mobile.sheet.language.retry');
  static const printInEnglish = Key('mobile.sheet.printInEnglish');

  // FT-077 — Mes designs
  static const importDesign = Key('mobile.designs.import');
  static Key importSource(ImportSource source) =>
      Key('mobile.import.${source.name}');
  static Key designTile(String id) => Key('mobile.designs.tile.$id');
  static Key designCount(CardKey key) =>
      Key('mobile.card.${key.value}.designs');
  static const designsButton = Key('mobile.designs.button');
  static const revertToScryfall = Key('mobile.designs.revert');
  static const cropConfirm = Key('mobile.crop.confirm');
  static const cropCancel = Key('mobile.crop.cancel');
  static const cropName = Key('mobile.crop.name');

  // FT-046 — Terminé
  static const sharePdfButton = Key('mobile.done.sharePdf');
  static const shareDecklistButton = Key('mobile.done.shareDecklist');
  static const newDecklistButton = Key('mobile.done.newDecklist');
  static const warningsRow = Key('mobile.done.warnings');

  static Key pageThumb(int index) => Key('mobile.done.page.$index');

  // FT-047 — Réglages
  static const settingsBack = Key('mobile.settings.back');
  static const rowPaper = Key('mobile.settings.paper');
  static const rowBleed = Key('mobile.settings.bleed');
  static const rowCutLayout = Key('mobile.settings.cutLayout');
  static const rowCardMarks = Key('mobile.settings.cardMarks');
  static const backTileNone = Key('mobile.settings.back.none');
  static const backTileCustom = Key('mobile.settings.back.custom');
  static const clearCacheButton = Key('mobile.settings.clearCache');

  // FT-057 — planche de calibrage
  static const calibrationButton = Key('mobile.settings.calibration');

  static Key backTile(BackPreset preset) =>
      Key('mobile.settings.back.${preset.name}');
  static Key paperOption(PaperSize paper) =>
      Key('mobile.settings.paper.${paper.name}');
  static Key bleedOption(Bleed bleed) =>
      Key('mobile.settings.bleed.${bleed.name}');
  static Key cutLayoutOption(CutLayout layout) =>
      Key('mobile.settings.cutLayout.${layout.name}');

  /// FT-064 : badge ⧉ d'une tuile de la grille, qui montre le verso.
  static Key cardFlip(CardKey key) => Key('mobile.card.${key.value}.flip');
  static Key cardMarksOption(CardMarks marks) =>
      Key('mobile.settings.cardMarks.${marks.name}');
  // FT-103 (MB12) : lignes et options des Réglages.
  static const rowDuplex = Key('mobile.settings.duplex');
  static const rowCutMarks = Key('mobile.settings.cutMarks');
  static const rowColor = Key('mobile.settings.color');
  static const rowCache = Key('mobile.settings.cache');
  static Key duplexOption(Duplex duplex) =>
      Key('mobile.settings.duplex.${duplex.name}');
  static Key cutMarksOption(CutMarks marks) =>
      Key('mobile.settings.cutMarks.${marks.name}');
  static Key colorOption(ColorPreset preset) =>
      Key('mobile.settings.color.${preset.name}');

  // FT-103 (MB11) — section Jetons de l'Aperçu
  static const tokenSection = Key('mobile.tokens');
  static const tokenHeader = Key('mobile.tokens.header');
  static const tokenHint = Key('mobile.tokens.hint');
  static const tokensCheckAll = Key('mobile.tokens.checkAll');

  // FT-049 — retours v1
  static const previewCardsButton = Key('mobile.previewCards');
  static const copyDecklistButton = Key('mobile.done.copyDecklist');
  static const backSheet = Key('mobile.backSheet');
  static const backSheetScrim = Key('mobile.backSheet.scrim');
  static const backSheetClose = Key('mobile.backSheet.close');
  static const backSheetNone = Key('mobile.backSheet.none');

  static Key tokenModeTab(TokenMode mode) =>
      Key('mobile.tokens.mode.${mode.name}');
  static Key backChoice(CardKey key) => Key('mobile.backSheet.${key.value}');

  // FT-089 : accueil sur le web étroit.
  static const webHeroTitle = Key('mobile.web.heroTitle');
  static const webTryExample = Key('mobile.web.tryExample');
  static const webExampleStrip = Key('mobile.web.exampleStrip');
  static const webClearExample = Key('mobile.web.clearExample');
  static const webCountLine = Key('mobile.web.countLine');
  static const webMention = Key('mobile.web.mention');

  // FT-105 : accueil web sur téléphone recomposé.
  static const webSheet = Key('mobile.web.sheet');
  static const webChooseFile = Key('mobile.web.chooseFile');
  static const webStrokes = Key('mobile.web.strokes');
}
