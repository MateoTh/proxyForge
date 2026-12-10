import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/lorcana/dreamborn_card_mapper.dart';
import 'package:proxyforge/features/forge/data/lorcana/lorcana_decklist_parser.dart';
import 'package:proxyforge/features/forge/data/lorcana/lorcana_gateway.dart';
import 'package:proxyforge/features/forge/data/lorcana/lorcana_source.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/source_error.dart';

import '../../../../support/lorcana_fixtures.dart';

/// FT-116 AC-6 : dreamborn.ink, la passerelle du web.
void main() {
  const cardsPath = '/cache/en/cards.json';
  const setsPath = '/cache/en/sets.json';

  LorcanaCard card(List<LorcanaCard> cards, String key) =>
      cards.firstWhere((c) => c.key == key);

  group('FT-116 AC-6 gateway', () {
    test('cards.json once per language, sets.json once per session', () async {
      final http = LorcanaHttp();
      final gateway = fixtureDreamborn(http: http);
      final first = await gateway.cards(CardLanguage.en);
      expect(await gateway.cards(CardLanguage.en), same(first));
      await gateway.cards(CardLanguage.fr);
      expect(http.paths.toSet(), {cardsPath, setsPath, '/cache/fr/cards.json'});
      expect(http.paths, hasLength(3));
      expect(http.requests.every((u) => u.host == 'dreamborn.ink'), isTrue);
    });

    test('no User-Agent header', () async {
      final http = LorcanaHttp();
      await fixtureDreamborn(http: http).cards(CardLanguage.en);
      expect(
        http.headers.every(
          (h) => !h.keys.any((k) => k.toLowerCase() == 'user-agent'),
        ),
        isTrue,
      );
    });

    test('sets.json down: cards come, the set bears its number', () async {
      final http = LorcanaHttp(down: {'sets.json'});
      final cards = await fixtureDreamborn(http: http).cards(CardLanguage.en);
      expect(card(cards, '9-53').setName, '9');
      expect(card(cards, 'p1-3').setName, 'Promo P1');
    });

    test('cards.json down: SourceNetworkError, and nothing is kept', () async {
      final http = LorcanaHttp(down: {'cards.json'});
      final gateway = fixtureDreamborn(http: http);
      await expectLater(
        gateway.cards(CardLanguage.en),
        throwsA(const SourceNetworkError(attempts: 3, timeoutSeconds: 60)),
      );
      expect(http.paths.where((p) => p == cardsPath), hasLength(3));
      http.down.clear();
      expect(await gateway.cards(CardLanguage.en), isNotEmpty);
    });

    test('a 4xx is rejected', () async {
      final http = LorcanaHttp(status: {'cards.json': 404});
      await expectLater(
        fixtureDreamborn(http: http).cards(CardLanguage.en),
        throwsA(const SourceRejected(status: 404, details: null)),
      );
    });

    test('the source and its languages', () {
      final gateway = fixtureDreamborn();
      expect(gateway.sourceName, 'dreamborn.ink');
      expect(gateway.sourceHost, 'dreamborn.ink');
      expect(gateway.languages, const [
        CardLanguage.en,
        CardLanguage.fr,
        CardLanguage.de,
        CardLanguage.it,
      ]);
    });
  });

  group('FT-116 AC-6 mapper', () {
    late List<LorcanaCard> en;
    late List<LorcanaCard> fr;

    setUpAll(() async {
      final gateway = fixtureDreamborn();
      en = await gateway.cards(CardLanguage.en);
      fr = await gateway.cards(CardLanguage.fr);
    });

    test('a normal card', () {
      final c = card(en, '9-53');
      expect(c.ref, '009-053');
      expect((c.name, c.version), ('Elsa', 'Snow Queen'));
      expect(c.kind, LorcanaKind.normal);
      expect(c.artist, 'Nicholas Kole');
      expect(c.setName, 'Fabled');
      expect(c.releasedAt, DateTime(2025, 9, 5));
      expect(
        c.imageUrl,
        Uri.parse('https://cdn.dreamborn.ink/images/en/cards/009-053'),
      );
      expect(c.thumbnailUrl, c.imageUrl);
      expect(c.imageLang, CardLanguage.en);
    });

    test('« 3/P1 » is group p1, number 3', () {
      final c = card(en, 'p1-3');
      expect(c.ref, '001-P1-003');
      expect(c.kind, LorcanaKind.promo);
      expect(c.setName, 'Promo P1');
      expect(c.releasedAt, DateTime(2023, 9, 1));
    });

    test('« 4a » keeps its letter', () {
      expect(card(en, '3-4a').number, '4a');
      expect(card(en, '3-4e').name, 'Dalmatian Puppy');
    });

    test('a hashed identifier goes into the image URL as is', () {
      final c = card(en, '10-155');
      expect(c.ref, startsWith('010/'));
      expect(
        c.imageUrl.toString(),
        'https://cdn.dreamborn.ink/images/en/cards/${c.ref}',
      );
    });

    test('enchanted, epic, iconic, action, location', () {
      expect(card(en, '1-207').kind, LorcanaKind.enchanted);
      expect(card(en, '9-210').kind, LorcanaKind.epic);
      expect(card(en, '12-242').kind, LorcanaKind.iconic);
      expect(card(en, '6-163').version, isNull);
      expect(card(en, '3-32').location, isTrue);
    });

    test('imageLang is the language of the entry', () {
      final translated = card(fr, '9-53');
      expect(translated.imageLang, CardLanguage.fr);
      expect(translated.fullName, 'Elsa - Reine des Neiges');
      expect(translated.imageUrl.path, '/images/fr/cards/009-053');
      final promo = card(fr, 'p1-3');
      expect(promo.imageLang, CardLanguage.en);
      expect(promo.imageUrl.path, '/images/en/cards/001-P1-003');
    });

    test('an unknown set is released today, and bears its number', () {
      final raw = jsonDecode(
        File('$lorcanaFixtures/dreamborn/cards_en.json').readAsStringSync(),
      ) as List;
      final elsa = (raw.firstWhere((c) => (c as Map)['id'] == '009-053') as Map)
          .cast<String, Object?>();
      final mapped = dreambornCards(
        [
          {...elsa, 'setId': '015', 'id': '015-001', 'number': '1'},
        ],
        setNames: const {'009': 'Fabled'},
        today: lorcanaToday(),
      ).single;
      expect(mapped.key, '15-1');
      expect(mapped.releasedAt, lorcanaToday());
      expect(mapped.setName, '15');
    });

    test('release dates of sets 1 to 14', () {
      expect(dreambornReleaseDates.keys, [for (var i = 1; i <= 14; i++) i]);
      expect(dreambornReleaseDates[1], DateTime(2023, 9, 1));
      expect(dreambornReleaseDates[14], DateTime(2026, 10, 23));
    });
  });

  group('FT-116 AC-6 parity of the two gateways', () {
    test('same printing keys and identities for the fixture deck', () async {
      const parser = LorcanaDecklistParser();
      final entries = parser.parse(sonicBoomDeck()).entries;
      final json = await LorcanaSource(gateway: fixtureLorcanaJson())
          .resolve(entries);
      final dreamborn = await LorcanaSource(gateway: fixtureDreamborn())
          .resolve(entries);
      expect(dreamborn.notFound, isEmpty);
      expect(json.notFound, isEmpty);
      for (final e in entries) {
        final a = json.resolved[e.key]!;
        final b = dreamborn.resolved[e.key]!;
        expect((b.set, b.number), (a.set, a.number), reason: e.name);
        expect(b.identity, a.identity, reason: e.name);
        expect(b.name, a.name, reason: e.name);
      }
    });

    test('same artworks for Elsa - Snow Queen', () async {
      Future<List<String>> keys(LorcanaGateway g) async => [
        for (final p in await LorcanaSource(
          gateway: g,
        ).printings('elsasnowqueen'))
          '${p.set}-${p.number}',
      ];
      expect(await keys(fixtureDreamborn()), await keys(fixtureLorcanaJson()));
    });

    test('a name written otherwise by the other source is found', () async {
      const parser = LorcanaDecklistParser();
      final e = parser.parseLine(
        '1 Tweedledee & Tweedledum - Strange Storytellers',
      )!;
      final r = await LorcanaSource(gateway: fixtureDreamborn()).resolve([e]);
      expect(r.resolved[e.key]!.number, '103');
    });
  });
}
