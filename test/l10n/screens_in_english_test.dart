import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/app/mobile_shell_page.dart';
import 'package:proxyforge/features/forge/data/pokemon/pokemon_decklist_parser.dart';
import 'package:proxyforge/features/forge/domain/decklist_parser.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/domain/models/display_language.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/game_copy.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_forge_page.dart';
import 'package:proxyforge/features/forge/presentation/widgets/game_title.dart';
import 'package:proxyforge/features/token_print/presentation/cubit/token_print_cubit.dart';

import '../support/forge_fakes.dart';
import '../support/images.dart';
import '../support/token_print_fakes.dart';
import '../support/web_home_support.dart';
import 'copy_scan.dart';
import 'screen_harness.dart';

const _home = ForgeState(
  settings: ForgeSettings(outputDir: '/out'),
  engine: readyEngine,
);

ForgeState _pasted(String text) => _home.copyWith(input: PastedDecklist(text));

const _desktop = Size(1280, 720);
const _web = Size(1280, 800);
const _large = Size(1920, 1080);
const _phones = [Size(390, 844), Size(360, 780)];

const _parsers = {
  GameId.magic: DecklistParser(),
  GameId.pokemon: PokemonDecklistParser(),
};

Widget _desktopPage() => const ForgePage(thumbnailImage: fakeThumbnail);
Widget _webPage() => ForgePage(
  thumbnailImage: fakeThumbnail,
  isWeb: true,
  onWindowsDownload: () {},
);
Widget _narrowPage() =>
    MobileForgePage(thumbnailImage: fakeThumbnail, isWeb: true, onHome: () {});
Widget _phonePage() =>
    MobileForgePage(thumbnailImage: fakeThumbnail, onHome: () {});
Widget _welcomePage() => const MobileShellPage(thumbnailImage: fakeThumbnail);

Widget Function(Widget) _withTokens(TokenPrintCubit tokens) =>
    (child) => BlocProvider<TokenPrintCubit>.value(value: tokens, child: child);

Future<void> _openPicker(WidgetTester tester) async {
  await tester.tap(find.byKey(GameTitle.pickerKey).first);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}

/// L1 : les accueils, le sélecteur de jeu, la bulle « Nouveau » et les
/// textes des six jeux.
List<Scene> l1Scenes(TokenPrintCubit tokens) => [
  for (final game in GameId.values) ...[
    Scene(
      'desktop home ${game.name}',
      size: _desktop,
      state: _home,
      page: _desktopPage,
      game: game,
    ),
    Scene(
      'web home ${game.name}',
      size: _web,
      state: _home,
      page: _webPage,
      game: game,
    ),
  ],
  Scene(
    'desktop home with the example decklist',
    size: _desktop,
    state: _pasted(GameCopy.magic.exampleDecklist),
    page: _desktopPage,
    parsers: _parsers,
  ),
  Scene(
    'desktop home, a Pokémon list in Magic',
    size: _desktop,
    state: _pasted(GameCopy.pokemon.exampleDecklist),
    page: _desktopPage,
    parsers: _parsers,
  ),
  Scene(
    'desktop home, game picker open',
    size: _desktop,
    state: _home,
    page: _desktopPage,
    after: _openPicker,
  ),
  Scene(
    'desktop home, « Nouveau » bubble',
    size: _desktop,
    state: _home,
    page: _desktopPage,
    showIntro: true,
  ),
  Scene(
    'desktop home, deck .zip accepted',
    size: _desktop,
    state: const ForgeState(
      settings: ForgeSettings(outputDir: '/out'),
      engine: readyEngine,
      deckTransfer: true,
    ),
    page: _desktopPage,
  ),
  Scene('web home, large screen', size: _large, state: _home, page: _webPage),
  Scene(
    'web home with the example decklist',
    size: _web,
    state: _pasted(GameCopy.magic.exampleDecklist),
    page: _webPage,
    parsers: _parsers,
  ),
  for (final size in _phones) ...[
    Scene(
      'narrow web home ${size.width.toInt()}',
      size: size,
      state: _home,
      page: _narrowPage,
    ),
    Scene(
      'narrow web home, « Nouveau » bubble ${size.width.toInt()}',
      size: size,
      state: _home,
      page: _narrowPage,
      showIntro: true,
    ),
    Scene(
      'phone decklist home ${size.width.toInt()}',
      size: size,
      state: _home,
      page: _phonePage,
      phonePadding: true,
    ),
    Scene(
      'phone decklist home with the example ${size.width.toInt()}',
      size: size,
      state: _pasted(GameCopy.magic.exampleDecklist),
      page: _phonePage,
      parsers: _parsers,
      phonePadding: true,
    ),
    Scene(
      'phone welcome ${size.width.toInt()}',
      size: size,
      state: _home,
      page: _welcomePage,
      wrap: _withTokens(tokens),
      phonePadding: true,
    ),
  ],
];

void main() {
  setUpAll(loadBundledFonts);

  group('FT-130 L1 (AC-9, AC-14) — every text changes with the language', () {
    // Le nombre de scènes ne dépend pas du cubit des jetons.
    for (final (i, name) in l1Scenes(
      TokenPrintHarness().build(),
    ).map((s) => s.name).indexed) {
      testWidgets(name, (tester) async {
        final tokens = TokenPrintHarness().build();
        await tokens.start();
        addTearDown(tokens.close);
        final scene = l1Scenes(tokens)[i];
        final fr = await renderTexts(tester, scene, DisplayLanguage.fr);
        expect(tester.takeException(), isNull, reason: 'French render');
        final en = await renderTexts(tester, scene, DisplayLanguage.en);
        expect(tester.takeException(), isNull, reason: 'no overflow in en');
        final same = en.intersection(fr).where((s) => !languageNeutral(s));
        // Une phrase à moitié traduite diffère du français : elle est
        // repérée par le français qu'elle contient encore.
        final french = en.where((s) => !languageNeutral(s) && showsFrench(s));
        expect(french.toList()..sort(), isEmpty, reason: 'French left in en');
        if (const bool.fromEnvironment('DUMP')) {
          for (final t in same) {
            // ignore: avoid_print
            print('SAME\t${t.replaceAll('\n', '⏎')}');
          }
        }
        expect(same.toList()..sort(), isEmpty);
      });
    }
  });
}
