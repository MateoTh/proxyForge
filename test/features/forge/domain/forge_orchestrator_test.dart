import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/forge_orchestrator.dart';
import 'package:proxyforge/features/forge/domain/models/pdf_document.dart';
import 'package:proxyforge/features/forge/domain/models/pdf_result.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/forge_failure.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/models/related_part.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/models/source_error.dart';
import 'package:proxyforge/features/forge/domain/models/upscale_job.dart';
import 'package:proxyforge/features/forge/domain/models/engine_status.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_event.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_request.dart';
import 'package:proxyforge/l10n/en/sheet_texts_en.dart';

import '../../../support/forge_fakes.dart' show readyEngine;
import '../../../support/orchestrator_fakes.dart';
import '../../../support/game_fakes.dart';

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

const treasurePart = RelatedPart(
  id: 'a3a684b7-27e0-4d9e-a064-9e03c6e50c89',
  name: 'Treasure',
  typeLine: 'Token Artifact — Treasure',
  component: 'token',
);

/// Bolt qui cite le jeton Treasure (FT-021).
final boltWithParts = ResolvedCard(
  key: const CardKey('2ed-162'),
  name: 'Lightning Bolt',
  faces: [boltFace],
  identity: 'bolt-oracle',
  parts: const [treasurePart],
);

final treasure = ResolvedCard(
  key: const CardKey('tafr-15'),
  name: 'Treasure',
  faces: [
    CardFace(side: FaceSide.front, imageUrl: Uri.parse('https://c/t.png')),
  ],
  identity: 'treasure-oracle',
  set: 'tafr',
  number: '15',
  kind: CardKind.token,
);

const soldierPart = RelatedPart(
  id: '3a14b1a7-812b-49d5-80ff-47b7ffdb4678',
  name: 'Soldier',
  typeLine: 'Token Creature — Soldier',
  component: 'token',
);

/// Sol Ring qui cite le jeton Soldier (FT-023 : deux créateurs distincts).
final ringWithParts = ResolvedCard(
  key: const CardKey('c21-263'),
  name: 'Sol Ring',
  faces: [
    CardFace(side: FaceSide.front, imageUrl: Uri.parse('https://c/r.png')),
  ],
  identity: 'ring-oracle',
  parts: const [soldierPart],
);

final soldier = ResolvedCard(
  key: const CardKey('tmkc-3'),
  name: 'Soldier',
  faces: [
    CardFace(side: FaceSide.front, imageUrl: Uri.parse('https://c/s.png')),
  ],
  identity: 'soldier-oracle',
  set: 'tmkc',
  number: '3',
  kind: CardKind.token,
);

ResolveResult only(ResolvedCard c) =>
    ResolveResult(resolved: {c.key: c}, notFound: const []);

const settings = ForgeSettings(outputDir: '/out', model: 'upscayl-standard-4x');

ForgeRequest request({
  String text = '4 Lightning Bolt (2ED) 162',
  ForgeSettings settings = settings,
  EngineStatus engine = readyEngine,
}) => ForgeRequest(
  text: text,
  settings: settings,
  baseName: 'deck',
  engine: engine,
);

class Rig {
  Rig({
    FakeResolver? resolver,
    FakeCache? cache,
    FakeRunner? runner,
    FakePdfWriter? pdf,
    FakeUpscaleCache? upscaleCache,
    FakeTextWriter? text,
    FakeTokenResolver? tokenResolver,
    Set<String>? upscaledExisting,
  }) : resolver = resolver ?? FakeResolver(result: only(bolt)),
       tokenResolver = tokenResolver ?? FakeTokenResolver(),
       cache = cache ?? FakeCache(),
       runner = runner ?? FakeRunner(),
       pdf = pdf ?? FakePdfWriter(),
       upscaleCache = upscaleCache ?? FakeUpscaleCache(),
       text = text ?? FakeTextWriter(),
       workspace = FakeWorkspace(
         existing: upscaledExisting ?? {'/work/upscaled/2ed-162.png'},
       ) {
    factory = FakeWorkspaceFactory(workspace);
  }

  final FakeResolver resolver;
  final FakeCache cache;
  final FakeRunner runner;
  final FakePdfWriter pdf;
  final FakeUpscaleCache upscaleCache;
  final FakeTextWriter text;
  final FakeTokenResolver tokenResolver;
  final FakeWorkspace workspace;
  late final FakeWorkspaceFactory factory;

