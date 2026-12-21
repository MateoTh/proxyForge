import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/pokemon/pokemon_decklist_parser.dart';
import 'package:proxyforge/features/forge/data/yugioh/yugioh_deck_parser.dart';
import 'package:proxyforge/features/forge/domain/decklist_parser.dart';
import 'package:proxyforge/features/forge/domain/decklist_rewriter.dart';
import 'package:proxyforge/features/forge/domain/game/deck_detection.dart';
import 'package:proxyforge/features/forge/domain/game/deck_normalizer.dart';
import 'package:proxyforge/features/forge/domain/game/deck_parser.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';

const _dir = 'test/fixtures/yugioh';

String _fixture(String name) => File('$_dir/$name').readAsStringSync();

/// Quantité par passcode, dans l'ordre de première apparition.
Map<String, int> _quantities(Iterable<DeckEntry> entries) {
  final out = <String, int>{};
  for (final e in entries) {
    out[e.number!] = (out[e.number!] ?? 0) + e.qty;
  }
  return out;
}

/// FT-118 AC-1, AC-3 et AC-5 (écriture) : le parseur Yu-Gi-Oh!.
void main() {
  const parser = YugiohDeckParser();
  final ydk = _fixture('ycs_santiago_748906.ydk');
  final ydke = _fixture('ycs_santiago_748906.ydke.txt');
  final list = _fixture('ycs_santiago_748906.txt');

  group('FT-118 AC-1 .ydk', () {
    test('the fixture is a real .ydk: CRLF, 41 + 15 + 15 lines', () {
      expect(ydk, contains('#main\r\n13597785\r\n'));
      expect(
        RegExp(r'^\d+\r$', multiLine: true).allMatches(ydk),
        hasLength(71),
      );
    });

    test(
      'a .ydk becomes « quantity passcode » lines under titled sections',
      () {
        final text = parser.normalize(ydk);
        expect(
          text,
          startsWith('Main Deck\n3 13597785\n2 56651978\n1 85976588\n'),
        );
        expect(text, contains('\nExtra Deck\n1 27184601\n'));
        expect(text, contains('\nSide Deck\n3 84192580\n'));
        expect(text, isNot(contains('\r')));
        expect(text, isNot(contains('#')));
        expect(text, endsWith('3 14883228\n'));
      },
    );

    test('the conversion is idempotent and leaves any other text alone', () {
      final once = parser.normalize(ydk);
      expect(parser.normalize(once), once);
      expect(parser.normalize(list), list);
      expect(
        parser.normalize('3 Ash Blossom & Joyous Spring'),
        '3 Ash Blossom & Joyous Spring',
      );
      expect(parser.normalize(''), '');
    });

    test('71 cards, 41 distinct, no unrecognized line', () {
      final r = parser.parse(ydk);
      expect(r.unrecognized, isEmpty);
      expect(r.entries.fold(0, (n, e) => n + e.qty), 71);
      expect(r.entries.map((e) => e.key).toSet(), hasLength(41));
      expect(r.entries.every((e) => e.section == DeckSection.main), isTrue);
      expect(r.hasTokenSection, isFalse);
    });

    test('an empty section is omitted; #created by is a comment', () {
      expect(
        parser.normalize(
          '#created by Player\n#main\n14558127\n14558127\n'
          '#extra\n!side\n86066372\n',
        ),
        'Main Deck\n2 14558127\nSide Deck\n1 86066372\n',
      );
    });

    test('a line that is not a passcode stays, and is unrecognized', () {
      final r = parser.parse('#main\n14558127\nbonjour\n');
      expect(r.entries.single.number, '14558127');
      expect(r.unrecognized.single.raw, 'bonjour');
    });

    test('the parser is the deck normalizer of the game', () {
      expect(parser, isA<DeckNormalizer>());
      expect(parser, isA<DeckParser>());
    });
  });

  group('FT-118 AC-1 ydke://', () {
    test('the link gives the passcodes and quantities of the .ydk', () {
      final fromLink = parser.parse(ydke);
      expect(fromLink.unrecognized, isEmpty);
      expect(
        _quantities(fromLink.entries),
        _quantities(parser.parse(ydk).entries),
      );
      expect(parser.normalize(ydke), parser.normalize(ydk));
    });

    test('decoding: base64 of little-endian 32-bit passcodes', () {
      // 14558127 = 0x00DE23AF → AF 23 DE 00.
      expect(YugiohDeckParser.decodeYdke('ydke://ryPeAK8j3gA=!!!'), [
        [14558127, 14558127],
        <int>[],
        <int>[],
      ]);
    });

    test('an unreadable link is an unrecognized line, never an exception', () {
      for (final bad in [
        'ydke://###!!!',
        'ydke://ryPeAK8j!!!', // 6 octets : pas un multiple de 4
        'ydke://',
      ]) {
        expect(YugiohDeckParser.decodeYdke(bad), isNull, reason: bad);
        expect(parser.normalize(bad), bad);
        final r = parser.parse(bad);
        expect(r.entries, isEmpty);
        expect(r.unrecognized.single.raw, bad);
      }
    });
  });

  group('FT-118 AC-1 text lists', () {
    test('the YGOPRODeck list: 71 cards, headers ignored', () {
      final r = parser.parse(list);
      expect(r.unrecognized, isEmpty);
      expect(r.entries.fold(0, (n, e) => n + e.qty), 71);
      expect(r.entries.first, const DeckEntry(qty: 3, name: 'Elfnote Lucina'));
      expect(r.entries.every((e) => e.setCode == null), isTrue);
    });

    test('names keep & : , ! - quotes and digits', () {
      final names = parser.parse(list).entries.map((e) => e.name);
      expect(
        names,
        containsAll([
          'Ash Blossom & Joyous Spring',
          'Number 90: Galaxy-Eyes Photon Lord',
          'Ars Magna "Citrinitas"',
          'Hey, Space Trunade!',
          'Prohibited Power Patron Portal - Terminus',
          'S:P Little Knight',
        ]),
      );
    });

    test('quantity, optional x', () {
      expect(
        parser.parseLine('3x Ash Blossom & Joyous Spring'),
        const DeckEntry(qty: 3, name: 'Ash Blossom & Joyous Spring'),
      );
      expect(
        parser.parseLine('3 x Effect Veiler'),
        const DeckEntry(qty: 3, name: 'Effect Veiler'),
      );
      expect(parser.parseLine('0 Effect Veiler'), isNull);
    });

    test('« N passcode »: set ygo, the passcode as number and as name', () {
      final e = parser.parseLine('3 14558127')!;
      expect(e.qty, 3);
      expect(e.setCode, 'ygo');
      expect(e.number, '14558127');
      expect(e.name, '14558127');
      expect(e.key, const CardKey('ygo-14558127'));
    });

    test('leading zeros: 02729965 is 2729965 (same key)', () {
      expect(
        parser.parseLine('3 02729965')!.key,
        parser.parseLine('3 2729965')!.key,
      );
      expect(parser.parse('#main\n02729965\n2729965\n').entries.single.qty, 2);
    });

    test('passcodes of 4 to 9 digits, no « eight digits » rule', () {
      expect(parser.parseLine('1 10000')!.number, '10000');
      expect(parser.parseLine('1 300302022')!.number, '300302022');
      expect(parser.parseLine('1 5559570')!.number, '5559570');
    });

    test('« N name passcode »: the passcode designates the artwork', () {
      final e = parser.parseLine('3 Dark Magician 46986415')!;
      expect(e.name, 'Dark Magician');
      expect(e.setCode, 'ygo');
      expect(e.number, '46986415');
    });

    test('« N name art:n »: an artwork of Yugipedia, keyed by its card', () {
      final e = parser.parseLine('3 Dark Magician art:2')!;
      expect(e.name, 'Dark Magician');
      expect(e.setCode, 'art');
      expect(e.number, 'Dark Magician.2');
      final written = parser.parseLine('3 Dark Magician art:1132.2')!;
      expect(written.name, 'Dark Magician');
      expect((written.setCode, written.number), ('art', '1132.2'));
    });

    test('a trailing set code is tolerated and ignored', () {
      for (final code in ['LOB-EN005', 'LOB-005', 'LDK2-FRK01', '25TH-EN001']) {
        expect(
          parser.parseLine('1 Dark Magician $code'),
          const DeckEntry(qty: 1, name: 'Dark Magician'),
          reason: code,
        );
      }
      // « TG1-EM1 » est le nom d'une carte, pas un code.
      expect(parser.parseLine('1 TG1-EM1')!.name, 'TG1-EM1');
    });

    test('a bare passcode outside a .ydk is not recognized', () {
      final r = parser.parse('14558127\n3 Effect Veiler');
      expect(r.unrecognized.single.raw, '14558127');
      expect(r.entries.single.name, 'Effect Veiler');
    });

    test('a Magic line is not recognized', () {
      expect(parser.parseLine('4 Lightning Bolt (2ED) 162'), isNull);
    });

    test('headers and comments are ignored, never unrecognized', () {
      const text =
          '#created by Someone\n'
          '// ma liste\n'
          '== MONSTER CARDS (16 cards) == \n'
          '== SPELL CARDS (7 cards) ==\n'
          '== EXTRA DECK (2 cards) ==\n'
          'Main\nMain Deck\nMonsters\nMonsters (16)\nSpells:\nTraps\n'
          'Extra\nExtra Deck:\nSide\nSide Deck\nside deck (15)\n'
          '3 Effect Veiler\n';
      final r = parser.parse(text);
      expect(r.unrecognized, isEmpty);
      expect(r.entries.single.name, 'Effect Veiler');
    });

    test('[perso: name] is kept; a language suffix is dropped, no effect', () {
      final e = parser.parseLine('3 Effect Veiler [fr] [perso: Alter]')!;
      expect(e.name, 'Effect Veiler');
      expect(e.design, 'Alter');
      expect(e.lang, isNull);
      expect(parser.parseLine('3 14558127 [de]')!.number, '14558127');
    });
  });

  group('FT-118 AC-5 writing an artwork', () {
    test('printingSuffix is the passcode', () {
      expect(parser.printingSuffix('ygo', '46986415'), ' 46986415');
    });

    test('a name gains the passcode; a passcode is replaced', () {
      String choose(String text, String key) => rewriteDecklist(
        text,
        key: CardKey(key),
        set: 'ygo',
        number: '46986415',
        parser: parser,
      );
      expect(
        choose('3 Dark Magician', 'name-Dark Magician'),
        '3 Dark Magician 46986415',
      );
      expect(choose('3 46986414', 'ygo-46986414'), '3 46986415');
      expect(
        choose('3x Dark Magician 46986414 [perso: A]\n', 'ygo-46986414'),
        '3x Dark Magician 46986415 [perso: A]\n',
      );
      expect(
        choose('1 Dark Magician LOB-EN005', 'name-Dark Magician'),
        '1 Dark Magician 46986415',
      );
    });

    test('the rewritten line reads back as the same artwork', () {
      for (final line in ['3 Dark Magician 46986415', '3 46986415']) {
        final e = parser.parseLine(line)!;
        expect((e.setCode, e.number), ('ygo', '46986415'));
      }
    });
  });

  group('FT-118 AC-3 signature', () {
    const magicList =
        '1 Kambal, Profiteering Mayor (OTJ) 211\n4 Lightning Bolt (2ED) 162';
    final parsers = <GameId, DeckParser>{
      GameId.magic: const DecklistParser(),
      GameId.pokemon: const PokemonDecklistParser(),
      GameId.yugioh: parser,
    };

    test('lines that no other game would write', () {
      expect(parser.signatureCount('ydke://ryPeAK8j3gA=!!!'), 1);
      expect(parser.signatureCount('#main\n#extra\n!side'), 3);
      expect(parser.signatureCount('== MONSTER CARDS (16 cards) =='), 1);
      expect(parser.signatureCount('14558127'), 1);
      expect(parser.signatureCount('3 14558127'), 1);
      expect(parser.signatureCount('3 Dark Magician 46986415'), 1);
      expect(parser.signatureCount('3 Dark Magician art:2'), 1);
      expect(parser.signatureCount('1 Dark Magician LOB-EN005'), 1);
      expect(parser.signatureCount(ydk), 74);
    });

    test('a bare « quantity + name » list signs nothing', () {
      expect(parser.signatureCount('3 Ash Blossom & Joyous Spring'), 0);
      expect(parser.signatureCount('Main Deck\n3 Effect Veiler\n#comment'), 0);
    });

    test('Pokémon and Magic decklists: 0 Yu-Gi-Oh! signature', () {
      expect(
        parser.signatureCount(
          File('test/fixtures/pokemon/limitless_32026.txt').readAsStringSync(),
        ),
        0,
      );
      expect(
        parser.signatureCount(
          File('test/fixtures/decklists/archidekt.txt').readAsStringSync(),
        ),
        0,
      );
      expect(parser.signatureCount(magicList), 0);
    });

    test('K5: a .ydk or a ydke:// pasted in Magic points to Yu-Gi-Oh!', () {
      for (final text in [ydk, ydke]) {
        expect(
          detectDeckGame(text, current: GameId.magic, parsers: parsers),
          const DeckOfOtherGame(GameId.yugioh),
        );
        expect(
          detectDeckGame(text, current: GameId.pokemon, parsers: parsers),
          const DeckOfOtherGame(GameId.yugioh),
        );
      }
    });

    test('a bare list of names suggests nothing, in any direction', () {
      const names = '3 Ash Blossom & Joyous Spring\n1 Accesscode Talker';
      for (final current in parsers.keys) {
        expect(
          detectDeckGame(names, current: current, parsers: parsers),
          const DeckFits(),
          reason: current.name,
        );
      }
    });

    test('Magic and Pokémon lists in Yu-Gi-Oh! point back to their game', () {
      expect(
        detectDeckGame(magicList, current: GameId.yugioh, parsers: parsers),
        const DeckOfOtherGame(GameId.magic),
      );
      expect(
        detectDeckGame(
          '3 Charizard ex OBF 125\n4 Arven SVI 166',
          current: GameId.yugioh,
          parsers: parsers,
        ),
        const DeckSuggestsGame(GameId.pokemon),
      );
      expect(
        detectDeckGame(ydk, current: GameId.yugioh, parsers: parsers),
        const DeckFits(),
      );
    });
  });

  group('FT-133 Unicode line separators', () {
    // AC-1 / AC-2 : U+2028 et U+2029 séparent deux cartes comme `\n`.
    for (final (name, sep) in const [
      ('U+2028', '\u2028'),
      ('U+2029', '\u2029'),
    ]) {
      test('Scenario: AC-1 / AC-2 - $name separates two cards (Yu-Gi-Oh!)', () {
        // Given une decklist dont les lignes sont séparées par le séparateur
        final text = list;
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

    test('Scenario: AC-5 - A .ydk pasted with separators is still a .ydk', () {
      for (final sep in const ['\u2028', '\u2029']) {
        // Given un .ydk dont les lignes sont séparées par le séparateur
        final pasted = ydk.replaceAll(RegExp(r'\r\n|\r|\n'), sep);
        // Then Yu-Gi-Oh! compte autant de lignes signées
        expect(parser.signatureCount(ydk), greaterThan(1));
        expect(parser.signatureCount(pasted), parser.signatureCount(ydk));
        // And la conversion et la lecture donnent le même deck
        expect(parser.normalize(pasted), parser.normalize(ydk));
        expect(parser.parse(pasted).entries, parser.parse(ydk).entries);
        expect(parser.parse(pasted).unrecognized, isEmpty);
      }
    });

    test('AC-5 - A ydke:// link followed by a separator is decoded', () {
      final link = ydke.trim();
      expect(
        parser.normalize('$link\u20283 14558127'),
        parser.normalize('$link\n3 14558127'),
      );
    });
  });
}
