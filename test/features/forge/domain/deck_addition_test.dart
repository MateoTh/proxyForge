import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/lorcana/lorcana_decklist_parser.dart';
import 'package:proxyforge/features/forge/data/pokemon/pokemon_decklist_parser.dart';
import 'package:proxyforge/features/forge/data/riftbound/riftbound_decklist_parser.dart';
import 'package:proxyforge/features/forge/data/yugioh/yugioh_deck_parser.dart';
import 'package:proxyforge/features/forge/domain/deck_addition.dart';
import 'package:proxyforge/features/forge/domain/decklist_parser.dart';
import 'package:proxyforge/features/forge/domain/game/deck_parser.dart';
import 'package:proxyforge/features/forge/domain/models/card_suggestion.dart';

const helix = CardSuggestion(name: 'Lightning Helix');
const bolt = CardSuggestion(name: 'Lightning Bolt', printedName: 'Foudre');

/// FT-140 AC-8, AC-9 : la carte choisie dans la decklist, en texte.
void main() {
  /// La ligne mise en évidence.
  String line(DeckAddition a) => a.text.substring(a.start, a.end);

  group('AC-8 new line', () {
    test('goes to the end of the cards, before // Jetons', () {
      const tokens = '\n// Jetons\n2 Treasure (TAFR) 15\n';
      final a = addToDeck('1 Sol Ring\n$tokens', helix);
      expect(a.text, '1 Sol Ring\n1 Lightning Helix\n$tokens');
      expect(line(a), '1 Lightning Helix');
      expect((a.added, a.copies), (true, 1));
    });

    test('an empty decklist becomes the line alone', () {
      final a = addToDeck('', helix);
      expect(a.text, '1 Lightning Helix');
      expect((a.start, a.end), (0, 17));
      expect(addToDeck(' \n\n', helix).text, '1 Lightning Helix');
    });

    test('no line ending at the end: none is added after the card', () {
      expect(
        addToDeck('1 Sol Ring', helix).text,
        '1 Sol Ring\n1 Lightning Helix',
      );
    });

    test('keeps the line endings of the text', () {
      expect(
        addToDeck('1 Sol Ring\r\n1 Opt\r\n', helix).text,
        '1 Sol Ring\r\n1 Opt\r\n1 Lightning Helix\r\n',
      );
    });

    test('blank lines at the end stay after the card', () {
      expect(
        addToDeck('1 Sol Ring\n\n\n', helix).text,
        '1 Sol Ring\n1 Lightning Helix\n\n\n',
      );
    });

    test('a decklist made of tokens only: the card goes first', () {
      expect(
        addToDeck('// Jetons\n1 Treasure (TAFR) 15\n', helix).text,
        '1 Lightning Helix\n// Jetons\n1 Treasure (TAFR) 15\n',
      );
    });
  });

  group('AC-9 card already in the deck', () {
    test('the first line gains a copy, all lines are counted', () {
      const text = '1 Sol Ring\n4 Lightning Bolt (2ED) 162\n1 Lightning Bolt\n';
      expect(copiesInDeck(text, bolt), 5);
      final a = addToDeck(text, bolt);
      expect(
        a.text,
        '1 Sol Ring\n5 Lightning Bolt (2ED) 162\n1 Lightning Bolt\n',
      );
      expect(line(a), '5 Lightning Bolt (2ED) 162');
      expect((a.added, a.copies), (false, 6));
    });

    test('a line without a quantity becomes 2, by its front face', () {
      const delver = CardSuggestion(
        name: 'Delver of Secrets // Insectile Aberration',
      );
      expect(
        addToDeck('Delver of Secrets\n1 Opt', delver).text,
        '2 Delver of Secrets\n1 Opt',
      );
    });

    test('suffixes, spaces and x are kept', () {
      expect(
        addToDeck('  9x lightning bolt (2ED) 162 [fr]  \r\n', bolt).text,
        '  10x lightning bolt (2ED) 162 [fr]  \r\n',
      );
    });

    test('a French line with a printing is the same card', () {
      expect(copiesInDeck('2 Foudre (2ED) 162', bolt), 2);
    });

    test('tokens and pair lines do not count', () {
      const treasure = CardSuggestion(name: 'Treasure');
      const text =
          '2 Treasure (TAFR) 15 // Soldier (TMKC) 3\n'
          '// Jetons\n3 Treasure (TAFR) 15\n';
      expect(copiesInDeck(text, treasure), 0);
      expect(addToDeck(text, treasure).added, isTrue);
    });
  });

  group('the five parsers', () {
    void check(
      String name,
      DeckParser parser,
      String text,
      CardSuggestion card,
      String expected,
    ) => test(name, () {
      expect(addToDeck(text, card, parser: parser).text, expected);
      final fresh = addToDeck('', card, parser: parser).text;
      expect(parser.parse(fresh).entries.single.name, card.name);
    });

    check(
      'Magic',
      const DecklistParser(),
      '4 Lightning Bolt (2ED) 162',
      bolt,
      '5 Lightning Bolt (2ED) 162',
    );
    check(
      'Pokémon',
      const PokemonDecklistParser(),
      'Pokémon: 3\n3 Charizard ex OBF 125\n',
      const CardSuggestion(name: 'Charizard ex'),
      'Pokémon: 3\n4 Charizard ex OBF 125\n',
    );
    check(
      'Lorcana, another spelling of the name',
      const LorcanaDecklistParser(),
      '2 Elsa, Snow Queen\n',
      const CardSuggestion(name: 'Elsa - Snow Queen'),
      '3 Elsa, Snow Queen\n',
    );
    check(
      'Riftbound',
      const RiftboundDecklistParser(),
      'Legend:\n1 Volibear, Relentless Storm\n',
      const CardSuggestion(name: 'Volibear, Relentless Storm'),
      'Legend:\n2 Volibear, Relentless Storm\n',
    );
    check(
      'Yu-Gi-Oh!, by passcode',
      const YugiohDeckParser(),
      '3 46986415\n',
      const CardSuggestion(name: 'Dark Magician', aliases: {'46986415'}),
      '4 46986415\n',
    );
  });

  test('a name the parser reads otherwise is not writable', () {
    const parser = PokemonDecklistParser();
    expect(readsBack('Unown [K]', parser), isFalse);
    expect(readsBack('Charizard ex', parser), isTrue);
    expect(readsBack('Fire // Ice', const DecklistParser()), isTrue);
  });
}
