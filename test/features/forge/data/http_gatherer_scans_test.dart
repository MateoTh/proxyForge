import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:proxyforge/features/forge/data/http_gatherer_scans.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';

import '../../../support/ticker.dart';

/// En-tête réel de la page du 2026-12-01 (scripts et feuilles retirés).
final page = File('test/fixtures/gatherer/fdn-1-fr.html').readAsStringSync();
const sireFr =
    'https://gatherer-static.wizards.com/Cards/medium/'
    'C810590C461A32F8AFBAF507CA696AE48F0C0DB9A5D2BB30DC02DEFAEFE26A04.webp';

void main() {
  late Ticker ticker;
  setUp(() => ticker = Ticker(DateTime(2026, 12, 1, 12)));

  HttpGathererScans scans(http.Client client) => HttpGathererScans(
    client: client,
    clock: ticker.clock,
    delay: ticker.delay,
  );

  Future<Uri?> sire(HttpGathererScans s, {String? printedName}) => s.scan(
    set: 'fdn',
    number: '1',
    language: CardLanguage.fr,
    name: 'Sire of Seven Deaths',
    printedName: printedName ?? 'Père des Sept morts',
  );

  group('FT-082 AC-1 HttpGathererScans', () {
    test('the og:image of the localized page', () async {
      final requests = <http.Request>[];
      final s = scans(
        MockClient((r) async {
          requests.add(r);
          return http.Response(page, 200);
        }),
      );

      expect(await sire(s), Uri.parse(sireFr));
      expect(
        requests.single.url.toString(),
        'https://gatherer.wizards.com/FDN/fr-fr/1/sire-of-seven-deaths',
      );
      expect(requests.single.headers['User-Agent'], startsWith('proxyforge/'));
    });

    test(
      'a title in another language is refused (English fallback page)',
      () async {
        final s = scans(MockClient((_) async => http.Response(page, 200)));
        expect(await sire(s, printedName: 'Fureteur des secrets'), isNull);
      },
    );

    test('one request per print and language for the session', () async {
      var calls = 0;
      final s = scans(
        MockClient((_) async {
          calls++;
          return http.Response(page, 200);
        }),
      );
      await sire(s);
      await sire(s);
      expect(calls, 1);
    });
  });

  group('FT-082 AC-2 / AC-3 no image, never an error', () {
    test('404', () async {
      final s = scans(MockClient((_) async => http.Response('', 404)));
      expect(await sire(s), isNull);
    });

    test('no og:image', () async {
      final s = scans(
        MockClient(
          (_) async => http.Response('<html><head></head></html>', 200),
        ),
      );
      expect(await sire(s), isNull);
    });

    test('og:image on another host is ignored', () async {
      final s = scans(
        MockClient(
          (_) async => http.Response(
            page.replaceAll('gatherer-static.wizards.com', 'evil.example'),
            200,
          ),
        ),
      );
      expect(await sire(s), isNull);
    });

    test('network failure and 5xx: null, not kept for the session', () async {
      var calls = 0;
      final s = scans(
        MockClient((_) async {
          calls++;
          if (calls == 1) throw const SocketException('offline');
          if (calls == 2) return http.Response('', 503);
          return http.Response(page, 200);
        }),
      );
      expect(await sire(s), isNull);
      expect(await sire(s), isNull);
      expect(await sire(s), Uri.parse(sireFr));
    });

    test('unverified language: no request', () async {
      var calls = 0;
      final s = scans(
        MockClient((_) async {
          calls++;
          return http.Response(page, 200);
        }),
      );
      final url = await s.scan(
        set: 'fdn',
        number: '1',
        language: CardLanguage.pt,
        name: 'Sire of Seven Deaths',
        printedName: 'Senhor das Sete Mortes',
      );
      expect(url, isNull);
      expect(calls, 0);
    });
  });
}
