import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image/image.dart' as img;
import 'package:proxyforge/features/forge/data/disk_image_cache.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';

import '../../../support/ticker.dart';

/// Image réelle Gatherer du 2026-12-01 (FDN 1 en français, 646×902).
final webp = File('test/fixtures/gatherer/fdn-1-fr.webp').readAsBytesSync();

void main() {
  late Directory dir;
  late Ticker ticker;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('proxyforge_webp_');
    ticker = Ticker(DateTime(2026, 12, 1, 12));
  });
  tearDown(() => dir.deleteSync(recursive: true));

  test('FT-082 AC-1 a Gatherer WebP is stored as a PNG', () async {
    final c = DiskImageCache(
      directory: dir,
      client: MockClient(
        (_) async => http.Response.bytes(
          webp,
          200,
          headers: {'content-type': 'image/webp'},
        ),
      ),
      clock: ticker.clock,
      delay: ticker.delay,
    );
    final face = CardFace(
      side: FaceSide.front,
      imageUrl: Uri.parse(
        'https://gatherer-static.wizards.com/Cards/medium/C810.webp',
      ),
      source: CardFace.gatherer,
    );

    final image = await c.fetch(const CardKey('fdn-1~fr@gatherer'), face);

    expect(image.path, endsWith('fdn-1~fr@gatherer.png'));
    final bytes = File(image.path).readAsBytesSync();
    expect(bytes.sublist(0, 8), [137, 80, 78, 71, 13, 10, 26, 10]);
    final png = img.decodePng(bytes)!;
    expect((png.width, png.height), (646, 902));
    // Coins transparents, comme les PNG Scryfall.
    expect(png.getPixel(0, 0).a, 0);
  });
}