  ForgeOrchestrator build() => ForgeOrchestrator(
    game: testGame(resolver: resolver, tokenResolver: tokenResolver),
    cache: cache,
    workspaces: factory,
    runner: runner,
    pdfWriter: pdf,
    upscaleCache: upscaleCache,
    textWriter: text,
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
      DownloadStarted,
      DownloadProgress,
      UpscaleStarted,
      UpscaleCompleted,
      PdfStarted,
      PdfProgress,
      PdfCompleted,
    ]);
    expect(
      events[5],
      const UpscaleStarted(model: 'upscayl-standard-4x', scale: Scale.x2),
    );
    expect(rig.workspace.copies, [('/cache/2ed-162.png', '2ed-162.png')]);
    expect(
      rig.runner.jobs.single,
      const UpscaleJob(
        binaryPath: '/Applications/proxyforge.app/Contents/Helpers/upscayl-bin',
        modelsDir:
            '/Applications/proxyforge.app/Contents/Resources/engine/models',
        model: 'upscayl-standard-4x',
        scale: Scale.x2,
        inputDir: '/work/raw',
        outputDir: '/work/upscaled',
      ),
    );
    expect(rig.pdf.pdfPath, '/out/deck.pdf');
    // FT-018 : la sortie d'upscayl est déposée dans le cache, le PDF lit le
    // chemin du cache — une image par exemplaire.
    expect(
      rig.pdf.images,
      List.filled(4, '/ucache/upscayl-standard-4x-x2/2ed-162.png'),
    );
    expect(rig.upscaleCache.stores, [
      ('upscayl-standard-4x-x2/2ed-162.png', '/work/upscaled/2ed-162.png'),
    ]);
    // FT-035 : la clé de cache est indexée par la version du moteur détecté.
    expect(rig.upscaleCache.engines, {readyEngine.version});
    expect(rig.workspace.disposed, 1);
    expect(
      events.last,
      const PdfCompleted(
        documents: [
          PdfResult(
            path: '/out/deck.pdf',
            pageCount: 1,
            bytes: 5678,
            duplexPages: 0,
          ),
        ],
        fill: SheetFill(
          cards: 4,
          perSheet: 18,
          sheets: 1,
          free: 14,
          paper: 'A3',
        ),
      ),
    );
    // FT-046 AC-1 : le plan voyage avec le résultat (hors égalité) pour les
    // vignettes mobiles.
    final completed = events.last as PdfCompleted;
    final written = completed.documents.single;
    expect(written.plan, isNotNull);
    expect(written.plan!.pages, hasLength(1));
    expect(written.plan!.cardCount, 4);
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
      expect(rig.pdf.images.toSet(), {
        '/ucache/upscayl-standard-4x-x2/isd-51.png',
        '/ucache/upscayl-standard-4x-x2/isd-51-back.png',
      });
    },
  );

  test('AC-2 - Upscale skipped when unusable, runner never started', () async {
    final cases = <String, (ForgeRequest, UpscaleSkipReason)>{
      'missing': (
        request(engine: const EngineUnavailable()),
        UpscaleSkipReason.notInstalled,
      ),
      'unknown': (
        request(engine: const EngineDetecting()),
        UpscaleSkipReason.notInstalled,
      ),
      // FT-043 : un choix délibéré prime sur un moteur par ailleurs prêt.
      'skipUpscale': (
        request(settings: settings.copyWith(skipUpscale: true)),
        UpscaleSkipReason.skippedByUser,
      ),
      'no model': (
        request(settings: settings.copyWith(model: null)),
        UpscaleSkipReason.notInstalled,
      ),
    };
    for (final MapEntry(key: label, value: (req, expectedReason))
        in cases.entries) {
      final rig = Rig();

      final events = await rig.run(req);

      expect(events.whereType<UpscaleStarted>(), isEmpty, reason: label);
      expect(
        events.whereType<UpscaleSkipped>().single.reason,
        expectedReason,
        reason: label,
      );
      expect(rig.runner.jobs, isEmpty, reason: label);
      expect(rig.factory.created, 0, reason: '$label: no workspace needed');
      expect(rig.pdf.images.toSet(), {'/cache/2ed-162.png'}, reason: label);
      expect(events.last, isA<PdfCompleted>(), reason: label);
    }
  });

  test('AC-3 - Runner failure falls back to raw images', () async {
    final rig = Rig(runner: FakeRunner(outcome: const UpscaleFailed('boom')));

    final events = await rig.run();

    final i = events.indexWhere((e) => e is UpscaleStarted);
    expect(events.sublist(i), [
      const UpscaleStarted(model: 'upscayl-standard-4x', scale: Scale.x2),
      const UpscaleSkipped(reason: UpscaleSkipReason.failed),
      const PdfStarted(),
      const PdfProgress(done: 1, total: 1),
      const PdfCompleted(
        documents: [
          PdfResult(
            path: '/out/deck.pdf',
            pageCount: 1,
            bytes: 5678,
            duplexPages: 0,
          ),
        ],
        fill: SheetFill(
          cards: 4,
          perSheet: 18,
          sheets: 1,
          free: 14,
          paper: 'A3',
        ),
      ),
    ]);
    expect(rig.pdf.images.first, '/cache/2ed-162.png');
    expect(rig.workspace.disposed, 1);
  });

  test('AC-3 - Missing upscaled output is a soft failure too', () async {
    final rig = Rig(upscaledExisting: {});

    final events = await rig.run();

    expect(
      events.whereType<UpscaleSkipped>().single.reason,
      UpscaleSkipReason.failed,
    );
    expect(rig.pdf.images.first, '/cache/2ed-162.png');
    expect(events.last, isA<PdfCompleted>());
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
    expect(rig.pdf.writes, 0);
    expect(rig.workspace.disposed, 1);
  });

  test(
    'AC-5 - Cancel between downloads stops before upscale and PDF',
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
      expect(rig.pdf.writes, 0);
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
          error: const SourceNetworkError(attempts: 3, timeoutSeconds: 30),
        ),
      );

      final events = await rig.run();

      expect(
        events.last,
        const Failed(
          failure: SourceUnreachable(attempts: 3, timeoutSeconds: 30),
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
          error: const SourceRejected(status: 400, details: 'bad'),
        ),
      );

      final events = await rig.run();

      expect(
        events.last,
        isA<Failed>().having(
          (e) => e.failure,
          'failure',
          isA<SourceUnreachable>(),
        ),
      );
    });

    test('Download error', () async {
      final rig = Rig(
        cache: FakeCache(
          error: const SourceNetworkError(attempts: 3, timeoutSeconds: 60),
        ),
      );

      final events = await rig.run();

      expect(
        events.last,
        const Failed(
          failure: SourceUnreachable(attempts: 3, timeoutSeconds: 60),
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
        DownloadProgress(
          done: 1,
          total: 3,
          cacheHits: 0,
          path: '/cache/2ed-162.png',
        ),
        DownloadProgress(
          done: 2,
          total: 3,
          cacheHits: 1,
          path: '/cache/isd-51.png',
        ),
        DownloadProgress(
          done: 3,
          total: 3,
          cacheHits: 1,
          path: '/cache/isd-51-back.png',
        ),
      ]);
    });

    test(
      'Write failure after a successful upscale still disposes the workspace',
      () async {
        final rig = Rig(
          pdf: FakePdfWriter(
            error: const FileSystemException('Disk full', '/out/deck.pdf'),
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

    test('Nothing resolved: no file, upscale trivially completed', () async {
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
      // FT-011 : rien à imprimer → pas de fichier, writer jamais appelé.
      expect(
        events.last,
        const PdfCompleted(
          documents: [
            PdfResult(
              path: '/out/deck.pdf',
              pageCount: 0,
              bytes: 0,
              duplexPages: 0,
            ),
          ],
          fill: SheetFill(
            cards: 0,
            perSheet: 18,
            sheets: 0,
            free: 0,
            paper: 'A3',
          ),
        ),
      );
      expect(rig.pdf.writes, 0);
    });
  });

  group('Sorties (FT-011)', () {
    test(
      'AC-1 - Both: the PDF plan uses print settings and the same images',
      () async {
        final rig = Rig();

        final events = await rig.run();

        expect(rig.pdf.pdfPath, '/out/deck.pdf');
        final plan = rig.pdf.plan!;
        expect(plan.grid.paper, PaperSize.a3);
        expect(plan.grid.orientation, PageOrientation.landscape);
        expect((plan.grid.columns, plan.grid.rows), (6, 3));
        expect(plan.cardCount, 4);
        expect(
          plan.pages.first.slots.first.imagePath,
          '/ucache/upscayl-standard-4x-x2/2ed-162.png',
        );
        // Le PDF vient après l'upscale.
        expect(
          events.indexWhere((e) => e is UpscaleCompleted),
          lessThan(events.indexWhere((e) => e is PdfStarted)),
        );

        final a4 = await Rig().run(
          request(
            settings: settings.copyWith(
              print: const PrintSettings(paper: PaperSize.a4),
            ),
          ),
        );
        expect(a4.last, isA<PdfCompleted>());
      },
    );

    test('FT-095 AC-1 - One output: the decklist, then the PDF', () async {
      final rig = Rig();

      final events = await rig.run();

      final i = events.indexWhere((e) => e is UpscaleCompleted);
      expect(events.sublist(i + 1).map((e) => e.runtimeType), [
        PdfStarted,
        PdfProgress,
        PdfCompleted,
      ]);
      expect(rig.text.writes.single.$1, '/out/deck.decklist.txt');
      expect(rig.pdf.written.map((w) => w.$1), ['/out/deck.pdf']);
      expect(rig.workspace.disposed, 1);
    });

    test('AC-1 - PDF writer failure fails the run', () async {
      final rig = Rig(
        pdf: FakePdfWriter(
          error: const FileSystemException('Disk full', '/out/deck.pdf'),
        ),
      );

      final events = await rig.run();

      expect(
        events.last,
        isA<Failed>().having(
          (e) => e.failure,
          'failure',
          const OutputWriteFailed(
            path: '/out/deck.pdf',
            reason: "FileSystemException: Disk full, path = '/out/deck.pdf'",
          ),
        ),
      );
      expect(rig.workspace.disposed, 1);
    });
  });

  group('Progression de l\'upscale (FT-014)', () {
    test(
      'AC-2 - Process ticks become UpscaleProgress with the image total',
      () async {
        final rig = Rig(runner: FakeRunner(outcome: null));
        final events = <ForgeEvent>[];
        final done = rig
            .build()
            .run(request())
            .listen(events.add)
            .asFuture<void>();

        while (rig.runner.process == null) {
          await Future<void>.delayed(const Duration(milliseconds: 5));
        }
        final process = rig.runner.process!;
        process.tick(0, 0.5);
        process.tick(1, 0);
        await Future<void>.delayed(Duration.zero);
        process.finish(const UpscaleSucceeded());
        await done;

        final started = events.indexWhere((e) => e is UpscaleStarted);
        final completed = events.indexWhere((e) => e is UpscaleCompleted);
        // FT-096 : les sorties relevées sur le disque s'intercalent.
        expect(
          events.sublist(started + 1, completed).whereType<UpscaleProgress>(),
          const [
            UpscaleProgress(done: 0, total: 1, fraction: 0.5),
            UpscaleProgress(done: 1, total: 1, fraction: 0),
          ],
        );
      },
    );
  });

  group('Cache d\'upscale (FT-018)', () {
    test(
      'AC-1 - Everything cached: no job, no workspace, cache paths',
      () async {
        final rig = Rig(
          upscaleCache: FakeUpscaleCache(
            entries: {
              'upscayl-standard-4x-x2/2ed-162.png':
                  '/ucache/upscayl-standard-4x-x2/2ed-162.png',
            },
          ),
        );

        final events = await rig.run();

        final i = events.indexWhere((e) => e is UpscaleStarted);
        expect(
          events[i],
          const UpscaleStarted(
            model: 'upscayl-standard-4x',
            scale: Scale.x2,
            reused: 1,
            ready: {0},
          ),
        );
        expect(events[i + 1], const UpscaleCompleted());
        expect(rig.runner.jobs, isEmpty);
        expect(rig.factory.created, 0);
        expect(rig.upscaleCache.stores, isEmpty);
        expect(rig.pdf.images.toSet(), {
          '/ucache/upscayl-standard-4x-x2/2ed-162.png',
        });
      },
    );

    test(
      'AC-2 - Partial cache: only the missing face is upscaled and stored',
      () async {
        final rig = Rig(
          resolver: FakeResolver(result: only(delver)),
          upscaleCache: FakeUpscaleCache(
            entries: {
              'upscayl-standard-4x-x2/isd-51.png':
                  '/ucache/upscayl-standard-4x-x2/isd-51.png',
            },
          ),
          upscaledExisting: {'/work/upscaled/isd-51-back.png'},
        );

        final events = await rig.run(
          request(text: '1 Delver of Secrets (ISD) 51'),
        );

        expect(events.whereType<UpscaleStarted>().single.reused, 1);
        expect(rig.workspace.copies, [
          ('/cache/isd-51-back.png', 'isd-51-back.png'),
        ]);
        expect(rig.runner.jobs, hasLength(1));
        expect(rig.upscaleCache.stores, [
          (
            'upscayl-standard-4x-x2/isd-51-back.png',
            '/work/upscaled/isd-51-back.png',
          ),
        ]);
        expect(rig.pdf.images.toSet(), {
          '/ucache/upscayl-standard-4x-x2/isd-51.png',
          '/ucache/upscayl-standard-4x-x2/isd-51-back.png',
        });
      },
    );

    test(
      'AC-2 - Failure stores nothing and falls back to raw images',
      () async {
        final rig = Rig(
          runner: FakeRunner(outcome: const UpscaleFailed('boom')),
        );

        await rig.run();

        expect(rig.upscaleCache.stores, isEmpty);
        expect(rig.pdf.images.first, '/cache/2ed-162.png');
      },
    );

    test('AC-2 - Another scale is another cache entry', () async {
      final rig = Rig(
        upscaleCache: FakeUpscaleCache(
          entries: {
            'upscayl-standard-4x-x2/2ed-162.png':
                '/ucache/upscayl-standard-4x-x2/2ed-162.png',
          },
        ),
      );

      await rig.run(request(settings: settings.copyWith(scale: Scale.x4)));

      expect(rig.runner.jobs, hasLength(1), reason: 'x4 absent du cache');
      expect(
        rig.upscaleCache.stores.single.$1,
        'upscayl-standard-4x-x4/2ed-162.png',
      );
    });
  });

  group('Decklist imprimée (FT-019)', () {
    test('AC-2 - Written once, before the PDF', () async {
      final rig = Rig();

      final events = await rig.run();

      expect(rig.text.writes, [
        ('/out/deck.decklist.txt', '4 Lightning Bolt (2ED) 162\n'),
      ]);
      expect(events.whereType<PdfStarted>(), hasLength(1));
    });

    test('AC-2 - Nothing resolved: no file', () async {
      final rig = Rig(
        resolver: FakeResolver(
          result: const ResolveResult(resolved: {}, notFound: []),
        ),
      );

      await rig.run();

      expect(rig.text.writes, isEmpty);
    });

    test('AC-2 - Write failure fails the run', () async {
      final rig = Rig(
        text: FakeTextWriter(
          error: const FileSystemException(
            'Disk full',
            '/out/deck.decklist.txt',
          ),
        ),
      );

      final events = await rig.run();

      expect(
        events.last,
        isA<Failed>().having(
          (e) => (e.failure as OutputWriteFailed).path,
          'path',
          '/out/deck.decklist.txt',
        ),
      );
      expect(rig.pdf.writes, 0);
    });
  });

  group('Jetons (FT-021)', () {
    test('AC-2 - Without a section, detected tokens are resolved and printed after the cards', () async {
      final rig = Rig(
        resolver: FakeResolver(result: only(boltWithParts)),
        tokenResolver: FakeTokenResolver(tokens: [treasure]),
        upscaledExisting: {
          '/work/upscaled/2ed-162.png',
          '/work/upscaled/tafr-15.png',
        },
      );

      final events = await rig.run();

      expect(rig.tokenResolver.received, [
        [treasurePart],
      ]);
      expect(rig.tokenResolver.excluded, [
        {'bolt-oracle'},
      ]);
      expect(
        events.whereType<ResolveCompleted>().single,
        const ResolveCompleted(notFound: [], tokenCount: 1, found: 2),
      );
      expect(events.whereType<DownloadProgress>().last.total, 2);
      expect(rig.pdf.images, [
        for (var i = 1; i <= 4; i++)
          '/ucache/upscayl-standard-4x-x2/2ed-162.png',
        '/ucache/upscayl-standard-4x-x2/tafr-15.png',
      ]);
      expect(rig.text.writes.single, (
        '/out/deck.decklist.txt',
        '4 Lightning Bolt (2ED) 162\n\n// Jetons\n1 Treasure (TAFR) 15\n',
      ));
      final plan = rig.pdf.plan!;
      expect(plan.cardCount, 5);
      expect(
        plan.pages.first.slots.last.imagePath,
        '/ucache/upscayl-standard-4x-x2/tafr-15.png',
      );
    });

    test('AC-2 - A // Jetons section is authoritative: no detection', () async {
      for (final text in [
        '4 Lightning Bolt (2ED) 162\n// Jetons\n',
        '4 Lightning Bolt (2ED) 162\n// Jetons\n1 Treasure (TAFR) 15',
      ]) {
        final rig = Rig(
          resolver: FakeResolver(
            result: ResolveResult(
              resolved: {
                boltWithParts.key: boltWithParts,
                if (text.endsWith('15')) treasure.key: treasure,
              },
              notFound: const [],
            ),
          ),
          tokenResolver: FakeTokenResolver(tokens: [treasure]),
          upscaledExisting: {
            '/work/upscaled/2ed-162.png',
            '/work/upscaled/tafr-15.png',
          },
        );

        final events = await rig.run(request(text: text));

        expect(rig.tokenResolver.received, isEmpty, reason: text);
        expect(
          events.whereType<ResolveCompleted>().single.tokenCount,
          0,
          reason: text,
        );
        expect(events.last, isA<PdfCompleted>(), reason: text);
      }
    });

    test('AC-2 - No related part, no token call', () async {
      final rig = Rig(tokenResolver: FakeTokenResolver(tokens: [treasure]));

      final events = await rig.run();

      expect(rig.tokenResolver.received, isEmpty);
      expect(
        events.whereType<ResolveCompleted>().single,
        const ResolveCompleted(notFound: [], found: 1),
      );
      expect(rig.pdf.images, hasLength(4));
    });

    test(
      'AC-2 - A Scryfall error while resolving tokens fails the run',
      () async {
        final rig = Rig(
          resolver: FakeResolver(result: only(boltWithParts)),
          tokenResolver: FakeTokenResolver(
            error: const SourceNetworkError(attempts: 3, timeoutSeconds: 30),
          ),
        );

        final events = await rig.run();

        expect(
          events.last,
          const Failed(
            failure: SourceUnreachable(attempts: 3, timeoutSeconds: 30),
          ),
        );
        expect(events.whereType<DownloadProgress>(), isEmpty);
        expect(rig.pdf.writes, 0);
      },
    );
  });

  group('Jetons recto-verso (FT-023)', () {
    const twoCards = '4 Lightning Bolt (2ED) 162\n1 Sol Ring (C21) 263';
    final existing = {
      '/work/upscaled/2ed-162.png',
      '/work/upscaled/c21-263.png',
      '/work/upscaled/tafr-15.png',
      '/work/upscaled/tmkc-3.png',
    };

    test(
      'AC-8 - Tokens from different cards are paired automatically',
      () async {
        final rig = Rig(
          resolver: FakeResolver(
            result: ResolveResult(
              resolved: {
                boltWithParts.key: boltWithParts,
                ringWithParts.key: ringWithParts,
              },
              notFound: const [],
            ),
          ),
          tokenResolver: FakeTokenResolver(tokens: [treasure, soldier]),
          upscaledExisting: existing,
        );

        final events = await rig.run(request(text: twoCards));

        expect(events.whereType<ResolveCompleted>().single.tokenCount, 2);
        expect(
          rig.text.writes.single.$2,
          [
            '4 Lightning Bolt (2ED) 162',
            '1 Sol Ring (C21) 263',
            '',
            '// Jetons',
            '1 Treasure (TAFR) 15 // Soldier (TMKC) 3',
            '',
          ].join('\n'),
        );
        // Le Soldier est le dos du Treasure : une seule image de chaque.
        expect(
          rig.pdf.images.where((p) => p.contains('tafr-15')),
          hasLength(1),
        );
        expect(rig.pdf.images.where((p) => p.contains('tmkc-3')), [
          '/ucache/upscayl-standard-4x-x2/tmkc-3.png',
        ]);
        final plan = rig.pdf.plan!;
        expect(
          plan.cardCount,
          6,
          reason: '4 Bolt + Sol Ring + une carte paire',
        );
        expect(plan.duplexPageCount, 2);
      },
    );

    test('AC-8 - Tokens from the same card stay single-sided', () async {
      final boltBoth = ResolvedCard(
        key: boltWithParts.key,
        name: boltWithParts.name,
        faces: boltWithParts.faces,
        identity: 'bolt-oracle',
        parts: const [treasurePart, soldierPart],
      );
      final rig = Rig(
        resolver: FakeResolver(result: only(boltBoth)),
        tokenResolver: FakeTokenResolver(tokens: [treasure, soldier]),
        upscaledExisting: existing,
      );

      final events = await rig.run();

      expect(events.whereType<ResolveCompleted>().single.tokenCount, 2);
      expect(
        rig.text.writes.single.$2,
        '4 Lightning Bolt (2ED) 162\n\n// Jetons\n1 Treasure (TAFR) 15\n1 Soldier (TMKC) 3\n',
      );
      expect(
        rig.pdf.images,
        containsAll([
          '/ucache/upscayl-standard-4x-x2/tafr-15.png',
          '/ucache/upscayl-standard-4x-x2/tmkc-3.png',
        ]),
      );
      expect(rig.pdf.plan!.duplexPageCount, 0);
    });
  });

  group('Deux PDF sans dos de carte (FT-054)', () {
    // A3 par défaut : 18 emplacements par feuille. 1 DFC + 18 cartes simples
    // → planche 1 recto-verso (la DFC en tête, FT-015), planche 2 simple face.
    const mixedSettings = ForgeSettings(outputDir: '/out', skipUpscale: true);

    ForgeRequest mixed({ForgeSettings settings = mixedSettings}) => request(
      text: '1 Delver of Secrets (ISD) 51\n18 Lightning Bolt (2ED) 162',
      settings: settings,
    );

    Rig mixedRig() => Rig(
      resolver: FakeResolver(
        result: ResolveResult(
          resolved: {bolt.key: bolt, delver.key: delver},
          notFound: const [],
        ),
      ),
    );

    test('AC-2 - Un plan mixte donne deux fichiers suffixés', () async {
      final rig = mixedRig();

      final events = await rig.run(mixed());

      expect(rig.pdf.written.map((w) => w.$1), [
        '/out/deck-recto-verso.pdf',
        '/out/deck-recto.pdf',
      ]);
      final duplex = rig.pdf.written.first.$2;
      final simplex = rig.pdf.written.last.$2;
      expect(duplex.pages.map((p) => p.side), [PageSide.front, PageSide.back]);
      expect(duplex.duplexPageCount, 2);
      expect(simplex.pages.map((p) => p.side), [PageSide.front]);
      expect(simplex.duplexPageCount, 0);

      final completed = events.whereType<PdfCompleted>().single;
      expect(completed.documents.map((d) => d.path), [
        '/out/deck-recto-verso.pdf',
        '/out/deck-recto.pdf',
      ]);
      expect(completed.documents.map((d) => d.kind), [
        PdfDocumentKind.duplex,
        PdfDocumentKind.simplex,
      ]);
      expect(completed.documents.first.duplexPages, 2);
      expect(completed.documents.last.duplexPages, 0);
      expect(completed.documents.first.plan, duplex);
      expect(completed.documents.last.plan, simplex);
      // Le conseil de remplissage porte sur la dernière feuille imprimée.
      expect(completed.fill?.cards, 19);
      expect(completed.fill?.sheets, 2);
    });

    test('AC-2 - Un plan non scindé garde le nom historique', () async {
      final rig = Rig();

      await rig.run(request(settings: settings.copyWith()));

      expect(rig.pdf.written.map((w) => w.$1), ['/out/deck.pdf']);
    });

    test('AC-2 - Avec une image de dos, un seul fichier recto-verso', () async {
      final rig = mixedRig();

      await rig.run(
        mixed(
          settings: mixedSettings.copyWith(
            print: const PrintSettings(backImagePath: '/b.png'),
          ),
        ),
      );

      expect(rig.pdf.written.map((w) => w.$1), ['/out/deck.pdf']);
    });

    test('AC-3 - La progression cumule les deux fichiers', () async {
      final rig = mixedRig();

      final events = await rig.run(mixed());

      // 4 images uniques : recto DFC, recto Bolt, verso DFC (planche 1) et
      // recto Bolt de la planche 2 — comptées document par document.
      final progress = events.whereType<PdfProgress>().toList();
      expect(progress.map((e) => e.total), everyElement(4));
      expect(progress.map((e) => e.done), [1, 4]);
      expect(events.whereType<PdfStarted>(), hasLength(1));
      expect(events.whereType<PdfCompleted>(), hasLength(1));
      expect(events.last, isA<PdfCompleted>());
    });

    test('AC-4 - Un échec d\'écriture nomme le fichier fautif', () async {
      final rig = Rig(
        resolver: FakeResolver(
          result: ResolveResult(
            resolved: {bolt.key: bolt, delver.key: delver},
            notFound: const [],
          ),
        ),
        pdf: FakePdfWriter(
          error: const FileSystemException('Disk full', '/out/deck-recto.pdf'),
        ),
      );

      final events = await rig.run(mixed());

      expect(
        events.last,
        isA<Failed>().having(
          (e) => (e.failure as OutputWriteFailed).path,
          'path',
          '/out/deck-recto-verso.pdf',
        ),
      );
      expect(events.whereType<PdfCompleted>(), isEmpty);
    });
  });

  group(
    'FT-130 (pivot Q1) — la planche de proxies suit la langue de l\'app',
    () {
      // 1 DFC + 18 cartes simples : une planche recto-verso (« Verso » sur la
      // page dos), en Silhouette pour la ligne de gabarit sur chaque recto.
      const silhouette = ForgeSettings(
        outputDir: '/out',
        skipUpscale: true,
        print: PrintSettings(cutLayout: CutLayout.silhouette),
      );

      Rig mixedRig() => Rig(
        resolver: FakeResolver(
          result: ResolveResult(
            resolved: {bolt.key: bolt, delver.key: delver},
            notFound: const [],
          ),
        ),
      );

      List<String> texts(Rig rig) => [
        for (final (_, plan) in rig.pdf.written)
          for (final page in plan.pages) ...[
            ?page.label,
            for (final t in page.texts) t.text,
          ],
      ];

      ForgeRequest req() => request(
        text: '1 Delver of Secrets (ISD) 51\n18 Lightning Bolt (2ED) 162',
        settings: silhouette,
      );

      test('en français par défaut, inchangée', () async {
        final rig = mixedRig();
        await rig.run(req());
        final all = texts(rig);
        expect(all, contains('Verso'));
        expect(
          all.where((t) => t.startsWith('Gabarit Silhouette ')),
          isNotEmpty,
        );
        expect(all.where((t) => t.contains(' · feuille 1')), isNotEmpty);
      });

      test('en anglais quand la demande porte les textes anglais', () async {
        final rig = mixedRig();
        final base = req();
        await rig.run(
          ForgeRequest(
            text: base.text,
            settings: base.settings,
            baseName: base.baseName,
            engine: base.engine,
            sheetTexts: const SheetTextsEn(),
          ),
        );
        final all = texts(rig);
        // AC-15 : noms de fichiers inchangés en anglais.
        expect(rig.pdf.written.map((w) => w.$1), [
          '/out/deck-recto-verso.pdf',
          '/out/deck-recto.pdf',
        ]);
        expect(all, contains('Back'));
        expect(all, isNot(contains('Verso')));
        expect(all.where((t) => t.startsWith('Gabarit')), isEmpty);
        expect(
          all.where(
            (t) =>
                t.startsWith('Silhouette template ') &&
                t.contains(' · sheet 1'),
          ),
          isNotEmpty,
        );
      });

      test(
        'AC-15 : en anglais, le .decklist.txt garde « // Jetons »',
        () async {
          final rig = Rig(
            resolver: FakeResolver(result: only(boltWithParts)),
            tokenResolver: FakeTokenResolver(tokens: [treasure]),
            upscaledExisting: {
              '/work/upscaled/2ed-162.png',
              '/work/upscaled/tafr-15.png',
            },
          );
          final base = request();
          await rig.run(
            ForgeRequest(
              text: base.text,
              settings: base.settings,
              baseName: base.baseName,
              engine: base.engine,
              sheetTexts: const SheetTextsEn(),
            ),
          );
          expect(rig.text.writes.single, (
            '/out/deck.decklist.txt',
            '4 Lightning Bolt (2ED) 162\n\n// Jetons\n1 Treasure (TAFR) 15\n',
          ));
        },
      );
    },
  );
}
