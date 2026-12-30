import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/scryfall_throttle.dart';
import 'package:proxyforge/features/forge/data/yugioh/ygoprodeck_card_search.dart';
import 'package:proxyforge/features/forge/data/yugioh/yugipedia_card_search.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/card_suggestion.dart';
import 'package:proxyforge/features/forge/domain/ports/card_search.dart';

import '../../../../support/search_http.dart';
import '../../../../support/ticker.dart';

/// FT-140 AC-3 : la recherche Yu-Gi-Oh!, YGOPRODeck (desktop, téléphone) et
/// Yugipedia (web).
void main() {
  late Ticker ticker;
  setUp(() => ticker = Ticker(DateTime(2026, 12, 30)));

  Future<List<String>> names(CardSearch search, String query) async => [
    for (final c in await search.search(query, language: CardLanguage.en))
      c.name,
  ];

  group('YGOPRODeck', () {
    late SearchHttpFake http;
    late YgoprodeckCardSearch search;

    setUp(() {
      const none = 'yugioh/ygoprodeck/recherche_rien.json';
      http = SearchHttpFake((r) {
        final q = r.url.queryParameters;
        if (q['language'] == 'fr') {
          return q['fname']!.startsWith('magicien')
              ? 'yugioh/ygoprodeck/recherche_fr_magicien-sombre.json'
              : none;
        }
        return q['fname']!.startsWith('dark')
            ? 'yugioh/ygoprodeck/recherche_dark-mag.json'
            : none;
      })..statusOf[none] = 400;
      search = YgoprodeckCardSearch(
        client: http.client,
        clock: ticker.clock,
        delay: ticker.delay,
      );
    });

    test('AC-3 names that only contain the text are left out', () async {
      final found = await names(search, 'dark mag');
      expect(found.first, 'Dark Magic Attack');
      expect(found, contains('Dark Magician'));
      expect(found, isNot(contains('Breaker the Dark Magical Warrior')));
      expect(http.requests, hasLength(1));
      expect(http.requests.single.url.host, 'db.ygoprodeck.com');
    });

    test('AC-3 the exact name comes first', () async {
      expect((await names(search, 'dark magician')).first, 'Dark Magician');
    });

    test('AC-9 every artwork passcode names the card', () async {
      final card = (await search.search(
        'dark magician',
        language: CardLanguage.en,
      )).first;
      expect(card.aliases, containsAll(['46986414', '46986415']));
      expect(card.thumbnailUrl!.host, 'images.ygoprodeck.com');
      // AC-18.
      expect(card.imageUrl!.path, startsWith('/images/cards/'));
    });

    test('AC-6 French only when nothing matches in English', () async {
      final card = (await search.search(
        'magicien sombre',
        language: CardLanguage.en,
      )).first;
      expect(
        (card.name, card.printedName),
        ('Dark Magician', 'Magicien Sombre'),
      );
      expect(http.requests, hasLength(2));
      expect(ticker.delays, [const Duration(milliseconds: 250)]);
    });

    test('nothing found is an empty list', () async {
      expect(await names(search, 'zzqx'), isEmpty);
    });
  });

  group('Yugipedia', () {
    late SearchHttpFake http;
    late YugipediaCardSearch search;

    setUp(() {
      http = SearchHttpFake(
        (r) => switch (r.url.queryParameters['titles'] ??
            r.url.queryParameters['gpssearch']) {
          'Ash Blossom & Joyous Spring' => 'yugioh/yugipedia/pages_ash.json',
          'dark mag' => 'yugioh/yugipedia/recherche_dark-mag.json',
          'magicien s' => 'yugioh/yugipedia/recherche_magicien-s.json',
          'da' => 'yugioh/yugipedia/recherche_da.json',
          _ => 'yugioh/yugipedia/recherche_rien.json',
        },
      );
      search = YugipediaCardSearch(
        client: http.client,
        throttle: ScryfallThrottle(
          minInterval: const Duration(milliseconds: 1100),
          clock: ticker.clock,
          delay: ticker.delay,
        ),
      );
    });

    test('AC-3 TCG cards only, without thumbnails', () async {
      final cards = await search.search('dark mag', language: CardLanguage.en);
      final found = [for (final c in cards) c.name];
      expect(found, contains('Dark Magic Attack'));
      expect(found, contains('Dark Magician'));
      expect(found, isNot(contains('Dark Magic Retribution')));
      expect(found.where((n) => n.contains('(anime)')), isEmpty);
      expect(cards.every((c) => c.thumbnailUrl == null), isTrue);
    });

    group('AC-18 the large image, asked for one card', () {
      const ash = CardSuggestion(name: 'Ash Blossom & Joyous Spring');

      test('one request, once per card', () async {
        for (var i = 0; i < 2; i++) {
          expect(
            '${await search.imageOf(ash)}',
            'https://img.yugipedia.com/6/66/'
                'AshBlossomJoyousSpring-LAVD-EN-C-1E.png',
          );
        }
        expect(http.requests, hasLength(1));
        expect(http.queries.single['prop'], 'pageimages');
      });

      test('none for a page without a scan', () async {
        expect(
          await search.imageOf(const CardSuggestion(name: 'zzqx')),
          isNull,
        );
      });

      test('a failure is none, and is asked again', () async {
        http.down = true;
        expect(await search.imageOf(ash), isNull);
        http.down = false;
        expect(await search.imageOf(ash), isNotNull);
      });
    });

    test('AC-6 a French redirect gives the English page', () async {
      final card = (await search.search(
        'magicien s',
        language: CardLanguage.en,
      )).single;
      expect(
        (card.name, card.printedName),
        ('Dark Magician', 'Magicien Sombre'),
      );
    });

    test('set codes are not names', () async {
      final cards = await search.search('da', language: CardLanguage.en);
      expect(
        cards.where((c) => (c.printedName ?? '').startsWith('DA01')),
        isEmpty,
      );
    });

    test('nothing found is an empty list', () async {
      expect(await names(search, 'zzqx'), isEmpty);
    });
  });
}
