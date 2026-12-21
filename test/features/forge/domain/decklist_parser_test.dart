import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/decklist_parser.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/decklist_parse_result.dart';

import '../../../support/fixtures.dart';

void main() {
  const parser = DecklistParser();

  group('DecklistParser', () {
    test('AC-1 - Full line with x and a non-numeric collector number', () {
      final result = parser.parse('4x Slaughter Specialist (PMID) 122p');

      expect(result.entries, [
        const DeckEntry(
          qty: 4,
          name: 'Slaughter Specialist',
          setCode: 'pmid',
          number: '122p',
        ),
      ]);
      expect(result.unrecognized, isEmpty);
    });

    test('AC-1 - Star and dagger collector numbers survive', () {
      final result = parser.parse(
        '1 Cathar Commando (SLD) 1052★\n1 Sol Ring (C21) 263†',
      );

      expect(result.entries.map((e) => e.number), ['1052★', '263†']);
      expect(result.unrecognized, isEmpty);
    });

    test('AC-1 - Name containing parentheses is not confused with the set', () {
      final result = parser.parse('1 Borrowing 100,000 Arrows (Fo) (PTK) 7');

      expect(
        result.entries.single,
        const DeckEntry(
          qty: 1,
          name: 'Borrowing 100,000 Arrows (Fo)',
          setCode: 'ptk',
          number: '7',
        ),
      );
    });

    test('AC-1 - x separated from the quantity is not part of the name', () {
      final result = parser.parse('4 x Lightning Bolt (2ED) 162');

      expect(result.entries.single.name, 'Lightning Bolt');
      expect(result.entries.single.qty, 4);
    });

    test('AC-2 - Simple line without set', () {
      final result = parser.parse('2 Lightning Bolt');

      expect(result.entries, [const DeckEntry(qty: 2, name: 'Lightning Bolt')]);
      expect(result.entries.single.setCode, isNull);
      expect(result.entries.single.number, isNull);
    });

    test('AC-3 - Blank and comment lines are silently ignored', () {
      final result = parser.parse('\n   \n# commander\n// notes\n');

      expect(result.entries, isEmpty);
      expect(result.unrecognized, isEmpty);
    });

    test('AC-4 - Section header and free text are reported, in order, '
        'with line numbers', () {
      final result = parser.parse(
        'Deck\n1 Sol Ring (C21) 263\nSideboard\nhello world',
      );

      expect(result.entries, hasLength(1));
      expect(result.unrecognized, const [
        UnrecognizedLine(lineNumber: 1, raw: 'Deck'),
        UnrecognizedLine(lineNumber: 3, raw: 'Sideboard'),
        UnrecognizedLine(lineNumber: 4, raw: 'hello world'),
      ]);
    });

    test('No quantity means one copy (bug 2026-12-10)', () {
      final result = parser.parse(
        'Sol Ring\n'
        'Lightning Bolt (2ED) 162\n'
        "Agadeem's Awakening // Agadeem, the Undercrypt\n"
        'Treasure (TAFR) 15 // Soldier (TMKC) 3\n'
        'Arcane Signet [Ramp] [fr]\n'
        '2 Island',
      );

      expect(result.unrecognized, isEmpty);
      expect(result.entries.map((e) => (e.qty, e.name, e.setCode, e.number)), [
        (1, 'Sol Ring', null, null),
        (1, 'Lightning Bolt', '2ed', '162'),
        (1, "Agadeem's Awakening // Agadeem, the Undercrypt", null, null),
        (1, 'Treasure', 'tafr', '15'),
        (1, 'Arcane Signet', null, null),
        (2, 'Island', null, null),
      ]);
      expect(result.entries[3].back?.name, 'Soldier');
      expect(result.entries[4].lang, CardLanguage.fr);
    });

    test('Without a quantity, headers and free text stay unrecognized', () {
      final lines = [
        'Deck',
        'Sideboard',
        'SIDEBOARD:',
        'Commander',
        'Creatures (20)',
        'Total Cards: 60',
        'About',
        'Name Mon deck',
        'SB: 1 Deadly Dispute',
        'bonjour',
      ];

      final result = parser.parse(lines.join('\n'));

      expect(result.entries, isEmpty);
      expect(result.unrecognized.map((u) => u.raw), lines);
    });

    test('AC-4 - Zero quantity is rejected', () {
      final result = parser.parse('0 Sol Ring (C21) 263');

      expect(result.entries, isEmpty);
      expect(result.unrecognized, const [
        UnrecognizedLine(lineNumber: 1, raw: '0 Sol Ring (C21) 263'),
      ]);
    });

    group('Section // Jetons (FT-021)', () {
      test(
        'AC-1 - Header opens the tokens section, another header closes it',
        () {
          final result = parser.parse(
            '1 Sol Ring (C21) 263\n'
            '// Jetons\n'
            '1 Treasure (TAFR) 15\n'
            '2 Soldier\n'
            '// Sideboard\n'
            '1 Lightning Bolt (2ED) 162',
          );

          expect(result.hasTokenSection, isTrue);
          expect(result.unrecognized, isEmpty);
          expect(result.entries.map((e) => e.section), const [
            DeckSection.main,
            DeckSection.tokens,
            DeckSection.tokens,
            DeckSection.main,
          ]);
          expect(
            result.entries[1],
            const DeckEntry(
              qty: 1,
              name: 'Treasure',
              setCode: 'tafr',
              number: '15',
              section: DeckSection.tokens,
            ),
          );
        },
      );

      test('AC-1 - Header spelling is lenient; # comments do nothing', () {
        for (final header in [
          '//jetons',
          '// TOKENS :',
          '// Tokens',
          '//  Jetons ',
        ]) {
          final result = parser.parse('$header\n1 Treasure (TAFR) 15');
          expect(result.hasTokenSection, isTrue, reason: header);
          expect(
            result.entries.single.section,
            DeckSection.tokens,
            reason: header,
          );
        }
        final none = parser.parse('# jetons\n1 Treasure (TAFR) 15');
        expect(none.hasTokenSection, isFalse);
        expect(none.entries.single.section, DeckSection.main);
        final empty = parser.parse('1 Sol Ring\n// Jetons\n');
        expect(
          empty.hasTokenSection,
          isTrue,
          reason: 'section vide = autoritaire',
        );
        expect(empty.entries, hasLength(1));
      });

      test(
        'AC-1 - Section is not part of the key; reference deck has none',
        () {
          const a = DeckEntry(
            qty: 1,
            name: 'Treasure',
            setCode: 'tafr',
            number: '15',
          );
          const b = DeckEntry(
            qty: 1,
            name: 'Treasure',
            setCode: 'tafr',
            number: '15',
            section: DeckSection.tokens,
          );
          expect(a.key, b.key);
          expect(a, isNot(equals(b)));

          final result = parser.parse(referenceDecklist());
          expect(result.hasTokenSection, isFalse);
          expect(
            result.entries.every((e) => e.section == DeckSection.main),
            isTrue,
          );
        },
      );
    });

    group('Paires « A // B » (FT-023)', () {
      test('AC-1 - A line with two (SET) n° halves is a token pair', () {
        final result = parser.parse(
          '2x Treasure (TAFR) 15 // Soldier (TMKC) 3',
        );

        expect(result.unrecognized, isEmpty);
        expect(
          result.entries.single,
          const DeckEntry(
            qty: 2,
            name: 'Treasure',
            setCode: 'tafr',
            number: '15',
            back: CardRef(name: 'Soldier', setCode: 'tmkc', number: '3'),
          ),
        );
        expect(result.entries.single.key, const CardKey('tafr-15'));
        expect(result.entries.single.backKey, const CardKey('tmkc-3'));
      });

      test('AC-1 - Names containing // stay single cards', () {
        final result = parser.parse(
          '1 Wicked // Cursed (TWOE) 17\n1 Fire // Ice (APC) 128\n1 Treasure // Soldier',
        );

        expect(result.entries.map((e) => e.name), [
          'Wicked // Cursed',
          'Fire // Ice',
          'Treasure // Soldier',
        ]);
        expect(result.entries.every((e) => e.back == null), isTrue);
        expect(result.entries[0].setCode, 'twoe');
        expect(result.entries[2].backKey, isNull);
      });
    });

    group('Suffixes d\'export (FT-026)', () {
      test('AC-1 - Archidekt categories and Moxfield flags are ignored', () {
        final result = parser.parse(
          '1x Sol Ring (msc) 212 [Ramp]\n'
          '1x Garland, Royal Kidnapper (fic) 442 [Commander{top}]\n'
          '1x Desertion (plst) CN2-107 [Removal]\n'
          '1 Sol Ring [Ramp]\n'
          '1 Sol Ring (C21) 263 *F*\n'
          '2 Island (MH2) 483 *F* [Land]\n'
          '1 Treasure (TAFR) 15 // Soldier (TMKC) 3 [Jetons]',
        );

        expect(result.unrecognized, isEmpty);
        expect(result.entries, [
          const DeckEntry(
            qty: 1,
            name: 'Sol Ring',
            setCode: 'msc',
            number: '212',
          ),
          const DeckEntry(
            qty: 1,
            name: 'Garland, Royal Kidnapper',
            setCode: 'fic',
            number: '442',
          ),
          const DeckEntry(
            qty: 1,
            name: 'Desertion',
            setCode: 'plst',
            number: 'CN2-107',
          ),
          const DeckEntry(qty: 1, name: 'Sol Ring'),
          const DeckEntry(
            qty: 1,
            name: 'Sol Ring',
            setCode: 'c21',
            number: '263',
          ),
          const DeckEntry(
            qty: 2,
            name: 'Island',
            setCode: 'mh2',
            number: '483',
          ),
          const DeckEntry(
            qty: 1,
            name: 'Treasure',
            setCode: 'tafr',
            number: '15',
            back: CardRef(name: 'Soldier', setCode: 'tmkc', number: '3'),
          ),
        ]);
      });

      test('AC-1 - A real Archidekt export is fully recognized', () {
        final text = File('test/fixtures/decklists/archidekt.txt')
            .readAsStringSync();

        final result = parser.parse(text);

        expect(result.unrecognized, isEmpty);
        expect(result.entries, hasLength(76));
        expect(result.entries.fold(0, (s, e) => s + e.qty), 100);
        expect(
          result.entries.every((e) => e.setCode != null && e.number != null),
          isTrue,
        );
        final island = result.entries.firstWhere(
          (e) => e.name == 'Island' && e.setCode == 'mh2',
        );
        expect(island.qty, 12);
        expect(island.number, '483');
        final garland = result.entries.firstWhere(
          (e) => e.name == 'Garland, Royal Kidnapper',
        );
        expect((garland.setCode, garland.number), ('fic', '442'));
        final desertion = result.entries.firstWhere(
          (e) => e.name == 'Desertion',
        );
        expect((desertion.setCode, desertion.number), ('plst', 'CN2-107'));
      });
    });

    test('AC-1..4 - The reference decklist parses without rejects', () {
      final text = referenceDecklist();
      final expectedLines = text
          .split('\n')
          .map((l) => l.trim())
          .where(
            (l) => l.isNotEmpty && !l.startsWith('#') && !l.startsWith('//'),
          )
          .length;

      final result = parser.parse(text);

      expect(result.unrecognized, isEmpty);
      expect(result.entries, hasLength(expectedLines));
      expect(
        result.entries.every((e) => e.setCode != null && e.number != null),
        isTrue,
        reason: 'deck-test.txt is entirely in the full format',
      );
    });
  });

  group('FT-133 Unicode line separators', () {
    // AC-1 / AC-2 : U+2028 et U+2029 séparent deux cartes comme `\n`.
    for (final (name, sep) in const [
      ('U+2028', '\u2028'),
      ('U+2029', '\u2029'),
    ]) {
      test('Scenario: AC-1 / AC-2 - $name separates two cards (Magic)', () {
        // Given une decklist dont les lignes sont séparées par le séparateur
        final text =
            '32 Mountain (DMU) 280\n1 Giada, Font of Hope\n\n// Jetons\n'
            '2 Angel (TCMR) 1 // Clue (TNCC) 34\n'
            '1 Spider (TFDC) 12 // Beast (TM3C) 15\n';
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

    test('Scenario: AC-3 - Line numbers count the separators', () {
      final result = parser.parse('1 Sol Ring\u2028Sideboard\u20291 Island');

      expect(result.entries.map((e) => e.name), ['Sol Ring', 'Island']);
      expect(result.unrecognized, const [
        UnrecognizedLine(lineNumber: 2, raw: 'Sideboard'),
      ]);
    });

    test('AC-1 - The back of a token pair survives a separator', () {
      final result = parser.parse(
        '// Jetons\u20282 Angel (TCMR) 1 // Clue (TNCC) 34\u2029'
        '1 Spider (TFDC) 12 // Beast (TM3C) 15',
      );

      expect(result.entries.map((e) => (e.qty, e.name, e.back?.name)), [
        (2, 'Angel', 'Clue'),
        (1, 'Spider', 'Beast'),
      ]);
    });
  });
}
