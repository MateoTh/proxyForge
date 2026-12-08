import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:proxyforge/features/forge/data/scryfall_image_downloader.dart';
import 'package:proxyforge/features/forge/data/web/virtual_files.dart';
import 'package:proxyforge/features/forge/data/web/web_image_cache.dart';
import 'package:proxyforge/features/forge/domain/models/cache_stats.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';

import '../../../../support/ticker.dart';
import '../../../../support/web_fakes.dart';

const bolt = CardKey('2ed-162');
final front = CardFace(
  side: FaceSide.front,
  imageUrl: Uri.parse('https://cards.scryfall.io/png/front/f/f/ff1b.png?1'),
);
final back = CardFace(
  side: FaceSide.back,
  imageUrl: Uri.parse('https://cards.scryfall.io/png/back/f/f/ff1b.png?1'),
);
final pngBytes = List<int>.generate(64, (i) => i);

/// EN-005 AC-5 : cache d'images Scryfall dans `/cache/scryfall/`.
void main() {
  late VirtualFiles files;
  late List<http.Request> requests;
  late WebImageCache cache;

  setUp(() async {
    files = await VirtualFiles.open(MemoryBlobs());
    requests = [];
    final ticker = Ticker(DateTime(2026, 12, 8, 12));
    cache = WebImageCache(
      files: files,
      downloader: ScryfallImageDownloader(
        client: MockClient((r) async {
          requests.add(r);
          return http.Response.bytes(pngBytes, 200);
        }),
        clock: ticker.clock,
        delay: ticker.delay,
        sendUserAgent: false,
      ),
    );
  });

  test('AC-5 - The web cache serves a downloaded image', () async {
    final first = await cache.fetch(bolt, front);
    expect(first.path, '/cache/scryfall/2ed-162.png');
    expect(first.fromCache, isFalse);
    expect(files.read(first.path), pngBytes);

    final second = await cache.fetch(bolt, front);
    expect(second.fromCache, isTrue);
    expect(second.path, first.path);
    expect(requests, hasLength(1), reason: 'hit: no request');
  });

  test('AC-5 - The back face has its own file', () async {
    final b = await cache.fetch(bolt, back);
    expect(b.path, '/cache/scryfall/2ed-162-back.png');
  });

  test('AC-5 - An empty cached file is a miss', () async {
    await files.write('/cache/scryfall/2ed-162.png', const []);
    final r = await cache.fetch(bolt, front);
    expect(r.fromCache, isFalse);
    expect(requests, hasLength(1));
  });

  test('AC-5 - Stats count the PNG files, clear removes them', () async {
    await files.write('/cache/scryfall/a.png', List.filled(10, 0));
    await files.write('/cache/scryfall/b.png', List.filled(20, 0));
    await files.write('/cache/scryfall/notes.txt', List.filled(99, 0));

    expect(
      await cache.stats(),
      const CacheStats(path: '/cache/scryfall', bytes: 30, imageCount: 2),
    );

    await cache.clear();

    expect(
      await cache.stats(),
      const CacheStats(path: '/cache/scryfall', bytes: 0, imageCount: 0),
    );
    expect(files.exists('/cache/scryfall/a.png'), isFalse);
  });
}
