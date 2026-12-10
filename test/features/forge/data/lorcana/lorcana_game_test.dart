import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/lorcana/lorcana_decklist_parser.dart';
import 'package:proxyforge/features/forge/data/lorcana/lorcana_game.dart';
import 'package:proxyforge/features/forge/data/lorcana/lorcana_gateway.dart';
import 'package:proxyforge/features/forge/data/lorcana/lorcana_source.dart';
import 'package:proxyforge/features/forge/domain/forge_orchestrator.dart';
import 'package:proxyforge/features/forge/domain/game/card_format.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/domain/models/border_color.dart';
import 'package:proxyforge/features/forge/domain/models/cached_image.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_event.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_request.dart';
import 'package:proxyforge/features/forge/domain/ports/image_cache.dart';

import '../../../../support/forge_fakes.dart' show readyEngine;
import '../../../../support/lorcana_fixtures.dart';
import '../../../../support/orchestrator_fakes.dart';

class _RecordingCache implements ImageCache {
  final List<(CardKey, Uri)> fetches = [];

  @override
  Future<CachedImage> fetch(CardKey key, CardFace face) async {
    fetches.add((key, face.imageUrl));
    return CachedImage(path: '/cache/${key.value}.png', fromCache: false);
  }
}

/// FT-116 AC-8 et AC-10 : le jeu Lorcana, et le deck de la fixture de bout
/// en bout sur chaque passerelle simulée.
void main() {
  group('FT-116 AC-8 lorcanaGame', () {
    test('the game takes its source from the gateway', () {
      final desktop = lorcanaGame(gateway: fixtureLorcanaJson());
      expect(desktop.id, GameId.lorcana);
      expect(desktop.sourceName, 'LorcanaJSON');
      expect(desktop.sourceHost, 'lorcanajson.org');
      final web = lorcanaGame(gateway: fixtureDreamborn());
      expect(web.sourceName, 'dreamborn.ink');
      expect(web.sourceHost, 'dreamborn.ink');
    });

    test('one source for resolution, artworks and languages', () {
      final game = lorcanaGame(gateway: fixtureLorcanaJson());
      expect(game.parser, isA<LorcanaDecklistParser>());
      expect(game.resolver, isA<LorcanaSource>());
      expect(game.printings, same(game.resolver));
      expect(game.localizer, same(game.resolver));
    });

    test('63 × 88 mm, no tokens, no scans, no edge sampler', () {
      final game = lorcanaGame(gateway: fixtureLorcanaJson());
      expect(game.format, CardFormat.lorcana);
      expect(game.format.label, '63 × 88 mm');
      expect(game.format.cornerRadiusMm, 3);
      expect(game.tokens, isNull);
      expect(game.hasTokens, isFalse);
      expect(game.scans, isNull);
      expect(game.edgeSampler, isNull);
    });

    test('en, fr, de, it; the lorcana cache namespace', () {
      final game = lorcanaGame(gateway: fixtureLorcanaJson());
      expect(game.languages, const [
        CardLanguage.en,
        CardLanguage.fr,
        CardLanguage.de,
        CardLanguage.it,
      ]);
      expect(game.cacheNamespace, 'lorcana');
      expect(
        game.cacheKey(const CardKey('9-53')),
        const CardKey('lorcana_9-53'),
      );
    });
  });

  for (final (label, build, imageHost)
      in <(String, LorcanaGateway Function(), String)>[
        ('LorcanaJSON', fixtureLorcanaJson, 'api.lorcana.ravensburger.com'),
        ('dreamborn.ink', fixtureDreamborn, 'cdn.dreamborn.ink'),
      ]) {
    group('FT-116 AC-10 the fixture deck through the pipeline, on $label', () {
      late _RecordingCache cache;
      late FakePdfWriter pdf;
      late FakeTextWriter text;
      late List<ForgeEvent> events;

      setUp(() async {
        cache = _RecordingCache();
        pdf = FakePdfWriter();
        text = FakeTextWriter();
        events =
            await ForgeOrchestrator(
                  game: lorcanaGame(gateway: build()),
                  cache: cache,
                  workspaces: FakeWorkspaceFactory(FakeWorkspace()),
                  runner: FakeRunner(),
                  pdfWriter: pdf,
                  upscaleCache: FakeUpscaleCache(),
                  textWriter: text,
                )
                .run(
                  ForgeRequest(
                    text:
                        '${sonicBoomDeck()}'
                        '1 Never Land - Mermaid Lagoon\n'
                        '1 Elsa - Spirit of Winter #1-207\n'
                        '1 Elsa - Snow Queen #P1-3 [fr]\n',
                    settings: const ForgeSettings(
                      outputDir: '/out',
                      model: 'realesrgan-x4plus',
                      skipUpscale: true,
                    ),
                    baseName: 'deck',
                    engine: readyEngine,
                  ),
                )
                .toList();
      });

      test('the run ends with a PDF of 63 cards, 63 × 88 mm', () {
        expect(events.last, isA<PdfCompleted>());
        final slots = pdf.plan!.pages.expand((p) => p.slots).toList();
        expect(slots, hasLength(63));
        expect(slots.first.card.width, closeTo(63, 1e-9));
        expect(slots.first.card.height, closeTo(88, 1e-9));
      });

      test('everything is found; the promo falls back to English', () {
        final done = events.whereType<ResolveCompleted>().single;
        expect(done.notFound, isEmpty);
        expect(done.tokenCount, 0);
        expect(done.languageFallbacks.single.code, 'P1 3');
      });

      test('the bleed is black for every card, enchanted and Location too', () {
        final slots = pdf.plan!.pages.expand((p) => p.slots);
        expect(slots.every((s) => s.bleedColor == BorderColor.black), isTrue);
      });

      test(
        'cache keys carry the lorcana namespace; images from $imageHost',
        () {
          expect(cache.fetches, hasLength(24));
          expect(
            cache.fetches.every((f) => f.$1.value.startsWith('lorcana_')),
            isTrue,
          );
          expect(
            cache.fetches.map((f) => f.$1.value),
            containsAll(['lorcana_1-207', 'lorcana_p1-3']),
          );
          expect(cache.fetches.map((f) => f.$2.host).toSet(), {imageHost});
        },
      );

      test('the printed decklist is a Lorcana decklist', () {
        final printed = text.writes.single.$2;
        expect(printed, startsWith('3 Mulan - Disguised Soldier #7-193\n'));
        expect(printed, contains('\n4 Sail the Azurite Sea #6-163\n'));
        expect(printed, endsWith('1 Elsa - Snow Queen #P1-3\n'));
        final back = const LorcanaDecklistParser().parse(printed);
        expect(back.unrecognized, isEmpty);
        expect(back.entries, hasLength(24));
        expect(back.entries.every((e) => e.setCode != null), isTrue);
      });
    });
  }
}
