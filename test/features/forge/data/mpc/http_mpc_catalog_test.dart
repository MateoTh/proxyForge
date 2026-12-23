import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:proxyforge/features/forge/data/mpc/http_mpc_catalog.dart';
import 'package:proxyforge/features/forge/domain/ports/mpc_catalog.dart';

import '../../../../support/mpc_fakes.dart';
import '../../../../support/ticker.dart';

const _bolt = MpcQuery(names: ['Lightning Bolt']);
const _treasure = MpcQuery(names: ['Treasure'], token: true);
const _delver = MpcQuery(names: ['Delver of Secrets', 'Insectile Aberration']);

/// Attend le départ de la recherche (les sources passent par le disque).
Future<void> searching(FakeMpcServer server) async {
  while (!server.paths.contains('/2/editorSearch/')) {
    await Future<void>.delayed(const Duration(milliseconds: 1));
  }
}

http.Response _json(Object? body) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), 200);

/// FT-138 AC-2, AC-9 : le catalogue, sur des réponses enregistrées.
void main() {
  late Directory dir;
  late Ticker ticker;
  late FakeMpcServer server;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('proxyforge_mpc_');
    ticker = Ticker(DateTime(2026, 12, 22, 12));
    server = FakeMpcServer();
  });
  tearDown(() => dir.deleteSync(recursive: true));

  HttpMpcCatalog catalog() => HttpMpcCatalog(
    client: server.client,
    directory: Directory(p.join(dir.path, 'mpc')),
    clock: ticker.clock,
    delay: ticker.delay,
  );

  group('AC-2: a search', () {
    test('sends the sources, the lower-case name and the CARD type', () async {
      final found = await catalog().search(_bolt);
      expect(server.paths, ['/2/sources/', '/2/editorSearch/', '/2/cards/']);
      expect(server.requests.map((r) => r.method), ['GET', 'POST', 'POST']);
      expect({for (final r in server.requests) r.url.host}, {'mpcfill.com'});
      expect(server.bodyOf(1), {
        'queries': [
          {'query': 'lightning bolt', 'cardType': 'CARD'},
        ],
        'searchSettings': {
          'searchTypeSettings': {
            'fuzzySearch': false,
            'filterCardbacks': false,
          },
          'sourceSettings': {
            'sources': [
              for (var pk = 1; pk <= 5; pk++) [pk, true],
            ],
          },
          'filterSettings': {
            'minimumDPI': 0,
            'maximumDPI': 1500,
            'maximumSize': 30,
            'languages': <Object?>[],
            'includesTags': <Object?>[],
            'excludesTags': <Object?>[],
          },
        },
      });
      final bolts = found['Lightning Bolt']!;
      expect(bolts, hasLength(12));
      expect(bolts.first.creator, 'Chilli_Axe');
      expect(bolts.first.dpi, 1210);
      final order =
          ((jsonDecode(mpcFixture('editor_search')) as Map)['results']
              as Map)['lightning bolt']['CARD'];
      expect([for (final b in bolts) b.id], order);
    });

    test('a token is searched as TOKEN', () async {
      final found = await catalog().search(_treasure);
      expect(server.bodyOf(1)['queries'], [
        {'query': 'treasure', 'cardType': 'TOKEN'},
      ]);
      expect(found['Treasure'], hasLength(12));
    });

    test('AC-15: both faces go in one search', () async {
      final found = await catalog().search(_delver);
      expect(server.paths, ['/2/sources/', '/2/editorSearch/', '/2/cards/']);
      expect((server.bodyOf(1)['queries'] as List), hasLength(2));
      expect(found.keys, ['Delver of Secrets', 'Insectile Aberration']);
      expect(found['Insectile Aberration'], hasLength(12));
    });

    test('details are read by slices of 1000', () async {
      final ids = [for (var i = 0; i < 1426; i++) 'id$i'];
      server.onRequest = (r) => switch (r.url.path) {
        '/2/editorSearch/' => Future.value(
          _json({
            'results': {
              'island': {'CARD': ids},
            },
          }),
        ),
        '/2/cards/' => Future.value(
          _json({
            'results': {
              for (final id
                  in (jsonDecode(r.body) as Map)['cardIdentifiers'] as List)
                id: {
                  'identifier': id,
                  'name': 'Island',
                  'sourceName': 'MrTeferi',
                  'sourceType': 'Google Drive',
                  'dpi': 1200,
                  'tags': <String>[],
                },
            },
          }),
        ),
        _ => null,
      };
      final found = await catalog().search(const MpcQuery(names: ['Island']));
      expect(
        [
          for (final i in [2, 3])
            (server.bodyOf(i)['cardIdentifiers'] as List).length,
        ],
        [1000, 426],
      );
      expect(server.requests, hasLength(4));
      expect([for (final i in found['Island']!) i.id], ids);
    });

    test('nothing found: no detail request, and it is remembered', () async {
      server.onRequest = (r) => r.url.path == '/2/editorSearch/'
          ? Future.value(_json({'results': <String, Object?>{}}))
          : null;
      final c = catalog();
      expect(await c.search(_bolt), {'Lightning Bolt': isEmpty});
      expect(await c.search(_bolt), {'Lightning Bolt': isEmpty});
      expect(server.requests, hasLength(2));
    });

    test(
      'images outside Google Drive or with an unsafe id are left out',
      () async {
        server.onRequest = (r) => switch (r.url.path) {
          '/2/editorSearch/' => Future.value(
            _json({
              'results': {
                'lightning bolt': {
                  'CARD': ['ok', 'aws', '../x'],
                },
              },
            }),
          ),
          '/2/cards/' => Future.value(
            _json({
              'results': {
                for (final (id, type) in [
                  ('ok', 'Google Drive'),
                  ('aws', 'AWS S3'),
                  ('../x', 'Google Drive'),
                ])
                  id: {
                    'identifier': id,
                    'name': 'Bolt',
                    'sourceName': 'Dom',
                    'sourceType': type,
                    'dpi': 800,
                    'tags': <String>[],
                  },
              },
            }),
          ),
          _ => null,
        };
        final found = await catalog().search(_bolt);
        expect([for (final i in found['Lightning Bolt']!) i.id], ['ok']);
      },
    );
  });

  group('AC-9: restraint', () {
    test('no request names the app', () async {
      await catalog().search(_bolt);
      expect(server.requests, hasLength(3));
      for (final r in server.requests) {
        expect(r.headers.containsKey('User-Agent'), isFalse);
        expect(r.headers.toString().toLowerCase(), isNot(contains('proxyf')));
      }
    });

    test('a card already searched is not asked again', () async {
      final c = catalog();
      final first = await c.search(_bolt);
      expect(await c.search(_bolt), first);
      expect(server.requests, hasLength(3));
    });

    test('two openings during a search share it', () async {
      final c = catalog();
      await Future.wait([c.search(_bolt), c.search(_bolt)]);
      expect(server.requests, hasLength(3));
    });

    test('requests never overlap; one second runs from each answer', () async {
      server.onRequest = (r) {
        // Chaque réponse prend trois secondes.
        ticker.now = ticker.now.add(const Duration(seconds: 3));
        return null;
      };
      final c = catalog();
      await Future.wait([c.search(_bolt), c.search(_treasure)]);
      expect(server.maxOpen, 1);
      expect(server.requests, hasLength(5));
      expect(ticker.delays, List.filled(4, const Duration(seconds: 1)));
    });

    test('sources are kept seven days on disk', () async {
      await catalog().search(_bolt);
      ticker.now = ticker.now.add(const Duration(days: 6));
      await catalog().search(_bolt);
      expect(server.paths.where((p) => p == '/2/sources/'), hasLength(1));
      ticker.now = ticker.now.add(const Duration(days: 2));
      await catalog().search(_bolt);
      expect(server.paths.where((p) => p == '/2/sources/'), hasLength(2));
    });

    test('an unreadable sources file is asked again', () async {
      Directory(p.join(dir.path, 'mpc')).createSync();
      File(p.join(dir.path, 'mpc', 'sources.json')).writeAsStringSync('{oups');
      await catalog().search(_bolt);
      expect(server.paths.first, '/2/sources/');
    });

    for (final status in [403, 429]) {
      test('a $status stops every later request', () async {
        server.onRequest = (r) => Future.value(http.Response('non', status));
        final c = catalog();
        final refused = throwsA(
          isA<MpcCatalogError>().having((e) => e.refused, 'refused', isTrue),
        );
        await expectLater(c.search(_bolt), refused);
        server.onRequest = null;
        await expectLater(c.search(_bolt), refused);
        await expectLater(c.search(_treasure), refused);
        expect(server.requests, hasLength(1));
      });
    }

    for (final (label, answer) in <(String, Future<http.Response> Function())>[
      ('404', () => Future.value(http.Response('', 404))),
      ('500', () => Future.value(http.Response('', 500))),
      ('network', () => Future.error(const SocketException('coupé'))),
      ('HTML', () => Future.value(http.Response('<html>', 200))),
    ]) {
      test('a failure ($label) is not retried; trying again resumes at the '
          'failed step', () async {
        server.onRequest = (r) => r.url.path == '/2/cards/' ? answer() : null;
        final c = catalog();
        await expectLater(
          c.search(_bolt),
          throwsA(
            isA<MpcCatalogError>().having((e) => e.refused, 'refused', isFalse),
          ),
        );
        expect(server.requests, hasLength(3));
        server.onRequest = null;
        expect((await c.search(_bolt))['Lightning Bolt'], hasLength(12));
        expect(server.paths.skip(3), ['/2/cards/']);
      });
    }

    test(
      'closing the panel drops what has not left, and keeps what came',
      () async {
        final gate = Completer<void>();
        server.onRequest = (r) => r.url.path == '/2/editorSearch/'
            ? gate.future.then(
                (_) => http.Response.bytes(
                  utf8.encode(mpcFixture('editor_search')),
                  200,
                ),
              )
            : null;
        final c = catalog();
        final search = expectLater(
          c.search(_bolt),
          throwsA(isA<MpcSearchAbandoned>()),
        );
        await searching(server);
        expect(server.paths.last, '/2/editorSearch/');
        c.abandon();
        gate.complete();
        await search;
        expect(server.requests, hasLength(2), reason: 'no detail was asked');
        server.onRequest = null;
        await c.search(_bolt);
        expect(server.paths.skip(2), ['/2/cards/']);
      },
    );

    test(
      'reopening during the request in flight takes the search back',
      () async {
        final gate = Completer<void>();
        server.onRequest = (r) => r.url.path == '/2/editorSearch/'
            ? gate.future.then(
                (_) => http.Response.bytes(
                  utf8.encode(mpcFixture('editor_search')),
                  200,
                ),
              )
            : null;
        final c = catalog();
        final first = c.search(_bolt);
        await searching(server);
        c.abandon();
        final again = c.search(_bolt);
        gate.complete();
        expect((await again)['Lightning Bolt'], hasLength(12));
        expect((await first)['Lightning Bolt'], hasLength(12));
        expect(server.requests, hasLength(3));
      },
    );
  });

  test('AC-14: the sources file is counted and removed', () async {
    final c = catalog();
    await c.search(_bolt);
    expect((await c.stats())!.bytes, greaterThan(0));
    expect((await c.stats())!.imageCount, 0);
    await c.clear();
    expect((await c.stats())!.bytes, 0);
  });
}
