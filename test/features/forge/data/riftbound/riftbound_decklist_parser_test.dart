import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/pokemon/pokemon_decklist_parser.dart';
import 'package:proxyforge/features/forge/data/riftbound/riftbound_decklist_parser.dart';
import 'package:proxyforge/features/forge/domain/decklist_parser.dart';
import 'package:proxyforge/features/forge/domain/decklist_rewriter.dart';
import 'package:proxyforge/features/forge/domain/game/deck_detection.dart';
import 'package:proxyforge/features/forge/domain/game/deck_parser.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';

import '../../../../support/riftbound_fixtures.dart';

/// FT-119 AC-2, AC-3 et AC-5 : l'export « Text list » de Piltover Archive,
/// sa signature et l'écriture d'une impression.
void main() {
  const parser = RiftboundDecklistParser();
  final volibear = riftboundFixture('piltover_volibear.txt');
  final akali = riftboundFixture('piltover_akali_sideboard.txt');
  final article = riftboundFixture('riot_article.txt');

  int cards(String text) =>
      parser.parse(text).entries.fold(0, (sum, e) => sum + e.qty);

  group('FT-119 AC-2 the Piltover Archive export', () {
    test('Scenario: AC-2 - Headers are not errors', () {
      // Given l'export Piltover Archive du deck Akali, avec réserve
      // When je le lis comme une decklist Riftbound
      final parsed = parser.parse(akali);
      // Then aucune ligne n'est « non reconnue »
      expect(parsed.unrecognized, isEmpty);
      // And je lis 33 lignes de cartes pour 66 cartes
      expect(parsed.entries, hasLength(33));
      expect(cards(akali), 66);
    });

    test('the Volibear deck: 21 lines, 56 cards, runes included', () {
      final parsed = parser.parse(volibear);
      expect(parsed.unrecognized, isEmpty);
      expect(parsed.entries, hasLength(21));
      expect(cards(volibear), 56);
      expect(parsed.entries.last, const DeckEntry(qty: 4, name: 'Fury Rune'));
    });

    test('a card quoted twice keeps its two lines (sideboard)', () {
      final twice = parser
          .parse(akali)
          .entries
          .where((e) => e.name == 'Twilight Shroud');
      expect(twice.map((e) => e.qty), [1, 1]);
    });

    test('Riot article headers: Main Deck, Rune Pool, no colon', () {
      final parsed = parser.parse(article);
      expect(parsed.unrecognized, isEmpty);
      expect(parsed.entries, hasLength(11));
      expect(cards(article), 26);
    });

    test('headers with or without colon and count, any case', () {
      for (final header in [
        'Legend:',
        'Legend',
        'Champion:',
        'MainDeck:',
        'Main Deck',
        'Main Deck (40)',
        'Battlefields:',
        'Battlefields (3):',
        'Runes:',
        'Runes (12)',
        'Rune Pool',
        'Sideboard:',
        'sideboard',
      ]) {
        final parsed = parser.parse('$header\n1 Defy');
        expect(parsed.unrecognized, isEmpty, reason: header);
        expect(parsed.entries.single.name, 'Defy', reason: header);
        expect(parser.parseLine(header), isNull, reason: header);
      }
    });

    test('N Name and Nx Name', () {
      expect(
        parser.parseLine('3 Vi, Destructive'),
        const DeckEntry(qty: 3, name: 'Vi, Destructive'),
      );
      expect(
        parser.parseLine('3x Vi - Destructive'),
        const DeckEntry(qty: 3, name: 'Vi - Destructive'),
      );
      expect(parser.parseLine('0 Defy'), isNull);
    });

    test('N Name SET-NUM, any case, in every number form', () {
      DeckEntry line(String code) => parser.parseLine('3 Jinx, Rebel $code')!;
      for (final (code, set, number) in [
        ('OGN-202a', 'ogn', '202a'),
        ('ogn-202A', 'ogn', '202a'),
        ('OGN-300s', 'ogn', '300s'),
        ('OGN-300*', 'ogn', '300s'),
        ('RAD-R04a', 'rad', 'r04a'),
        ('VEN-SP1', 'ven', 'sp1'),
        ('UNL-T02', 'unl', 't02'),
        ('OGN-7', 'ogn', '007'),
      ]) {
        final e = line(code);
        expect((e.qty, e.name), (3, 'Jinx, Rebel'), reason: code);
        expect((e.setCode, e.number), (set, number), reason: code);
      }
    });

    test('a hyphenated name is not a printing', () {
      expect(
        parser.parseLine('2 Tomb-Raider Barbara'),
        const DeckEntry(qty: 2, name: 'Tomb-Raider Barbara'),
      );
    });

    test('[perso: …] is kept, [fr] is tolerated without effect', () {
      final perso = parser.parseLine('3 Vi, Destructive [perso: Vi alter]')!;
      expect(perso.name, 'Vi, Destructive');
      expect(perso.design, 'Vi alter');
      final fr = parser.parseLine('3 Vi, Destructive OGN-036 [fr]')!;
      expect(
        (fr.name, fr.setCode, fr.number),
        ('Vi, Destructive', 'ogn', '036'),
      );
      expect(fr.lang, isNull);
    });

    test('Magic line, Tabletop Simulator code, Deck code: unrecognized', () {
      const text =
          '4 Lightning Bolt (2ED) 162\n'
          'OGN-249-1 OGN-036-1 OGN-036-1 OGN-126-1 OGN-007-1\n'
          'VEN-139-2 OGN-039-1 UNL-R01a UNL-R01a VEN-038-2\n'
          'CIAAAAAAAAAQCAAAA4AACAIBAEAQ\n';
      final parsed = parser.parse(text);
      expect(parsed.entries, isEmpty);
      expect(parsed.unrecognized.map((u) => u.lineNumber), [1, 2, 3, 4]);
    });

    test('comments and blank lines are skipped', () {
      final parsed = parser.parse('# deck\n\n// note\n1 Defy\n');
      expect(parsed.unrecognized, isEmpty);
      expect(parsed.entries.single.name, 'Defy');
    });
  });

  group('FT-119 AC-3 signature', () {
    test('own headers, rune lines and SET-NUM codes sign', () {
      expect(parser.signatureCount('Legend:'), 1);
      expect(parser.signatureCount('Champion:'), 1);
      expect(parser.signatureCount('Battlefields (3)'), 1);
      expect(parser.signatureCount('Runes:'), 1);
      expect(parser.signatureCount('Rune Pool'), 1);
      for (final rune in ['Fury', 'Calm', 'Mind', 'Body', 'Chaos', 'Order']) {
        expect(parser.signatureCount('6 $rune Rune'), 1, reason: rune);
      }
      expect(parser.signatureCount('3 Jinx, Rebel OGN-202a'), 1);
      expect(parser.signatureCount('4 Fury Rune OGN-007a'), 1);
    });

    test('MainDeck, Main Deck and Sideboard do not sign', () {
      expect(parser.signatureCount('MainDeck:\nMain Deck\nSideboard:'), 0);
    });

    test('a bare « quantity + name » list signs nothing', () {
      expect(parser.signatureCount('3 Defy\n2 Hush\n1 Vi, Destructive'), 0);
    });

    test('the two exports are signed', () {
      // Legend, Champion, Battlefields, Runes + deux lignes de runes.
      expect(parser.signatureCount(volibear), 6);
      expect(parser.signatureCount(akali), 6);
    });

    const parsers = <GameId, DeckParser>{
      GameId.magic: DecklistParser(),
      GameId.pokemon: PokemonDecklistParser(),
      GameId.riftbound: RiftboundDecklistParser(),
    };

    test('Scenario: AC-3 - A Riftbound decklist pasted in Magic', () {
      for (final export in [volibear, akali]) {
        // Given le jeu courant est Magic (ou Pokémon)
        for (final current in [GameId.magic, GameId.pokemon]) {
          // When je colle l'export Piltover Archive
          // Then l'app propose « Passer à Riftbound »
          expect(
            detectDeckGame(export, current: current, parsers: parsers),
            const DeckSuggestsGame(GameId.riftbound),
            reason: current.name,
          );
        }
      }
    });

    test('a Magic or Pokémon decklist pasted in Riftbound names its game', () {
      const magic = '4 Lightning Bolt (2ED) 162\n1 Sol Ring (C21) 263';
      final pokemon = File('test/fixtures/pokemon/limitless_32026.txt')
          .readAsStringSync();
      expect(
        detectDeckGame(magic, current: GameId.riftbound, parsers: parsers),
        const DeckOfOtherGame(GameId.magic),
      );
      expect(
        detectDeckGame(pokemon, current: GameId.riftbound, parsers: parsers),
        const DeckSuggestsGame(GameId.pokemon),
      );
    });

    test('a bare list suggests nothing, in any game', () {
      const bare = '3 Defy\n2 Hush\n1 Sol Ring';
      for (final current in parsers.keys) {
        expect(
          detectDeckGame(bare, current: current, parsers: parsers),
          const DeckFits(),
          reason: current.name,
        );
      }
    });

    test('a Riftbound export fits Riftbound', () {
      expect(
        detectDeckGame(akali, current: GameId.riftbound, parsers: parsers),
        const DeckFits(),
      );
    });
  });

  group('FT-119 AC-5 writing a printing', () {
    test('printingSuffix writes SET-NUM as Piltover Archive codes it', () {
      expect(parser.printingSuffix('ogn', '202a'), ' OGN-202a');
      expect(parser.printingSuffix('ogn', '300s'), ' OGN-300s');
      expect(parser.printingSuffix('rad', 'r04a'), ' RAD-R04a');
      expect(parser.printingSuffix('ven', 'sp1'), ' VEN-SP1');
    });

    test('withoutPrinting removes the code only', () {
      expect(parser.withoutPrinting('3 Jinx, Rebel OGN-202a'), '3 Jinx, Rebel');
      expect(parser.withoutPrinting('3x Jinx, Rebel'), '3x Jinx, Rebel');
      expect(
        parser.withoutPrinting('2 Tomb-Raider Barbara'),
        '2 Tomb-Raider Barbara',
      );
    });

    test('Scenario: AC-5 - Choosing an alt-art rewrites the line', () {
      // Given « 3 Kai'Sa, Survivor » résolu en OGN-039
      const text = "MainDeck:\n3 Kai'Sa, Survivor\n1 Defy\n";
      final key = parser.parseLine("3 Kai'Sa, Survivor")!.key;
      // When je choisis l'impression OGN-039a à l'Aperçu
      final rewritten = rewriteDecklist(
        text,
        key: key,
        set: 'ogn',
        number: '039a',
        parser: parser,
      );
      // Then la ligne devient « 3 Kai'Sa, Survivor OGN-039a »
      expect(rewritten, "MainDeck:\n3 Kai'Sa, Survivor OGN-039a\n1 Defy\n");
      // And elle se relit comme 3 × OGN-039a
      final again = parser.parse(rewritten).entries.first;
      expect((again.qty, again.setCode, again.number), (3, 'ogn', '039a'));
      // Une autre impression remplace la première.
      expect(
        rewriteDecklist(
          rewritten,
          key: again.key,
          set: 'ven',
          number: 'sp1',
          parser: parser,
        ),
        "MainDeck:\n3 Kai'Sa, Survivor VEN-SP1\n1 Defy\n",
      );
    });
  });

  group('FT-133 Unicode line separators', () {
    // AC-1 / AC-2 : U+2028 et U+2029 séparent deux cartes comme `\n`.
    for (final (name, sep) in const [
      ('U+2028', '\u2028'),
      ('U+2029', '\u2029'),
    ]) {
      test('Scenario: AC-1 / AC-2 - $name separates two cards (Riftbound)', () {
        // Given une decklist dont les lignes sont séparées par le séparateur
        final text = akali;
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

    test('AC-5 - The signature count ignores which separator is used', () {
      for (final sep in const ['\u2028', '\u2029']) {
        final pasted = akali.replaceAll(RegExp(r'\r\n|\r|\n'), sep);
        expect(parser.signatureCount(akali), greaterThan(1));
        expect(parser.signatureCount(pasted), parser.signatureCount(akali));
      }
    });
  });
}
