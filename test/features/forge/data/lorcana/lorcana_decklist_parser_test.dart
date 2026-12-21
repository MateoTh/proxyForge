import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/lorcana/lorcana_decklist_parser.dart';
import 'package:proxyforge/features/forge/data/pokemon/pokemon_decklist_parser.dart';
import 'package:proxyforge/features/forge/domain/decklist_export.dart';
import 'package:proxyforge/features/forge/domain/decklist_parser.dart';
import 'package:proxyforge/features/forge/domain/decklist_rewriter.dart';
import 'package:proxyforge/features/forge/domain/game/deck_detection.dart';
import 'package:proxyforge/features/forge/domain/game/deck_parser.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/presentation/game_copy.dart';

import '../../../../support/fixtures.dart';
import '../../../../support/lorcana_fixtures.dart';

/// FT-116 AC-1, AC-2 et la réécriture d'AC-4 : l'export texte de
/// dreamborn.ink.
void main() {
  const parser = LorcanaDecklistParser();
  const parsers = <GameId, DeckParser>{
    GameId.magic: DecklistParser(),
    GameId.pokemon: PokemonDecklistParser(),
    GameId.lorcana: LorcanaDecklistParser(),
  };
  final deck = sonicBoomDeck();
  final pokemonDeck = File('test/fixtures/pokemon/limitless_32026.txt')
      .readAsStringSync();

  group('FT-116 AC-1 reading the export', () {
    test('the fixture deck: 21 lines, 60 cards, nothing unrecognized', () {
      final r = parser.parse(deck);
      expect(r.unrecognized, isEmpty);
      expect(r.entries, hasLength(21));
      expect(r.entries.fold(0, (n, e) => n + e.qty), 60);
    });

    test('an action without a version is a card', () {
      final e = parser.parseLine('4 Sail the Azurite Sea')!;
      expect((e.qty, e.name), (4, 'Sail the Azurite Sea'));
      expect((e.setCode, e.number), (null, null));
    });

    test('the name is kept as written, « - » included', () {
      final e = parser.parseLine('4 Elsa - Snow Queen')!;
      expect((e.qty, e.name), (4, 'Elsa - Snow Queen'));
      expect(
        parser.parseLine('4x Elsa - Snow Queen')!.name,
        'Elsa - Snow Queen',
      );
      expect(parser.parseLine('4 x Elsa - Snow Queen')!.qty, 4);
    });

    test('names to watch', () {
      expect(
        parser.parseLine('4 4*Town - Hottest Band of the Year')!.name,
        '4*Town - Hottest Band of the Year',
      );
      final angel = parser.parseLine('2 Angel - Experiment 624')!;
      expect((angel.name, angel.setCode), ('Angel - Experiment 624', null));
      expect(parser.parseLine('1 Omnidroid - V.10')!.name, 'Omnidroid - V.10');
      expect(
        parser.parseLine('3 Besties, Assemble!')!.name,
        'Besties, Assemble!',
      );
      expect(
        parser.parseLine('2 Iago - Loud-Mouthed Parrot')!.name,
        'Iago - Loud-Mouthed Parrot',
      );
    });

    test('a printing: group in lower case, number with its letter', () {
      final e = parser.parseLine('4 Elsa - Snow Queen #9-53')!;
      expect((e.name, e.setCode, e.number), ('Elsa - Snow Queen', '9', '53'));
      expect(e.key, const CardKey('9-53'));
      final promo = parser.parseLine('1 Elsa - Snow Queen #P1-3')!;
      expect((promo.setCode, promo.number), ('p1', '3'));
      expect(parser.parseLine('1 Elsa - Snow Queen #p1-3')!.setCode, 'p1');
      final variant = parser.parseLine(
        '1 Dalmatian Puppy - Tail Wagger #3-4a',
      )!;
      expect((variant.setCode, variant.number), ('3', '4a'));
      final quest = parser.parseLine('1 Anna - Ensnared Sister #Q1-12')!;
      expect((quest.setCode, quest.number), ('q1', '12'));
      expect(parser.parseLine('4 Let It Go #11-163')!.name, 'Let It Go');
    });

    test('suffixes [fr] and [perso: …]', () {
      final fr = parser.parseLine('4 Elsa - Snow Queen #9-53 [fr]')!;
      expect((fr.lang, fr.setCode, fr.number), (CardLanguage.fr, '9', '53'));
      final perso = parser.parseLine('4 Elsa - Snow Queen [perso: Ma reine]')!;
      expect((perso.design, perso.name), ('Ma reine', 'Elsa - Snow Queen'));
    });

    test('comments and blank lines are ignored', () {
      final r = parser.parse(
        '# mon deck\n\n// notes\n4 Elsa - Snow Queen\n   \n4 Let It Go\n',
      );
      expect(r.entries, hasLength(2));
      expect(r.unrecognized, isEmpty);
    });

    // FIX du 2026-12-11 : sans quantité, un exemplaire (comme en Magic).
    test('no quantity: one copy; zero copies and headers: not recognized', () {
      final r = parser.parse('Elsa - Snow Queen\n0 Let It Go\nDeck:\n');
      expect(r.entries.map((e) => '${e.qty} ${e.name}'), [
        '1 Elsa - Snow Queen',
      ]);
      expect(r.unrecognized.map((u) => u.lineNumber), [2, 3]);
    });

    test('a line signed by Magic or Pokémon is not a Lorcana card', () {
      expect(parser.parseLine('4 Lightning Bolt (2ED) 162'), isNull);
      expect(parser.parseLine('3 Charizard ex OBF 125'), isNull);
      expect(
        parser
            .parse('4 Lightning Bolt (2ED) 162\n3 Charizard ex OBF 125')
            .entries,
        isEmpty,
      );
    });

    test('parseLine, withoutPrinting and printingSuffix read each other', () {
      expect(parser.printingSuffix('9', '53'), ' #9-53');
      expect(parser.printingSuffix('p1', '3'), ' #P1-3');
      expect(
        parser.withoutPrinting('4 Elsa - Snow Queen #9-53'),
        '4 Elsa - Snow Queen',
      );
      expect(parser.withoutPrinting('4 Let It Go'), '4 Let It Go');
      final line = '4 Elsa - Snow Queen${parser.printingSuffix('9', '53')}';
      final e = parser.parseLine(line)!;
      expect((e.setCode, e.number), ('9', '53'));
    });
  });

  group('FT-116 AC-2 signature and detection', () {
    test('lines with « - » or a printing sign: 14 of the 21', () {
      expect(parser.signatureCount(deck), 14);
      expect(parser.signatureCount('4 Let It Go'), 0);
      expect(parser.signatureCount('4 Let It Go #11-163'), 1);
    });

    test('no cross signature between the three games', () {
      expect(const DecklistParser().signatureCount(deck), 0);
      expect(const PokemonDecklistParser().signatureCount(deck), 0);
      expect(parser.signatureCount(referenceDecklist()), 0);
      expect(
        parser.signatureCount(
          File('test/fixtures/decklists/archidekt.txt').readAsStringSync(),
        ),
        0,
      );
      expect(parser.signatureCount(pokemonDeck), 0);
      expect(
        const DecklistParser().signatureCount('4 Elsa - Snow Queen #9-53'),
        0,
      );
      expect(
        const PokemonDecklistParser().signatureCount(
          '4 Elsa - Snow Queen #9-53',
        ),
        0,
      );
    });

    test('K6: the deck pasted in Magic or Pokémon suggests Lorcana', () {
      for (final current in [GameId.magic, GameId.pokemon]) {
        expect(
          detectDeckGame(deck, current: current, parsers: parsers),
          const DeckSuggestsGame(GameId.lorcana),
          reason: current.name,
        );
      }
      expect(
        otherGameLine(GameId.lorcana),
        'Cette decklist est au format Lorcana.',
      );
      expect(switchToGameLabel(GameId.lorcana), 'Passer à Lorcana');
    });

    test('K5: a Magic or Pokémon export pasted in Lorcana', () {
      expect(
        detectDeckGame(
          '4 Lightning Bolt (2ED) 162\n1 Sol Ring (C21) 263',
          current: GameId.lorcana,
          parsers: parsers,
        ),
        const DeckOfOtherGame(GameId.magic),
      );
      expect(
        detectDeckGame(
          '3 Charizard ex OBF 125\n4 Arven SVI 166',
          current: GameId.lorcana,
          parsers: parsers,
        ),
        const DeckOfOtherGame(GameId.pokemon),
      );
    });

    test('a list of actions only suggests nothing', () {
      for (final current in [GameId.magic, GameId.pokemon, GameId.lorcana]) {
        expect(
          detectDeckGame(
            '4 Let It Go\n4 Sail the Azurite Sea',
            current: current,
            parsers: parsers,
          ),
          const DeckFits(),
        );
      }
    });
  });

  group('FT-116 AC-4 a chosen artwork is written in the decklist', () {
    test('the line takes « #G-NUM », and reads back', () {
      final text = rewriteCardLines(
        '4 Elsa - Snow Queen\n4 Let It Go\n',
        lineKeys: {parser.parseLine('4 Elsa - Snow Queen')!.key},
        groups: const [CardLine(qty: 4, set: 'p1', number: '3')],
        parser: parser,
      );
      expect(text, '4 Elsa - Snow Queen #P1-3\n4 Let It Go\n');
      final e = parser.parse(text).entries.first;
      expect((e.setCode, e.number), ('p1', '3'));
    });

    test('a printing already written is replaced', () {
      expect(
        rewriteCardLines(
          '4 Elsa - Snow Queen #9-53 [fr]\n',
          lineKeys: {const CardKey('9-53')},
          groups: const [
            CardLine(qty: 3, set: '9', number: '210', lang: CardLanguage.fr),
            CardLine(qty: 1, set: '1', number: '41'),
          ],
          parser: parser,
        ),
        '3 Elsa - Snow Queen #9-210 [fr]\n1 Elsa - Snow Queen #1-41\n',
      );
    });

    test('the printed decklist reads back with the same parser', () {
      const entry = DeckEntry(qty: 4, name: 'Elsa - Snow Queen');
      final card = ResolvedCard(
        key: entry.key,
        name: 'Elsa - Snow Queen',
        set: '9',
        number: '53',
        faces: [
          CardFace(
            side: FaceSide.front,
            imageUrl: Uri.parse('https://a/b.jpg'),
          ),
        ],
      );
      final text = printedDecklist([entry], {card.key: card}, parser: parser);
      expect(text, '4 Elsa - Snow Queen #9-53\n');
      expect(parser.parse(text).entries.single.key, const CardKey('9-53'));
    });
  });

  group('FT-133 Unicode line separators', () {
    // AC-1 / AC-2 : U+2028 et U+2029 séparent deux cartes comme `\n`.
    for (final (name, sep) in const [
      ('U+2028', '\u2028'),
      ('U+2029', '\u2029'),
    ]) {
      test('Scenario: AC-1 / AC-2 - $name separates two cards (Lorcana)', () {
        // Given une decklist dont les lignes sont séparées par le séparateur
        final text = deck;
        final pasted = text.replaceAll(RegExp(r'\r\n|\r|\n'), sep);
        expect(pasted, isNot(contains('\n')));
        // When je la lis
        final expected = parser.parse(text);
        final parsed = parser.parse(pasted);
        // Then je lis les mêmes cartes qu'avec un retour à la ligne
        expect(expected.entries, isNotEmpty);
        expect(parsed.entries, expected.entries);
        // And aucune ligne n'est « non reconnue »
        expect(parsed.unrecognized, isEmpty);
      });
    }
  });
}
