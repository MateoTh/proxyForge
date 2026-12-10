import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/game/card_format.dart';
import 'package:proxyforge/features/forge/domain/game/game.dart';
import 'package:proxyforge/features/forge/domain/game/game_catalog.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';

import '../../../../support/game_fakes.dart';
import '../../../../support/orchestrator_fakes.dart';

/// EN-006 AC-1 : la notion de jeu.
void main() {
  group('EN-006 AC-1 CardFormat', () {
    test('Magic is 63 × 88 mm with 2.7 mm corners', () {
      expect(CardFormat.magic.widthMm, 63);
      expect(CardFormat.magic.heightMm, 88);
      expect(CardFormat.magic.cornerRadiusMm, 2.7);
      expect(CardFormat.magic.aspectRatio, 63 / 88);
    });

    test('label prints whole millimetres without decimals', () {
      expect(CardFormat.magic.label, '63 × 88 mm');
      expect(fakeFormat.label, '59 × 86 mm');
      expect(
        const CardFormat(widthMm: 61.5, heightMm: 88, cornerRadiusMm: 3).label,
        '61,5 × 88 mm',
      );
    });
  });

  group('EN-006 AC-1 Game', () {
    test('a game without tokens says so', () {
      final game = fakeGame(resolver: FakeResolver());
      expect(game.tokens, isNull);
      expect(game.hasTokens, isFalse);
      expect(testGame().hasTokens, isTrue);
    });

    test('Magic keeps its historical cache keys', () {
      const key = CardKey('2ed-162');
      expect(testGame().cacheKey(key), key);
    });

    test('another game prefixes its cache keys with its namespace', () {
      const key = CardKey('sv03-125');
      expect(
        fakeGame(resolver: FakeResolver()).cacheKey(key),
        const CardKey('fakedex_sv03-125'),
      );
    });

    test('a game without localizer offers English only', () {
      final game = fakeGame(resolver: FakeResolver());
      expect(game.localizer, isNull);
      expect(game.languages.map((l) => l.code), ['en']);
    });
  });

  group('EN-006 AC-1 GameCatalog', () {
    test('builds the game asked for', () {
      final catalog = GameCatalog({GameId.magic: testGame});
      expect(catalog.of(GameId.magic).id, GameId.magic);
      expect(catalog.available, [GameId.magic]);
    });

    test('a game not built yet is unimplemented', () {
      final catalog = GameCatalog({GameId.magic: testGame});
      expect(() => catalog.of(GameId.pokemon), throwsUnimplementedError);
    });

    test('GameId lists Magic then Pokémon (EN-007: then the next games)', () {
      expect(GameId.values.take(2), [GameId.magic, GameId.pokemon]);
    });

    test('Game is a plain bundle of the game ports', () {
      final Game game = testGame();
      expect(game.sourceName, 'Scryfall');
      expect(game.format, CardFormat.magic);
    });
  });

  test(
    'FT-114 AC-1 a game is built once: its session memo survives a switch',
    () {
      var built = 0;
      final catalog = GameCatalog({
        GameId.pokemon: () {
          built++;
          return fakeGame(resolver: FakeResolver());
        },
      });
      expect(catalog.of(GameId.pokemon), same(catalog.of(GameId.pokemon)));
      expect(built, 1);
    },
  );
}
