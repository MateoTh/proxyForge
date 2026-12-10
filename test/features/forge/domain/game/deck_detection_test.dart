import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/pokemon/pokemon_decklist_parser.dart';
import 'package:proxyforge/features/forge/domain/decklist_parser.dart';
import 'package:proxyforge/features/forge/domain/game/deck_detection.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';

/// FT-114 AC-7 : decklist d'un autre jeu (K5, K6), détection pure.
void main() {
  const parsers = {
    GameId.magic: DecklistParser(),
    GameId.pokemon: PokemonDecklistParser(),
  };
  const magic =
      '1 Kambal, Profiteering Mayor (OTJ) 211\n'
      '4 Lightning Bolt (2ED) 162\n'
      '1 Sol Ring (C21) 263';
  const pokemon =
      'Pokémon: 5\n'
      '3 Charizard ex OBF 125\n'
      '2 Pidgeot ex OBF 164\n'
      'Trainer: 8\n'
      '4 Arven SVI 166';

  DeckDetection detect(String text, GameId current) =>
      detectDeckGame(text, current: current, parsers: parsers);

  test('K5: a Magic list in Pokémon is recognized by no line', () {
    expect(detect(magic, GameId.pokemon), const DeckOfOtherGame(GameId.magic));
  });

  test('K6: a Pokémon list in Magic reads as names only', () {
    expect(
      detect(pokemon, GameId.magic),
      const DeckSuggestsGame(GameId.pokemon),
    );
  });

  test('a list of the current game fits', () {
    expect(detect(magic, GameId.magic), const DeckFits());
    expect(detect(pokemon, GameId.pokemon), const DeckFits());
  });

  test('empty text, names only and gibberish fit (current behaviour)', () {
    expect(detect('', GameId.pokemon), const DeckFits());
    expect(detect('4 Lightning Bolt', GameId.magic), const DeckFits());
    expect(detect('bonjour\nla liste', GameId.pokemon), const DeckFits());
  });

  test('one game only: nothing to suggest', () {
    expect(
      detectDeckGame(
        pokemon,
        current: GameId.magic,
        parsers: const {GameId.magic: DecklistParser()},
      ),
      const DeckFits(),
    );
  });
}
