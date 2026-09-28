import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/forge_orchestrator.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/illustration_box.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/models/upscale_job.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_event.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_request.dart';
import 'package:proxyforge/features/forge/domain/ports/illustration_blender.dart';

import '../../../support/forge_fakes.dart' show readyEngine;
import '../../../support/orchestrator_fakes.dart';

const box2015 = IllustrationBox(
  frame: '2015',
  x: 0.0767,
  y: 0.1129,
  width: 0.8476,
  height: 0.4429,
);

final bolt = ResolvedCard(
  key: const CardKey('2ed-162'),
  name: 'Lightning Bolt',
  faces: [
    CardFace(side: FaceSide.front, imageUrl: Uri.parse('https://c/bolt.png')),
  ],
  illustration: box2015,
);

final ring = ResolvedCard(
  key: const CardKey('c21-263'),
  name: 'Sol Ring',
  faces: [
    CardFace(side: FaceSide.front, imageUrl: Uri.parse('https://c/r.png')),
  ],
);

class FakeBlender implements IllustrationBlender {
  FakeBlender({this.error});

  final Object? error;
  int inFlight = 0;
  int maxInFlight = 0;
  final List<(CardKey, String, String, IllustrationBox, int, Scale)> calls = [];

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
    calls.add((key, rawPath, upscaledPath, box, percent, scale));
    inFlight++;
    if (inFlight > maxInFlight) maxInFlight = inFlight;
    await Future<void>.delayed(Duration.zero);
    inFlight--;
    if (error != null) throw error!;
    return '/blend/${key.value}-$percent.png';
  }
}

ForgeSettings settings({int illustration = 30, bool skip = false}) =>
    ForgeSettings(
      outputDir: '/out',
      model: 'realesrgan-x4plus',
      output: OutputKind.both,
      skipUpscale: skip,
      illustrationUpscale: illustration,
    );

final List<ForgeEvent> lastEvents = [];

Future<(FakeZipWriter, FakePdfWriter)> forge(
  FakeBlender blender, {
  ForgeSettings? with_,
  List<ResolvedCard>? cards,
  FakeRunner? runner,
  int? concurrency,
}) async {
  final all = cards ?? [bolt];
  final zip = FakeZipWriter();
  final pdf = FakePdfWriter();
  final o = ForgeOrchestrator(
    resolver: FakeResolver(
      result: ResolveResult(
        resolved: {for (final c in all) c.key: c},
        notFound: const [],
      ),
    ),
    cache: FakeCache(),
    workspaces: FakeWorkspaceFactory(
      FakeWorkspace(
        existing: {for (final c in all) '/work/upscaled/${c.key.value}.png'},
      ),
    ),
    runner: runner ?? FakeRunner(),
    zipWriter: zip,
    pdfWriter: pdf,
    upscaleCache: FakeUpscaleCache(),
    textWriter: FakeTextWriter(),
    tokenResolver: FakeTokenResolver(),
    blender: blender,
    blendConcurrency: concurrency ?? 4,
  );
  final events = await o
      .run(
        ForgeRequest(
          text: [
            for (final c in all)
              '1 ${c.name} (${c.key.value.split('-')[0]}) ${c.key.value.split('-')[1]}',
          ].join('\n'),
          settings: with_ ?? settings(),
          zipBaseName: 'deck',
          engine: readyEngine,
        ),
      )
      .toList();
  expect(events.last, isA<PdfCompleted>());
  lastEvents
    ..clear()
    ..addAll(events);
  return (zip, pdf);
}

Set<String?> pdfImages(FakePdfWriter pdf) => {
  for (final page in pdf.plan!.pages)
    for (final s in page.slots) s.imagePath,
}..remove(null);

