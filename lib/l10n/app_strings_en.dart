import '../features/forge/domain/game/card_format.dart';
import '../features/forge/domain/game/game_id.dart';
import '../features/forge/domain/models/decklist_parse_result.dart';
import '../features/forge/domain/models/display_language.dart';
import '../features/forge/domain/models/print_plan.dart';
import '../features/forge/domain/models/print_settings.dart';
import '../features/forge/domain/print_planner.dart';
import '../features/forge/presentation/game_copy.dart';
import 'app_strings.dart';
import 'en/deck_transfer_strings_en.dart';
import 'en/flow_strings_en.dart';
import 'en/settings_strings_en.dart';
import 'en/token_print_strings_en.dart';

/// The app in English (FT-130). Glossary: specs/active/FT-130 § Glossaire.
class AppStringsEn
    with
        FlowStringsEn,
        DeckTransferStringsEn,
        SettingsStringsEn,
        TokenPrintStringsEn
    implements AppStrings {
  const AppStringsEn();

  @override
  DisplayLanguage get language => DisplayLanguage.en;

  // --- L0 ---------------------------------------------------------------

  @override
  String get settingsTitle => 'Settings';

  @override
  String get appLanguageLabel => 'App language';

  @override
  String get appGroupTitle => 'App';

  // --- L1 ---------------------------------------------------------------

  String _name(GameId game) => gameCopy(game).name;

  @override
  String get gameTitleLead => 'Your proxies';
  @override
  String get gameTitleAccent => 'ready to print.';
  @override
  String get gameIntroTitle => 'New: Pokémon';
  @override
  String get gameIntroBody =>
      'proxyforge can now forge other games. Switch games here, whenever you '
      'like.';
  @override
  String get gameIntroDismiss => 'Got it';
  @override
  String gamePickerLabel(GameId game) => 'Game: ${_name(game)}. Change game';
  @override
  String wrongGameLine(GameId current, GameId other) =>
      'No card recognized in ${_name(current)}: these lines are in the '
      '${_name(other)} format.';
  @override
  String backToGameLabel(GameId game) => 'Back to ${_name(game)}';
  @override
  String get clearFieldLabel => 'Clear the field';
  @override
  String otherGameLine(GameId game) =>
      'This decklist is in the ${_name(game)} format.';
  @override
  String switchToGameLabel(GameId game) => 'Switch to ${_name(game)}';

  @override
  String gameCredit(GameCopy copy) => copy.imageSource == null
      ? 'Images and data: ${copy.source}.'
      : 'Data: ${copy.source}. Images: ${copy.imageSource}.';
  @override
  String gameOnlySource(GameCopy copy) => copy.imageSource == null
      ? 'only ${copy.source} is contacted.'
      : 'only ${copy.source} and ${copy.imageSource} are contacted.';
  @override
  String gameMentionLong(GameCopy copy) =>
      'Proxies for playing and testing a deck. They must not be sold as '
      'genuine cards. ${copy.credit} ${copy.trademark}';
  @override
  String gameMentionShort(GameCopy copy) =>
      'Proxies, not to be sold as genuine cards. '
      '${copy.credit} ${copy.trademark}';
  @override
  String gameResolveStep(GameCopy copy) => '${copy.source} lookup';
  @override
  String gameRevertLabel(GameCopy copy) => 'Back to ${copy.source}';
  @override
  String gameNotFoundTitle(GameCopy copy) => 'Not found on ${copy.source}';
  @override
  String gameNotFoundTitleOne(GameCopy copy) => 'Not found on ${copy.source}';

  static const List<String> _steps = [
    '01',
    'Paste your decklist.',
    '02',
    'Choose the artworks.',
    '03',
    'Print and cut.',
  ];

  @override
  String get webHeroLine =>
      'Paste your decklist, get a PDF ready to print and cut.';
  @override
  List<String> webStepsLineFor(GameCopy copy) => [
    ..._steps,
    'Free, nothing to install, ${copy.onlySource}',
  ];
  @override
  List<String> desktopStepsLineFor(GameCopy copy) => [
    ..._steps,
    'Upscale ×2 to ×4 on your machine, ${copy.onlySource}',
  ];
  @override
  String get webDropLead => 'or drop a ';
  @override
  String dropExtensions(String decklistExtension) =>
      '$decklistExtension or a deck .zip';
  @override
  String get deckDropJoiner => ' or a deck ';
  @override
  String get dropHoverTitle => 'Drop the file to open it';
  @override
  String dropHoverHint(String decklistExtension) =>
      '$decklistExtension: a decklist · .zip: a full deck, with its custom '
      'designs';
  @override
  String get webChooseFileLabel => 'Choose a file…';
  @override
  String get webTryExampleLabel => 'Try with an example';
  @override
  String get webTryExampleShortLabel => 'Try an example';
  @override
  String get webExampleLoaded =>
      'Example loaded — replace it with your decklist whenever you like.';
  @override
  String get webExampleLoadedMobile =>
      'Example loaded — replace it whenever you like.';
  @override
  String get webClearLabel => 'Clear';
  @override
  String get webNoCardRecognized => 'No card recognized';
  @override
  String webCountLine(DecklistParseResult result) {
    final lines = result.entries.length;
    if (lines == 0) return webNoCardRecognized;
    final cards = result.entries.fold(0, (sum, e) => sum + e.qty);
    return '$lines ${lines == 1 ? 'line' : 'lines'}, '
        '$cards ${cards == 1 ? 'card recognized' : 'cards recognized'}';
  }

  @override
  String webSheetSlug(
    PrintSettings print, {
    CardFormat format = CardFormat.magic,
  }) {
    final g = PrintPlanner.grid(
      print.paper,
      print.bleed,
      layout: print.cutLayout,
      format: format,
    );
    final orientation = g.orientation == PageOrientation.portrait
        ? 'portrait'
        : 'landscape';
    final grid = g.split == SheetSplit.none
        ? '${g.rows} × ${g.columns}'
        : '2 × (${g.blockRows} × ${g.blockColumns})';
    return '${cutLayoutLabel(print.cutLayout)} · ${print.paper.label} '
        '$orientation · $grid';
  }

  @override
  String cutLayoutLabel(CutLayout layout) => switch (layout) {
    CutLayout.guillotine => 'Paper trimmer',
    CutLayout.press => 'Press',
    CutLayout.silhouette => 'Silhouette',
  };
  @override
  String get changeArtworksLabel => 'Change artworks';
  @override
  String get scaleLabel => 'Scale';
  @override
  String get noCardRecognizedLead => 'No card recognized.';
  @override
  String get noCardRecognizedHelp =>
      ' One card per line: quantity, name, (SET) and number — for example ';
  @override
  ({String lead, String detail})? unrecognizedNotice(
    List<UnrecognizedLine> lines,
  ) {
    if (lines.isEmpty) return null;
    if (lines.length == 1) {
      return (
        lead: 'Line ${lines.single.lineNumber} not recognized:',
        detail: lines.single.raw,
      );
    }
    const shown = 5;
    final numbers = lines.take(shown).map((l) => l.lineNumber).join(', ');
    return (
      lead: '${lines.length} lines not recognized:',
      detail: lines.length > shown ? '$numbers…' : numbers,
    );
  }

  @override
  String recognizedCardsLabel(int count) =>
      count == 1 ? '1 card recognized' : '$count cards recognized';

  @override
  String get windowsDownloadLabel => 'Windows version';
  @override
  String get windowsDownloadTooltip =>
      'Download proxyforge for Windows — upscale ×2 to ×4';
  @override
  String get homeButtonLabel => 'Back to home';

  @override
  String get pasteLabel => 'Paste';
  @override
  String get forgeLabel => 'Forge';
  @override
  String? mobileUnrecognizedLabel(List<UnrecognizedLine> lines) =>
      switch (lines.length) {
        0 => null,
        1 => 'Line ${lines.single.lineNumber} not recognized',
        final n => '$n lines not recognized',
      };
  @override
  String get deckFlowTitle => 'Deck proxies';
  @override
  String get deckFlowSubtitle => 'Decklist → printable PDF';
  @override
  String get tokensFlowTitle => 'Thermal tokens';
  @override
  String get tokensFlowSubtitle => 'Mini Bluetooth printer';
  @override
  String get lastUsedPrinterSuffix => '· last used';
  @override
  String get noAssociatedPrinter => 'No paired printer';
}
