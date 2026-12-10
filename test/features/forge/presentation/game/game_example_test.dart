import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/data/pokemon/pokemon_decklist_parser.dart';
import 'package:proxyforge/features/forge/data/pokemon/pokemon_game.dart';
import 'package:proxyforge/features/forge/domain/game/game_catalog.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/formats.dart';
import 'package:proxyforge/features/forge/presentation/game_copy.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/web/web_formats.dart';
import 'package:proxyforge/features/forge/presentation/widgets/game_scope.dart';

import '../../../../support/forge_fakes.dart';
import '../../../../support/tcgdex_fixtures.dart';
import '../../../../support/web_home_support.dart';

/// FT-114 AC-6 : l'exemple et la planche d'exemple suivent le jeu ; l'accueil
/// lit la decklist avec le parseur du jeu.
void main() {
  setUpAll(() async {
    registerFallbackValue(<DeckEntry>[]);
    await loadBundledFonts();
  });

  const pokemonExample =
      'Pokémon: 5\n'
      '3 Charizard ex OBF 125\n'
      '2 Pidgeot ex OBF 164\n'
      'Trainer: 8\n'
      '4 Arven SVI 166\n'
      '4 Rare Candy SVI 191\n'
      'Energy: 6\n'
      '6 Basic Fire Energy SVE 2';

  group('FT-114 AC-6 copy', () {
    test('each game has its example deck (mockup § 7)', () {
      expect(GameCopy.pokemon.exampleDecklist, pokemonExample);
      expect(GameCopy.magic.exampleDecklist, webExampleDecklist);
    });

    test('the Pokémon showcase shows the example cards, from TCGdex', () {
      final sheet = showcaseFor(GameId.pokemon);
      expect(sheet.map((c) => c.name).toSet(), {
        'Charizard ex',
        'Pidgeot ex',
        'Arven',
        'Rare Candy',
        'Basic Fire Energy',
      });
      expect(
        sheet.first.image,
        Uri.parse('https://assets.tcgdex.net/en/sv/sv03/125/low.png'),
      );
      expect(sheet.every((c) => c.image.host == 'assets.tcgdex.net'), isTrue);
      expect(showcaseFor(GameId.magic), webShowcaseSheet);
    });

    test('the decklist draft reads with the game parser', () {
      expect(decklistDraft(pokemonExample).unrecognized, isNotEmpty);
      final draft = decklistDraft(
        pokemonExample,
        parser: const PokemonDecklistParser(),
      );
      expect(draft.unrecognized, isEmpty);
      expect(draft.cardCount, 19);
    });
  });

  group('FT-114 AC-6 home', () {
    Future<({ForgeCubit cubit, ThumbLog thumbs})> pumpWeb(
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final h = ForgeHarness();
      final pokemon = pokemonGame(gateway: FixtureTcgdex());
      final cubit = h.build(
        games: GameCatalog({
          GameId.magic: () => h.magic,
          GameId.pokemon: () => pokemon,
        }),
      );
      addTearDown(cubit.close);
      await cubit.start();
      cubit.selectGame(GameId.pokemon);
      final thumbs = ThumbLog();
      await tester.pumpWidget(
        MaterialApp(
          theme: forgeTheme(Brightness.light, game: GameId.pokemon),
          home: BlocProvider<ForgeCubit>.value(
            value: cubit,
            child: GameScope(
              game: cubit.game.id,
              games: cubit.games,
              parser: cubit.game.parser,
              onSelect: cubit.selectGame,
              child: ForgePage(isWeb: true, thumbnailImage: thumbs.call),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));
      return (cubit: cubit, thumbs: thumbs);
    }

    testWidgets('the empty home shows the Pokémon sample sheet', (
      tester,
    ) async {
      final home = await pumpWeb(tester);
      expect(home.thumbs.urls.map((u) => u.host).toSet(), {
        'assets.tcgdex.net',
      });
      await tester.pumpWidget(const SizedBox());
      home.cubit.pasteText('');
    });

    testWidgets('« Essayer avec un exemple » loads the Pokémon deck, counted '
        'with the Pokémon parser', (tester) async {
      final home = await pumpWeb(tester);
      await tester.tap(find.text(webTryExampleLabel));
      await tester.pump(const Duration(milliseconds: 600));
      expect(home.cubit.state.input.text, pokemonExample);
      expect(find.text('5 lignes, 19 cartes reconnues'), findsOneWidget);
      expect(
        home.thumbs.urls.where((u) => u.host == 'api.scryfall.com'),
        isEmpty,
      );
      await tester.pumpWidget(const SizedBox());
    });
  });
}
