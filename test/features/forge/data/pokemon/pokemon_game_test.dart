import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/pokemon/pokemon_decklist_parser.dart';
import 'package:proxyforge/features/forge/data/pokemon/pokemon_game.dart';
import 'package:proxyforge/features/forge/data/pokemon/tcgdex_source.dart';
import 'package:proxyforge/features/forge/domain/forge_orchestrator.dart';
import 'package:proxyforge/features/forge/domain/game/card_format.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/domain/models/border_color.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_event.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_request.dart';
import 'package:proxyforge/features/forge/domain/ports/edge_color_sampler.dart';

import '../../../../support/forge_fakes.dart' show readyEngine;
import '../../../../support/orchestrator_fakes.dart';
import '../../../../support/tcgdex_fixtures.dart';

/// FT-112 AC-6 et AC-7 : le jeu Pokémon, et une decklist Pokémon de bout en
/// bout sur un TCGdex simulé.
void main() {
  group('FT-112 AC-6 pokemonGame', () {
    final sampler = _FakeSampler(BorderColor.yellow);
    final game = pokemonGame(gateway: FixtureTcgdex(), edges: sampler);

    test('identity of the game and of its source', () {
      expect(game.id, GameId.pokemon);
      expect(game.sourceName, 'TCGdex');
      expect(game.sourceHost, 'api.tcgdex.net');
      expect(game.parser, isA<PokemonDecklistParser>());
      expect(game.resolver, isA<TcgdexSource>());
      expect(game.printings, same(game.resolver));
      expect(game.localizer, same(game.resolver));
    });

    test('63 × 88 mm, no tokens, no other image source', () {
      expect(game.format, CardFormat.pokemon);
      expect(game.format.widthMm, 63);
      expect(game.format.heightMm, 88);
      expect(game.tokens, isNull);
      expect(game.scans, isNull);
    });

    test('the six TCGdex languages, the tcgdex cache namespace', () {
      expect(game.languages, const [
        CardLanguage.en,
        CardLanguage.fr,
        CardLanguage.de,
        CardLanguage.it,
        CardLanguage.es,
        CardLanguage.pt,
      ]);
      expect(game.cacheNamespace, 'tcgdex');
    });

    test('the bleed colour is read on the image', () {
      expect(game.edgeSampler, same(sampler));
    });
  });

  group('FT-112 AC-7 a Pokémon deck through the pipeline', () {
    late _FakeSampler sampler;
    late FakePdfWriter pdf;
    late FakeUpscaleCache upscale;
    late FakeTextWriter text;
    late List<ForgeEvent> events;

    setUp(() async {
      sampler = _FakeSampler(BorderColor.yellow);
      pdf = FakePdfWriter();
      upscale = FakeUpscaleCache();
      text = FakeTextWriter();
      events =
          await ForgeOrchestrator(
                game: pokemonGame(gateway: FixtureTcgdex(), edges: sampler),
                cache: FakeCache(),
                workspaces: FakeWorkspaceFactory(
                  FakeWorkspace(
                    existing: {
                      '/work/upscaled/tcgdex_obf-125~fr.png',
                      '/work/upscaled/tcgdex_mee-9.png',
                    },
                  ),
                ),
                runner: FakeRunner(),
                pdfWriter: pdf,
                upscaleCache: upscale,
                textWriter: text,
              )
              .run(
                const ForgeRequest(
                  text:
                      'Pokémon: 1\n2 Charizard ex OBF 125\n\nEnergy: 1\n'
                      '6 Grass Energy MEE 9\n\nTotal Cards: 8\n',
                  settings: ForgeSettings(
                    outputDir: '/out',
                    model: 'realesrgan-x4plus',
                    preferredLanguage: CardLanguage.fr,
                  ),
                  baseName: 'deck',
                  engine: readyEngine,
                ),
              )
              .toList();
    });

    test('the run ends with a PDF of 8 cards, 63 × 88 mm', () {
      expect(events.last, isA<PdfCompleted>());
      final slots = pdf.plan!.pages.expand((p) => p.slots).toList();
      expect(slots, hasLength(8));
      expect(slots.first.card.width, closeTo(63, 1e-9));
      expect(slots.first.card.height, closeTo(88, 1e-9));
    });

    test('French where TCGdex has it, English fallback reported', () {
      final done = events.whereType<ResolveCompleted>().single;
      expect(done.notFound, isEmpty);
      expect(done.tokenCount, 0);
      expect(done.languageFallbacks.single.code, 'PAL 278');
    });

    test('the bleed colour comes from each downloaded image', () {
      expect(sampler.paths, hasLength(2));
      final slots = pdf.plan!.pages.expand((p) => p.slots);
      expect(slots.every((s) => s.bleedColor == BorderColor.yellow), isTrue);
    });

    test('cache keys carry the tcgdex namespace', () {
      expect(upscale.lookups, hasLength(2));
      expect(upscale.lookups.every((l) => l.contains('/tcgdex_')), isTrue);
    });

    test('the printed decklist is a Pokémon decklist', () {
      expect(
        text.writes.single.$2,
        '2 Charizard ex OBF 125 [fr]\n6 Basic Grass Energy PAL 278\n',
      );
    });
  });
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
