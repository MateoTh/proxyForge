import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/yugioh/yugioh_deck_parser.dart';
import 'package:proxyforge/features/forge/data/yugioh/yugioh_game.dart';
import 'package:proxyforge/features/forge/data/yugioh/yugioh_source.dart';
import 'package:proxyforge/features/forge/domain/forge_orchestrator.dart';
import 'package:proxyforge/features/forge/domain/game/card_format.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/domain/models/border_color.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_event.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_request.dart';

import '../../../../support/forge_fakes.dart' show readyEngine;
import '../../../../support/orchestrator_fakes.dart';
import '../../../../support/yugioh_fixtures.dart';

/// FT-118 AC-7 et AC-9 : le jeu Yu-Gi-Oh!, et un `.ydk` de bout en bout sur
/// un YGOPRODeck simulé.
void main() {
  group('FT-118 AC-7 yugiohGame', () {
    final game = yugiohGame(gateway: FixtureYgoprodeck());

    test('identity of the game and of its source', () {
      expect(game.id, GameId.yugioh);
      expect(game.sourceName, 'YGOPRODeck');
      expect(game.sourceHost, 'db.ygoprodeck.com');
      expect(game.parser, isA<YugiohDeckParser>());
      expect(game.resolver, isA<YugiohSource>());
      expect(game.printings, same(game.resolver));
    });

    test('59 × 86 mm, 1 mm corner', () {
      expect(game.format, CardFormat.yugioh);
      expect(game.format.widthMm, 59);
      expect(game.format.heightMm, 86);
      expect(game.format.cornerRadiusMm, 1);
    });

    test('no tokens, no localizer, English only, no other image source', () {
      expect(game.tokens, isNull);
      expect(game.hasTokens, isFalse);
      expect(game.localizer, isNull);
      expect(game.languages, const [CardLanguage.en]);
      expect(game.scans, isNull);
    });

    test('the ygoprodeck cache namespace; no edge sampler', () {
      expect(game.cacheNamespace, 'ygoprodeck');
      expect(game.edgeSampler, isNull);
    });

    test('slate is the bleed colour, and Pokémon never votes for it', () {
      expect(BorderColor.slate.rgb, 0x5C617C);
      expect(BorderColor.nearest(0x5C617C), isNot(BorderColor.slate));
      expect(BorderColor.cardBorders, isNot(contains(BorderColor.slate)));
      expect(
        BorderColor.nearest(
          0x5C617C,
          palette: const [BorderColor.black, BorderColor.slate],
        ),
        BorderColor.slate,
      );
    });
  });

  group('FT-118 AC-9 a .ydk through the pipeline', () {
    late FixtureYgoprodeck gateway;
    late FakePdfWriter pdf;
    late FakeUpscaleCache upscale;
    late FakeTextWriter text;
    late List<ForgeEvent> events;

    setUp(() async {
      gateway = FixtureYgoprodeck();
      pdf = FakePdfWriter();
      upscale = FakeUpscaleCache();
      text = FakeTextWriter();
      events =
          await ForgeOrchestrator(
                game: yugiohGame(gateway: gateway),
                cache: FakeCache(),
                workspaces: FakeWorkspaceFactory(
                  FakeWorkspace(
                    existing: {
                      for (final p in ycsPasscodes())
                        '/work/upscaled/ygoprodeck_ygo-$p.png',
                    },
                  ),
                ),
                runner: FakeRunner(),
                pdfWriter: pdf,
                upscaleCache: upscale,
                textWriter: text,
              )
              .run(
                ForgeRequest(
                  text: File('test/fixtures/yugioh/ycs_santiago_748906.ydk')
                      .readAsStringSync(),
                  settings: const ForgeSettings(
                    outputDir: '/out',
                    model: 'realesrgan-x4plus',
                  ),
                  baseName: 'elfnote',
                  engine: readyEngine,
                ),
              )
              .toList();
    });

    test('the run ends with a PDF of 71 cards, 59 × 86 mm', () {
      expect(events.last, isA<PdfCompleted>());
      final slots = pdf.plan!.pages.expand((p) => p.slots).toList();
      expect(slots, hasLength(71));
      expect(slots.first.card.width, closeTo(59, 1e-9));
      expect(slots.first.card.height, closeTo(86, 1e-9));
    });

    test('the whole deck in one request, nothing missing, no token', () {
      expect(gateway.requests, hasLength(1));
      final done = events.whereType<ResolveCompleted>().single;
      expect(done.notFound, isEmpty);
      expect(done.tokenCount, 0);
    });

    test('the bleed is the slate of the YGOPRODeck frame', () {
      final slots = pdf.plan!.pages.expand((p) => p.slots);
      expect(slots.every((s) => s.bleedColor == BorderColor.slate), isTrue);
      expect(slots.first.bleedColor.rgb, 0x5C617C);
    });

    test('cache keys carry the ygoprodeck namespace', () {
      expect(upscale.lookups, hasLength(41));
      expect(
        upscale.lookups.every((l) => l.contains('/ygoprodeck_ygo-')),
        isTrue,
      );
    });

    test('the printed decklist: « N name passcode », no sections', () {
      final written = text.writes.single.$2;
      expect(written, startsWith('3 Elfnote Lucina 13597785\n'));
      expect(written, contains('\n3 Hey, Space Trunade! 2729965\n'));
      expect(written, isNot(contains('Deck')));
      expect(written.trim().split('\n'), hasLength(41));
    });
  });
}