void main() {
  group('FT-063 AC-4 blend step', () {
    test('Below 100 %: ZIP and PDF get the blended image', () async {
      final blender = FakeBlender();
      final (zip, pdf) = await forge(blender);
      expect(blender.calls, [
        (
          const CardKey('2ed-162'),
          '/cache/2ed-162.png',
          '/ucache/realesrgan-x4plus-x2/2ed-162.png',
          box2015,
          30,
          Scale.x2,
        ),
      ]);
      expect(zip.entries!.map((e) => e.sourcePath).toSet(), {
        '/blend/2ed-162-30.png',
      });
      expect(pdfImages(pdf), {'/blend/2ed-162-30.png'});
    });

    test('Unrecognised frames keep the upscaled image', () async {
      final blender = FakeBlender();
      final (zip, _) = await forge(blender, cards: [bolt, ring]);
      expect(blender.calls.map((c) => c.$1), [const CardKey('2ed-162')]);
      expect(zip.entries!.map((e) => e.sourcePath).toSet(), {
        '/blend/2ed-162-30.png',
        '/ucache/realesrgan-x4plus-x2/c21-263.png',
      });
    });

    test('100 %: the blender is never called', () async {
      final blender = FakeBlender();
      final (zip, _) = await forge(blender, with_: settings(illustration: 100));
      expect(blender.calls, isEmpty);
      expect(zip.entries!.map((e) => e.sourcePath).toSet(), {
        '/ucache/realesrgan-x4plus-x2/2ed-162.png',
      });
    });

    test('Upscale skipped or failed: no blend, raw images', () async {
      for (final (s, r) in [
        (settings(skip: true), FakeRunner()),
        (settings(), FakeRunner(outcome: const UpscaleFailed('boom'))),
      ]) {
        final blender = FakeBlender();
        final (zip, _) = await forge(blender, with_: s, runner: r);
        expect(blender.calls, isEmpty);
        expect(zip.entries!.map((e) => e.sourcePath).toSet(), {
          '/cache/2ed-162.png',
        });
      }
    });

    test(
      'A failed blend keeps the upscaled image and the run goes on',
      () async {
        final blender = FakeBlender(error: StateError('illisible'));
        final (zip, pdf) = await forge(blender);
        expect(zip.entries!.map((e) => e.sourcePath).toSet(), {
          '/ucache/realesrgan-x4plus-x2/2ed-162.png',
        });
        expect(pdfImages(pdf), {'/ucache/realesrgan-x4plus-x2/2ed-162.png'});
      },
    );
  });

  group('FT-069 AC-1 blend progress', () {
    final bolt2 = ResolvedCard(
      key: const CardKey('m21-127'),
      name: 'Vito',
      faces: [
        CardFace(side: FaceSide.front, imageUrl: Uri.parse('https://c/v.png')),
      ],
      illustration: box2015,
    );

    test('Progress from 0 to n, between the upscale and the ZIP', () async {
      await forge(FakeBlender(), cards: [bolt, bolt2, ring]);
      final progress = lastEvents.whereType<BlendProgress>().toList();
      expect(progress, const [
        BlendProgress(done: 0, total: 2, percent: 30),
        BlendProgress(done: 1, total: 2, percent: 30),
        BlendProgress(done: 2, total: 2, percent: 30),
      ]);
      final first = lastEvents.indexOf(progress.first);
      expect(first, greaterThan(lastEvents.indexOf(const UpscaleCompleted())));
      expect(
        lastEvents.indexOf(progress.last),
        lessThan(lastEvents.indexWhere((e) => e is ZipStarted)),
      );
    });

    test('No face to blend: no progress', () async {
      await forge(FakeBlender(), cards: [ring]);
      expect(lastEvents.whereType<BlendProgress>(), isEmpty);
      await forge(FakeBlender(), with_: settings(illustration: 100));
      expect(lastEvents.whereType<BlendProgress>(), isEmpty);
    });

    test('At most blendConcurrency blends at once', () async {
      final blender = FakeBlender();
      await forge(blender, cards: [bolt, bolt2], concurrency: 1);
      expect(blender.maxInFlight, 1);
      final wide = FakeBlender();
      await forge(wide, cards: [bolt, bolt2], concurrency: 4);
      expect(wide.maxInFlight, 2);
    });
  });
}
