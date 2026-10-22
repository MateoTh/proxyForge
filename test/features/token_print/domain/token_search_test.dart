import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/token_print/domain/models/token_art.dart';
import 'package:proxyforge/features/token_print/domain/ports/token_search_gateway.dart';
import 'package:proxyforge/features/token_print/domain/token_name_translator.dart';
import 'package:proxyforge/features/token_print/domain/token_search.dart';

import '../../../support/fixtures.dart';

class _FakeGateway implements TokenSearchGateway {
  _FakeGateway(this.cards);

  final List<Map<String, Object?>> cards;
  final queries = <String>[];
  final words = <List<String>?>[];

  @override
  Future<List<Map<String, Object?>>> searchTokens(
    String name, {
    List<String>? words,
  }) async {
    queries.add(name);
    this.words.add(words);
    return cards;
  }
}

List<Map<String, Object?>> _data(String fixture) => [
  for (final c in scryfallFixture('tokens/$fixture')['data']! as List)
    (c as Map).cast<String, Object?>(),
];

void main() {
  group('EN-002 AC-1 — recherche de jetons', () {
    test(
      'AC-1 - blank query returns nothing without calling the port',
      () async {
        final gateway = _FakeGateway(_data('search_goblin'));

        expect(await TokenSearch(gateway).search('   '), isEmpty);
        expect(gateway.queries, isEmpty);
      },
    );

    test('AC-1 - exact name first, then Scryfall order', () async {
      final gateway = _FakeGateway(_data('search_goblin'));

      final arts = await TokenSearch(gateway).search('  goblin ');

      expect(gateway.queries, ['goblin']);
      expect(
        [for (final a in arts) '${a.name} ${a.set} ${a.number}'],
        [
          'Goblin sld 2421',
          'Goblin tecl 6',
          'Goblin ttdm 12',
          'Goblin tdft 5',
          'Goblin Army thob 4',
          'Goblin Army thob 3',
        ],
      );
      final goblin = arts.first;
      expect(goblin.typeLine, 'Token Creature — Goblin');
      expect(goblin.power, '1');
      expect(goblin.toughness, '1');
      expect(goblin.hasPowerToughness, isTrue);
      expect(goblin.artCropUrl.host, 'cards.scryfall.io');
      expect(goblin.artCropUrl.path, contains('/art_crop/'));
    });

    test('AC-1 - double-faced token gives one candidate per face', () async {
      final gateway = _FakeGateway(_data('search_dfc_insect'));

      final arts = await TokenSearch(gateway).search('insect');

      expect([for (final a in arts) a.name], ['Insect', 'Saproling']);
      expect(arts.map((a) => a.typeLine), [
        'Token Creature — Insect',
        'Token Creature — Saproling',
      ]);
      expect(arts[0].artCropUrl, isNot(arts[1].artCropUrl));
    });

    test(
      'AC-1 - card without art_crop is skipped, emblem has no P/T',
      () async {
        final gateway = _FakeGateway([
          {
            'name': 'Goblin',
            'layout': 'token',
            'type_line': 'Token Creature — Goblin',
            'set': 'tx',
            'collector_number': '1',
            'image_uris': {'small': 'https://cards.scryfall.io/small/x.jpg'},
          },
          {
            'name': 'Liliana, Dreadhorde General Emblem',
            'layout': 'emblem',
            'type_line': 'Emblem — Liliana',
            'set': 'twar',
            'collector_number': '13',
            'artist': 'Chris Rallis',
            'image_uris': {
              'art_crop': 'https://cards.scryfall.io/art_crop/front/l.jpg',
            },
          },
        ]);

        final arts = await TokenSearch(gateway).search('liliana');

        expect(arts, [
          TokenArt(
            name: 'Liliana, Dreadhorde General Emblem',
            typeLine: 'Emblem — Liliana',
            set: 'twar',
            number: '13',
            artist: 'Chris Rallis',
            artCropUrl: Uri.parse(
              'https://cards.scryfall.io/art_crop/front/l.jpg',
            ),
          ),
        ]);
        expect(arts.single.hasPowerToughness, isFalse);
      },
    );
  });

  group('EN-003 AC-1 — texte de règles', () {
    test('AC-1 - oracle text from the card, empty is null', () async {
      final arts = await TokenSearch(
        _FakeGateway([..._data('search_treasure'), ..._data('search_goblin')]),
      ).search('treasure');

      expect(
        arts.first.oracleText,
        '{T}, Sacrifice this token: Add one mana of any color.',
      );
      expect(arts.where((a) => a.name == 'Goblin').first.oracleText, isNull);
    });

    test('AC-1 - oracle text from the face of a double-faced token', () async {
      final card = {
        'name': 'Food // Clue',
        'layout': 'double_faced_token',
        'set': 'tx',
        'collector_number': '9',
        'card_faces': [
          {
            'name': 'Food',
            'type_line': 'Token Artifact — Food',
            'oracle_text': '{2}, {T}, Sacrifice this token: You gain 3 life.',
            'image_uris': {'art_crop': 'https://cards.scryfall.io/a/f.jpg'},
          },
          {
            'name': 'Clue',
            'type_line': 'Token Artifact — Clue',
            'oracle_text': '{2}, Sacrifice this token: Draw a card.',
            'image_uris': {'art_crop': 'https://cards.scryfall.io/a/c.jpg'},
          },
        ],
      };

      final arts = await TokenSearch(_FakeGateway([card])).search('clue');

      expect(arts.map((a) => a.oracleText), [
        '{2}, Sacrifice this token: Draw a card.',
        '{2}, {T}, Sacrifice this token: You gain 3 life.',
      ]);
    });
  });

  group('FT-075 AC-1 — recherche en français', () {
    const translator = TokenNameTranslator({
      'gobelin': 'goblin',
      'armee': 'army',
    });

    test('AC-1 - French query sends the English words', () async {
      final gateway = _FakeGateway(_data('search_goblin'));

      final arts = await TokenSearch(
        gateway,
        translator: translator,
      ).search('Gobelin');

      expect(gateway.queries, ['Gobelin']);
      expect(gateway.words, [
        ['goblin'],
      ]);
      expect(arts.first.name, 'Goblin', reason: 'exact (translated) first');
    });

    test('AC-1 - exact match ignores word order', () async {
      final gateway = _FakeGateway(_data('search_goblin'));

      final arts = await TokenSearch(
        gateway,
        translator: translator,
      ).search('armée gobelin');

      expect(gateway.words.single, ['army', 'goblin']);
      expect(arts.first.name, 'Goblin Army');
    });

    test('AC-1 - English query: no words, as before', () async {
      final gateway = _FakeGateway(_data('search_goblin'));

      await TokenSearch(gateway, translator: translator).search('goblin');

      expect(gateway.words.single, isNull);
    });
  });
}
