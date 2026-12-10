import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/yugioh/yugioh_card_mapper.dart';
import 'package:proxyforge/features/forge/data/yugioh/yugioh_deck_parser.dart';
import 'package:proxyforge/features/forge/data/yugioh/yugioh_gateway.dart';
import 'package:proxyforge/features/forge/data/yugioh/yugioh_source.dart';
import 'package:proxyforge/features/forge/domain/decklist_export.dart';
import 'package:proxyforge/features/forge/domain/models/border_color.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/related_part.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/models/source_error.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_event.dart';
import 'package:proxyforge/features/forge/domain/printing_catalog.dart';

import '../../../../support/yugioh_fixtures.dart';

Uri _image(String passcode) =>
    Uri.parse('https://images.ygoprodeck.com/images/cards/$passcode.jpg');
Uri _small(String passcode) =>
    Uri.parse('https://images.ygoprodeck.com/images/cards_small/$passcode.jpg');

/// FT-118 AC-4 et AC-5 : la source Yu-Gi-Oh! sur un YGOPRODeck rejoué.
void main() {
  const parser = YugiohDeckParser();
  late FixtureYgoprodeck gateway;
  late YugiohSource source;

  setUp(() {
    gateway = FixtureYgoprodeck();
    source = YugiohSource(gateway: gateway);
  });

  Future<ResolveResult> resolve(String text) =>
      source.resolve(parser.parse(text).entries);

  group('FT-118 AC-4 mapper', () {
    test('a card carries passcode, English name, type and artworks', () {
      final card = FixtureYgoprodeck.cards('name_dark-magician').single;
      expect(card.passcode, '46986414');
      expect(card.name, 'Dark Magician');
      expect(card.type, 'Normal Monster');
      expect(card.localName, isNull);
      expect(card.artworks, hasLength(9));
      expect(
        card.artworks.first,
        YugiohArtwork(
          passcode: '46986414',
          image: _image('46986414'),
          thumbnail: _small('46986414'),
        ),
      );
    });

    test('a French answer keeps the English name', () {
      final cards = FixtureYgoprodeck.cards('names_fr');
      expect(cards.map((c) => c.name), [
        'Ash Blossom & Joyous Spring',
        'Dark Magician',
      ]);
      expect(cards.first.localName, 'Floraison de Cendres et Joyeux Printemps');
    });

    test('an unreadable or empty answer is no card', () {
      expect(ygoprodeckCards(null), isEmpty);
      expect(ygoprodeckCards(const {'error': 'No card matching'}), isEmpty);
      expect(
        ygoprodeckCards(const {
          'data': [
            {'id': 1, 'name': 'Sans image', 'card_images': <Object>[]},
          ],
        }),
        isEmpty,
      );
    });

    test('identity: the English name, normalized', () {
      expect(yugiohIdentity('  Dark  Magician '), 'dark magician');
      expect(yugiohIdentity('DARK MAGICIAN'), yugiohIdentity('Dark Magician'));
    });
  });

  group('FT-118 AC-4 resolution', () {
    test('a 71-card .ydk: one request, 41 cards', () async {
      final ydk = File('test/fixtures/yugioh/ycs_santiago_748906.ydk')
          .readAsStringSync();
      final r = await resolve(ydk);
      expect(gateway.requests, hasLength(1));
      expect(gateway.requests.single, startsWith('id=13597785,56651978,'));
      expect(r.notFound, isEmpty);
      expect(r.resolved, hasLength(41));
      final ash = r.resolved[const CardKey('ygo-14558127')]!;
      expect(ash.name, 'Ash Blossom & Joyous Spring');
      expect(ash.identity, 'ash blossom & joyous spring');
      expect(ash.set, 'ygo');
      expect(ash.number, '14558127');
      expect(ash.faces.single.imageUrl, _image('14558127'));
      expect(ash.thumbnailUrl, _small('14558127'));
      expect(ash.lang, 'en');
      expect(ash.lowRes, isFalse);
      expect(ash.illustration, isNull);
      expect(ash.borderColor, BorderColor.slate);
      expect(ash.kind, CardKind.card);
      expect(ash.details.faceNames, ['Ash Blossom & Joyous Spring']);
    });

    test('an English name, any case: the first artwork', () async {
      final r = await resolve('3 ash blossom & JOYOUS spring');
      expect(gateway.requests, ['name=ash blossom & JOYOUS spring']);
      final card = r.resolved.values.single;
      expect(card.name, 'Ash Blossom & Joyous Spring');
      expect(card.number, '14558127');
      expect(card.faces.single.imageUrl, _image('14558127'));
    });

    test('a French name gives the English card, in a second request', () async {
      final r = await resolve('3 Floraison de Cendres et Joyeux Printemps');
      expect(gateway.requests, [
        'name=Floraison de Cendres et Joyeux Printemps',
        'fr=Floraison de Cendres et Joyeux Printemps',
      ]);
      expect(r.notFound, isEmpty);
      expect(r.resolved.values.single.name, 'Ash Blossom & Joyous Spring');
    });

    test('order: passcodes, English names, then French names', () async {
      final r = await resolve(
        '3 14558127\n1 Accesscode Talker\n1 Magicien Sombre\n1 Nope',
      );
      expect(gateway.requests, [
        'id=14558127',
        'name=Accesscode Talker|Magicien Sombre|Nope',
        'fr=Magicien Sombre|Nope',
      ]);
      expect(r.resolved, hasLength(3));
      expect(r.notFound, [const NotFoundCard(name: 'Nope')]);
    });

    test('an unknown passcode with a name goes through the name', () async {
      final r = await resolve('1 Dark Magician 99999999');
      expect(gateway.requests, ['id=99999999', 'name=Dark Magician']);
      final card = r.resolved[const CardKey('ygo-99999999')]!;
      expect(card.name, 'Dark Magician');
      expect(card.number, '46986414');
    });

    test('an unknown passcode alone is not found', () async {
      final r = await resolve('1 99999999');
      expect(r.resolved, isEmpty);
      expect(r.notFound, [
        const NotFoundCard(
          name: '99999999',
          setCode: 'ygo',
          number: '99999999',
        ),
      ]);
    });

    test('an unknown name followed by a number is retried with it', () async {
      gateway = FixtureYgoprodeck(
        extra: [
          YugiohCard(
            passcode: '1234',
            name: 'Test Card 2000',
            type: 'Spell Card',
            artworks: [
              YugiohArtwork(
                passcode: '1234',
                image: _image('1234'),
                thumbnail: _small('1234'),
              ),
            ],
          ),
        ],
      );
      source = YugiohSource(gateway: gateway);
      final r = await resolve('2 Test Card 2000');
      expect(gateway.requests, [
        'id=2000',
        'name=Test Card',
        'name=Test Card 2000',
      ]);
      expect(r.notFound, isEmpty);
      expect(r.resolved.values.single.name, 'Test Card 2000');
    });

    test('a token is resolved by name, as a card', () async {
      final r = await resolve('4 Sheep Token');
      final card = r.resolved.values.single;
      expect(card.name, 'Sheep Token');
      expect(card.kind, CardKind.card);
      expect(card.parts, isEmpty);
    });

    test('art:n is ignored: the card is read by its name', () async {
      final r = await resolve('1 Dark Magician art:2');
      expect(r.resolved.values.single.number, '46986414');
    });

    test('cards are kept for the session, by passcode and by name', () async {
      await resolve('3 14558127\n1 Accesscode Talker');
      final before = gateway.requests.length;
      await resolve('2 14558127\n3 accesscode talker');
      expect(gateway.requests, hasLength(before));
      // Un introuvable n'est pas redemandé non plus.
      await resolve('1 Nope');
      final asked = gateway.requests.length;
      await resolve('1 Nope');
      expect(gateway.requests, hasLength(asked));
    });

    test('the name of a « name » entry may be a passcode', () async {
      final r = await source.resolve([
        const DeckEntry(qty: 1, name: '14558127'),
      ]);
      expect(gateway.requests, ['id=14558127']);
      expect(r.resolved.values.single.name, 'Ash Blossom & Joyous Spring');
    });

    test('progress: one batch', () async {
      final calls = <(int, int, int)>[];
      await source.resolve(
        parser.parse('3 14558127\n1 86066372\n2 14558127').entries,
        onProgress: (u, i, n) => calls.add((u, i, n)),
      );
      expect(calls, [(2, 1, 1)]);
    });

    test(
      'a network failure is a source error, and is not remembered',
      () async {
        const error = SourceNetworkError(attempts: 3, timeoutSeconds: 30);
        final down = YugiohSource(gateway: FixtureYgoprodeck(error: error));
        await expectLater(
          down.resolve(parser.parse('3 14558127').entries),
          throwsA(error),
        );
      },
    );
  });

  group('FT-118 AC-5 other artworks', () {
    test('Dark Magician: 9 artworks, in the order of the API', () async {
      final printings = await source.printings('dark magician');
      expect(gateway.requests, ['name=dark magician']);
      final variants = PrintingCatalog.build(
        printings,
        current: const CardKey('ygo-46986414'),
      );
      expect(variants.map((v) => v.number), [
        '46986414',
        '46986415',
        '46986416',
        '46986417',
        '46986418',
        '46986419',
        '36996508',
        '46986420',
        '46986421',
      ]);
      expect(variants.first.isCurrent, isTrue);
      final p = variants[1].primary;
      expect(p.set, 'ygo');
      expect(p.name, 'Dark Magician');
      expect(p.lang, 'en');
      expect(p.thumbnailUrl, _small('46986415'));
      expect(p.faces.single.imageUrl, _image('46986415'));
      expect(p.printable, isTrue);
      expect(p.dated, isFalse, reason: 'an artwork has no date');
      expect(p.details.releaseYear, isNull);
    });

    test(
      '?id=46986415 alone: that artwork, and the 8 others on demand',
      () async {
        final r = await resolve('3 46986415');
        final card = r.resolved[const CardKey('ygo-46986415')]!;
        expect(card.name, 'Dark Magician');
        expect(card.number, '46986415');
        expect(card.faces.single.imageUrl, _image('46986415'));
        final variants = PrintingCatalog.build(
          await source.printings(card.identity!),
          current: const CardKey('ygo-46986415'),
        );
        expect(variants, hasLength(9));
        expect(variants.where((v) => v.isCurrent).single.number, '46986415');
        expect(variants.map((v) => v.number), contains('36996508'));
      },
    );

    test('a name with a passcode: that artwork', () async {
      final r = await resolve('3 Dark Magician 46986415');
      expect(
        r.resolved.values.single.faces.single.imageUrl,
        _image('46986415'),
      );
    });

    test('printings are asked once per card in a session', () async {
      await source.printings('dark magician');
      await source.printings('dark magician');
      expect(gateway.requests, hasLength(1));
    });

    test('a card with one artwork offers no other', () async {
      final printings = await source.printings('accesscode talker');
      expect(printings.single.number, '86066372');
    });

    test('an unknown identity has no printing', () async {
      expect(await source.printings('nope'), isEmpty);
    });

    test('no language strip', () async {
      expect(await source.printLanguages('ygo', '46986414'), isEmpty);
      expect(
        await source.printingsIn('dark magician', CardLanguage.fr),
        isEmpty,
      );
    });

    test(
      'the printed decklist writes « N name passcode », no sections',
      () async {
        final entries = parser
            .parse(
              'Main Deck\n3 14558127\n1 Dark Magician 46986415\n'
              'Extra Deck\n1 Accesscode Talker\nSide Deck\n1 Nope\n',
            )
            .entries;
        final r = await source.resolve(entries);
        expect(
          printedDecklist(entries, r.resolved, parser: parser),
          '3 Ash Blossom & Joyous Spring 14558127\n'
          '1 Dark Magician 46986415\n'
          '1 Accesscode Talker 86066372\n',
        );
      },
    );
  });
}
