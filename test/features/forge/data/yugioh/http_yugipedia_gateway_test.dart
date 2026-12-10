import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:proxyforge/features/forge/data/scryfall_throttle.dart';
import 'package:proxyforge/features/forge/data/yugioh/http_yugipedia_gateway.dart';
import 'package:proxyforge/features/forge/data/yugioh/yugioh_gateway.dart';
import 'package:proxyforge/features/forge/domain/models/source_error.dart';

import '../../../../support/ticker.dart';
import '../../../../support/yugioh_fixtures.dart';
import '../../../../support/yugipedia_fixtures.dart';

/// FT-118 AC-10 : `yugipedia.com/api.php`, titres groupés, cadence et
/// identification.
void main() {
  late Ticker ticker;
  late FixtureYugipedia wiki;

  setUp(() {
    ticker = Ticker(DateTime(2026, 12, 10, 12));
    wiki = FixtureYugipedia();
  });

  HttpYugipediaGateway gateway([http.Client? client]) => HttpYugipediaGateway(
    client: client ?? wiki.client,
    throttle: ScryfallThrottle(
      minInterval: HttpYugipediaGateway.interval,
      clock: ticker.clock,
      delay: ticker.delay,
    ),
  );

  test('a deck in one request: 41 passcodes on eight digits', () async {
    final cards = await gateway().cardsByPasscode(ycsPasscodes());
    final r = wiki.requests.single;
    expect(r.method, 'GET');
    expect(r.url.host, 'yugipedia.com');
    expect(r.url.path, '/api.php');
    final q = r.url.queryParameters;
    expect(q['action'], 'query');
    expect(q['format'], 'json');
    expect(q['formatversion'], '2');
    expect(q['origin'], '*');
    expect(q['redirects'], '1');
    expect(q['prop'], 'pageimages');
    expect(q['piprop'], 'original|name');
    expect(q.containsKey('pithumbsize'), isFalse);
    expect(q['titles']!.split('|'), hasLength(41));
    expect(q['titles'], contains('|02729965|'));
    expect(q['titles'], contains('|05559570|'));
    expect(cards, hasLength(41));
  });

  test('identification: Api-User-Agent, and no User-Agent header', () async {
    await gateway().cardsByName(['Dark Magician']);
    final headers = wiki.requests.single.headers;
    expect(headers['Api-User-Agent'], startsWith('proxyforge'));
    expect(headers['Api-User-Agent'], contains('https://'));
    expect(headers.containsKey('User-Agent'), isFalse);
  });

  test(
    'a page: English title, original image, the questions it answers',
    () async {
      final cards = await gateway().cardsByPasscode(['46986414', '46986415']);
      final dark = cards.singleWhere((c) => c.name == 'Dark Magician');
      expect(dark.queries, containsAll(['46986414', 'Magicien Sombre']));
      expect(dark.type, '');
      expect(
        dark.artworks.single,
        YugiohArtwork(
          set: 'art',
          passcode: '1132.0',
          image: Uri.parse(
            'https://img.yugipedia.com/c/c4/DarkMagician-RA05-EN-UR-1E.png',
          ),
          thumbnail: Uri.parse(
            'https://img.yugipedia.com/c/c4/DarkMagician-RA05-EN-UR-1E.png',
          ),
          width: 686,
        ),
      );
    },
  );

  test('missing pages are omitted; a non-English scan is kept', () async {
    final cards = await gateway().cardsByName(['Sheep Token', '99999999']);
    expect(cards.map((c) => c.name), ['Dark Magician', 'Sheep Token']);
    expect(cards.last.artworks.single.width, 385);
  });

  test('a page whose image is not a card scan is not a card', () async {
    final g = gateway(
      MockClient(
        (_) async => http.Response(
          '{"query":{"pages":['
          '{"pageid":1,"title":"Yugi Muto","original":{"source":'
          '"https://img.yugipedia.com/a/a1/YugiMuto.png","width":300,'
          '"height":400},"pageimage":"YugiMuto.png"},'
          '{"pageid":2,"title":"No Image"}]}}',
          200,
        ),
      ),
    );
    expect(await g.cardsByName(['Yugi Muto', 'No Image']), isEmpty);
  });

  test('50 titles per call', () async {
    await gateway().cardsByName([for (var i = 0; i < 120; i++) 'Card $i']);
    expect(
      wiki.requests.map(
        (r) => r.url.queryParameters['titles']!.split('|').length,
      ),
      [50, 50, 20],
    );
  });

  test('French names are covered by redirects: no second request', () async {
    expect(
      await gateway().cardsByName(['Magicien Sombre'], french: true),
      isEmpty,
    );
    expect(await gateway().cardsByName(const []), isEmpty);
    expect(wiki.requests, isEmpty);
  });

  test('one request every 1 100 ms', () async {
    final g = gateway();
    await g.cardsByName(['Dark Magician']);
    await g.cardsByName(['Sheep Token']);
    expect(ticker.delays, const [Duration(milliseconds: 1100)]);
  });

  test('other artworks: the wikitext, then the files; two requests', () async {
    final g = gateway();
    final ash = (await g.cardsByPasscode(['14558127'])).single;
    wiki.requests.clear();
    final artworks = await g.artworksOf(ash);
    expect(wiki.requests, hasLength(2));
    final first = wiki.requests.first.url.queryParameters;
    expect(first['prop'], 'revisions');
    expect(first['rvprop'], 'content');
    expect(first['rvslots'], 'main');
    expect(first['titles'], 'Ash Blossom & Joyous Spring');
    final second = wiki.requests.last.url.queryParameters;
    expect(second['prop'], 'imageinfo');
    expect(second['iiprop'], 'url|size|mime');
    expect(second.containsKey('iiurlwidth'), isFalse);
    expect(
      second['titles'],
      'File:AshBlossomJoyousSpring-LAVD-EN-C-1E.png|'
      'File:AshBlossomJoyousSpring-RA04-EN-SR-1E.png|'
      'File:AshBlossomJoyousSpring-RA05-EN-UR-1E.png',
    );
    expect(artworks.map((a) => (a.set, a.passcode, a.width)), [
      ('art', '480286.1', 469),
      ('art', '480286.2', 472),
      ('art', '480286.3', 687),
    ]);
    expect(
      artworks.last.image,
      Uri.parse(
        'https://img.yugipedia.com/1/15/AshBlossomJoyousSpring-RA05-EN-UR-1E.png',
      ),
    );
    expect(artworks.last.thumbnail, artworks.last.image);
  });

  test('an API error is a rejection, without a retry', () async {
    final g = gateway(
      MockClient((r) async {
        wiki.requests.add(r);
        return http.Response(
          '{"error":{"code":"thumbsize-blocked","info":"blocked"}}',
          403,
        );
      }),
    );
    await expectLater(
      g.cardsByName(['Dark Magician']),
      throwsA(const SourceRejected(status: 403, details: 'thumbsize-blocked')),
    );
    expect(wiki.requests, hasLength(1));
  });

  test('5xx or network: 3 attempts, then a network error', () async {
    var n = 0;
    final g = gateway(
      MockClient((_) async {
        n++;
        return http.Response('', 503);
      }),
    );
    await expectLater(
      g.cardsByName(['Dark Magician']),
      throwsA(isA<SourceNetworkError>()),
    );
    expect(n, 3);
  });
}
