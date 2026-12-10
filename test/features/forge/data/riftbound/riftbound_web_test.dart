import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:proxyforge/features/forge/data/riftbound/riftbound_catalog.dart';
import 'package:proxyforge/features/forge/data/riftbound/riftbound_decklist_parser.dart';
import 'package:proxyforge/features/forge/data/riftbound/riftbound_game.dart';
import 'package:proxyforge/features/forge/data/riftbound/riftbound_images.dart';
import 'package:proxyforge/features/forge/data/riftbound/riftbound_source.dart';
import 'package:proxyforge/features/forge/data/scryfall_image_downloader.dart';
import 'package:proxyforge/features/forge/data/web/virtual_files.dart';
import 'package:proxyforge/features/forge/data/web/web_image_cache.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_event.dart';
import 'package:proxyforge/features/forge/presentation/game_presentation.dart';

import '../../../../support/riftbound_fixtures.dart';
import '../../../../support/ticker.dart';
import '../../../../support/web_fakes.dart';

/// FT-119 AC-9 (lot 2) : Riftbound sur le web, images DotGG.
void main() {
  const parser = RiftboundDecklistParser();
  const dotgg = 'https://static.dotgg.gg/riftbound/cards/';

  /// Le catalogue de fixture, sans image DotGG pour les cartes [without]
  /// (identifiants officiels).
  RiftboundSource web({Set<String> without = const {}}) => RiftboundSource(
    images: RiftboundImages.dotgg,
    catalog: () async {
      final json = jsonDecode(riftboundFixture('catalog_extract.json')) as Map;
      for (final c in json['cards'] as List) {
        if (without.contains((c as Map)['id'])) c.remove('dotgg');
      }
      return RiftboundCatalog.parse(jsonEncode(json));
    },
  );

  Future<ResolvedCard?> one(RiftboundSource source, String line) async {
    final entry = parser.parseLine(line)!;
    return (await source.resolve([entry])).resolved[entry.key];
  }

  String code(ResolvedCard? c) => '${c?.set}-${c?.number}';
  List<String> codes(List<Printing> ps) => [
    for (final p in ps) '${p.set}-${p.number}',
  ];

  group('FT-119 AC-9 DotGG images', () {
    test(
      'print image and thumbnail: the DotGG file of the catalogue',
      () async {
        final card = (await one(web(), '1 Volibear, Relentless Storm'))!;
        expect(card.faces.single.imageUrl, Uri.parse('${dotgg}OGN-249.webp'));
        expect(card.thumbnailUrl, Uri.parse('${dotgg}OGN-249.webp'));
      },
    );

    test('the file name is the one of the index, whatever its case', () async {
      final source = web();
      Future<Uri> image(String line) async =>
          (await one(source, line))!.faces.single.imageUrl;
      expect(
        await image('1 Jinx, Rebel OGN-202a'),
        Uri.parse('${dotgg}OGN-202a.webp'),
      );
      expect(
        await image('1 Body Rune RAD-R04a'),
        Uri.parse('${dotgg}RAD-R04A.webp'),
      );
      expect(
        await image('1 Volibear, Relentless Storm OGN-300s'),
        Uri.parse('${dotgg}OGN-300-STAR.webp'),
      );
    });

    test('a Battlefield is served turned: no rotation asked', () async {
      final card = (await one(web(), '1 Obelisk of Power'))!;
      expect(card.faces.single.imageUrl, Uri.parse('${dotgg}OGN-284.webp'));
      expect(card.faces.single.imageUrl.hasQuery, isFalse);
    });

    test('the game names DotGG when an image does not download', () {
      final game = riftboundGame(
        catalog: loadFixtureRiftboundCatalog,
        images: RiftboundImages.dotgg,
      );
      expect(game.id, GameId.riftbound);
      expect(game.sourceName, 'DotGG');
      expect(game.sourceHost, 'static.dotgg.gg');
      expect(game.cacheNamespace, 'riftbound');
    });

    test('the two decks resolve entirely on static.dotgg.gg', () async {
      final source = web();
      for (final deck in [
        'piltover_volibear.txt',
        'piltover_akali_sideboard.txt',
      ]) {
        final entries = parser.parse(riftboundFixture(deck)).entries;
        final result = await source.resolve(entries);
        expect(result.notFound, isEmpty, reason: deck);
        for (final card in result.resolved.values) {
          expect(card.faces.single.imageUrl.host, 'static.dotgg.gg');
          expect(card.faces.single.imageUrl.path, endsWith('.webp'));
          expect(card.thumbnailUrl!.host, 'static.dotgg.gg');
        }
      }
    });
  });

  group('FT-119 AC-9 a printing without DotGG image', () {
    test('Scenario: AC-9 - On the web, it takes another printing', () async {
      // Given une impression dont le catalogue n'a pas d'image DotGG
      final source = web(without: {'ogn-039-298'});
      // When je forge sur le web
      final card = await one(source, "3 Kai'Sa, Survivor");
      // Then la carte prend l'impression suivante de la même carte
      expect(code(card), 'ogn-039a');
      expect(card!.faces.single.imageUrl, Uri.parse('${dotgg}OGN-039a.webp'));
      expect(card.name, "Kai'Sa, Survivor");
    });

    test('by code too ; after the last one, back to the first', () async {
      final source = web(without: {'ogn-039a-298', 'ven-sp1-006'});
      expect(code(await one(source, "3 Kai'Sa, Survivor OGN-039a")), 'ogn-039');
      expect(code(await one(source, "3 Kai'Sa, Survivor VEN-SP1")), 'ogn-039');
    });

    test('no printing with an image: not found', () async {
      // unl-t06 (Reflection) : un des cinq jetons absents de DotGG.
      final entries = [
        parser.parseLine('1 Reflection')!,
        parser.parseLine('1 Reflection UNL-T06')!,
      ];
      final result = await web().resolve(entries);
      expect(result.resolved, isEmpty);
      expect(result.notFound, const [
        NotFoundCard(name: 'Reflection'),
        NotFoundCard(name: 'Reflection', setCode: 'unl', number: 't06'),
      ]);
    });

    test('it is not offered among the printings', () async {
      final source = web(without: {'ogn-039a-298'});
      expect(codes(await source.printings("kai'sa, survivor")), [
        'ogn-039',
        'ven-sp1',
      ]);
      expect(await source.printLanguages('ogn', '039a'), isEmpty);
      expect(await web().printings('reflection'), isEmpty);
    });

    test('on the Riot CDN, the same token is found', () async {
      final riot = RiftboundSource(catalog: loadFixtureRiftboundCatalog);
      expect(code(await one(riot, '1 Reflection')), 'unl-t06');
    });
  });

  group('FT-119 AC-9 the web cache', () {
    test(
      'a DotGG WebP enters the cache as a PNG, without User-Agent',
      () async {
        final webp = File('test/fixtures/gatherer/fdn-1-fr.webp')
            .readAsBytesSync();
        final files = await VirtualFiles.open(MemoryBlobs());
        final requests = <http.Request>[];
        final ticker = Ticker(DateTime(2026, 12, 10, 12));
        final cache = WebImageCache(
          files: files,
          downloader: ScryfallImageDownloader(
            client: MockClient((r) async {
              requests.add(r);
              return http.Response.bytes(webp, 200);
            }),
            clock: ticker.clock,
            delay: ticker.delay,
            sendUserAgent: false,
          ),
        );
        final game = riftboundGame(
          catalog: loadFixtureRiftboundCatalog,
          images: RiftboundImages.dotgg,
        );
        final entry = parser.parseLine('1 Obelisk of Power OGN-284')!;
        final card = (await game.resolver.resolve([entry]))
            .resolved[entry.key]!;

        final cached = await cache.fetch(
          game.cacheKey(entry.key),
          card.faces.single,
        );

        expect(cached.path, '/cache/scryfall/riftbound_ogn-284.png');
        // Signature PNG.
        expect(files.read(cached.path).take(4), [0x89, 0x50, 0x4E, 0x47]);
        expect(requests.single.url, Uri.parse('${dotgg}OGN-284.webp'));
        expect(
          requests.single.headers.keys.map((k) => k.toLowerCase()),
          isNot(contains('user-agent')),
        );
      },
    );
  });

  group('FT-119 AC-9 the example sheet of the home', () {
    final showcase = showcaseFor(GameId.riftbound);

    test('nine cards of the example deck, DotGG images', () {
      expect(
        [for (final c in showcase) c.image.toString()],
        [
          '${dotgg}OGN-249.webp',
          '${dotgg}OGN-041.webp',
          '${dotgg}OGN-001.webp',
          '${dotgg}OGN-001.webp',
          '${dotgg}OGN-036.webp',
          '${dotgg}OGN-036.webp',
          '${dotgg}OGN-284.webp',
          '${dotgg}OGN-126.webp',
          '${dotgg}OGN-007.webp',
        ],
      );
      expect(
        [for (final c in showcase) c.name],
        [
          'Volibear, Relentless Storm',
          'Volibear, Furious',
          'Blazing Scorcher',
          'Blazing Scorcher',
          'Vi, Destructive',
          'Vi, Destructive',
          'Obelisk of Power',
          'Body Rune',
          'Fury Rune',
        ],
      );
    });

    test('each one is the DotGG image of that card in the real catalogue', () {
      final catalog = realRiftboundCatalog();
      for (final c in showcase) {
        final card = catalog.named(c.name).first;
        expect(c.image, RiftboundImages.dotgg.print(card), reason: c.name);
      }
    });
  });
}
