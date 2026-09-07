import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:path/path.dart' as p;
import 'package:proxyforge/features/forge/data/disk_image_cache.dart';
import 'package:proxyforge/features/forge/domain/models/cache_stats.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/scryfall_error.dart';

import '../../../support/ticker.dart';

const bolt2ed = CardKey('2ed-162');
const boltMsc = CardKey('msc-806');
final front = CardFace(
  side: FaceSide.front,
  imageUrl: Uri.parse('https://cards.scryfall.io/png/front/f/f/ff1b.png?1'),
);
final back = CardFace(
  side: FaceSide.back,
  imageUrl: Uri.parse('https://cards.scryfall.io/png/back/f/f/ff1b.png?1'),
);
final pngBytes = List<int>.generate(64, (i) => i);

http.Response png() =>
    http.Response.bytes(pngBytes, 200, headers: {'content-type': 'image/png'});

void main() {
  late Directory dir;
  late Ticker ticker;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('proxyforge_cache_');
    ticker = Ticker(DateTime(2026, 9, 7, 12));
  });
  tearDown(() => dir.deleteSync(recursive: true));

  DiskImageCache cache(http.Client client) => DiskImageCache(
    directory: dir,
    client: client,
    clock: ticker.clock,
    delay: ticker.delay,
  );

  test('AC-2 - Miss then hit, distinct keys with the same name', () async {
    final requests = <http.Request>[];
    final c = cache(
      MockClient((r) async {
        requests.add(r);
        return png();
      }),
    );

    final first = await c.fetch(bolt2ed, front);

    expect(requests.single.method, 'GET');
    expect(requests.single.url, front.imageUrl);
    expect(requests.single.headers['User-Agent'], startsWith('proxyforge/'));
    expect(first.fromCache, isFalse);
    expect(first.path, p.join(dir.path, '2ed-162.png'));
    expect(File(first.path).readAsBytesSync(), pngBytes);

    final second = await c.fetch(bolt2ed, front);

    expect(requests, hasLength(1), reason: 'hit: no request');
    expect(second.fromCache, isTrue);
    expect(second.path, first.path);

    final other = await c.fetch(boltMsc, front);

    expect(requests, hasLength(2));
    expect(other.path, p.join(dir.path, 'msc-806.png'));
    expect(File(other.path).existsSync(), isTrue);
    expect(File(first.path).existsSync(), isTrue);
  });

  test('AC-2 - Back face has its own file', () async {
    final c = cache(MockClient((_) async => png()));

    final result = await c.fetch(bolt2ed, back);

    expect(result.path, p.join(dir.path, '2ed-162-back.png'));
  });

  test('AC-3 - An empty cached file is a miss', () async {
    File(p.join(dir.path, '2ed-162.png')).writeAsBytesSync(const []);
    var calls = 0;
    final c = cache(
      MockClient((_) async {
        calls++;
        return png();
      }),
    );

    final result = await c.fetch(bolt2ed, front);

    expect(calls, 1);
    expect(result.fromCache, isFalse);
    expect(File(result.path).lengthSync(), pngBytes.length);
  });

  test('AC-4 - Two failures then success', () async {
    var calls = 0;
    final c = cache(
      MockClient((_) async {
        calls++;
        if (calls < 3) throw const SocketException('down');
        return png();
      }),
    );

    final result = await c.fetch(bolt2ed, front);

    expect(calls, 3);
    expect(File(result.path).existsSync(), isTrue);
  });

  test('AC-4 - Three failures give up cleanly', () async {
    var calls = 0;
    final c = cache(
      MockClient((_) async {
        calls++;
        throw http.ClientException('down');
      }),
    );

    await expectLater(
      c.fetch(bolt2ed, front),
      throwsA(const ScryfallNetworkError(attempts: 3, timeoutSeconds: 60)),
    );
    expect(calls, 3);
    expect(dir.listSync(), isEmpty, reason: 'no .png nor .part left behind');
  });

  test('AC-4 - 404 is rejected without retry', () async {
    var calls = 0;
    final c = cache(
      MockClient((_) async {
        calls++;
        return http.Response('nope', 404);
      }),
    );

    await expectLater(
      c.fetch(bolt2ed, front),
      throwsA(const ScryfallRejected(status: 404, details: null)),
    );
    expect(calls, 1);
    expect(dir.listSync(), isEmpty);
  });

  test('AC-5 - Stats and clear', () async {
    File(p.join(dir.path, 'a.png')).writeAsBytesSync(List.filled(10, 0));
    File(p.join(dir.path, 'b.png')).writeAsBytesSync(List.filled(20, 0));
    File(p.join(dir.path, 'c.png.part')).writeAsBytesSync(List.filled(99, 0));
    final c = cache(MockClient((_) async => png()));

    expect(
      await c.stats(),
      CacheStats(path: dir.path, bytes: 30, imageCount: 2),
    );

    await c.clear();

    expect(dir.listSync(), isEmpty);
    expect(
      await c.stats(),
      CacheStats(path: dir.path, bytes: 0, imageCount: 0),
    );
  });

  test('AC-5 - Missing directory reads as an empty cache', () async {
    final missing = Directory(p.join(dir.path, 'nope'));
    final c = DiskImageCache(
      directory: missing,
      client: MockClient((_) async => png()),
      clock: ticker.clock,
      delay: ticker.delay,
    );

    expect(
      await c.stats(),
      CacheStats(path: missing.path, bytes: 0, imageCount: 0),
    );

    final result = await c.fetch(bolt2ed, front);
    expect(
      File(result.path).existsSync(),
      isTrue,
      reason: 'dir created on first miss',
    );
  });

  test('AC-6 - Throttle applies to misses only', () async {
    final c = cache(MockClient((_) async => png()));

    await c.fetch(bolt2ed, front);
    ticker.now = ticker.now.add(const Duration(milliseconds: 20));
    await c.fetch(boltMsc, front);
    expect(ticker.delays, [const Duration(milliseconds: 100)]);

    await c.fetch(bolt2ed, front);
    expect(ticker.delays, hasLength(1), reason: 'a hit never waits');
  });
}
