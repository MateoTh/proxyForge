import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/forge_orchestrator.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/forge_failure.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/illustration_box.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/models/source_error.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_event.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_request.dart';
import 'package:proxyforge/features/forge/domain/ports/illustration_blender.dart';

import '../../../../support/forge_fakes.dart' show readyEngine;
import '../../../../support/game_fakes.dart';
import '../../../../support/orchestrator_fakes.dart';

/// EN-006 AC-9 : un deuxième jeu traverse tout le pipeline sans que
/// l'orchestrateur sache lequel il sert.
void main() {
  final pikachu = ResolvedCard(
    key: const CardKey('sv03-25'),
    name: 'Pikachu',
    faces: [
      CardFace(side: FaceSide.front, imageUrl: Uri.parse('https://f/25.png')),
    ],
  );

  ForgeOrchestrator orchestrator({
    required FakePdfWriter pdf,
    required FakeUpscaleCache upscale,
    required _RecordingBlender blender,
    Object? resolveError,
  }) => ForgeOrchestrator(
    game: fakeGame(
      resolver: FakeResolver(
        error: resolveError,
        result: ResolveResult(
          resolved: {pikachu.key: pikachu},
          notFound: const [],
        ),
      ),
    ),
    cache: FakeCache(),
    workspaces: FakeWorkspaceFactory(
      FakeWorkspace(existing: {'/work/upscaled/fakedex_sv03-25.png'}),
    ),
    runner: FakeRunner(),
    pdfWriter: pdf,
    upscaleCache: upscale,
    textWriter: FakeTextWriter(),
    blender: blender,
  );

  const request = ForgeRequest(
    text: '2 Pikachu sv03-25',
    settings: ForgeSettings(
      outputDir: '/out',
      model: 'realesrgan-x4plus',
      illustrationUpscale: 30,
      preferredLanguage: CardLanguage.fr,
    ),
    baseName: 'deck',
    engine: readyEngine,
  );

  group('EN-006 AC-9 FakeGame through the pipeline', () {
    late FakePdfWriter pdf;
    late FakeUpscaleCache upscale;
    late _RecordingBlender blender;
    late List<ForgeEvent> events;

    setUp(() async {
      pdf = FakePdfWriter();
      upscale = FakeUpscaleCache();
      blender = _RecordingBlender();
      events = await orchestrator(
        pdf: pdf,
        upscale: upscale,
        blender: blender,
      ).run(request).toList();
    });

    test('the run ends with a PDF', () {
      expect(events.last, isA<PdfCompleted>());
      expect(pdf.images, hasLength(2));
    });

    test('sheet cells take the game format, 59 × 86 mm', () {
      final slot = pdf.plan!.pages.first.slots.first;
      expect(slot.card.width, closeTo(59, 1e-9));
      expect(slot.card.height, closeTo(86, 1e-9));
    });

    test('no token step: nothing is added', () {
      final done = events.whereType<ResolveCompleted>().single;
      expect(done.tokenCount, 0);
      expect(done.found, 1);
    });

    test('no language step, even with French preferred', () {
      final done = events.whereType<ResolveCompleted>().single;
      expect(done.languageFallbacks, isEmpty);
    });

    test('upscale runs, with no blend (no illustration box)', () {
      expect(events.whereType<UpscaleCompleted>(), hasLength(1));
      expect(events.whereType<BlendProgress>(), isEmpty);
      expect(blender.calls, 0);
    });

    test('cache keys carry the game namespace', () {
      expect(upscale.lookups.single, endsWith('/fakedex_sv03-25.png'));
    });
  });

  test('FT-114 AC-1 the run uses the game of the request', () async {
    final upscale = FakeUpscaleCache();
    final events =
        await ForgeOrchestrator(
              // Le jeu du constructeur ne répond pas : seul celui de la requête sert.
              game: testGame(
                resolver: FakeResolver(
                  error: const SourceNetworkError(
                    attempts: 3,
                    timeoutSeconds: 30,
                  ),
                ),
              ),
              cache: FakeCache(),
              workspaces: FakeWorkspaceFactory(
                FakeWorkspace(existing: {'/work/upscaled/fakedex_sv03-25.png'}),
              ),
              runner: FakeRunner(),
              pdfWriter: FakePdfWriter(),
              upscaleCache: upscale,
              textWriter: FakeTextWriter(),
            )
            .run(
              ForgeRequest(
                text: request.text,
                settings: request.settings,
                baseName: request.baseName,
                engine: request.engine,
                game: fakeGame(
                  resolver: FakeResolver(
                    result: ResolveResult(
                      resolved: {pikachu.key: pikachu},
                      notFound: const [],
                    ),
                  ),
                ),
              ),
            )
            .toList();
    expect(events.last, isA<PdfCompleted>());
    expect(upscale.lookups.single, endsWith('/fakedex_sv03-25.png'));
  });

  test('EN-006 AC-6 an unreachable source is named after the game', () async {
    final events = await orchestrator(
      pdf: FakePdfWriter(),
      upscale: FakeUpscaleCache(),
      blender: _RecordingBlender(),
      resolveError: const SourceNetworkError(attempts: 3, timeoutSeconds: 30),
    ).run(request).toList();
    expect(
      (events.last as Failed).failure,
      const SourceUnreachable(
        source: 'Fakedex',
        host: 'api.fakedex.test',
        attempts: 3,
        timeoutSeconds: 30,
      ),
    );
  });
}

class _RecordingBlender implements IllustrationBlender {
  int calls = 0;

  @override
  Future<String> blend({
    required CardKey key,
    required FaceSide side,
    required String rawPath,
    required String upscaledPath,
    required IllustrationBox box,
    required int percent,
    required String engine,
    required String model,
    required Scale scale,
  }) async {
    calls++;
    return upscaledPath;
  }
}
