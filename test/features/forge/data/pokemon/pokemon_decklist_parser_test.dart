import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/pokemon/pokemon_decklist_parser.dart';
import 'package:proxyforge/features/forge/domain/decklist_export.dart';
import 'package:proxyforge/features/forge/domain/decklist_rewriter.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';

/// FT-112 AC-1 : l'export Pokémon TCG Live (Limitless, PTCGL).
void main() {
  const parser = PokemonDecklistParser();

  group('FT-112 AC-1 the Limitless export', () {
    final text = File('test/fixtures/pokemon/limitless_32026.txt')
        .readAsStringSync();
    final result = parser.parse(text);

    test('section headers and the total are not errors', () {
      expect(result.unrecognized, isEmpty);
    });

    test('29 lines, 60 cards', () {
      expect(result.entries, hasLength(29));
      expect(result.entries.fold<int>(0, (n, e) => n + e.qty), 60);
    });

    test('« 6 Grass Energy MEE 9 » is 6 × mee 9', () {
      expect(
        result.entries[24],
        const DeckEntry(
          qty: 6,
          name: 'Grass Energy',
          setCode: 'mee',
          number: '9',
        ),
      );
    });

    test('names keep apostrophes and spaces', () {
      expect(
        result.entries[2],
        const DeckEntry(
          qty: 2,
          name: "Lillie's Clefairy ex",
          setCode: 'jtg',
          number: '56',
        ),
      );
    });

    test('no token section, ever', () {
      expect(result.hasTokenSection, isFalse);
      expect(
        result.entries.every((e) => e.section == DeckSection.main),
        isTrue,
      );
    });
  });

  group('FT-112 AC-1 line forms', () {
    DeckEntry? line(String l) => parser.parseLine(l);

    test('a name alone', () {
      expect(
        line('4 Professor\'s Research'),
        const DeckEntry(qty: 4, name: "Professor's Research"),
      );
    });

    test('promo and hyphenated codes, alphanumeric numbers', () {
      expect(
        line('1 Pikachu PR-SV 27'),
        const DeckEntry(
          qty: 1,
          name: 'Pikachu',
          setCode: 'pr-sv',
          number: '27',
        ),
      );
      expect(
        line('1 Charizard ex PAF 234'),
        const DeckEntry(
          qty: 1,
          name: 'Charizard ex',
          setCode: 'paf',
          number: '234',
        ),
      );
      expect(line('1 Pikachu VMAX SWSHP SWSH062')?.number, 'SWSH062');
      expect(line('2 Iono 30C 12')?.setCode, '30c');
    });

    test('leading zeros do not make another printing', () {
      expect(line('1 Charizard ex PAF 054')?.key, const CardKey('paf-54'));
      expect(line('1 Charizard ex PAF 54')?.key, const CardKey('paf-54'));
    });

    test('names in capitals keep their suffix (V, VMAX, GX, EX)', () {
      expect(
        line('1 Charizard VMAX DAA 20'),
        const DeckEntry(
          qty: 1,
          name: 'Charizard VMAX',
          setCode: 'daa',
          number: '20',
        ),
      );
      expect(line('1 Pikachu V')?.name, 'Pikachu V');
    });

    test('the old Pokémon TCG Online star prefix is tolerated', () {
      expect(line('* 4 Ultra Ball SVI 196')?.key, const CardKey('svi-196'));
    });

    test('language and design suffixes, as on Magic', () {
      final e = line('2 Charizard ex OBF 125 [fr] [perso: Dracau]')!;
      expect(e.key, const CardKey('obf-125'));
      expect(e.lang, CardLanguage.fr);
      expect(e.design, 'Dracau');
    });

    test('a Magic line is not a Pokémon line', () {
      expect(line('1 Sol Ring (C21) 263'), isNull);
    });

    test('headers, totals, comments and zero quantities are not cards', () {
      for (final l in [
        'Pokémon: 20',
        'Pokemon - 20',
        'Trainer: 26',
        'Energy: 14',
        'Total Cards: 60',
        '0 Pikachu SVI 1',
      ]) {
        expect(line(l), isNull, reason: l);
      }
      final r = parser.parse('Pokémon: 1\n1 Pikachu SVI 1\n\nTotal Cards: 1\n');
      expect(r.unrecognized, isEmpty);
      expect(r.entries, hasLength(1));
    });

    test('an unknown line is reported', () {
      final r = parser.parse('1 Pikachu SVI 1\nhello world\n');
      expect(r.unrecognized.single.raw, 'hello world');
      expect(r.unrecognized.single.lineNumber, 2);
    });
  });

  group('FT-112 the deck is written back in the Pokémon format', () {
    test('choosing another artwork rewrites « SET n » in place', () {
      const text = '4 Charizard ex OBF 125 [fr]\n2 Iono PAL 185\n';
      expect(
        rewriteDecklist(
          text,
          key: const CardKey('obf-125'),
          set: 'paf',
          number: '54',
          parser: parser,
        ),
        '4 Charizard ex PAF 54 [fr]\n2 Iono PAL 185\n',
      );
    });

    test('a name alone gains its printing', () {
      expect(
        rewriteDecklist(
          '1 Charizard ex\n',
          key: const CardKey('name-Charizard ex'),
          set: 'obf',
          number: '125',
          parser: parser,
        ),
        '1 Charizard ex OBF 125\n',
      );
    });

    test('a split card writes one line per group', () {
      expect(
        rewriteCardLines(
          '4 Charizard ex OBF 125\n',
          lineKeys: {const CardKey('obf-125')},
          groups: const [
            CardLine(qty: 3, set: 'obf', number: '125'),
            CardLine(qty: 1, set: 'paf', number: '54'),
          ],
          parser: parser,
        ),
        '3 Charizard ex OBF 125\n1 Charizard ex PAF 54\n',
      );
    });

    test('the printed decklist reads back as Pokémon', () {
      final card = ResolvedCard(
        key: const CardKey('obf-125'),
        name: 'Charizard ex',
        set: 'obf',
        number: '125',
        faces: [
          CardFace(
            side: FaceSide.front,
            imageUrl: Uri.parse('https://a/b.png'),
          ),
        ],
      );
      final text = printedDecklist(
        [
          const DeckEntry(
            qty: 2,
            name: 'Charizard ex',
            setCode: 'obf',
            number: '125',
          ),
        ],
        {card.key: card},
        parser: parser,
      );
      expect(text, '2 Charizard ex OBF 125\n');
      expect(parser.parse(text).entries.single.key, card.key);
    });
  });

  group('FT-133 Unicode line separators', () {
    // AC-1 / AC-2 : U+2028 et U+2029 séparent deux cartes comme `\n`.
    for (final (name, sep) in const [
      ('U+2028', '\u2028'),
      ('U+2029', '\u2029'),
    ]) {
      test('Scenario: AC-1 / AC-2 - $name separates two cards (Pokémon)', () {
        // Given une decklist dont les lignes sont séparées par le séparateur
        final text = File('test/fixtures/pokemon/limitless_32026.txt')
            .readAsStringSync();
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
