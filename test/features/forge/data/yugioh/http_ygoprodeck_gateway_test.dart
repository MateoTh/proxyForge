import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:proxyforge/features/forge/data/yugioh/http_ygoprodeck_gateway.dart';
import 'package:proxyforge/features/forge/domain/models/source_error.dart';

import '../../../../support/ticker.dart';

const _dir = 'test/fixtures/yugioh/ygoprodeck';

http.Response _json(String file, [int status = 200]) => http.Response(
  File('$_dir/$file.json').readAsStringSync(),
  status,
  headers: const {'content-type': 'application/json; charset=utf-8'},
);

/// FT-118 AC-4 : `db.ygoprodeck.com`, requêtes groupées, débit et reprises.
void main() {
  late Ticker ticker;
  late List<http.Request> requests;

  setUp(() {
    ticker = Ticker(DateTime(2026, 12, 10, 12));
    requests = [];
  });

  HttpYgoprodeckGateway gateway(
    Future<http.Response> Function(http.Request) handler,
  ) => HttpYgoprodeckGateway(
    client: MockClient((r) {
      requests.add(r);
      return handler(r);
    }),
    clock: ticker.clock,
    delay: ticker.delay,
  );

  test('passcodes: one GET cardinfo.php?id=a,b,c', () async {
    final g = gateway((_) async => _json('ids_ycs'));
    final cards = await g.cardsByPasscode(['13597785', '14558127', '2729965']);
    final r = requests.single;
    expect(r.method, 'GET');
    expect(r.url.host, 'db.ygoprodeck.com');
    expect(r.url.path, '/api/v7/cardinfo.php');
    expect(r.url.queryParameters, {'id': '13597785,14558127,2729965'});
    expect(r.headers['User-Agent'], startsWith('proxyforge/'));
    expect(r.headers['Accept'], 'application/json');
    expect(cards, hasLength(41));
    expect(cards.first.name, 'Accesscode Talker');
  });

  test('100 passcodes per call', () async {
    final g = gateway((_) async => _json('none_400', 400));
    await g.cardsByPasscode([for (var i = 0; i < 230; i++) '${10000 + i}']);
    expect(requests, hasLength(3));
    expect(
      requests.map((r) => r.url.queryParameters['id']!.split(',').length),
      [100, 100, 30],
    );
  });

  test('names: ?name=A|B|C, encoded, 20 per call', () async {
    final g = gateway((_) async => _json('names_exemple'));
    await g.cardsByName(['Ash Blossom & Joyous Spring', 'S:P Little Knight']);
    expect(requests.single.url.queryParameters, {
      'name': 'Ash Blossom & Joyous Spring|S:P Little Knight',
    });
    expect(
      requests.single.url.toString(),
      contains('name=Ash%20Blossom%20%26%20Joyous%20Spring%7CS%3AP%20Little'),
    );
    requests.clear();
    await g.cardsByName([for (var i = 0; i < 45; i++) 'Card $i']);
    expect(
      requests.map((r) => r.url.queryParameters['name']!.split('|').length),
      [20, 20, 5],
    );
  });

  test('French names: &language=fr, and the English name is kept', () async {
    final g = gateway((_) async => _json('names_fr'));
    final cards = await g.cardsByName(['Magicien Sombre'], french: true);
    expect(requests.single.url.queryParameters, {
      'name': 'Magicien Sombre',
      'language': 'fr',
    });
    expect(cards.last.name, 'Dark Magician');
    expect(cards.last.localName, 'Magicien Sombre');
  });

  test('an empty list makes no request', () async {
    final g = gateway((_) async => _json('ids_ycs'));
    expect(await g.cardsByPasscode(const []), isEmpty);
    expect(await g.cardsByName(const []), isEmpty);
    expect(requests, isEmpty);
  });

  test('HTTP 400 « No card matching »: an empty list, not an error', () async {
    final g = gateway((_) async => _json('none_400', 400));
    expect(await g.cardsByName(['Nope']), isEmpty);
    expect(requests, hasLength(1));
  });

  test('another 4xx is rejected, without a retry', () async {
    final g = gateway((_) async => http.Response('{"error":"Bad"}', 400));
    await expectLater(
      g.cardsByName(['x']),
      throwsA(const SourceRejected(status: 400, details: null)),
    );
    expect(requests, hasLength(1));
    requests.clear();
    final banned = gateway((_) async => http.Response('', 429));
    await expectLater(
      banned.cardsByPasscode(['1234']),
      throwsA(const SourceRejected(status: 429, details: null)),
    );
    expect(requests, hasLength(1));
  });

  test('network, 5xx or timeout: 3 attempts, then a network error', () async {
    final g = gateway((_) async => http.Response('', 503));
    await expectLater(
      g.cardsByName(['x']),
      throwsA(const SourceNetworkError(attempts: 3, timeoutSeconds: 30)),
    );
    expect(requests, hasLength(3));
    requests.clear();
    final offline = gateway((_) async => throw const SocketException('down'));
    await expectLater(
      offline.cardsByName(['x']),
      throwsA(isA<SourceNetworkError>()),
    );
    expect(requests, hasLength(3));
  });

  test('a 5xx then a 200: the answer of the second attempt', () async {
    var n = 0;
    final g = gateway(
      (_) async => ++n == 1 ? http.Response('', 502) : _json('names_exemple'),
    );
    expect(await g.cardsByName(['Effect Veiler']), hasLength(8));
  });

  test('at most one request every 120 ms', () async {
    final g = gateway((_) async => _json('none_400', 400));
    await g.cardsByName(['a']);
    await g.cardsByName(['b']);
    await g.cardsByPasscode(['1234']);
    expect(ticker.delays, const [
      Duration(milliseconds: 120),
      Duration(milliseconds: 120),
    ]);
  });

  test('on the web, no User-Agent header', () async {
    final g = HttpYgoprodeckGateway(
      client: MockClient((r) async {
        requests.add(r);
        return _json('none_400', 400);
      }),
      clock: ticker.clock,
      delay: ticker.delay,
      sendUserAgent: false,
    );
    await g.cardsByName(['a']);
    expect(requests.single.headers.containsKey('User-Agent'), isFalse);
  });
}
