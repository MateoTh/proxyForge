import 'dart:convert';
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

/// Réponse comme Gatherer : `text/html; charset=utf-8`.
http.Response html(String body, [int status = 200]) => http.Response.bytes(
  utf8.encode(body),
  status,
  headers: {'content-type': 'text/html; charset=utf-8'},
);

/// Début réel de l'image (646×902), servi en lecture partielle (206).
final webpHead = File('test/fixtures/gatherer/fdn-1-fr.webp')
    .readAsBytesSync()
    .sublist(0, 64);

/// Début réel de l'image Gatherer de ZEN 1 en français (VP8, 200×285),
/// relevé le 2026-12-01.
const zenHead = [
  0x52, 0x49, 0x46, 0x46, 0xd4, 0x45, 0x00, 0x00, 0x57, 0x45, 0x42, 0x50, //
  0x56, 0x50, 0x38, 0x20, 0xc8, 0x45, 0x00, 0x00, 0x30, 0xc5, 0x00, 0x9d, //
  0x01, 0x2a, 0xc8, 0x00, 0x1d, 0x01, 0x3e, 0x6d, //
];

/// Le client : les pages par [onPage], l'image par son en-tête ([head]).
MockClient gatherer(
  Future<http.Response> Function(http.Request r) onPage, {
  List<int>? head,
  List<http.Request>? images,
}) => MockClient((r) async {
  if (r.url.host == 'gatherer-static.wizards.com') {
    images?.add(r);
    return http.Response.bytes(head ?? webpHead, 206);
  }
  return onPage(r);
});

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
      final images = <http.Request>[];
      final s = scans(
        gatherer((r) async {
          requests.add(r);
          return html(page);
        }, images: images),
      );

      expect(await sire(s), Uri.parse(sireFr));
      expect(
        requests.single.url.toString(),
        'https://gatherer.wizards.com/FDN/fr-fr/1/sire-of-seven-deaths',
      );
      expect(requests.single.headers['User-Agent'], startsWith('proxyforge/'));
      // Taille lue dans les 64 premiers octets, sans tout télécharger.
      expect(images.single.url, Uri.parse(sireFr));
      expect(images.single.headers['Range'], 'bytes=0-63');
    });

    test('an image narrower than 500 px is refused (ZEN: 200×285)', () async {
      final s = scans(gatherer((_) async => html(page), head: zenHead));
      expect(await sire(s), isNull);
    });

    test('an unreadable image header is refused', () async {
      final s = scans(gatherer((_) async => html(page), head: const [1, 2]));
      expect(await sire(s), isNull);
    });

    test(
      'a title in another language is refused (English fallback page)',
      () async {
        final s = scans(gatherer((_) async => html(page)));
        expect(await sire(s, printedName: 'Fureteur des secrets'), isNull);
      },
    );

    test('one request per print and language for the session', () async {
      var calls = 0;
      final s = scans(
        gatherer((_) async {
          calls++;
          return html(page);
        }),
      );
      await sire(s);
      await sire(s);
      expect(calls, 1);
    });
  });

  group('FT-082 AC-2 / AC-3 no image, never an error', () {
    test('404', () async {
      final s = scans(gatherer((_) async => http.Response('', 404)));
      expect(await sire(s), isNull);
    });

    test('no og:image', () async {
      final s = scans(
        gatherer((_) async => http.Response('<html><head></head></html>', 200)),
      );
      expect(await sire(s), isNull);
    });

    test('og:image on another host is ignored', () async {
      final s = scans(
        gatherer(
          (_) async => html(
            page.replaceAll('gatherer-static.wizards.com', 'evil.example'),
          ),
        ),
      );
      expect(await sire(s), isNull);
    });

    test('network failure and 5xx: null, not kept for the session', () async {
      var calls = 0;
      final s = scans(
        gatherer((_) async {
          calls++;
          if (calls == 1) throw const SocketException('offline');
          if (calls == 2) return http.Response('', 503);
          return html(page);
        }),
      );
      expect(await sire(s), isNull);
      expect(await sire(s), isNull);
      expect(await sire(s), Uri.parse(sireFr));
    });

    test('English: no request', () async {
      var calls = 0;
      final s = scans(
        gatherer((_) async {
          calls++;
          return html(page);
        }),
      );
      final url = await s.scan(
        set: 'fdn',
        number: '1',
        language: CardLanguage.en,
        name: 'Sire of Seven Deaths',
      );
      expect(url, isNull);
      expect(calls, 0);
    });

    test('Korean goes to ko-ko', () async {
      final requests = <http.Request>[];
      final s = scans(
        gatherer((r) async {
          requests.add(r);
          return html('');
        }),
      );
      await s.scan(
        set: 'dom',
        number: '1',
        language: CardLanguage.ko,
        name: 'Karn, Scion of Urza',
      );
      expect(
        requests.single.url.toString(),
        'https://gatherer.wizards.com/DOM/ko-ko/1/karn-scion-of-urza',
      );
    });
  });
}
