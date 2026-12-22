import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/lorcana/lorcana_decklist_parser.dart';
import 'package:proxyforge/features/forge/data/pokemon/pokemon_decklist_parser.dart';
import 'package:proxyforge/features/forge/data/riftbound/riftbound_decklist_parser.dart';
import 'package:proxyforge/features/forge/data/yugioh/yugioh_deck_parser.dart';
import 'package:proxyforge/features/forge/domain/decklist_rewriter.dart';
import 'package:proxyforge/features/forge/domain/game/deck_parser.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';

/// FT-134 AC-1 : « + » / « − » changent seulement la quantité d'une ligne,
/// « Retirer du deck » retire les lignes d'une carte ; tout le reste octet
/// pour octet (cinq jeux, séparateurs U+2028 / U+2029 compris).
void main() {
  final bolt = {const CardKey('name-Lightning Bolt')};
  final bolt2ed = {const CardKey('2ed-162')};
  final boltSta = {const CardKey('sta-42')};

  group('FT-134 AC-1 stepCardLine', () {
    test('Scenario: + change seulement la quantité de la ligne', () {
      const text = '1 Sol Ring\n4 Lightning Bolt\n1 Valki, God of Lies\n';
      expect(
        stepCardLine(text, lineKeys: bolt, delta: 1),
        '1 Sol Ring\n5 Lightning Bolt\n1 Valki, God of Lies\n',
      );
    });

    test('No set and number is added to a simple line', () {
      expect(
        stepCardLine('4 Lightning Bolt', lineKeys: bolt, delta: -1),
        '3 Lightning Bolt',
      );
    });

    test('Scenario: ligne sans quantité', () {
      expect(
        stepCardLine('Lightning Bolt\r\n1 Sol Ring', lineKeys: bolt, delta: 1),
        '2 Lightning Bolt\r\n1 Sol Ring',
      );
    });

    test('Scenario: les suffixes et le séparateur restent', () {
      const before =
          '2x Lightning Bolt (2ED) 162 [perso: Bolt alter] [fr]\u20281 Sol Ring';
      expect(
        stepCardLine(before, lineKeys: bolt2ed, delta: -1),
        '1x Lightning Bolt (2ED) 162 [perso: Bolt alter] [fr]\u20281 Sol Ring',
      );
    });

    test('Leading spaces and trailing spaces are kept', () {
      expect(
        stepCardLine('  4  Lightning Bolt  \n', lineKeys: bolt, delta: 1),
        '  5  Lightning Bolt  \n',
      );
    });

    test('Several lines of the same art: the last one changes', () {
      const text = '3 Lightning Bolt\n1 Sol Ring\n1 Lightning Bolt\n';
      expect(
        stepCardLine(text, lineKeys: bolt, delta: 1),
        '3 Lightning Bolt\n1 Sol Ring\n2 Lightning Bolt\n',
      );
    });

    test('Scenario: une ligne à 0 disparaît', () {
      const text = '3 Lightning Bolt (2ED) 162\n1 Lightning Bolt (STA) 42\n';
      expect(
        stepCardLine(text, lineKeys: boltSta, delta: -1),
        '3 Lightning Bolt (2ED) 162\n',
      );
    });

    test('A last line removed without ending leaves no trailing ending', () {
      const text = '3 Lightning Bolt (2ED) 162\r\n1 Lightning Bolt (STA) 42';
      expect(
        stepCardLine(text, lineKeys: boltSta, delta: -1),
        '3 Lightning Bolt (2ED) 162',
      );
    });

    test('Pair lines and the token section are left alone', () {
      const text =
          '1 Lightning Bolt\n'
          '// Jetons\n'
          '1 Lightning Bolt\n';
      expect(
        stepCardLine(text, lineKeys: bolt, delta: 1),
        '2 Lightning Bolt\n'
        '// Jetons\n'
        '1 Lightning Bolt\n',
      );
    });

    test('An unknown key changes nothing', () {
      const text = '4 Lightning Bolt\n';
      expect(
        stepCardLine(text, lineKeys: {const CardKey('x-1')}, delta: 1),
        text,
      );
    });
  });

  group('FT-134 AC-1 removeCardLines', () {
    test(
      'Scenario: retirer une carte retire toutes ses lignes hors jetons',
      () {
        const text =
            '3 Lightning Bolt\n'
            '1 Sol Ring\n'
            '1 Lightning Bolt\n'
            '\n'
            '// Jetons\n'
            '1 Lightning Bolt\n';
        expect(
          removeCardLines(text, lineKeys: bolt),
          '1 Sol Ring\n'
          '\n'
          '// Jetons\n'
          '1 Lightning Bolt\n',
        );
      },
    );

    test('Several arts: every line of every key goes', () {
      const text =
          '3 Lightning Bolt (2ED) 162\n1 Sol Ring\n1 Lightning Bolt (STA) 42';
      expect(
        removeCardLines(text, lineKeys: {...bolt2ed, ...boltSta}),
        '1 Sol Ring',
      );
    });

    test('Unicode separators of the other lines are kept', () {
      expect(
        removeCardLines(
          '1 Sol Ring\u20294 Lightning Bolt\u20291 Valki',
          lineKeys: bolt,
        ),
        '1 Sol Ring\u20291 Valki',
      );
    });
  });

  group('FT-134 AC-1 / AC-10 the five games', () {
    DeckEntry entry(DeckParser parser, String line) => parser.parseLine(line)!;

    for (final (game, parser, line, plus)
        in <(String, DeckParser, String, String)>[
          (
            'Pokémon',
            const PokemonDecklistParser(),
            '4 Charizard ex OBF 125',
            '5 Charizard ex OBF 125',
          ),
          (
            'Lorcana',
            const LorcanaDecklistParser(),
            '4 Elsa - Snow Queen #1-42',
            '5 Elsa - Snow Queen #1-42',
          ),
          (
            'Yu-Gi-Oh!',
            const YugiohDeckParser(),
            '3x Dark Magician',
            '4x Dark Magician',
          ),
          (
            'Riftbound',
            const RiftboundDecklistParser(),
            '3 Jinx, Loose Cannon OGN-202',
            '4 Jinx, Loose Cannon OGN-202',
          ),
        ]) {
      test('$game: + changes the quantity, - and remove follow', () {
        final keys = {entry(parser, line).key};
        final text = '$line\nzzz\n';
        expect(
          stepCardLine(text, lineKeys: keys, delta: 1, parser: parser),
          '$plus\nzzz\n',
        );
        expect(removeCardLines(text, lineKeys: keys, parser: parser), 'zzz\n');
      });
    }
  });
}
