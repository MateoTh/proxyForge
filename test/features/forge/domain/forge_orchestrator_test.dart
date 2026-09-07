import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/forge_orchestrator.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/forge_failure.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/models/scryfall_error.dart';
import 'package:proxyforge/features/forge/domain/models/upscale_job.dart';
import 'package:proxyforge/features/forge/domain/models/upscayl_status.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_event.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_request.dart';

import '../../../support/forge_fakes.dart' show detectedUpscayl;
import '../../../support/orchestrator_fakes.dart';

final boltFace = CardFace(
  side: FaceSide.front,
  imageUrl: Uri.parse('https://c/bolt.png'),
);
final delverFront = CardFace(
  side: FaceSide.front,
  imageUrl: Uri.parse('https://c/d1.png'),
);
final delverBack = CardFace(
  side: FaceSide.back,
  imageUrl: Uri.parse('https://c/d2.png'),
);

final bolt = ResolvedCard(
  key: const CardKey('2ed-162'),
  name: 'Lightning Bolt',
  faces: [boltFace],
);
final delver = ResolvedCard(
  key: const CardKey('isd-51'),
  name: 'Delver of Secrets // Insectile Aberration',
  faces: [delverFront, delverBack],
);

ResolveResult only(ResolvedCard c) =>
    ResolveResult(resolved: {c.key: c}, notFound: const []);

const settings = ForgeSettings(outputDir: '/out', model: 'upscayl-standard-4x');

ForgeRequest request({
  String text = '4 Lightning Bolt (2ED) 162',
  ForgeSettings settings = settings,
  UpscaylStatus upscayl = detectedUpscayl,
}) => ForgeRequest(
  text: text,
  settings: settings,
  zipBaseName: 'deck',
  upscayl: upscayl,
);

class Rig {
  Rig({
    FakeResolver? resolver,
    FakeCache? cache,
    FakeRunner? runner,
    FakeZipWriter? zip,
    Set<String>? upscaledExisting,
  }) : resolver = resolver ?? FakeResolver(result: only(bolt)),
       cache = cache ?? FakeCache(),
       runner = runner ?? FakeRunner(),
       zip = zip ?? FakeZipWriter(),
       workspace = FakeWorkspace(
         existing: upscaledExisting ?? {'/work/upscaled/2ed-162.png'},
       ) {
    factory = FakeWorkspaceFactory(workspace);
  }

  final FakeResolver resolver;
  final FakeCache cache;
  final FakeRunner runner;
  final FakeZipWriter zip;
  final FakeWorkspace workspace;
  late final FakeWorkspaceFactory factory;

  ForgeOrchestrator build() => ForgeOrchestrator(
    resolver: resolver,
    cache: cache,
    workspaces: factory,
    runner: runner,
    zipWriter: zip,
  );

  Future<List<ForgeEvent>> run([ForgeRequest? req]) =>
      build().run(req ?? request()).toList();
}

