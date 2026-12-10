import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/lorcana/lorcana_gateway.dart';
import 'package:proxyforge/features/forge/data/lorcana/lorcana_index_store.dart';
import 'package:proxyforge/features/forge/data/lorcana/lorcanajson_card_mapper.dart';
import 'package:proxyforge/features/forge/data/lorcana/lorcanajson_gateway.dart';
import 'package:proxyforge/features/forge/data/magic/http_scryfall_gateway.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/source_error.dart';

import '../../../../support/lorcana_fixtures.dart';

/// FT-116 AC-5 : LorcanaJSON, un index par langue gardé sur disque et
/// revalidé par `metadata.json`.
void main() {
  const metadata = '/files/current/en/metadata.json';
  const index = '/files/current/en/allCards.json';
  String fixture(String lang) =>
      File('$lorcanaFixtures/lorcanajson/allCards_$lang.json')
          .readAsStringSync();

  LorcanaCard card(List<LorcanaCard> cards, String key) =>
      cards.firstWhere((c) => c.key == key);

  group('FT-116 AC-5 index on disk', () {
    test(
      'first call: metadata, then the index, written to the store',
      () async {
        final http = LorcanaHttp();
        final store = MemoryIndexStore();
        final gateway = fixtureLorcanaJson(http: http, store: store);
        final cards = await gateway.cards(CardLanguage.en);
        expect(http.paths, [metadata, index]);
        expect(http.requests.every((u) => u.host == 'lorcanajson.org'), isTrue);
        expect(http.requests.every((u) => u.scheme == 'https'), isTrue);
        expect(store.writes, ['en']);
        expect(store.entries['en'], fixture('en'));
        expect(cards, isNotEmpty);
        expect(
          http.headers.every(
            (h) => h['User-Agent'] == HttpScryfallGateway.userAgent,
          ),
          isTrue,
        );
      },
    );

    test('next session, same date: metadata only, then the disk', () async {
      final http = LorcanaHttp();
      final store = MemoryIndexStore({'en': fixture('en')});
      final cards = await fixtureLorcanaJson(
        http: http,
        store: store,
      ).cards(CardLanguage.en);
      expect(http.paths, [metadata]);
      expect(store.writes, isEmpty);
      expect(card(cards, '9-53').fullName, 'Elsa - Snow Queen');
    });

    test('a new date: the index is downloaded again and replaced', () async {
      final http = LorcanaHttp()
        ..bodies['en/metadata.json'] = jsonEncode({
          'formatVersion': '2.4.1',
          'generatedOn': '2026-12-01T08:00:00',
          'language': 'en',
        });
      final old = jsonEncode({
        'metadata': {'generatedOn': '2026-11-08T19:41:39'},
        'sets': <String, Object?>{},
        'cards': <Object?>[],
      });
      final store = MemoryIndexStore({'en': old});
      // L'index servi garde l'ancienne date : seul metadata.json décide.
      final cards = await fixtureLorcanaJson(
        http: http,
        store: store,
      ).cards(CardLanguage.en);
      expect(http.paths, [metadata, index]);
      expect(store.writes, ['en']);
      expect(cards, isNotEmpty);
    });

    test('metadata unreachable, index on disk: the disk is read', () async {
      final http = LorcanaHttp(down: {'metadata.json'});
      final store = MemoryIndexStore({'en': fixture('en')});
      final cards = await fixtureLorcanaJson(
        http: http,
        store: store,
      ).cards(CardLanguage.en);
      expect(card(cards, '9-53').fullName, 'Elsa - Snow Queen');
      expect(http.paths, [metadata, metadata, metadata]);
    });

    test(
      'neither index nor network: SourceNetworkError after 3 tries',
      () async {
        final http = LorcanaHttp(down: {'lorcanajson.org'});
        await expectLater(
          fixtureLorcanaJson(http: http).cards(CardLanguage.en),
          throwsA(const SourceNetworkError(attempts: 3, timeoutSeconds: 60)),
        );
        expect(http.paths, [metadata, metadata, metadata]);
      },
    );

    test('a 5xx is retried, then is a network error', () async {
      final http = LorcanaHttp(status: {'allCards.json': 503});
      await expectLater(
        fixtureLorcanaJson(http: http).cards(CardLanguage.en),
        throwsA(isA<SourceNetworkError>()),
      );
      expect(http.paths, [metadata, index, index, index]);
    });

    test('a 4xx is rejected, without a retry', () async {
      final http = LorcanaHttp(status: {'metadata.json': 403});
      await expectLater(
        fixtureLorcanaJson(http: http).cards(CardLanguage.en),
        throwsA(const SourceRejected(status: 403, details: null)),
      );
      expect(http.paths, [metadata]);
    });

    test('a language is asked once per session', () async {
      final http = LorcanaHttp();
      final gateway = fixtureLorcanaJson(http: http);
      final first = gateway.cards(CardLanguage.en);
      final second = gateway.cards(CardLanguage.en);
      expect(await first, same(await second));
      await gateway.cards(CardLanguage.en);
      expect(http.paths, [metadata, index]);
      await gateway.cards(CardLanguage.fr);
      expect(http.paths.skip(2), [
        '/files/current/fr/metadata.json',
        '/files/current/fr/allCards.json',
      ]);
    });

    test('a failed request is not kept', () async {
      final http = LorcanaHttp(down: {'lorcanajson.org'});
      final gateway = fixtureLorcanaJson(http: http);
      await expectLater(
        gateway.cards(CardLanguage.en),
        throwsA(isA<SourceError>()),
      );
      http.down.clear();
      expect(await gateway.cards(CardLanguage.en), isNotEmpty);
    });

    test('an unreadable file on disk is downloaded again', () async {
      final http = LorcanaHttp();
      final store = MemoryIndexStore({'en': '{"cards": ['});
      final cards = await fixtureLorcanaJson(
        http: http,
        store: store,
      ).cards(CardLanguage.en);
      expect(http.paths, [metadata, index]);
      expect(cards, isNotEmpty);
      expect(store.entries['en'], fixture('en'));
    });

    test('the source and its languages', () {
      final gateway = fixtureLorcanaJson();
      expect(gateway.sourceName, 'LorcanaJSON');
      expect(gateway.sourceHost, 'lorcanajson.org');
      expect(gateway.languages, const [
        CardLanguage.en,
        CardLanguage.fr,
        CardLanguage.de,
        CardLanguage.it,
      ]);
    });
  });

  group('FT-116 AC-5 disk store', () {
    late Directory dir;

    setUp(() => dir = Directory.systemTemp.createTempSync('lorcana_index'));
    tearDown(() => dir.deleteSync(recursive: true));

    test('one file per language, read back as written', () async {
      final store = DiskLorcanaIndexStore(Directory('${dir.path}/lorcana'));
      expect(await store.read('en'), isNull);
      await store.write('en', '{"a": "é"}');
      await store.write('fr', '{}');
      expect(await store.read('en'), '{"a": "é"}');
      expect(await store.read('fr'), '{}');
      await store.write('en', '{"b": 1}');
      expect(await store.read('en'), '{"b": 1}');
      expect(
        Directory('${dir.path}/lorcana')
            .listSync()
            .map((f) => f.uri.pathSegments.last)
            .toSet(),
        {'allCards_en.json', 'allCards_fr.json'},
      );
    });
  });

  group('FT-116 AC-5 mapper', () {
    late List<LorcanaCard> en;

    setUpAll(() {
      en = lorcanaJsonCards(
        (jsonDecode(fixture('en')) as Map).cast<String, Object?>(),
        lang: CardLanguage.en,
        today: lorcanaToday(),
      );
    });

    test('a normal card', () {
      final c = card(en, '9-53');
      expect(c.ref, '1989');
      expect((c.group, c.number), ('9', '53'));
      expect((c.name, c.version), ('Elsa', 'Snow Queen'));
      expect(c.kind, LorcanaKind.normal);
      expect(c.artist, 'Nicholas Kole');
      expect(c.setName, 'Fabled');
      expect(c.releasedAt, DateTime(2025, 9, 5));
      expect(c.imageLang, CardLanguage.en);
      expect(c.imageUrl.host, 'api.lorcana.ravensburger.com');
      expect(c.imageUrl.path, endsWith('.jpg'));
      expect(c.thumbnailUrl, isNot(c.imageUrl));
      expect(c.location, isFalse);
    });

    test('an action has no version', () {
      final c = card(en, '6-163');
      expect((c.name, c.version), ('Sail the Azurite Sea', null));
      expect(c.fullName, 'Sail the Azurite Sea');
    });

    test('a promo: its group, « Promo P1 », the date of its set', () {
      final c = card(en, 'p1-3');
      expect(c.kind, LorcanaKind.promo);
      expect(c.setName, 'Promo P1');
      expect(c.releasedAt, DateTime(2023, 9, 1));
    });

    test('enchanted, epic, iconic', () {
      expect(card(en, '1-207').kind, LorcanaKind.enchanted);
      expect(card(en, '9-210').kind, LorcanaKind.epic);
      expect(card(en, '12-242').kind, LorcanaKind.iconic);
    });

    test('the variant letter is part of the number', () {
      expect(
        en
            .where((c) => c.group == '3' && c.number.startsWith('4'))
            .map((c) => c.number),
        ['4a', '4b', '4c', '4d', '4e'],
      );
    });

    test('a Quest card is kept, a card without a number is dropped', () {
      final quest = card(en, 'q1-1');
      expect(quest.kind, LorcanaKind.quest);
      expect(quest.setName, "Illumineer's Quest: Deep Trouble");
      expect(en.where((c) => c.name == 'Vine Tendril'), isEmpty);
    });

    test('a card without an image is dropped', () {
      final json = (jsonDecode(fixture('en')) as Map).cast<String, Object?>();
      final cards = (json['cards'] as List).cast<Map<String, Object?>>();
      final elsa = cards.firstWhere((c) => c['id'] == 1989);
      (elsa['images'] as Map).remove('full');
      final mapped = lorcanaJsonCards(
        json,
        lang: CardLanguage.en,
        today: lorcanaToday(),
      );
      expect(mapped.where((c) => c.key == '9-53'), isEmpty);
      expect(mapped, hasLength(en.length - 1));
    });

    test('a set without a date is released today', () {
      final json = (jsonDecode(fixture('en')) as Map).cast<String, Object?>();
      ((json['sets'] as Map)['9'] as Map).remove('releaseDate');
      final mapped = lorcanaJsonCards(
        json,
        lang: CardLanguage.en,
        today: lorcanaToday(),
      );
      expect(card(mapped, '9-53').releasedAt, lorcanaToday());
    });

    test('a Location is a card like any other', () {
      final c = card(en, '3-32');
      expect(c.location, isTrue);
      expect(c.kind, LorcanaKind.normal);
    });

    test('the same ref in every language', () {
      final fr = lorcanaJsonCards(
        (jsonDecode(fixture('fr')) as Map).cast<String, Object?>(),
        lang: CardLanguage.fr,
        today: lorcanaToday(),
      );
      final c = fr.firstWhere((c) => c.ref == '1989');
      expect(c.fullName, 'Elsa - Reine des Neiges');
      expect((c.group, c.number, c.imageLang), ('9', '53', CardLanguage.fr));
      expect(c.imageUrl.path, startsWith('/images/fr/'));
      expect(fr.where((c) => c.ref == '661'), isEmpty);
    });

    test('generatedOn is read in the index', () {
      expect(
        lorcanaJsonGeneratedOn(
          (jsonDecode(fixture('en')) as Map).cast<String, Object?>(),
        ),
        '2026-11-08T19:41:39',
      );
    });
  });
}
