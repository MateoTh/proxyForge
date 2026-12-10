import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image/image.dart' as img;
import 'package:proxyforge/features/forge/data/disk_image_cache.dart';
import 'package:proxyforge/features/forge/data/image_to_png.dart';
import 'package:proxyforge/features/forge/data/scryfall_image_downloader.dart';
import 'package:proxyforge/features/forge/data/web/virtual_files.dart';
import 'package:proxyforge/features/forge/data/web/web_image_cache.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';

import '../../../support/ticker.dart';
import '../../../support/web_fakes.dart';

/// EN-007 lot 2 : le cache écrit du PNG quelle que soit l'image servie. Les
/// nouveaux jeux servent du JPEG (Ravensburger, YGOPRODeck, TCGplayer) ou du
/// WebP sans extension (dreamborn, DotGG).
void main() {
  final webp = File('test/fixtures/gatherer/fdn-1-fr.webp').readAsBytesSync();
  final jpeg = img.encodeJpg(img.Image(width: 30, height: 42));
  final png = img.encodePng(img.Image(width: 30, height: 42));
  // URL sans extension, comme `cdn.dreamborn.ink/images/en/cards/001-041`.
  final face = CardFace(
    side: FaceSide.front,
    imageUrl: Uri.parse('https://cdn.example.test/images/en/cards/001-041'),
  );
  const key = CardKey('lorcana_1-41');

  bool isPng(List<int> b) =>
      b.length > 8 && b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4E;

  test(
    'by signature: JPEG and WebP need converting, PNG and others do not',
    () {
      expect(needsPngConversion(jpeg), isTrue);
      expect(needsPngConversion(webp), isTrue);
      expect(needsPngConversion(png), isFalse);
      expect(needsPngConversion(List<int>.generate(64, (i) => i)), isFalse);
      expect(needsPngConversion(const []), isFalse);
    },
  );

  test('decodeToPng keeps the size', () {
    final out = img.decodePng(Uint8List.fromList(decodeToPng(jpeg)!))!;
    expect((out.width, out.height), (30, 42));
    expect(decodeToPng(Uint8List.fromList([0xFF, 0xD8, 0xFF, 0, 1])), isNull);
  });

  group('disk cache', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('pf_png_'));
    tearDown(() => dir.deleteSync(recursive: true));

    Future<List<int>> stored(List<int> served) async {
      final ticker = Ticker(DateTime(2026, 12, 10, 12));
      final c = DiskImageCache(
        directory: dir,
        client: MockClient((_) async => http.Response.bytes(served, 200)),
        clock: ticker.clock,
        delay: ticker.delay,
      );
      return File((await c.fetch(key, face)).path).readAsBytesSync();
    }

    test('a JPEG is stored as a PNG, whatever the URL', () async {
      expect(isPng(await stored(jpeg)), isTrue);
    });

    test('a WebP without extension is stored as a PNG', () async {
      expect(isPng(await stored(webp)), isTrue);
    });

    test('a PNG is stored untouched', () async {
      expect(await stored(png), png);
    });
  });

  group('web cache', () {
    Future<List<int>> stored(List<int> served) async {
      final files = await VirtualFiles.open(MemoryBlobs());
      final ticker = Ticker(DateTime(2026, 12, 10, 12));
      final c = WebImageCache(
        files: files,
        downloader: ScryfallImageDownloader(
          client: MockClient((_) async => http.Response.bytes(served, 200)),
          clock: ticker.clock,
          delay: ticker.delay,
          sendUserAgent: false,
        ),
      );
      return files.read((await c.fetch(key, face)).path);
    }

    test('a JPEG and a WebP are stored as PNG', () async {
      expect(isPng(await stored(jpeg)), isTrue);
      expect(isPng(await stored(webp)), isTrue);
    });

    test('a PNG is stored untouched', () async {
      expect(await stored(png), png);
    });
  });
}