void main() {
  test('AC-1/AC-4 - Nominal run with upscale', () async {
    final rig = Rig();

    final events = await rig.run();

    expect(events.map((e) => e.runtimeType), [
      ParseCompleted,
      ResolveProgress,
      ResolveCompleted,
      DownloadProgress,
      UpscaleStarted,
      UpscaleCompleted,
      ZipStarted,
      ZipCompleted,
    ]);
    expect(
      events[4],
      const UpscaleStarted(model: 'upscayl-standard-4x', scale: Scale.x2),
    );
    expect(rig.workspace.copies, [('/cache/2ed-162.png', '2ed-162.png')]);
    expect(
      rig.runner.jobs.single,
      const UpscaleJob(
        binaryPath:
            '/Applications/Upscayl.app/Contents/Resources/bin/upscayl-bin',
        modelsDir: '/Applications/Upscayl.app/Contents/Resources/models',
        model: 'upscayl-standard-4x',
        scale: Scale.x2,
        inputDir: '/work/raw',
        outputDir: '/work/upscaled',
      ),
    );
    expect(rig.zip.zipPath, '/out/deck.zip');
    expect(rig.zip.entries!.map((z) => z.sourcePath).toSet(), {
      '/work/upscaled/2ed-162.png',
    });
    expect(rig.zip.entries!.map((z) => z.arcname), [
      for (var i = 1; i <= 4; i++) 'Lightning Bolt [$i].png',
    ]);
    expect(rig.workspace.disposed, 1);
    expect(
      events.last,
      const ZipCompleted(path: '/out/deck.zip', fileCount: 4, bytes: 1234),
    );
  });

  test(
    'AC-1 - Double-faced card copies both faces and reads both upscaled files',
    () async {
      final rig = Rig(
        resolver: FakeResolver(result: only(delver)),
        upscaledExisting: {
          '/work/upscaled/isd-51.png',
          '/work/upscaled/isd-51-back.png',
        },
      );

      final events = await rig.run(
        request(text: '1 Delver of Secrets (ISD) 51'),
      );

      expect(events.whereType<UpscaleCompleted>(), hasLength(1));
      expect(rig.workspace.copies, [
        ('/cache/isd-51.png', 'isd-51.png'),
        ('/cache/isd-51-back.png', 'isd-51-back.png'),
      ]);
      expect(rig.zip.entries!.map((z) => z.sourcePath), [
        '/work/upscaled/isd-51.png',
        '/work/upscaled/isd-51-back.png',
      ]);
    },
  );

  test('AC-2 - Upscale skipped when unusable, runner never started', () async {
    final cases = <String, ForgeRequest>{
      'missing': request(upscayl: const UpscaylMissing()),
      'unknown': request(upscayl: const UpscaylUnknown()),
      'skipUpscale': request(settings: settings.copyWith(skipUpscale: true)),
      'no model': request(settings: settings.copyWith(model: null)),
    };
    for (final MapEntry(key: label, value: req) in cases.entries) {
      final rig = Rig();

      final events = await rig.run(req);

      expect(events.whereType<UpscaleStarted>(), isEmpty, reason: label);
      expect(
        events.whereType<UpscaleSkipped>().single.reason,
        UpscaleSkipReason.notInstalled,
        reason: label,
      );
      expect(rig.runner.jobs, isEmpty, reason: label);
      expect(rig.factory.created, 0, reason: '$label: no workspace needed');
      expect(rig.zip.entries!.map((z) => z.sourcePath).toSet(), {
        '/cache/2ed-162.png',
      }, reason: label);
      expect(events.last, isA<ZipCompleted>(), reason: label);
    }
  });

  test('AC-3 - Runner failure falls back to raw images', () async {
    final rig = Rig(runner: FakeRunner(outcome: const UpscaleFailed('boom')));

    final events = await rig.run();

    final i = events.indexWhere((e) => e is UpscaleStarted);
    expect(events.sublist(i), [
      const UpscaleStarted(model: 'upscayl-standard-4x', scale: Scale.x2),
      const UpscaleSkipped(reason: UpscaleSkipReason.failed),
      const ZipStarted(),
      const ZipCompleted(path: '/out/deck.zip', fileCount: 4, bytes: 1234),
    ]);
    expect(rig.zip.entries!.first.sourcePath, '/cache/2ed-162.png');
    expect(rig.workspace.disposed, 1);
  });

  test('AC-3 - Missing upscaled output is a soft failure too', () async {
    final rig = Rig(upscaledExisting: {});

    final events = await rig.run();

    expect(
      events.whereType<UpscaleSkipped>().single.reason,
      UpscaleSkipReason.failed,
    );
    expect(rig.zip.entries!.first.sourcePath, '/cache/2ed-162.png');
    expect(events.last, isA<ZipCompleted>());
  });

  test('AC-5 - Cancel during upscale kills the process', () async {
    final rig = Rig(runner: FakeRunner(outcome: null));
    final events = <ForgeEvent>[];
    final started = Completer<void>();
    final sub = rig.build().run(request()).listen((e) {
      events.add(e);
      if (e is UpscaleStarted) started.complete();
    });

    await started.future;
    await sub.cancel();
    await Future<void>.delayed(Duration.zero);

    expect(rig.runner.process!.killed, isTrue);
    expect(events.last, isA<UpscaleStarted>());
    expect(rig.zip.writes, 0);
    expect(rig.workspace.disposed, 1);
  });

  test(
    'AC-5 - Cancel between downloads stops before upscale and zip',
    () async {
      final gate = Completer<void>();
      final rig = Rig(cache: FakeCache(gate: gate));
      final events = <ForgeEvent>[];
      final sub = rig.build().run(request()).listen(events.add);

      await Future<void>.delayed(Duration.zero);
      await sub.cancel();
      gate.complete();
      await Future<void>.delayed(Duration.zero);

      expect(events.whereType<UpscaleStarted>(), isEmpty);
      expect(rig.runner.jobs, isEmpty);
      expect(rig.zip.writes, 0);
      expect(rig.factory.created, 0);
    },
  );

  group('AC-4 - Error mapping and edge cases (absorbed from the provisional pipeline)', () {
    test('No recognized card', () async {
      final events = await Rig().run(request(text: 'Deck\nSideboard'));

      expect(events, const [Failed(failure: NoCardRecognized(lineCount: 2))]);
    });

    test('Scryfall network error', () async {
      final rig = Rig(
        resolver: FakeResolver(
          error: const ScryfallNetworkError(attempts: 3, timeoutSeconds: 30),
        ),
      );

      final events = await rig.run();

      expect(
        events.last,
        const Failed(
          failure: ScryfallUnreachable(attempts: 3, timeoutSeconds: 30),
        ),
      );
      expect(
        events.whereType<ResolveProgress>(),
        hasLength(1),
        reason: 'progress relayed before the failure',
      );
    });

    test('Scryfall rejection shares the unreachable card', () async {
      final rig = Rig(
        resolver: FakeResolver(
          error: const ScryfallRejected(status: 400, details: 'bad'),
        ),
      );

      final events = await rig.run();

      expect(
        events.last,
        isA<Failed>().having(
          (e) => e.failure,
          'failure',
          isA<ScryfallUnreachable>(),
        ),
      );
    });

    test('Download error', () async {
      final rig = Rig(
        cache: FakeCache(
          error: const ScryfallNetworkError(attempts: 3, timeoutSeconds: 60),
        ),
      );

      final events = await rig.run();

      expect(
        events.last,
        const Failed(
          failure: ScryfallUnreachable(attempts: 3, timeoutSeconds: 60),
        ),
      );
      expect(rig.runner.jobs, isEmpty);
    });

    test('Download progress counts cache hits', () async {
      final rig = Rig(
        resolver: FakeResolver(
          result: ResolveResult(
            resolved: {bolt.key: bolt, delver.key: delver},
            notFound: const [],
          ),
        ),
        upscaledExisting: {
          '/work/upscaled/2ed-162.png',
          '/work/upscaled/isd-51.png',
          '/work/upscaled/isd-51-back.png',
        },
      );

      final events = await rig.run(
        request(
          text: '1 Lightning Bolt (2ED) 162\n1 Delver of Secrets (ISD) 51',
        ),
      );

      expect(events.whereType<DownloadProgress>(), const [
        DownloadProgress(done: 1, total: 3, cacheHits: 0),
        DownloadProgress(done: 2, total: 3, cacheHits: 1),
        DownloadProgress(done: 3, total: 3, cacheHits: 1),
      ]);
    });

    test(
      'Write failure after a successful upscale still disposes the workspace',
      () async {
        final rig = Rig(
          zip: FakeZipWriter(
            error: const FileSystemException('Disk full', '/out/deck.zip'),
          ),
        );

        final events = await rig.run();

        expect(
          events.last,
          isA<Failed>().having(
            (e) => e.failure,
            'failure',
            isA<OutputWriteFailed>().having(
              (f) => f.reason,
              'reason',
              contains('Disk full'),
            ),
          ),
        );
        expect(rig.workspace.disposed, 1);
      },
    );

    test('Nothing resolved: empty zip, upscale trivially completed', () async {
      final rig = Rig(
        resolver: FakeResolver(
          result: const ResolveResult(resolved: {}, notFound: []),
        ),
      );

      final events = await rig.run();

      expect(events.whereType<DownloadProgress>(), isEmpty);
      expect(events.whereType<UpscaleCompleted>(), hasLength(1));
      expect(events.whereType<UpscaleSkipped>(), isEmpty);
      expect(rig.runner.jobs, isEmpty);
      expect(
        events.last,
        isA<ZipCompleted>().having((e) => e.fileCount, 'files', 0),
      );
    });
  });
}
