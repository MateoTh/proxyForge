import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:proxyforge/features/forge/data/http_scryfall_gateway.dart';
import 'package:proxyforge/features/forge/domain/models/card_identifier.dart';
import 'package:proxyforge/features/forge/domain/models/scryfall_error.dart';
import 'package:proxyforge/features/forge/domain/ports/scryfall_gateway.dart';

/// Horloge et attente contrôlées.
class Ticker {
  Ticker(this.now);

  DateTime now;
  final List<Duration> delays = [];

  DateTime clock() => now;

  Future<void> delay(Duration d) async {
    delays.add(d);
    now = now.add(d);
  }
}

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
    'AC-8 - Three failures give up with ScryfallNetworkError(3, 30)',
    () async {
      var calls = 0;
      final client = MockClient((_) async {
        calls++;
        throw http.ClientException('down');
      });

      await expectLater(
        gateway(client).collection(ids),
        throwsA(const ScryfallNetworkError(attempts: 3, timeoutSeconds: 30)),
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
        const ScryfallRejected(status: 400, details: 'Malformed identifiers'),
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
      expect(
        error,
        const ScryfallNetworkError(attempts: 3, timeoutSeconds: 30),
      );
      expect(calls, 3);
    });
  });
}
