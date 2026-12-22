import '../features/forge/domain/game/card_format.dart';
import '../features/forge/domain/game/game_id.dart';
import '../features/forge/domain/models/decklist_parse_result.dart';
import '../features/forge/domain/models/display_language.dart';
import '../features/forge/domain/models/print_settings.dart';
import '../features/forge/presentation/game_copy.dart';
import 'app_strings.dart';
import 'fr/flow_strings_fr.dart';
import 'fr/settings_strings_fr.dart';
import 'fr/token_print_strings_fr.dart';
import 'fr/deck_transfer_formats_fr.dart' as deck;
import 'fr/formats_fr.dart' as fmt;
import 'fr/game_copy_fr.dart' as game;
import 'fr/mobile_formats_fr.dart' as mobile;
import 'fr/token_print_formats_fr.dart' as tokens;
import 'fr/web_formats_fr.dart' as web;
import 'fr/layout_strings_fr.dart';

/// Le français de l'app, repris au caractère près (FT-130, I1) : chaque
/// texte délègue au code français d'origine, déplacé tel quel sous `fr/`.
class AppStringsFr
    with FlowStringsFr, SettingsStringsFr, TokenPrintStringsFr, LayoutStringsFr
    implements AppStrings {
  const AppStringsFr();

  @override
  DisplayLanguage get language => DisplayLanguage.fr;

  // --- L0 ---------------------------------------------------------------

  @override
  String get settingsTitle => 'Réglages';

  @override
  String get appLanguageLabel => 'Langue de l’app';

  @override
  String get appGroupTitle => 'Application';

  // --- L1 ---------------------------------------------------------------

  @override
  String get gameTitleLead => game.gameTitleLead;
  @override
  String get gameTitleAccent => game.gameTitleAccent;
  @override
  String get gameIntroTitle => game.gameIntroTitle;
  @override
  String get gameIntroBody => game.gameIntroBody;
  @override
  String get gameIntroDismiss => game.gameIntroDismiss;
  @override
  String gamePickerLabel(GameId g) => game.gamePickerLabel(g);
  @override
  String wrongGameLine(GameId current, GameId other) =>
      game.wrongGameLine(current, other);
  @override
  String backToGameLabel(GameId g) => game.backToGameLabel(g);
  @override
  String get clearFieldLabel => game.clearFieldLabel;
  @override
  String otherGameLine(GameId g) => game.otherGameLine(g);
  @override
  String switchToGameLabel(GameId g) => game.switchToGameLabel(g);
  @override
  String gameCredit(GameCopy copy) => game.gameCredit(copy);
  @override
  String gameOnlySource(GameCopy copy) => game.gameOnlySource(copy);
  @override
  String gameMentionLong(GameCopy copy) => game.gameMentionLong(copy);
  @override
  String gameMentionShort(GameCopy copy) => game.gameMentionShort(copy);
  @override
  String gameResolveStep(GameCopy copy) => game.gameResolveStep(copy);
  @override
  String gameRevertLabel(GameCopy copy) => game.gameRevertLabel(copy);
  @override
  String gameNotFoundTitle(GameCopy copy) => game.gameNotFoundTitle(copy);
  @override
  String gameNotFoundTitleOne(GameCopy copy) => game.gameNotFoundTitleOne(copy);

  @override
  String get webHeroLine => web.webHeroLine;
  @override
  List<String> webStepsLineFor(GameCopy copy) => web.webStepsLineFor(copy);
  @override
  List<String> desktopStepsLineFor(GameCopy copy) =>
      web.desktopStepsLineFor(copy);
  @override
  String get webDropLead => web.webDropLead;
  @override
  String dropExtensions(String ext) => deck.dropExtensions(ext);
  @override
  String get deckDropJoiner => deck.deckDropJoiner;
  @override
  String get dropHoverTitle => deck.dropHoverTitle;
  @override
  String dropHoverHint(String ext) => deck.dropHoverHint(ext);
  @override
  String get webChooseFileLabel => web.webChooseFileLabel;
  @override
  String get webTryExampleLabel => web.webTryExampleLabel;
  @override
  String get webTryExampleShortLabel => web.webTryExampleShortLabel;
  @override
  String get webExampleLoaded => web.webExampleLoaded;
  @override
  String get webExampleLoadedMobile => web.webExampleLoadedMobile;
  @override
  String get webClearLabel => web.webClearLabel;
  @override
  String get webNoCardRecognized => web.webNoCardRecognized;
  @override
  String webCountLine(DecklistParseResult result) => web.webCountLine(result);
  @override
  String webSheetSlug(
    PrintSettings print, {
    CardFormat format = CardFormat.magic,
  }) => web.webSheetSlug(print, format: format);
  @override
  String cutLayoutLabel(CutLayout layout) => fmt.cutLayoutLabel(layout);
  @override
  String get changeArtworksLabel => fmt.changeArtworksLabel;
  @override
  String get scaleLabel => fmt.scaleLabel;
  @override
  String get noCardRecognizedLead => fmt.noCardRecognizedLead;
  @override
  String get noCardRecognizedHelp => fmt.noCardRecognizedHelp;
  @override
  ({String lead, String detail})? unrecognizedNotice(
    List<UnrecognizedLine> lines,
  ) => fmt.unrecognizedNotice(lines);
  @override
  String recognizedCardsLabel(int count) => fmt.recognizedCardsLabel(count);

  @override
  String get windowsDownloadLabel => web.windowsDownloadLabel;
  @override
  String get windowsDownloadTooltip => web.windowsDownloadTooltip;
  @override
  String get homeButtonLabel => web.homeButtonLabel;

  @override
  String get pasteLabel => mobile.pasteLabel;
  @override
  String get forgeLabel => mobile.forgeLabel;
  @override
  String? mobileUnrecognizedLabel(List<UnrecognizedLine> lines) =>
      mobile.mobileUnrecognizedLabel(lines);
  @override
  String get deckFlowTitle => mobile.deckFlowTitle;
  @override
  String get deckFlowSubtitle => mobile.deckFlowSubtitle;
  @override
  String get tokensFlowTitle => tokens.tokensFlowTitle;
  @override
  String get tokensFlowSubtitle => tokens.tokensFlowSubtitle;
  @override
  String get lastUsedPrinterSuffix => tokens.lastUsedPrinterSuffix;
  @override
  String get noAssociatedPrinter => tokens.noAssociatedPrinter;
}
