import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:proxyforge/features/forge/data/magic/http_scryfall_gateway.dart';
import 'package:proxyforge/features/forge/domain/models/source_error.dart';

import '../../../support/ticker.dart';

http.Response _json(String fixture, int status) => http.Response(
  File('test/fixtures/scryfall/tokens/$fixture.json').readAsStringSync(),
  status,
  headers: const {'content-type': 'application/json; charset=utf-8'},
);

/// EN-002 AC-2 : recherche de jetons par nom, `/cards/search`.
void main() {
  late Ticker ticker;

  setUp(() => ticker = Ticker(DateTime(2026, 10, 6, 12)));

  HttpScryfallGateway gateway(http.Client client) => HttpScryfallGateway(
    client: client,
    clock: ticker.clock,
    delay: ticker.delay,
  );

  group('EN-002 AC-2 — searchTokens', () {
    test('AC-2 - request shape and decoding', () async {
      http.Request? seen;
      final client = MockClient((request) async {
        seen = request;
        return _json('search_goblin', 200);
      });

      final cards = await gateway(client).searchTokens('Goblin');

      expect(seen!.method, 'GET');
      expect(seen!.url.scheme, 'https');
      expect(seen!.url.host, 'api.scryfall.com');
      expect(seen!.url.path, '/cards/search');
      expect(seen!.url.queryParameters, {
        'q': '(t:token or t:emblem) name:"Goblin"',
        'unique': 'art',
        'order': 'released',
        'dir': 'desc',
      });
      expect(seen!.headers['User-Agent'], startsWith('proxyforge/'));
      expect(cards, hasLength(6));
      expect(cards.first['name'], 'Goblin Army');
    });

    test('AC-2 - quotes are stripped from the query', () async {
      http.Request? seen;
      final client = MockClient((request) async {
        seen = request;
        return _json('search_goblin', 200);
      });

      await gateway(client).searchTokens('Elf "Warrior"');

      expect(
        seen!.url.queryParameters['q'],
        '(t:token or t:emblem) name:"Elf Warrior"',
      );
    });

    test('FT-075 AC-2 - translated words: one name filter per word', () async {
      http.Request? seen;
      final client = MockClient((request) async {
        seen = request;
        return _json('search_goblin', 200);
      });

      await gateway(client)
          .searchTokens('guerrier elfe', words: const ['warrior', 'elf']);

      expect(
        seen!.url.queryParameters['q'],
        '(t:token or t:emblem) name:"warrior" name:"elf"',
      );
    });

    test('AC-2 - 404 not_found is an empty result', () async {
      final client = MockClient((_) async => _json('search_not_found', 404));

      expect(await gateway(client).searchTokens('zzzz'), isEmpty);
    });

    test('AC-2 - other 4xx is rejected', () async {
      final client = MockClient(
        (_) async => http.Response('{"object":"error","details":"bad"}', 400),
      );

      expect(
        gateway(client).searchTokens('goblin'),
        throwsA(const SourceRejected(status: 400, details: 'bad')),
      );
    });
  });
}
