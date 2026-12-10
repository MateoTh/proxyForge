import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/game/game.dart';
import 'package:proxyforge/features/forge/domain/game/game_catalog.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/domain/models/forge_failure.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';

import '../../../../support/forge_fakes.dart';
import '../../../../support/game_fakes.dart';
import '../../../../support/orchestrator_fakes.dart';

/// FT-114 AC-1, AC-2 : le jeu se change à chaud et se retrouve au lancement.
void main() {
  late ForgeHarness h;
  late Game pokemon;
  late GameCatalog games;

  setUp(() {
    h = ForgeHarness();
    pokemon = fakeGame(resolver: FakeResolver());
    games = GameCatalog({
      GameId.magic: () => h.magic,
      GameId.pokemon: () => pokemon,
    });
  });

  group('FT-114 AC-1 selectGame', () {
    test('the cubit lists the games of the catalog', () async {
      final c = h.build(games: games);
      addTearDown(c.close);
      expect(c.games, [GameId.magic, GameId.pokemon]);
      expect(c.game.id, GameId.magic);
    });

    test(
      'switching changes the game, the settings and keeps the text',
      () async {
        final c = h.build(games: games);
        addTearDown(c.close);
        await c.start();
        c.pasteText('4 Lightning Bolt (2ED) 162');
        c.selectGame(GameId.pokemon);
        expect(c.game, same(pokemon));
        expect(c.state.settings.game, GameId.pokemon);
        expect(c.state.input.text, '4 Lightning Bolt (2ED) 162');
        expect(c.state.phase, ForgePhase.idle);
      },
    );

    test('switching closes an error', () async {
      final c = h.build(games: games);
      addTearDown(c.close);
      await c.start();
      c.pasteText('nothing');
      c.emit(
        c.state.copyWith(
          phase: ForgePhase.failed,
          failure: const NoCardRecognized(lineCount: 1),
        ),
      );
      c.selectGame(GameId.pokemon);
      expect(c.state.phase, ForgePhase.idle);
      expect(c.state.failure, isNull);
    });

    test('no switch while forging', () async {
      final c = h.build(games: games);
      addTearDown(c.close);
      await c.start();
      c.emit(c.state.copyWith(phase: ForgePhase.running));
      c.selectGame(GameId.pokemon);
      expect(c.game.id, GameId.magic);
      expect(c.state.settings.game, GameId.magic);
    });

    test('a game outside the catalog is ignored', () async {
      final c = h.build();
      addTearDown(c.close);
      await c.start();
      c.selectGame(GameId.pokemon);
      expect(c.game.id, GameId.magic);
      expect(c.games, [GameId.magic]);
    });

    test('the run carries the current game', () async {
      final c = h.build(games: games);
      addTearDown(c.close);
      await c.start();
      c.selectGame(GameId.pokemon);
      c.pasteText('2 Pikachu sv03-25');
      c.continueWithoutUpscale();
      await c.forge();
      expect(h.pipeline.requests.single.game, same(pokemon));
    });
  });

  group('FT-114 AC-2 the game is remembered', () {
    test('the choice is saved with the settings', () async {
      final c = h.build(games: games);
      addTearDown(c.close);
      await c.start();
      c.selectGame(GameId.pokemon);
      await Future<void>.delayed(Duration.zero);
      expect(h.settings.writes.last.game, GameId.pokemon);
    });

    test('the saved game is selected at launch', () async {
      h.settings.saved = const ForgeSettings(
        outputDir: '/out',
        game: GameId.pokemon,
      );
      final c = h.build(games: games);
      addTearDown(c.close);
      await c.start();
      expect(c.game, same(pokemon));
      expect(c.state.settings.game, GameId.pokemon);
    });

    test('a saved game the build does not have falls back to Magic', () async {
      h.settings.saved = const ForgeSettings(
        outputDir: '/out',
        game: GameId.pokemon,
      );
      final c = h.build();
      addTearDown(c.close);
      await c.start();
      expect(c.game.id, GameId.magic);
      expect(c.state.settings.game, GameId.magic);
    });

    test('dismissing the intro bubble is remembered', () async {
      final c = h.build(games: games);
      addTearDown(c.close);
      await c.start();
      expect(c.state.settings.gameIntroSeen, isFalse);
      c.dismissGameIntro();
      expect(c.state.settings.gameIntroSeen, isTrue);
    });
  });
}
