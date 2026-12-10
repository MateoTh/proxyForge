import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:proxyforge/features/forge/data/magic/http_scryfall_gateway.dart';
import 'package:proxyforge/features/forge/domain/models/card_identifier.dart';
import 'package:proxyforge/features/forge/domain/models/source_error.dart';
import 'package:proxyforge/features/forge/data/magic/scryfall_gateway.dart';

import '../../../support/ticker.dart';

const ids = [
  SetNumberIdentifier(set: '2ed', number: '162'),
  SetNumberIdentifier(set: 'pmid', number: '999zz'),
  SetNumberIdentifier(set: 'otj', number: '211'),
  NameIdentifier(name: 'Sol Ring'),
  NameIdentifier(name: 'Carte Qui N Existe Pas'),
];

String fixtureBody() =>
    File('test/fixtures/scryfall/collection_with_not_found.json')
        .readAsStringSync();

/// Sans `content-type`, `http.Response` encode le corps en Latin-1 et la
/// fixture réelle (caractères hors Latin-1) fait échouer l'encodage.
http.Response okJson([String? body]) => http.Response(
  body ?? fixtureBody(),
  200,
  headers: const {'content-type': 'application/json; charset=utf-8'},
);

void main() {
  late Ticker ticker;

  setUp(() => ticker = Ticker(DateTime(2026, 9, 7, 12)));

  HttpScryfallGateway gateway(http.Client client) => HttpScryfallGateway(
    client: client,
    clock: ticker.clock,
    delay: ticker.delay,
  );

  test('AC-6 - Request shape and real response decoding', () async {
    http.Request? seen;
    final client = MockClient((request) async {
      seen = request;
      return okJson();
    });

    final response = await gateway(client).collection(ids);

    expect(seen!.method, 'POST');
    expect(seen!.url, Uri.parse('https://api.scryfall.com/cards/collection'));
    expect(seen!.headers['User-Agent'], startsWith('proxyforge/'));
    expect(seen!.headers['User-Agent'], contains('usage perso'));
    expect(seen!.headers['Accept'], 'application/json');
    expect(seen!.headers['Content-Type'], startsWith('application/json'));
    expect(jsonDecode(seen!.body), {
      'identifiers': [
        {'set': '2ed', 'collector_number': '162'},
        {'set': 'pmid', 'collector_number': '999zz'},
        {'set': 'otj', 'collector_number': '211'},
        {'name': 'Sol Ring'},
        {'name': 'Carte Qui N Existe Pas'},
      ],
    });
    expect(response.cards.map((c) => c['name']), [
      'Lightning Bolt',
      'Kambal, Profiteering Mayor',
      'Sol Ring',
    ]);
    expect(response.notFound, const [
      SetNumberIdentifier(set: 'pmid', number: '999zz'),
      NameIdentifier(name: 'Carte Qui N Existe Pas'),
    ]);
  });

  test('A double-faced name is sent as its front face, which Scryfall '
      'finds (the full name is not_found, bug 2026-12-10)', () async {
    http.Request? seen;
    final client = MockClient((request) async {
      seen = request;
      return okJson('{"object":"list","not_found":[],"data":[]}');
    });

    await gateway(client).collection(const [
      NameIdentifier(name: 'Delver of Secrets // Insectile Aberration'),
      NameIdentifier(name: 'Fire//Ice'),
      NameIdentifier(name: 'Sol Ring'),
    ]);

    expect(jsonDecode(seen!.body), {
      'identifiers': [
        {'name': 'Delver of Secrets'},
        {'name': 'Fire'},
        {'name': 'Sol Ring'},
      ],
    });
  });

  test('FT-020 AC-3 - IdIdentifier is encoded and decoded', () async {
    http.Request? seen;
    final client = MockClient((request) async {
      seen = request;
      return okJson('{"object":"list","not_found":[{"id":"abc"}],"data":[]}');
    });

    final response = await gateway(client)
        .collection(const [IdIdentifier('abc'), IdIdentifier('def')]);

    expect(jsonDecode(seen!.body), {
      'identifiers': [
        {'id': 'abc'},
        {'id': 'def'},
      ],
    });
    expect(response.cards, isEmpty);
    expect(response.notFound, const [IdIdentifier('abc')]);
  });

  test('AC-7 - Rate limit between consecutive requests', () async {
    final client = MockClient((_) async => okJson());
    final g = gateway(client);

    await g.collection(ids);
    ticker.now = ticker.now.add(const Duration(milliseconds: 20));
    await g.collection(ids);
    expect(ticker.delays, [const Duration(milliseconds: 100)]);

    ticker.now = ticker.now.add(const Duration(milliseconds: 500));
    await g.collection(ids);
    expect(ticker.delays, hasLength(1), reason: 'interval already elapsed');
  });

  test('AC-8 - Two network failures then success', () async {
    var calls = 0;
    final client = MockClient((_) async {
      calls++;
      if (calls < 3) throw const SocketException('down');
      return okJson();
    });

    final response = await gateway(client).collection(ids);

    expect(calls, 3);
    expect(response.cards, hasLength(3));
  });

  test(
    'AC-8 - Three failures give up with SourceNetworkError(3, 30)',
    () async {
      var calls = 0;
      final client = MockClient((_) async {
        calls++;
        throw http.ClientException('down');
      });

      await expectLater(
        gateway(client).collection(ids),
        throwsA(const SourceNetworkError(attempts: 3, timeoutSeconds: 30)),
      );
      expect(calls, 3);
    },
  );

  test('AC-8 - 5xx is retried', () async {
    var calls = 0;
    final client = MockClient((_) async {
      calls++;
      return calls == 1 ? http.Response('busy', 503) : okJson();
    });

    final response = await gateway(client).collection(ids);

    expect(calls, 2);
    expect(response.cards, hasLength(3));
  });

  test('AC-8 - 4xx is rejected immediately, no retry', () async {
    var calls = 0;
    final client = MockClient((_) async {
      calls++;
      return http.Response(
        jsonEncode({
          'object': 'error',
          'status': 400,
          'details': 'Malformed identifiers',
        }),
        400,
      );
    });

    await expectLater(
      gateway(client).collection(ids),
      throwsA(
        const SourceRejected(status: 400, details: 'Malformed identifiers'),
      ),
    );
    expect(calls, 1);
  });

  test('AC-8 - A silent server times out after 30 s, three times', () {
    fakeAsync((async) {
      var calls = 0;
      final client = MockClient((_) {
        calls++;
        return Completer<http.Response>().future;
      });
      final g = HttpScryfallGateway(
        client: client,
        clock: () => async.getClock(DateTime(2026)).now(),
        delay: (d) => Future<void>.delayed(d),
      );

      Object? error;
      g.collection(ids).catchError((Object e) {
        error = e;
        return const CollectionResponse(cards: [], notFound: []);
      });

      async.elapse(const Duration(seconds: 29));
      expect(error, isNull);
      async.elapse(const Duration(seconds: 100));
      expect(error, const SourceNetworkError(attempts: 3, timeoutSeconds: 30));
      expect(calls, 3);
    });
  });

  group('printings (FT-008)', () {
    const oracle = '391978f6-0bbc-41e8-9246-f7d0e21c7900';
    String printingsBody() =>
        File('test/fixtures/scryfall/printings_nadiers_nightblade.json')
            .readAsStringSync();

    test('AC-1 - Request shape and real decoding', () async {
      http.Request? seen;
      final client = MockClient((request) async {
        seen = request;
        return okJson(printingsBody());
      });

      final printings = await gateway(client).printings(oracle);

      expect(seen!.method, 'GET');
      expect(seen!.url.host, 'api.scryfall.com');
      expect(seen!.url.path, '/cards/search');
      expect(seen!.url.queryParameters, {
        'q': 'oracleid:$oracle',
        'unique': 'prints',
        'order': 'released',
        'dir': 'asc',
        'include_multilingual': 'true',
      });
      expect(seen!.headers['User-Agent'], startsWith('proxyforge/'));
      expect(printings, hasLength(37));
      expect(printings.first.set, 'cmr');
      expect(printings.first.number, '136');
      expect(printings.first.lang, 'en');
      expect(printings.first.artist, 'Randy Vargas');
    });

    test('FT-009 - multilingual false omits include_multilingual', () async {
      http.Request? seen;
      final client = MockClient((request) async {
        seen = request;
        return okJson(printingsBody());
      });

      await gateway(client).printings(oracle, multilingual: false);

      expect(
        seen!.url.queryParameters.containsKey('include_multilingual'),
        isFalse,
      );
      expect(seen!.url.queryParameters['unique'], 'prints');
    });

    test('AC-1 - Pagination follows next_page', () async {
      final requested = <Uri>[];
      final page1 = jsonDecode(printingsBody()) as Map<String, Object?>;
      final data = (page1['data'] as List);
      final first = {
        ...page1,
        'data': data.sublist(0, 20),
        'has_more': true,
        'next_page': 'https://api.scryfall.com/cards/search?page=2&q=x',
      };
      final second = {...page1, 'data': data.sublist(20), 'has_more': false};
      final client = MockClient((request) async {
        requested.add(request.url);
        return okJson(
          jsonEncode(
            request.url.queryParameters['page'] == '2' ? second : first,
          ),
        );
      });

      final printings = await gateway(client).printings(oracle);

      expect(printings, hasLength(37));
      expect(requested, hasLength(2));
      expect(
        requested[1],
        Uri.parse('https://api.scryfall.com/cards/search?page=2&q=x'),
      );
    });

    test('AC-1 - Nothing found is an empty list, not an error', () async {
      final client = MockClient(
        (_) async => http.Response(
          jsonEncode({
            'object': 'error',
            'code': 'not_found',
            'status': 404,
            'details': 'no cards',
          }),
          404,
          headers: const {'content-type': 'application/json; charset=utf-8'},
        ),
      );

      expect(await gateway(client).printings(oracle), isEmpty);
    });

    test('AC-1 - Other rejections still throw', () async {
      final client = MockClient(
        (_) async => http.Response(
          '{"object":"error","code":"bad_request","status":400,"details":"bad"}',
          400,
        ),
      );

      await expectLater(
        gateway(client).printings(oracle),
        throwsA(const SourceRejected(status: 400, details: 'bad')),
      );
    });
  });

  test('EN-005 AC-6 - The browser never sends a User-Agent header', () async {
    final seen = <http.Request>[];
    final client = MockClient((request) async {
      seen.add(request);
      return okJson();
    });
    final web = HttpScryfallGateway(
      client: client,
      clock: ticker.clock,
      delay: ticker.delay,
      sendUserAgent: false,
    );

    await web.collection(ids);

    expect(seen.single.headers.containsKey('User-Agent'), isFalse);
    expect(seen.single.headers['Accept'], 'application/json');
    expect(seen.single.headers['Content-Type'], startsWith('application/json'));
  });
}
