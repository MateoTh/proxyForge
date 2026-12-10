import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;
import 'package:proxyforge/features/forge/data/image_edge_sampler.dart';
import 'package:proxyforge/features/forge/data/scryfall_image_downloader.dart';
import 'package:proxyforge/features/forge/data/scryfall_throttle.dart';
import 'package:proxyforge/features/forge/data/web/virtual_files.dart';
import 'package:proxyforge/features/forge/data/web/web_image_cache.dart';
import 'package:proxyforge/features/forge/data/yugioh/http_yugipedia_gateway.dart';
import 'package:proxyforge/features/forge/data/yugioh/yugioh_deck_parser.dart';
import 'package:proxyforge/features/forge/data/yugioh/yugioh_game.dart';
import 'package:proxyforge/features/forge/data/yugioh/yugioh_source.dart';
import 'package:proxyforge/features/forge/data/yugioh/yugipedia_images.dart';
import 'package:proxyforge/features/forge/domain/decklist_export.dart';
import 'package:proxyforge/features/forge/domain/decklist_rewriter.dart';
import 'package:proxyforge/features/forge/domain/game/game.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/domain/models/border_color.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/printing_catalog.dart';

import '../../../../support/ticker.dart';
import '../../../../support/web_fakes.dart';
import '../../../../support/yugipedia_fixtures.dart';

