import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:proxyforge/features/forge/data/disk_image_cache.dart';
import 'package:proxyforge/features/forge/data/yugioh/kept_image_store.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/source_error.dart';

import '../../../../support/ticker.dart';

Uri _card(String passcode) =>
    Uri.parse('https://images.ygoprodeck.com/images/cards/$passcode.jpg');
Uri _small(String passcode) =>
    Uri.parse('https://images.ygoprodeck.com/images/cards_small/$passcode.jpg');

/// Un JPEG synthétique de 813 × 1185 (aucune image de carte dans le dépôt).
final List<int> _jpeg = img.encodeJpg(
  img.Image(width: 813, height: 1185)..clear(img.ColorRgb8(92, 97, 124)),
  quality: 60,
);

/// FT-118 AC-6 : une image de `images.ygoprodeck.com` n'est demandée qu'une
/// fois par installation.
void main() {
  late Directory dir;
  late Ticker ticker;
  late List<Uri> requests;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('proxyforge_kept_');
    ticker = Ticker(DateTime(2026, 12, 10, 12));
    requests = [];
  });
  tearDown(() => dir.deleteSync(recursive: true));

  http.Client counting([
    Future<http.Response> Function(http.Request)? handler,
  ]) => MockClient((r) async {
    requests.add(r.url);
    return handler == null ? http.Response.bytes(_jpeg, 200) : handler(r);
  });

  KeptImageStore store(http.Client client, {String name = 'ygoprodeck'}) =>
      KeptImageStore(
        directory: Directory(p.join(dir.path, name)),
        client: client,
        clock: ticker.clock,
        delay: ticker.delay,
      );

  test('the store keeps only its host', () {
    expect(KeptImageStore.host, 'images.ygoprodeck.com');
    expect(KeptImageStore.keeps(_card('14558127')), isTrue);
    expect(
      KeptImageStore.keeps(Uri.parse('https://cards.scryfall.io/a.png')),
      isFalse,
    );
    expect(KeptImageStore.keeps(Uri.file('/tmp/a.png')), isFalse);
  });

  test('a URL is requested once in a session', () async {
    final s = store(counting());
    final first = await s.fetch(_card('14558127'));
    final again = await s.fetch(_card('14558127'));
    expect(requests, [_card('14558127')]);
    expect(again.path, first.path);
    expect(first.readAsBytesSync(), _jpeg);
    expect(await s.bytes(_card('14558127')), _jpeg);
    expect(requests, hasLength(1));
  });

  test('the request is a plain GET of the URL, unchanged', () async {
    http.Request? seen;
    final s = store(
      MockClient((r) async {
        seen = r;
        return http.Response.bytes(_jpeg, 200);
      }),
    );
    await s.fetch(_small('14558127'));
    expect(seen!.method, 'GET');
    expect(seen!.url, _small('14558127'));
    expect(seen!.url.hasQuery, isFalse, reason: 'no cache-busting parameter');
    expect(seen!.headers['User-Agent'], startsWith('proxyforge/'));
  });

  test('never again after a restart: a new store on the same folder', () async {
    await store(counting()).fetch(_card('14558127'));
    final restarted = store(counting());
    final file = await restarted.fetch(_card('14558127'));
    expect(requests, hasLength(1));
    expect(file.readAsBytesSync(), _jpeg);
  });

  test('two simultaneous demands of the same URL make one request', () async {
    final gate = Completer<void>();
    final s = store(
      counting((_) async {
        await gate.future;
        return http.Response.bytes(_jpeg, 200);
      }),
    );
    final a = s.fetch(_card('14558127'));
    final b = s.fetch(_card('14558127'));
    final c = s.bytes(_card('14558127'));
    gate.complete();
    expect((await a).path, (await b).path);
    expect(await c, _jpeg);
    expect(requests, hasLength(1));
  });

  test('the large image and its thumbnail are two files', () async {
    final s = store(counting());
    final large = await s.fetch(_card('14558127'));
    final small = await s.fetch(_small('14558127'));
    expect(large.path, isNot(small.path));
    expect(requests, hasLength(2));
  });

  test('at most one image every 250 ms', () async {
    final s = store(counting());
    await s.fetch(_card('1'));
    await s.fetch(_card('2'));
    await s.fetch(_card('3'));
    await s.fetch(_card('3'));
    expect(ticker.delays, const [
      Duration(milliseconds: 250),
      Duration(milliseconds: 250),
    ]);
  });

  test(
    'written through .part: no truncated file, an empty file is absent',
    () async {
      final s = store(counting());
      final file = await s.fetch(_card('14558127'));
      expect(
        Directory(p.dirname(file.path))
            .listSync()
            .map((e) => p.basename(e.path)),
        [p.basename(file.path)],
      );
      file.writeAsBytesSync(const []);
      await store(counting()).fetch(_card('14558127'));
      expect(requests, hasLength(2), reason: 'empty file: asked again');
      expect(file.lengthSync(), _jpeg.length);
    },
  );

  test('a 4xx is not retried in the session', () async {
    final s = store(counting((_) async => http.Response('', 404)));
    for (var i = 0; i < 3; i++) {
      await expectLater(
        s.fetch(_card('99999999')),
        throwsA(const SourceRejected(status: 404, details: null)),
      );
    }
    expect(requests, hasLength(1));
  });

  test('a 5xx is retried, 3 attempts at most', () async {
    var n = 0;
    final s = store(
      counting(
        (_) async =>
            ++n < 3 ? http.Response('', 503) : http.Response.bytes(_jpeg, 200),
      ),
    );
    expect((await s.fetch(_card('1'))).readAsBytesSync(), _jpeg);
    expect(requests, hasLength(3));
    requests.clear();
    final down = store(
      counting((_) async => http.Response('', 503)),
      name: 'down',
    );
    await expectLater(
      down.fetch(_card('1')),
      throwsA(isA<SourceNetworkError>()),
    );
    expect(requests, hasLength(3));
  });

  test(
    '« Vider le cache » empties the store: images are asked once more',
    () async {
      final s = store(counting());
      await s.fetch(_card('14558127'));
      await s.fetch(_small('14558127'));
      final stats = await s.stats();
      expect(stats!.imageCount, 2);
      expect(stats.bytes, 2 * _jpeg.length);
      await s.clear();
      expect((await s.stats())!.imageCount, 0);
      await s.fetch(_card('14558127'));
      expect(requests, hasLength(3));
    },
  );

  group('the forge cache reads the store', () {
    DiskImageCache cache(http.Client client, KeptImageStore kept) =>
        DiskImageCache(
          directory: Directory(p.join(dir.path, 'scryfall')),
          client: client,
          clock: ticker.clock,
          delay: ticker.delay,
          kept: kept,
        );

    final face = CardFace(side: FaceSide.front, imageUrl: _card('14558127'));
    const key = CardKey('ygoprodeck_ygo-14558127');

    test('the JPEG of the store becomes the PNG of the pipeline', () async {
      final client = counting();
      final image = await cache(client, store(client)).fetch(key, face);
      expect(image.fromCache, isFalse);
      expect(p.basename(image.path), 'ygoprodeck_ygo-14558127.png');
      final decoded = img.decodePng(File(image.path).readAsBytesSync())!;
      expect((decoded.width, decoded.height), (813, 1185));
      expect(requests, [_card('14558127')]);
    });

    test(
      'preview twice, forge, then a new launch: one request per URL',
      () async {
        final client = counting();
        final kept = store(client);
        // L'Aperçu, deux fois : vignettes et grande carte.
        for (var i = 0; i < 2; i++) {
          await kept.bytes(_small('14558127'));
          await kept.bytes(_small('86066372'));
          await kept.bytes(_card('14558127'));
        }
        // La forge.
        final forge = cache(client, kept);
        await forge.fetch(key, face);
        await forge.fetch(
          const CardKey('ygoprodeck_ygo-86066372'),
          CardFace(side: FaceSide.front, imageUrl: _card('86066372')),
        );
        // Nouvelle instance, même dossier ; le cache PNG de la forge est vidé
        // à la main pour forcer la relecture du magasin.
        Directory(p.join(dir.path, 'scryfall')).deleteSync(recursive: true);
        final relaunched = store(client);
        await relaunched.bytes(_small('14558127'));
        await relaunched.bytes(_card('14558127'));
        await cache(client, relaunched).fetch(key, face);
        expect(requests, hasLength(4));
        expect(requests.toSet(), hasLength(4), reason: 'one request per URL');
      },
    );

    test('other hosts still go through the downloader', () async {
      final client = counting(
        (_) async => http.Response.bytes(List<int>.generate(64, (i) => i), 200),
      );
      final scry = Uri.parse('https://cards.scryfall.io/png/front/f/f/ff.png');
      await cache(client, store(client)).fetch(
        const CardKey('2ed-162'),
        CardFace(side: FaceSide.front, imageUrl: scry),
      );
      expect(requests, [scry]);
      expect(Directory(p.join(dir.path, 'ygoprodeck')).existsSync(), isFalse);
    });

    test('without a store, the cache is unchanged', () async {
      final client = counting();
      await DiskImageCache(
        directory: Directory(p.join(dir.path, 'scryfall')),
        client: client,
        clock: ticker.clock,
        delay: ticker.delay,
      ).fetch(key, face);
      expect(requests, [_card('14558127')]);
    });
  });
}
