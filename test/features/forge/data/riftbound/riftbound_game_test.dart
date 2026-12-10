import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/riftbound/riftbound_decklist_parser.dart';
import 'package:proxyforge/features/forge/data/riftbound/riftbound_game.dart';
import 'package:proxyforge/features/forge/data/riftbound/riftbound_source.dart';
import 'package:proxyforge/features/forge/domain/forge_orchestrator.dart';
import 'package:proxyforge/features/forge/domain/game/card_format.dart';
import 'package:proxyforge/features/forge/domain/game/game_catalog.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/domain/models/border_color.dart';
import 'package:proxyforge/features/forge/domain/models/cached_image.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_event.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_request.dart';
import 'package:proxyforge/features/forge/domain/ports/edge_color_sampler.dart';
import 'package:proxyforge/features/forge/domain/ports/image_cache.dart';

import '../../../../support/forge_fakes.dart' show readyEngine;
import '../../../../support/orchestrator_fakes.dart';
import '../../../../support/riftbound_fixtures.dart';

/// FT-119 AC-7 et AC-10 : le jeu Riftbound, et l'export Piltover Archive de
/// bout en bout sur le catalogue de fixture et des images simulées.
void main() {
  group('FT-119 AC-7 riftboundGame', () {
    final sampler = _FakeSampler(BorderColor.black);
    final game = riftboundGame(
      catalog: loadFixtureRiftboundCatalog,
      edges: sampler,
    );

    test('identity of the game and of its source', () {
      expect(game.id, GameId.riftbound);
      expect(game.sourceName, 'Riot Games');
      expect(game.sourceHost, 'cmsassets.rgpub.io');
      expect(game.parser, isA<RiftboundDecklistParser>());
      expect(game.resolver, isA<RiftboundSource>());
      expect(game.printings, same(game.resolver));
    });

    test('63 × 88 mm, 2.5 mm corners', () {
      expect(game.format, CardFormat.riftbound);
      expect(game.format.widthMm, 63);
      expect(game.format.heightMm, 88);
      // 30 px transparents sur 744 px de large.
      expect(game.format.cornerRadiusMm, closeTo(30 * 63 / 744, 0.05));
    });

    test('no tokens, no localizer, no other image source, English only', () {
      expect(game.tokens, isNull);
      expect(game.hasTokens, isFalse);
      expect(game.localizer, isNull);
      expect(game.scans, isNull);
      expect(game.languages, const [CardLanguage.en]);
    });

    test('cache keys carry the riftbound namespace', () {
      expect(game.cacheNamespace, 'riftbound');
      expect(
        game.cacheKey(const CardKey('ogn-300s')),
        const CardKey('riftbound_ogn-300s'),
      );
    });

    test('the bleed colour is read on the image', () {
      expect(game.edgeSampler, same(sampler));
    });

    test('no « Officiel » back', () {
      expect(BackPreset.classic.assetFor(GameId.riftbound), isNull);
      expect(BackPreset.classic.availableFor(GameId.riftbound), isFalse);
    });

    test('registered in a catalogue, it is offered by the selector', () {
      final catalog = GameCatalog({
        GameId.riftbound: () =>
            riftboundGame(catalog: loadFixtureRiftboundCatalog),
      });
      expect(catalog.available, [GameId.riftbound]);
      expect(catalog.of(GameId.riftbound).id, GameId.riftbound);
    });
  });

  group('FT-119 store builds', () {
    GameCatalog mobileGames({required bool storeBuild}) => GameCatalog({
      GameId.magic: () => throw UnimplementedError(),
      ...riftboundRegistration(
        storeBuild: storeBuild,
        build: () => riftboundGame(catalog: loadFixtureRiftboundCatalog),
      ),
    });

    test('Riftbound is registered by default', () {
      final games = mobileGames(storeBuild: false);
      expect(games.available, [GameId.magic, GameId.riftbound]);
      expect(games.of(GameId.riftbound).id, GameId.riftbound);
    });

    test('Riftbound is left out of a build made for a store', () {
      final games = mobileGames(storeBuild: true);
      expect(games.available, [GameId.magic]);
      expect(() => games.of(GameId.riftbound), throwsUnimplementedError);
    });

    test('without --dart-define=PROXYFORGE_STORE=true, not a store build', () {
      expect(proxyforgeStoreBuild, isFalse);
    });
  });

  group('FT-119 AC-1 the embedded catalogue is read from the bundle', () {
    test('loadRiftboundCatalog reads assets/riftbound/catalog.json', () async {
      final bundle = _DiskBundle();
      final catalog = await loadRiftboundCatalog(bundle);
      expect(bundle.keys, ['assets/riftbound/catalog.json']);
      expect(catalog.cards.length, greaterThanOrEqualTo(1400));
      expect(catalog.byCode('ogn', '249')?.name, 'Relentless Storm');
    });
  });

  group('FT-119 AC-10 the Volibear deck through the pipeline', () {
    late _FakeSampler sampler;
    late _RecordingCache cache;
    late FakePdfWriter pdf;
    late FakeTextWriter text;
    late List<ForgeEvent> events;

    setUp(() async {
      sampler = _FakeSampler(BorderColor.black);
      cache = _RecordingCache();
      pdf = FakePdfWriter();
      text = FakeTextWriter();
      events =
          await ForgeOrchestrator(
                game: riftboundGame(
                  catalog: loadFixtureRiftboundCatalog,
                  edges: sampler,
                ),
                cache: cache,
                workspaces: FakeWorkspaceFactory(FakeWorkspace()),
                runner: FakeRunner(),
                pdfWriter: pdf,
                upscaleCache: FakeUpscaleCache(),
                textWriter: text,
              )
              .run(
                ForgeRequest(
                  text: riftboundFixture('piltover_volibear.txt'),
                  settings: const ForgeSettings(
                    outputDir: '/out',
                    skipUpscale: true,
                    // Le réglage d'un joueur de Magic : sans effet ici.
                    preferredLanguage: CardLanguage.fr,
                    game: GameId.riftbound,
                  ),
                  baseName: 'deck',
                  engine: readyEngine,
                ),
              )
              .toList();
    });

    test('the run ends with a PDF of 56 cards, 63 × 88 mm', () {
      expect(events.last, isA<PdfCompleted>());
      final slots = pdf.plan!.pages.expand((p) => p.slots).toList();
      expect(slots.where((s) => s.imagePath != null), hasLength(56));
      for (final s in slots) {
        expect(s.card.width, closeTo(63, 1e-9));
        expect(s.card.height, closeTo(88, 1e-9));
      }
    });

    test('every line is found, nothing falls back, no token is added', () {
      final done = events.whereType<ResolveCompleted>().single;
      expect(done.notFound, isEmpty);
      expect(done.tokenCount, 0);
      expect(done.languageFallbacks, isEmpty);
      expect(done.missingDesigns, isEmpty);
    });

    test('the three Battlefields are asked turned, in portrait', () {
      expect(cache.fetched, hasLength(21));
      final turned = {
        for (final MapEntry(:key, :value) in cache.fetched.entries)
          if (value.query == 'or=270') key,
      };
      expect(turned, {
        'riftbound_name-Obelisk of Power',
        'riftbound_name-Sigil of the Storm',
        'riftbound_name-Windswept Hillock',
      });
      for (final url in cache.fetched.values) {
        expect(url.host, 'cmsassets.rgpub.io');
        expect(url.path, endsWith('.png'));
      }
      // La planche les pose comme les autres : même place, même sens.
      final slots = pdf.plan!.pages.expand((p) => p.slots);
      final battlefields = slots.where(
        (s) => s.imagePath?.contains('Obelisk of Power') ?? false,
      );
      expect(battlefields, hasLength(1));
      expect(battlefields.single.card.width, closeTo(63, 1e-9));
      expect(battlefields.single.upsideDown, isFalse);
    });

    test('cache keys carry the riftbound namespace', () {
      expect(
        cache.fetched.keys.every((k) => k.startsWith('riftbound_')),
        isTrue,
      );
    });

    test('the bleed colour comes from each downloaded image', () {
      expect(sampler.paths, hasLength(21));
    });

    test('the printed decklist is a Riftbound decklist', () {
      final printed = text.writes.single.$2;
      expect(printed, startsWith('1 Volibear, Relentless Storm OGN-249\n'));
      expect(printed, contains('3 Stormbringer OGN-250\n'));
      expect(printed, contains('8 Body Rune OGN-126\n'));
      final again = const RiftboundDecklistParser().parse(printed);
      expect(again.unrecognized, isEmpty);
      expect(again.entries, hasLength(21));
      expect(again.entries.fold(0, (sum, e) => sum + e.qty), 56);
      expect(again.entries.every((e) => e.setCode != null), isTrue);
    });
  });
}

/// Un bundle qui lit les assets dans le dépôt.
class _DiskBundle extends CachingAssetBundle {
  final List<String> keys = [];

  @override
  Future<ByteData> load(String key) async {
    keys.add(key);
    return ByteData.sublistView(File(key).readAsBytesSync());
  }
}

class _FakeSampler implements EdgeColorSampler {
  _FakeSampler(this.color);

  final BorderColor color;
  final List<String> paths = [];

  @override
  Future<BorderColor?> sample(String path) async {
    paths.add(path);
    return color;
  }
}

/// Retient l'adresse demandée pour chaque clé de cache.
class _RecordingCache implements ImageCache {
  final Map<String, Uri> fetched = {};

  @override
  Future<CachedImage> fetch(CardKey key, CardFace face) async {
    fetched[key.value] = face.imageUrl;
    return CachedImage(path: '/cache/${key.value}.png', fromCache: false);
  }
}
