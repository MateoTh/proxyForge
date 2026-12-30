import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/magic/scryfall_card_search.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/source_error.dart';

import '../../../../support/search_http.dart';
import '../../../../support/ticker.dart';

/// FT-140 AC-1, AC-6, AC-13 : la recherche Magic sur Scryfall.
void main() {
  late Ticker ticker;
  late SearchHttpFake http;
  late ScryfallCardSearch search;

  setUp(() {
    ticker = Ticker(DateTime(2026, 12, 30, 12));
    http = SearchHttpFake((r) {
      final q = r.url.queryParameters['q']!;
      if (q.contains('zz')) return 'scryfall/recherche/rien.json';
      if (q.contains('lang:fr')) return 'scryfall/recherche/foud_fr.json';
      if (q.contains(']m-d')) return 'scryfall/recherche/lim-dul.json';
      if (q.contains('/^d')) return 'scryfall/recherche/delver.json';
      return 'scryfall/recherche/lightn.json';
    })..statusOf['scryfall/recherche/rien.json'] = 404;
    search = ScryfallCardSearch(
      client: http.client,
      clock: ticker.clock,
      delay: ticker.delay,
    );
  });

  Future<List<String>> names(
    String query, [
    CardLanguage language = CardLanguage.en,
  ]) async => [
    for (final c in await search.search(query, language: language)) c.name,
  ];

  test('AC-1 the query asks for the start of paper names', () async {
    expect((await names('lightn')).take(3), [
      'Lightning Greaves',
      'Lightning Bolt',
      'Lightning Strike',
    ]);
    final uri = http.requests.single.url;
    expect(uri.host, 'api.scryfall.com');
    expect(uri.path, '/cards/search');
    expect(uri.queryParameters['unique'], 'cards');
    expect(uri.queryParameters['order'], 'edhrec');
    final q = uri.queryParameters['q']!;
    expect(q, startsWith('game:paper -is:extra '));
    expect(q, contains('name:/^l[i'));
    expect(q, isNot(contains('lang:')));
    expect(http.requests.single.headers['User-Agent'], contains('proxyforge'));
  });

  test('AC-1 accents and apostrophes do not matter', () async {
    expect(await names('lim-duls v'), ["Lim-Dûl's Vault"]);
    expect(scryfallNamePattern("urza's s"), contains("'?s "));
    expect(scryfallNamePattern('urzas'), endsWith("'?s"));
    expect(scryfallNamePattern("l'oe"), startsWith("l'?(oe|œ)"));
  });

  test('AC-1 the pattern takes the query literally', () {
    expect(scryfallNamePattern('b.f (x/'), r'b\.f \(x\/');
  });

  test('AC-1 thumbnails: the front face of a double-faced card', () async {
    final delver = (await search.search(
      'delver of',
      language: CardLanguage.en,
    )).single;
    expect(delver.name, 'Delver of Secrets // Insectile Aberration');
    expect(delver.thumbnailUrl!.host, 'cards.scryfall.io');
    expect(delver.thumbnailUrl!.path, contains('/small/front/'));
    // AC-18 : l'image à lire en grand.
    expect(delver.imageUrl!.path, contains('/large/front/'));
  });

  test('AC-6 a French name gives the English card', () async {
    final cards = await search.search('foudre', language: CardLanguage.fr);
    expect(cards.first.name, 'Lightning Bolt');
    expect(cards.first.printedName, 'Foudre');
    expect(http.queries.single['q'], contains('(lang:en or lang:fr)'));
  });

  test('nothing found is an empty list', () async {
    expect(await names('zzqx'), isEmpty);
  });

  test('AC-13 a query already asked is not sent again', () async {
    await names('foud', CardLanguage.fr);
    await names('foud', CardLanguage.fr);
    // Réponse complète (7 cartes) : la suite se trie sur place.
    expect(await names('foudre d', CardLanguage.fr), [
      "Storm King's Thunder",
      'Judgment Bolt',
    ]);
    expect(http.requests, hasLength(1));
    // Autre langue : autre question.
    await names('foud');
    expect(http.requests, hasLength(2));
  });

  test('AC-13 half a second between two searches', () async {
    await names('lightn');
    await names('delver');
    expect(ticker.delays, [const Duration(milliseconds: 500)]);
  });

  test('AC-13 one attempt, then the error', () async {
    http.down = true;
    await expectLater(names('lightn'), throwsA(isA<SourceNetworkError>()));
    expect(http.requests, hasLength(1));
    http.down = false;
    expect(await names('lightn'), isNotEmpty);
  });

  test('AC-13 after a 429, nothing leaves for 30 seconds', () async {
    http.status = 429;
    await expectLater(names('lightn'), throwsA(isA<SourceRejected>()));
    http.status = null;
    ticker.now = ticker.now.add(const Duration(seconds: 29));
    await expectLater(names('lightn'), throwsA(isA<SourceRejected>()));
    expect(http.requests, hasLength(1));
    ticker.now = ticker.now.add(const Duration(seconds: 2));
    expect(await names('lightn'), isNotEmpty);
  });
}