/// FT-118 AC-10 : Yu-Gi-Oh! sur le web, par Yugipedia.
void main() {
  const parser = YugiohDeckParser(yugipedia: true);
  late Ticker ticker;
  late FixtureYugipedia wiki;
  late ScryfallThrottle throttle;
  late Game game;
  late YugiohSource source;

  setUp(() {
    ticker = Ticker(DateTime(2026, 12, 10, 12));
    wiki = FixtureYugipedia();
    throttle = ScryfallThrottle(
      minInterval: HttpYugipediaGateway.interval,
      clock: ticker.clock,
      delay: ticker.delay,
    );
    game = yugiohWebGame(
      gateway: HttpYugipediaGateway(client: wiki.client, throttle: throttle),
    );
    source = game.resolver as YugiohSource;
  });

  Future<ResolveResult> resolve(String text) =>
      source.resolve(parser.parse(text).entries);

  group('FT-118 AC-10 the game on the web', () {
    test('source Yugipedia, its own cache namespace, the web parser', () {
      expect(game.id, GameId.yugioh);
      expect(game.sourceName, 'Yugipedia');
      expect(game.sourceHost, 'yugipedia.com');
      expect(game.cacheNamespace, 'yugipedia');
      expect(game.parser, parser);
      expect(game.printings, same(game.resolver));
      expect(game.tokens, isNull);
      expect(game.localizer, isNull);
    });

    test(
      'the bleed is read on the image: a vote between black and slate',
      () async {
        List<int> card(int r, int g, int b) => img.encodePng(
          img.Image(width: 120, height: 168)..clear(img.ColorRgb8(r, g, b)),
        );
        final sampler = ImageEdgeSampler(
          read: (path) async =>
              path == '/dark.png' ? card(20, 24, 28) : card(96, 100, 126),
          palette: yugiohWebBorders,
        );
        expect(yugiohWebBorders, const [BorderColor.black, BorderColor.slate]);
        expect(await sampler.sample('/dark.png'), BorderColor.black);
        expect(await sampler.sample('/render.png'), BorderColor.slate);
        final web = yugiohWebGame(
          gateway: HttpYugipediaGateway(
            client: wiki.client,
            throttle: throttle,
          ),
          edges: sampler,
        );
        expect(web.edgeSampler, same(sampler));
      },
    );
  });

  group('FT-118 AC-10 resolution', () {
    test('a 71-card .ydk: one API request, 41 cards', () async {
      final r = await resolve(
        File('test/fixtures/yugioh/ycs_santiago_748906.ydk').readAsStringSync(),
      );
      expect(wiki.api, hasLength(1));
      expect(wiki.images, isEmpty);
      expect(r.notFound, isEmpty);
      expect(r.resolved, hasLength(41));
    });

    test(
      'the identity is the title of the page; the image is the original',
      () async {
        final r = await resolve('3 14558127');
        final ash = r.resolved[const CardKey('ygo-14558127')]!;
        expect(ash.name, 'Ash Blossom & Joyous Spring');
        expect(ash.identity, 'Ash Blossom & Joyous Spring');
        expect(ash.set, 'art');
        expect(ash.number, '480286.0');
        final image = Uri.parse(
          'https://img.yugipedia.com/6/66/AshBlossomJoyousSpring-LAVD-EN-C-1E.png',
        );
        expect(ash.faces.single.imageUrl, image);
        expect(
          ash.thumbnailUrl,
          image,
          reason: 'Yugipedia serves no thumbnail',
        );
        expect(ash.borderColor, BorderColor.slate);
      },
    );

    test('under 600 px wide, the card is flagged low resolution', () async {
      final r = await resolve(
        File('test/fixtures/yugioh/ycs_santiago_748906.ydk').readAsStringSync(),
      );
      bool lowRes(String passcode) =>
          r.resolved[CardKey('ygo-$passcode')]!.lowRes;
      expect(lowRes('14558127'), isTrue, reason: 'Ash Blossom, 469 px');
      expect(lowRes('98978921'), isFalse, reason: 'Link Spider, 1079 px');
      expect(lowRes('29301450'), isFalse, reason: 'S:P Little Knight, 740 px');
      expect(r.resolved.values.where((c) => c.lowRes), hasLength(34));
    });

    test('a French name and a passcode are the same card', () async {
      final r = await resolve('1 46986414\n1 Magicien Sombre');
      expect(r.resolved.values.map((c) => c.name).toSet(), {'Dark Magician'});
      expect(wiki.api, hasLength(2));
    });

    test(
      'a YGOPRODeck artwork passcode is unknown: alone, not found',
      () async {
        final r = await resolve('1 46986415');
        expect(r.resolved, isEmpty);
        expect(r.notFound.single.name, '46986415');
      },
    );

    test('with a name, it is read by its name, main artwork', () async {
      final r = await resolve('1 Dark Magician 46986415');
      final card = r.resolved.values.single;
      expect(card.name, 'Dark Magician');
      expect(card.number, '1132.0');
    });

    test('« art:n » picks artwork n of the page: two more requests', () async {
      final r = await resolve('3 Ash Blossom & Joyous Spring art:3');
      expect(wiki.api, hasLength(3));
      final card = r.resolved.values.single;
      expect(card.number, '480286.3');
      expect(card.lowRes, isFalse);
      expect(
        card.faces.single.imageUrl.pathSegments.last,
        'AshBlossomJoyousSpring-RA05-EN-UR-1E.png',
      );
      // La forme écrite par l'app désigne le même artwork.
      final again = await resolve('3 14558127 art:480286.3');
      expect(again.resolved.values.single.faces, card.faces);
      expect(
        wiki.api,
        hasLength(4),
        reason: 'the passcode is asked; the artworks are kept',
      );
    });

    test('« art:0 » and an unknown artwork are the main image', () async {
      final r = await resolve(
        '1 Ash Blossom & Joyous Spring art:480286.0\n'
        '1 Ash Blossom & Joyous Spring art:9',
      );
      expect(r.resolved.values.map((c) => c.number), ['480286.0', '480286.0']);
    });
  });

  group('FT-118 AC-10 other artworks', () {
    test(
      'on demand, two requests; the main image is the current one',
      () async {
        final card = (await resolve('3 14558127')).resolved.values.single;
        final before = wiki.api.length;
        final variants = PrintingCatalog.build(
          await source.printings(card.identity!),
          current: CardKey('${card.set}-${card.number}'),
        );
        expect(wiki.api.length - before, 2);
        expect(variants.map((v) => (v.set, v.number)), [
          ('art', '480286.0'),
          ('art', '480286.2'),
          ('art', '480286.3'),
        ]);
        expect(variants.first.isCurrent, isTrue);
        expect(variants.map((v) => v.primary.lowRes), [true, true, false]);
        expect(
          variants.last.primary.thumbnailUrl,
          variants.last.primary.faces.single.imageUrl,
        );
        expect(variants.last.primary.dated, isFalse);
        await source.printings(card.identity!);
        expect(wiki.api.length - before, 2, reason: 'kept for the session');
      },
    );
  });

  group('FT-118 AC-10 writing an artwork', () {
    String choose(String text, String key, YugiohDeckParser parser) =>
        rewriteDecklist(
          text,
          key: CardKey(key),
          set: 'art',
          number: '480286.3',
          parser: parser,
        );

    test('printingSuffix is « art:<page>.<n> »', () {
      expect(parser.printingSuffix('art', '480286.3'), ' art:480286.3');
      expect(parser.printingSuffix('ygo', '14558127'), ' 14558127');
    });

    test('on the web the passcode designates the card: it stays', () {
      expect(
        choose('3 14558127', 'ygo-14558127', parser),
        '3 14558127 art:480286.3',
      );
      expect(
        choose(
          '3 Ash Blossom & Joyous Spring',
          'name-Ash Blossom & Joyous Spring',
          parser,
        ),
        '3 Ash Blossom & Joyous Spring art:480286.3',
      );
      expect(
        choose('3x 14558127 art:480286.2 [perso: A]', 'art-480286.2', parser),
        '3x 14558127 art:480286.3 [perso: A]',
      );
    });

    test('the rewritten line reads back with the key of the artwork', () {
      for (final line in [
        '3 14558127 art:480286.3',
        '3 Ash Blossom & Joyous Spring art:480286.3',
        '3 Floraison de Cendres et Joyeux Printemps art:480286.3',
      ]) {
        final e = parser.parseLine(line)!;
        expect(e.key, const CardKey('art-480286.3'), reason: line);
      }
      expect(parser.parseLine('3 14558127 art:480286.3')!.name, '14558127');
    });

    test('a hand-written « art:n » has a key of its own card', () {
      final a = parser.parseLine('1 Dark Magician art:2')!;
      final b = parser.parseLine('1 Ash Blossom & Joyous Spring art:2')!;
      expect(a.setCode, 'art');
      expect(a.number, 'Dark Magician.2');
      expect(a.key, isNot(b.key));
    });

    test(
      'on desktop and mobile art is ignored, and replaced by a passcode',
      () {
        const desktop = YugiohDeckParser();
        expect(
          rewriteDecklist(
            '3 Dark Magician art:1132.2',
            key: const CardKey('art-1132.2'),
            set: 'ygo',
            number: '46986415',
            parser: desktop,
          ),
          '3 Dark Magician 46986415',
        );
        expect(
          rewriteDecklist(
            '3 46986414 art:1132.2',
            key: const CardKey('art-1132.2'),
            set: 'ygo',
            number: '46986415',
            parser: desktop,
          ),
          '3 46986415',
        );
      },
    );

    test('the printed decklist of the web', () async {
      final entries = parser.parse('2 14558127\n1 Dark Magician').entries;
      final r = await source.resolve(entries);
      expect(
        printedDecklist(entries, r.resolved, parser: parser),
        '2 Ash Blossom & Joyous Spring art:480286.0\n'
        '1 Dark Magician art:1132.0\n',
      );
    });
  });

  group('FT-118 AC-10 images of a visit', () {
    late VirtualFiles files;
    late YugipediaImages images;
    final url = Uri.parse(
      'https://img.yugipedia.com/6/66/AshBlossomJoyousSpring-LAVD-EN-C-1E.png',
    );

    setUp(() async {
      files = await VirtualFiles.open(MemoryBlobs());
      images = YugipediaImages(
        files: files,
        client: wiki.client,
        throttle: throttle,
      );
    });

    test('the host kept on the web', () {
      expect(YugipediaImages.host, 'img.yugipedia.com');
      expect(YugipediaImages.keeps(url), isTrue);
      expect(
        YugipediaImages.keeps(Uri.parse('https://cards.scryfall.io/a.png')),
        isFalse,
      );
    });

    test(
      'an image is downloaded once per visit, thumbnail and print alike',
      () async {
        final a = images.bytes(url);
        final b = images.bytes(url);
        expect(await a, wiki.image);
        expect(await b, wiki.image);
        await images.bytes(url);
        expect(wiki.images, [url]);
        expect(
          wiki.requests.single.headers.containsKey('Api-User-Agent'),
          isFalse,
        );
        expect(wiki.requests.single.headers.containsKey('User-Agent'), isFalse);
      },
    );

    test('API and images share one pace: 1 100 ms', () async {
      await resolve('3 14558127');
      await images.bytes(url);
      await images.bytes(
        Uri.parse('https://img.yugipedia.com/f/f3/Autre-RA04-EN-SR-1E.png'),
      );
      expect(ticker.delays, const [
        Duration(milliseconds: 1100),
        Duration(milliseconds: 1100),
      ]);
    });

    test(
      'the forge cache serves the kept PNG, without a second copy',
      () async {
        final cache = WebImageCache(
          files: files,
          downloader: ScryfallImageDownloader(
            client: wiki.client,
            clock: ticker.clock,
            delay: ticker.delay,
            sendUserAgent: false,
          ),
          kept: images,
        );
        await images.bytes(url);
        const key = CardKey('yugipedia_ygo-14558127');
        final face = CardFace(side: FaceSide.front, imageUrl: url);
        final first = await cache.fetch(key, face);
        expect(files.read(first.path), wiki.image);
        expect(first.path, await images.path(url));
        expect((await cache.fetch(key, face)).path, first.path);
        expect(wiki.images, hasLength(1));
        expect(files.list('/cache/scryfall'), isEmpty);
        // « Vider le cache » vide aussi les images de la visite.
        expect((await cache.stats())!.imageCount, 1);
        await cache.clear();
        expect((await cache.stats())!.imageCount, 0);
        await cache.fetch(key, face);
        expect(wiki.images, hasLength(2));
      },
    );

    test('a JPEG scan is rewritten as a PNG for the pipeline', () async {
      wiki.image = img.encodeJpg(img.Image(width: 20, height: 30));
      final cache = WebImageCache(
        files: files,
        downloader: ScryfallImageDownloader(client: wiki.client),
        kept: images,
      );
      final image = await cache.fetch(
        const CardKey('yugipedia_art-1.2'),
        CardFace(side: FaceSide.front, imageUrl: url),
      );
      expect(image.path, '/cache/scryfall/yugipedia_art-1.2.png');
      expect(img.decodePng(files.read(image.path))!.width, 20);
      expect(wiki.images, hasLength(1));
    });

    test('a refused image is not retried in the visit', () async {
      final refusing = YugipediaImages(
        files: files,
        client: _refusing(wiki),
        throttle: throttle,
      );
      for (var i = 0; i < 2; i++) {
        await expectLater(refusing.bytes(url), throwsA(isA<Exception>()));
      }
      expect(wiki.requests, hasLength(1));
    });
  });
}

http.Client _refusing(FixtureYugipedia wiki) => _Refusing(wiki);

class _Refusing extends http.BaseClient {
  _Refusing(this.wiki);

  final FixtureYugipedia wiki;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    wiki.requests.add(http.Request(request.method, request.url));
    return http.StreamedResponse(const Stream.empty(), 404);
  }
}
