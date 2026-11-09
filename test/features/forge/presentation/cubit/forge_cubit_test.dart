import 'dart:async';
import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/models/cache_stats.dart';
import 'package:proxyforge/features/forge/domain/models/pdf_result.dart';
import 'package:proxyforge/features/forge/domain/models/decklist_parse_result.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/forge_failure.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/domain/models/related_part.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/models/scryfall_error.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/print_planner.dart';
import 'package:proxyforge/features/forge/domain/models/engine_status.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_event.dart';
import 'package:proxyforge/features/forge/domain/token_pairer.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';

import '../../../../support/fixtures.dart';
import '../../../../support/forge_fakes.dart';

const _deck = '1 Sol Ring (C21) 263';

void main() {
  late ForgeHarness h;

  setUp(() => h = ForgeHarness());

  /// Amène un cubit démarré en `running` avec le script du scénario AC-3.
  Future<void> forgeWith(ForgeCubit cubit, {String text = _deck}) async {
    await cubit.start();
    cubit.pasteText(text);
    await cubit.forge();
  }

  group('ForgeCubit — repos', () {
    blocTest<ForgeCubit, ForgeState>(
      'AC-1 - Pasting a decklist enables Forger',
      build: () => h.build(),
      act: (c) async {
        await c.start();
        c.pasteText(_deck);
      },
      verify: (c) {
        expect(c.state.input, const PastedDecklist(_deck));
        expect(c.state.canForge, isTrue);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-1 - Clearing the text disables Forger again',
      build: () => h.build(),
      act: (c) async {
        await c.start();
        c.pasteText(_deck);
        c.pasteText('   \n');
      },
      verify: (c) {
        expect(c.state.canForge, isFalse);
        expect(c.state.input, const NoDecklist());
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-2 - Engine detection fills the model menu',
      build: () => h.build(),
      act: (c) => c.start(),
      verify: (c) {
        expect(c.state.engine, readyEngine);
        expect(c.state.settings.model, 'realesrgan-x4plus');
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-2 - Missing Upscayl blocks Forger until the user continues '
      'without upscale',
      build: () => ForgeHarness(engine: const EngineUnavailable()).build(),
      act: (c) async {
        await c.start();
        c.pasteText(_deck);
        expect(c.state.engine, const EngineUnavailable());
        expect(c.state.settings.model, isNull);
        expect(c.state.canForge, isFalse);
        c.continueWithoutUpscale();
      },
      verify: (c) {
        expect(c.state.settings.skipUpscale, isTrue);
        expect(c.state.canForge, isTrue);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-1 (FT-043) - setSkipUpscale toggles the setting both ways, '
      'engine ready',
      build: () => h.build(),
      act: (c) async {
        await c.start();
        c.pasteText(_deck);
        expect(c.state.engine, readyEngine);
        expect(c.state.canForge, isTrue);
        c.setSkipUpscale(true);
        expect(c.state.settings.skipUpscale, isTrue);
        expect(c.state.canForge, isTrue, reason: 'engine still ready anyway');
        c.setSkipUpscale(false);
      },
      verify: (c) {
        expect(c.state.settings.skipUpscale, isFalse);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-1 (FT-043) - continueWithoutUpscale still behaves like '
      'setSkipUpscale(true)',
      build: () => ForgeHarness(engine: const EngineUnavailable()).build(),
      act: (c) async {
        await c.start();
        c.pasteText(_deck);
        c.continueWithoutUpscale();
      },
      verify: (c) => expect(c.state.settings.skipUpscale, isTrue),
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-2 - Unknown Upscayl status keeps Forger disabled',
      build: () => ForgeHarness(engine: const EngineDetecting()).build(),
      act: (c) async {
        await c.start();
        c.pasteText(_deck);
      },
      verify: (c) => expect(c.state.canForge, isFalse),
    );
  });

  group('ForgeCubit — en cours', () {
    blocTest<ForgeCubit, ForgeState>(
      'AC-3 - Forger projects pipeline events onto the five steps',
      build: () => h.build(),
      act: (c) async {
        await forgeWith(c);
        h.pipeline.emitAll(const [
          ParseCompleted(lineCount: 68, cardCount: 71, unrecognized: []),
          ResolveProgress(uniqueCount: 64, batchIndex: 1, batchCount: 1),
          ResolveCompleted(notFound: []),
          DownloadProgress(done: 41, total: 64, cacheHits: 23),
        ]);
      },
      verify: (c) {
        final s = c.state;
        expect(s.phase, ForgePhase.running);
        expect(s.summary, const RunSummary(lineCount: 68, cardCount: 71));
        expect(h.pipeline.requests.single.text, _deck);
        expect(h.pipeline.requests.single.zipBaseName, 'decklist');
        expect(h.pipeline.requests.single.engine, readyEngine);

        expect(s.steps, hasLength(5));
        expect(
          s.steps[0],
          const StepProgress(
            step: ForgeStep.parse,
            status: StepStatus.done,
            detail: '68 lignes, 71 cartes',
          ),
        );
        expect(
          s.steps[1],
          const StepProgress(
            step: ForgeStep.resolve,
            status: StepStatus.done,
            detail: '64 cartes uniques, lot 1/1',
          ),
        );
        expect(s.steps[2].status, StepStatus.active);
        expect(s.steps[2].fraction, closeTo(41 / 64, 1e-9));
        expect(s.steps[2].detail, '41 / 64 images (23 depuis le cache)');
        expect(s.steps[3].status, StepStatus.todo);
        expect(s.steps[4].status, StepStatus.todo);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-3 - Upscale step is indeterminate',
      build: () => h.build(),
      act: (c) async {
        await forgeWith(c);
        h.pipeline.emitAll(const [
          ParseCompleted(lineCount: 1, cardCount: 1, unrecognized: []),
          ResolveCompleted(notFound: []),
          DownloadProgress(done: 1, total: 1, cacheHits: 0),
          UpscaleStarted(model: 'realesrgan-x4plus', scale: Scale.x2),
        ]);
      },
      verify: (c) {
        expect(c.state.steps[2].status, StepStatus.done);
        expect(
          c.state.steps[3],
          const StepProgress(
            step: ForgeStep.upscale,
            status: StepStatus.active,
            detail: 'realesrgan-x4plus, ×2',
          ),
        );
        expect(c.state.steps[3].fraction, isNull);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-3 (FT-014) - Upscale progress: card counter and per-card bar',
      build: () => h.build(),
      act: (c) async {
        await forgeWith(c);
        h.pipeline.emitAll(const [
          ParseCompleted(lineCount: 1, cardCount: 1, unrecognized: []),
          ResolveCompleted(notFound: []),
          UpscaleStarted(model: 'realesrgan-x4plus', scale: Scale.x2),
          UpscaleProgress(done: 16, total: 185, fraction: 0.42),
        ]);
      },
      verify: (c) {
        expect(
          c.state.steps[3],
          const StepProgress(
            step: ForgeStep.upscale,
            status: StepStatus.active,
            detail: 'realesrgan-x4plus, ×2 · 17 / 185',
            fraction: 0.42,
          ),
        );
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-3 - A file decklist names the zip after the file',
      build: () => h.build(),
      act: (c) async {
        await c.start();
        c.loadFile(name: 'deck-test.txt', text: _deck);
        c.setScale(Scale.x3);
        await c.forge();
      },
      verify: (c) {
        expect(h.pipeline.requests.single.zipBaseName, 'deck-test');
        expect(h.pipeline.requests.single.settings.scale, Scale.x3);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-3 - Cancel returns to idle keeping the input and settings',
      build: () => h.build(),
      act: (c) async {
        await c.start();
        c.pasteText(_deck);
        c.setScale(Scale.x4);
        await c.forge();
        h.pipeline.emit(
          const ParseCompleted(lineCount: 1, cardCount: 1, unrecognized: []),
        );
        await c.cancel();
      },
      verify: (c) {
        expect(c.state.phase, ForgePhase.idle);
        expect(c.state.input, const PastedDecklist(_deck));
        expect(c.state.settings.scale, Scale.x4);
        expect(c.state.steps, isEmpty);
        expect(h.pipeline.cancelled, isTrue);
      },
    );
  });

  group('ForgeCubit — terminé', () {
    const unrecognized = [
      UnrecognizedLine(lineNumber: 1, raw: 'Deck'),
      UnrecognizedLine(lineNumber: 9, raw: 'Sideboard'),
    ];
    const notFound = [
      NotFoundCard(
        name: 'Slaughter Specialist',
        setCode: 'pmid',
        number: '122p',
      ),
    ];

    Future<void> completeRun(ForgeCubit c) async {
      await forgeWith(c);
      h.pipeline.emitAll(const [
        ParseCompleted(
          lineCount: 68,
          cardCount: 71,
          unrecognized: unrecognized,
        ),
        ResolveCompleted(notFound: notFound),
        DownloadProgress(done: 64, total: 64, cacheHits: 23),
        UpscaleSkipped(reason: UpscaleSkipReason.failed),
        ZipStarted(),
        ZipCompleted(
          path: '/out/deck-test.zip',
          fileCount: 71,
          bytes: 412000000,
        ),
        PdfStarted(),
        PdfProgress(done: 3, total: 60),
        PdfCompleted(
          documents: [
            PdfResult(
              path: '/out/deck-test.pdf',
              pageCount: 8,
              bytes: 52000000,
              duplexPages: 8,
            ),
          ],
        ),
      ]);
    }

    blocTest<ForgeCubit, ForgeState>(
      'AC-4 - ZipCompleted ends the run with warnings',
      build: () => h.build(),
      act: completeRun,
      verify: (c) {
        expect(c.state.phase, ForgePhase.done);
        expect(
          c.state.outcome,
          const ForgeOutcome(
            zip: ZipOutcome(
              path: '/out/deck-test.zip',
              fileCount: 71,
              bytes: 412000000,
            ),
            pdfs: [
              PdfOutcome(
                path: '/out/deck-test.pdf',
                pageCount: 8,
                bytes: 52000000,
                paper: 'A3',
                duplexPages: 8,
              ),
            ],
          ),
        );
        expect(
          c.state.warnings,
          const ForgeWarnings(
            unrecognized: unrecognized,
            notFound: notFound,
            upscaleSkipped: UpscaleSkipReason.failed,
          ),
        );
        expect(c.state.warnings.count, 4);
        expect(c.state.steps[3].status, StepStatus.skipped);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-4 - Reveal calls the revealer with the zip path',
      build: () => h.build(),
      act: (c) async {
        await completeRun(c);
        await c.reveal();
      },
      verify: (_) =>
          verify(() => h.revealer.reveal('/out/deck-test.zip')).called(1),
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-4 - New decklist resets to an empty idle',
      build: () => h.build(),
      act: (c) async {
        await completeRun(c);
        c.newDecklist();
      },
      verify: (c) {
        expect(c.state.phase, ForgePhase.idle);
        expect(c.state.input, const NoDecklist());
        expect(c.state.outcome, isNull);
        expect(c.state.warnings.isEmpty, isTrue);
        expect(c.state.settings.scale, Scale.x2, reason: 'settings survive');
      },
    );
  });

  group('ForgeCubit — erreur', () {
    blocTest<ForgeCubit, ForgeState>(
      'AC-5 - A Failed event switches to failed with the failure',
      build: () => h.build(),
      act: (c) async {
        await forgeWith(c);
        h.pipeline.emit(
          const Failed(
            failure: ScryfallUnreachable(attempts: 3, timeoutSeconds: 30),
          ),
        );
      },
      verify: (c) {
        expect(c.state.phase, ForgePhase.failed);
        expect(
          c.state.failure,
          const ScryfallUnreachable(attempts: 3, timeoutSeconds: 30),
        );
        expect(
          c.state.input,
          const PastedDecklist(_deck),
          reason: 'the form stays editable',
        );
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-5 - Retry forges again with the same input',
      build: () => h.build(),
      act: (c) async {
        await forgeWith(c);
        h.pipeline.emit(
          const Failed(
            failure: ScryfallUnreachable(attempts: 3, timeoutSeconds: 30),
          ),
        );
        await c.retry();
      },
      verify: (c) {
        expect(h.pipeline.runs, 2);
        expect(h.pipeline.requests[1], h.pipeline.requests[0]);
        expect(c.state.phase, ForgePhase.running);
        expect(c.state.failure, isNull);
      },
    );
  });

  group('ForgeCubit — réglages', () {
    blocTest<ForgeCubit, ForgeState>(
      'AC-6 - Settings panel toggles and is refused while running',
      build: () => h.build(),
      act: (c) async {
        await c.start();
        c.openSettings();
        expect(c.state.settingsOpen, isTrue);
        c.closeSettings();
        expect(c.state.settingsOpen, isFalse);
        c.pasteText(_deck);
        await c.forge();
        c.openSettings();
      },
      verify: (c) => expect(c.state.settingsOpen, isFalse),
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-6 - Changing the suffix updates settings',
      build: () => h.build(),
      act: (c) => c.setBackSuffix('_back'),
      verify: (c) => expect(c.state.settings.backSuffix, '_back'),
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-6 - Clear cache calls the inspector and refreshes stats',
      build: () => h.build(),
      act: (c) async {
        await c.start();
        expect(c.state.cache, sampleCache);
        when(() => h.cache.stats()).thenAnswer(
          (_) async => const CacheStats(
            path: '~/Library/Caches/proxyforge',
            bytes: 0,
            imageCount: 0,
          ),
        );
        await c.clearCache();
      },
      verify: (c) {
        verify(() => h.cache.clear()).called(1);
        expect(c.state.cache?.imageCount, 0);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-6 - Output directory goes through PathPicker',
      build: () => h.build(),
      act: (c) async {
        when(() => h.pathPicker.pickDirectory())
            .thenAnswer((_) async => '/somewhere/else');
        await c.chooseOutputDir();
      },
      verify: (c) => expect(c.state.settings.outputDir, '/somewhere/else'),
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-6 - A cancelled picker leaves settings untouched',
      build: () => h.build(),
      act: (c) async {
        when(() => h.pathPicker.pickDirectory()).thenAnswer((_) async => null);
        await c.chooseOutputDir();
      },
      verify: (c) => expect(c.state.settings.outputDir, '/out'),
    );
  });

  group('ForgeCubit — cache (FT-004)', () {
    blocTest<ForgeCubit, ForgeState>(
      'AC-8 - Cache stats are refreshed when a run ends',
      build: () => h.build(),
      act: (c) async {
        await forgeWith(c);
        when(() => h.cache.stats()).thenAnswer(
          (_) async =>
              const CacheStats(path: '/cache', bytes: 2000, imageCount: 2),
        );
        h.pipeline.emit(
          const Failed(
            failure: OutputWriteFailed(path: '/out/x.zip', reason: 'boom'),
          ),
        );
        await Future<void>.delayed(Duration.zero);
      },
      verify: (c) {
        expect(c.state.cache?.imageCount, 2);
        verify(() => h.cache.stats()).called(2);
      },
    );
  });

  group('ForgeCubit — Aperçu (FT-009)', () {
    const deck =
        "4 Nadier's Nightblade (CMR) 136\n1 Delver of Secrets (ISD) 51\nSideboard";
    final t1 = Uri.parse('https://c/normal/bolt.jpg');
    final t2 = Uri.parse('https://c/normal/delver.jpg');
    final t2Back = Uri.parse('https://c/normal/delver-back.jpg');
    final bolt = ResolvedCard(
      key: const CardKey('cmr-136'),
      name: "Nadier's Nightblade",
      faces: [
        CardFace(
          side: FaceSide.front,
          imageUrl: Uri.parse('https://c/png/nadier.png'),
        ),
      ],
      oracleId: 'O1',
      thumbnailUrl: t1,
    );
    final delver = ResolvedCard(
      key: const CardKey('isd-51'),
      name: 'Delver of Secrets // Insectile Aberration',
      faces: [
        CardFace(
          side: FaceSide.front,
          imageUrl: Uri.parse('https://c/png/d1.png'),
        ),
        CardFace(
          side: FaceSide.back,
          imageUrl: Uri.parse('https://c/png/d2.png'),
        ),
      ],
      oracleId: 'O2',
      thumbnailUrl: t2,
      backThumbnailUrl: t2Back,
    );
    final resolved = ResolveResult(
      resolved: {bolt.key: bolt, delver.key: delver},
      notFound: const [],
    );
    List<Printing> nadier() => [
      for (final c
          in scryfallFixture('printings_nadiers_nightblade')['data'] as List)
        Printing.fromJson((c as Map).cast<String, Object?>())!,
    ];

    Future<ForgeCubit> opened(ForgeCubit c) async {
      await c.start();
      c.pasteText(deck);
      when(
        () => h.resolver.resolve(any(), onProgress: any(named: 'onProgress')),
      ).thenAnswer((_) async => resolved);
      await c.openPreview();
      return c;
    }

    blocTest<ForgeCubit, ForgeState>(
      'AC-2 - Opening the preview resolves the decklist and lists cards',
      build: () => h.build(),
      act: (c) async {
        await c.start();
        c.pasteText(deck);
        final gate = Completer<ResolveResult>();
        when(
          () => h.resolver.resolve(any(), onProgress: any(named: 'onProgress')),
        ).thenAnswer((_) => gate.future);
        final opening = c.openPreview();
        await Future<void>.delayed(Duration.zero);
        expect(c.state.phase, ForgePhase.preview);
        expect(c.state.preview!.loading, isTrue);
        expect(c.state.preview!.skeletonCount, 2, reason: 'one per unique key');
        expect(
          c.state.preview!.summary,
          const RunSummary(lineCount: 2, cardCount: 5),
        );
        gate.complete(resolved);
        await opening;
      },
      verify: (c) {
        final p = c.state.preview!;
        expect(p.loading, isFalse);
        expect(p.cards.map((x) => x.name), [
          "Nadier's Nightblade",
          'Delver of Secrets // Insectile Aberration',
        ]);
        expect(p.cards[0].qty, 4);
        expect(p.cards[0].dfc, isFalse);
        expect(p.cards[0].code, 'CMR 136');
        expect(p.cards[0].thumbnailUrl, t1);
        expect(p.cards[0].oracleId, 'O1');
        expect(p.cards[1].dfc, isTrue);
        expect(p.cards[1].code, 'ISD 51');
        // FT-064 : le verso suit jusqu'à l'Aperçu.
        expect(p.cards[0].backThumbnailUrl, isNull);
        expect(p.cards[1].backThumbnailUrl, t2Back);
        expect(p.cards[1].withQty(2).backThumbnailUrl, t2Back);
        expect(p.warnings.unrecognized.single.raw, 'Sideboard');
        expect(p.modifiedCount, 0);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-2 - No card recognized fails before resolving',
      build: () => h.build(),
      act: (c) async {
        await c.start();
        c.pasteText('Deck\nSideboard');
        c.continueWithoutUpscale();
        await c.openPreview();
      },
      verify: (c) {
        expect(c.state.phase, ForgePhase.failed);
        expect(c.state.failure, const NoCardRecognized(lineCount: 2));
        verifyNever(
          () => h.resolver.resolve(any(), onProgress: any(named: 'onProgress')),
        );
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-2 - Scryfall down while opening',
      build: () => h.build(),
      act: (c) async {
        await c.start();
        c.pasteText(deck);
        when(
          () => h.resolver.resolve(any(), onProgress: any(named: 'onProgress')),
        ).thenThrow(
          const ScryfallNetworkError(attempts: 3, timeoutSeconds: 30),
        );
        await c.openPreview();
      },
      verify: (c) {
        expect(c.state.phase, ForgePhase.failed);
        expect(
          c.state.failure,
          const ScryfallUnreachable(attempts: 3, timeoutSeconds: 30),
        );
        expect(c.state.preview, isNull);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-3 - Opening a card loads its printings once, English first',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        final gate = Completer<List<Printing>>();
        when(() => h.printings.printings('O1', multilingual: false))
            .thenAnswer((_) => gate.future);
        final loading = c.openCard(const CardKey('cmr-136'));
        await Future<void>.delayed(Duration.zero);
        expect(c.state.preview!.open, const CardKey('cmr-136'));
        expect(c.state.preview!.printings, PrintingsLoad.loading);
        gate.complete(nadier());
        await loading;
        expect(c.state.preview!.printings, PrintingsLoad.ready);
        expect(c.state.preview!.openVariants, hasLength(6));
        c.closeCard();
        expect(c.state.preview!.open, isNull);
        await c.openCard(const CardKey('cmr-136'));
      },
      verify: (c) {
        expect(c.state.preview!.printings, PrintingsLoad.ready);
        verify(() => h.printings.printings('O1', multilingual: false))
            .called(1);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-3 - Failure then retry',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        when(() => h.printings.printings('O1', multilingual: false)).thenThrow(
          const ScryfallNetworkError(attempts: 3, timeoutSeconds: 30),
        );
        await c.openCard(const CardKey('cmr-136'));
        expect(c.state.preview!.printings, PrintingsLoad.failed);
        when(() => h.printings.printings('O1', multilingual: false))
            .thenAnswer((_) async => nadier());
        await c.retryPrintings();
      },
      verify: (c) {
        expect(c.state.preview!.printings, PrintingsLoad.ready);
        verify(() => h.printings.printings('O1', multilingual: false))
            .called(2);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'FT-064 AC-2 - Choosing another printing replaces the back thumbnail',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        when(() => h.printings.printings('O2', multilingual: false)).thenAnswer(
          (_) async => [Printing.fromJson(scryfallFixture('transform'))!],
        );
        await c.openCard(const CardKey('isd-51'));
        final inr = c.state.preview!.openVariants!.singleWhere(
          (v) => v.set == 'inr',
        );
        c.selectVariant(inr);
      },
      verify: (c) {
        final card = c.state.preview!.cards.singleWhere((x) => x.set == 'inr');
        expect(
          card.backThumbnailUrl.toString(),
          'https://cards.scryfall.io/normal/back/6/9/'
          '6904ea20-e504-47da-95a0-08739fdde260.jpg?1783908173',
        );
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-3 - Card without oracle id is inert',
      build: () => h.build(),
      act: (c) async {
        await c.start();
        c.pasteText('1 Mystery (XXX) 1');
        final noOracle = ResolvedCard(
          key: const CardKey('xxx-1'),
          name: 'Mystery',
          faces: [
            CardFace(
              side: FaceSide.front,
              imageUrl: Uri.parse('https://c/m.png'),
            ),
          ],
        );
        when(
          () => h.resolver.resolve(any(), onProgress: any(named: 'onProgress')),
        ).thenAnswer(
          (_) async => ResolveResult(
            resolved: {noOracle.key: noOracle},
            notFound: const [],
          ),
        );
        await c.openPreview();
        await c.openCard(const CardKey('xxx-1'));
      },
      verify: (c) {
        expect(c.state.preview!.open, isNull);
        verifyNever(
          () => h.printings.printings(
            any(),
            multilingual: any(named: 'multilingual'),
          ),
        );
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-4 - Selecting another printing rewrites the decklist and marks the card',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        when(() => h.printings.printings('O1', multilingual: false))
            .thenAnswer((_) async => nadier());
        await c.openCard(const CardKey('cmr-136'));
        final variants = c.state.preview!.openVariants!;
        final cmm641 = variants.firstWhere(
          (v) => v.set == 'cmm' && v.number == '641',
        );
        c.selectVariant(cmm641);
        final p = c.state.preview!;
        expect(
          c.state.input.text,
          "4 Nadier's Nightblade (CMM) 641\n1 Delver of Secrets (ISD) 51\nSideboard",
        );
        expect(p.cards[0].key, const CardKey('cmm-641'));
        expect(p.cards[0].code, 'CMM 641');
        expect(p.cards[0].thumbnailUrl, cmm641.primary.thumbnailUrl);
        expect(p.cards[0].modified, isTrue);
        expect(p.modifiedCount, 1);
        expect(
          p.open,
          const CardKey('cmm-641'),
          reason: 'panel stays open on the same card',
        );
        expect(
          p.openVariants!.singleWhere((v) => v.isCurrent).key,
          const CardKey('cmm-641'),
        );
        final back = p.openVariants!.firstWhere((v) => v.set == 'cmr');
        c.selectVariant(back);
      },
      verify: (c) {
        expect(c.state.preview!.cards[0].modified, isFalse);
        expect(c.state.preview!.modifiedCount, 0);
        expect(c.state.input.text, deck);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-6 - Back keeps the rewritten text',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        when(() => h.printings.printings('O1', multilingual: false))
            .thenAnswer((_) async => nadier());
        await c.openCard(const CardKey('cmr-136'));
        c.selectVariant(
          c.state.preview!.openVariants!.firstWhere(
            (v) => v.set == 'cmm' && v.number == '641',
          ),
        );
        c.closePreview();
      },
      verify: (c) {
        expect(c.state.phase, ForgePhase.idle);
        expect(c.state.preview, isNull);
        expect(
          c.state.input.text,
          startsWith("4 Nadier's Nightblade (CMM) 641"),
        );
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-6 - Forge from the preview uses the rewritten text',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        when(() => h.printings.printings('O1', multilingual: false))
            .thenAnswer((_) async => nadier());
        await c.openCard(const CardKey('cmr-136'));
        c.selectVariant(
          c.state.preview!.openVariants!.firstWhere(
            (v) => v.set == 'cmm' && v.number == '641',
          ),
        );
        await c.forge();
      },
      verify: (c) {
        expect(c.state.phase, ForgePhase.running);
        expect(c.state.preview, isNull);
        expect(
          h.pipeline.requests.single.text,
          startsWith("4 Nadier's Nightblade (CMM) 641"),
        );
      },
    );
  });

  group('ForgeCubit — sorties (FT-011)', () {
    const zipDone = ZipCompleted(
      path: '/out/deck-test.zip',
      fileCount: 71,
      bytes: 412000000,
    );
    const pdfDone = PdfCompleted(
      documents: [
        PdfResult(
          path: '/out/deck-test.pdf',
          pageCount: 8,
          bytes: 52000000,
          duplexPages: 8,
        ),
      ],
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-4 - Done only when every expected output arrived',
      build: () => h.build(),
      act: (c) async {
        await forgeWith(c);
        h.pipeline.emitAll(const [
          ParseCompleted(lineCount: 1, cardCount: 1, unrecognized: []),
          ResolveCompleted(notFound: []),
          UpscaleSkipped(reason: UpscaleSkipReason.notInstalled),
          ZipStarted(),
          zipDone,
        ]);
        expect(c.state.phase, ForgePhase.running);
        expect(c.state.steps[4].status, StepStatus.active);
        expect(c.state.steps[4].note, 'ZIP · 71 fichiers');
        expect(c.state.outcome?.zip, isNotNull);
        expect(c.state.outcome?.pdf, isNull);

        h.pipeline.emitAll(const [
          PdfStarted(),
          PdfProgress(done: 3, total: 60),
        ]);
        expect(c.state.phase, ForgePhase.running);
        expect(c.state.steps[4].detail, 'PDF · 3 / 60 images');
        expect(c.state.steps[4].note, 'ZIP · 71 fichiers');
        expect(c.state.steps[4].fraction, closeTo(0.05, 1e-9));

        h.pipeline.emit(pdfDone);
      },
      verify: (c) {
        expect(c.state.phase, ForgePhase.done);
        expect(c.state.steps[4].status, StepStatus.done);
        expect(c.state.outcome!.zip!.fileCount, 71);
        expect(c.state.outcome!.pdf!.pageCount, 8);
        expect(c.state.outcome!.pdf!.paper, 'A3');
        expect(c.state.outcome!.pdf!.duplexPages, 8);
        expect(c.state.outcome!.revealPath, '/out/deck-test.zip');
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-4 - ZIP only ends at ZipCompleted',
      build: () => h.build(),
      act: (c) async {
        await c.start();
        c.pasteText(_deck);
        c.setOutput(OutputKind.zip);
        await c.forge();
        h.pipeline.emitAll(const [
          ParseCompleted(lineCount: 1, cardCount: 1, unrecognized: []),
          ResolveCompleted(notFound: []),
          UpscaleSkipped(reason: UpscaleSkipReason.notInstalled),
          ZipStarted(),
          zipDone,
        ]);
      },
      verify: (c) {
        expect(h.pipeline.requests.single.settings.output, OutputKind.zip);
        expect(c.state.phase, ForgePhase.done);
        expect(
          c.state.outcome,
          const ForgeOutcome(
            zip: ZipOutcome(
              path: '/out/deck-test.zip',
              fileCount: 71,
              bytes: 412000000,
            ),
          ),
        );
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-4 - PDF only: revealPath falls back to the PDF',
      build: () => h.build(),
      act: (c) async {
        await c.start();
        c.pasteText(_deck);
        c.setOutput(OutputKind.pdf);
        await c.forge();
        h.pipeline.emitAll(const [
          ParseCompleted(lineCount: 1, cardCount: 1, unrecognized: []),
          ResolveCompleted(notFound: []),
          UpscaleSkipped(reason: UpscaleSkipReason.notInstalled),
          PdfStarted(),
          pdfDone,
        ]);
      },
      verify: (c) {
        expect(c.state.phase, ForgePhase.done);
        expect(c.state.outcome!.zip, isNull);
        expect(c.state.outcome!.revealPath, '/out/deck-test.pdf');
      },
    );
  });

  group('ForgeCubit — impression (FT-012)', () {
    blocTest<ForgeCubit, ForgeState>(
      'AC-4 - Print setters update settings.print',
      build: () => h.build(),
      act: (c) => c
        ..setPaper(PaperSize.letter)
        ..setBleed(Bleed.none)
        ..setDuplex(Duplex.shortEdge)
        ..setCutMarks(CutMarks.none)
        ..setCutLayout(CutLayout.press)
        ..setCardMarks(CardMarks.rounded),
      verify: (c) {
        expect(
          c.state.settings.print,
          const PrintSettings(
            paper: PaperSize.letter,
            bleed: Bleed.none,
            duplex: Duplex.shortEdge,
            cutMarks: CutMarks.none,
            cutLayout: CutLayout.press,
            cardMarks: CardMarks.rounded,
          ),
        );
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'FT-081 AC-7 - Choosing Silhouette changes nothing else',
      build: () => h.build(),
      seed: () => h.build().state.copyWith(
        settings: h.build().state.settings.copyWith(
          print: const PrintSettings(
            paper: PaperSize.a3,
            bleed: Bleed.mm2,
            cutMarks: CutMarks.none,
          ),
        ),
      ),
      act: (c) => c.setCutLayout(CutLayout.silhouette),
      expect: () => [
        isA<ForgeState>().having(
          (s) => s.settings.print,
          'print',
          const PrintSettings(
            paper: PaperSize.a3,
            bleed: Bleed.mm2,
            cutMarks: CutMarks.none,
            cutLayout: CutLayout.silhouette,
          ),
        ),
      ],
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-4 - chooseBackImage picks an image; cancel keeps the setting; clear resets',
      build: () => h.build(),
      act: (c) async {
        when(() => h.pathPicker.pickImage())
            .thenAnswer((_) async => '/img/dos.jpg');
        await c.chooseBackImage();
        expect(c.state.settings.print.backImagePath, '/img/dos.jpg');
        when(() => h.pathPicker.pickImage()).thenAnswer((_) async => null);
        await c.chooseBackImage();
        expect(c.state.settings.print.backImagePath, '/img/dos.jpg');
        c.clearBackImage();
      },
      verify: (c) {
        expect(c.state.settings.print.backImagePath, isNull);
        verify(() => h.pathPicker.pickImage()).called(2);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'FT-030 AC-3 - Built-in back presets are materialized; custom image and clear reset them',
      build: () => h.build(),
      act: (c) async {
        await c.start();
        await c.chooseBackPreset(BackPreset.proxy);
        expect(c.state.settings.print.backImagePath, '/cache/backs/proxy.jpg');
        expect(c.state.settings.print.backPreset, BackPreset.proxy);
        when(() => h.pathPicker.pickImage())
            .thenAnswer((_) async => '/x/dos.jpg');
        await c.chooseBackImage();
        expect(c.state.settings.print.backImagePath, '/x/dos.jpg');
        expect(c.state.settings.print.backPreset, isNull);
        await c.chooseBackPreset(BackPreset.classic);
        expect(c.state.settings.print.backPreset, BackPreset.classic);
        c.clearBackImage();
      },
      verify: (c) {
        expect(c.state.settings.print.backImagePath, isNull);
        expect(c.state.settings.print.backPreset, isNull);
        verify(() => h.backs.materialize(BackPreset.proxy)).called(1);
        verify(() => h.backs.materialize(BackPreset.classic)).called(1);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-4 - revealZip / revealPdf / openPdf reach the revealer',
      build: () => h.build(),
      seed: () => h.build().state.copyWith(
        phase: ForgePhase.done,
        outcome: const ForgeOutcome(
          zip: ZipOutcome(path: '/out/d.zip', fileCount: 1, bytes: 1),
          pdfs: [
            PdfOutcome(
              path: '/out/d.pdf',
              pageCount: 2,
              bytes: 1,
              paper: 'A3',
              duplexPages: 2,
            ),
          ],
        ),
      ),
      act: (c) async {
        when(() => h.revealer.open(any())).thenAnswer((_) async {});
        await c.revealZip();
        await c.revealPdf();
        await c.openPdf();
      },
      verify: (c) {
        verify(() => h.revealer.reveal('/out/d.zip')).called(1);
        verify(() => h.revealer.reveal('/out/d.pdf')).called(1);
        verify(() => h.revealer.open('/out/d.pdf')).called(1);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-4 - Without a PDF, openPdf does nothing',
      build: () => h.build(),
      seed: () => h.build().state.copyWith(
        phase: ForgePhase.done,
        outcome: const ForgeOutcome(
          zip: ZipOutcome(path: '/out/d.zip', fileCount: 1, bytes: 1),
        ),
      ),
      act: (c) async {
        when(() => h.revealer.open(any())).thenAnswer((_) async {});
        await c.openPdf();
        await c.revealPdf();
      },
      verify: (c) {
        verifyNever(() => h.revealer.open(any()));
        verifyNever(() => h.revealer.reveal(any()));
      },
    );
  });

  group('ForgeCubit — planche de calibrage (FT-057)', () {
    const path = '/out/proxyforge-calibrage.pdf';

    PrintPlan capturedPlan(ForgeHarness h) {
      final captured = verify(
        () => h.pdfWriter.write(
          pdfPath: captureAny(named: 'pdfPath'),
          plan: captureAny(named: 'plan'),
          onProgress: any(named: 'onProgress'),
        ),
      ).captured;
      expect(captured.first, path);
      return captured[1] as PrintPlan;
    }

    blocTest<ForgeCubit, ForgeState>(
      'AC-5 - Writes the sheet in the output folder, then opens it',
      build: () => h.build(),
      act: (c) => c.buildCalibrationSheet(),
      expect: () => [
        isA<ForgeState>().having(
          (s) => s.calibration,
          'calibration',
          const CalibrationRunning(),
        ),
        isA<ForgeState>().having(
          (s) => s.calibration,
          'calibration',
          const CalibrationReady(path),
        ),
      ],
      verify: (c) {
        final plan = capturedPlan(h);
        expect(plan.pages, hasLength(2), reason: 'une feuille recto-verso');
        expect(plan.uniqueImageCount, 0, reason: 'aucune carte');
        verify(() => h.revealer.open(path)).called(1);
        verifyNever(() => h.sharer.shareFiles(any()));
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-5 - The sheet follows the current print settings',
      build: () => h.build(),
      act: (c) async {
        c.setPaper(PaperSize.letter);
        c.setBleed(Bleed.mm3);
        await c.buildCalibrationSheet();
      },
      verify: (c) {
        expect(
          capturedPlan(h).grid,
          PrintPlanner.grid(PaperSize.letter, Bleed.mm3),
        );
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-5 - Mobile shares the sheet instead of opening it',
      build: () => h.build(sharer: h.sharer),
      act: (c) => c.buildCalibrationSheet(),
      verify: (c) {
        verify(() => h.sharer.shareFiles([path])).called(1);
        verifyNever(() => h.revealer.open(any()));
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-5 - A write failure is surfaced and nothing is opened',
      build: () {
        when(
          () => h.pdfWriter.write(
            pdfPath: any(named: 'pdfPath'),
            plan: any(named: 'plan'),
            onProgress: any(named: 'onProgress'),
          ),
        ).thenThrow(const FileSystemException('disque plein'));
        return h.build();
      },
      act: (c) => c.buildCalibrationSheet(),
      verify: (c) {
        expect(c.state.calibration, isA<CalibrationFailed>());
        expect(
          (c.state.calibration! as CalibrationFailed).reason,
          contains('disque plein'),
        );
        verifyNever(() => h.revealer.open(any()));
        verifyNever(() => h.sharer.shareFiles(any()));
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-5 - A second tap while writing is ignored',
      build: () => h.build(),
      act: (c) async {
        final first = c.buildCalibrationSheet();
        await c.buildCalibrationSheet();
        await first;
      },
      verify: (c) {
        verify(
          () => h.pdfWriter.write(
            pdfPath: any(named: 'pdfPath'),
            plan: any(named: 'plan'),
            onProgress: any(named: 'onProgress'),
          ),
        ).called(1);
      },
    );
  });

  group('ForgeCubit — remplissage (FT-017)', () {
    final bolt = ResolvedCard(
      key: const CardKey('2ed-162'),
      name: 'Lightning Bolt',
      faces: [
        CardFace(side: FaceSide.front, imageUrl: Uri.parse('https://c/b.png')),
      ],
    );
    final ring = ResolvedCard(
      key: const CardKey('c21-263'),
      name: 'Sol Ring',
      faces: [
        CardFace(side: FaceSide.front, imageUrl: Uri.parse('https://c/r.png')),
      ],
    );
    const text = '4 Lightning Bolt (2ED) 162\n1 Sol Ring (C21) 263';

    blocTest<ForgeCubit, ForgeState>(
      'AC-3 - The preview warns about free slots on the last sheet',
      build: () => h.build(),
      act: (c) async {
        await c.start();
        c.pasteText(text);
        when(
          () => h.resolver.resolve(any(), onProgress: any(named: 'onProgress')),
        ).thenAnswer(
          (_) async => ResolveResult(
            resolved: {bolt.key: bolt, ring.key: ring},
            notFound: const [],
          ),
        );
        await c.openPreview();
      },
      verify: (c) {
        expect(
          c.state.preview!.warnings.sheetFill,
          const SheetFill(
            cards: 5,
            perSheet: 18,
            sheets: 1,
            free: 13,
            paper: 'A3',
          ),
        );
        expect(c.state.preview!.warnings.count, 1);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-3 - No fill advice when only the ZIP is produced',
      build: () => h.build(),
      act: (c) async {
        await c.start();
        c.pasteText(text);
        c.setOutput(OutputKind.zip);
        when(
          () => h.resolver.resolve(any(), onProgress: any(named: 'onProgress')),
        ).thenAnswer(
          (_) async => ResolveResult(
            resolved: {bolt.key: bolt, ring.key: ring},
            notFound: const [],
          ),
        );
        await c.openPreview();
      },
      verify: (c) {
        expect(c.state.preview!.warnings.sheetFill, isNull);
        expect(c.state.preview!.warnings.isEmpty, isTrue);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-3 - PdfCompleted carries the fill into the warnings',
      build: () => h.build(),
      act: (c) async {
        await forgeWith(c);
        h.pipeline.emitAll(const [
          ParseCompleted(lineCount: 1, cardCount: 1, unrecognized: []),
          ResolveCompleted(notFound: []),
          UpscaleSkipped(reason: UpscaleSkipReason.notInstalled),
          ZipStarted(),
          ZipCompleted(path: '/out/d.zip', fileCount: 100, bytes: 1),
          PdfStarted(),
          PdfCompleted(
            documents: [
              PdfResult(
                path: '/out/d.pdf',
                pageCount: 6,
                bytes: 1,
                duplexPages: 0,
              ),
            ],
            fill: SheetFill(
              cards: 100,
              perSheet: 18,
              sheets: 6,
              free: 8,
              paper: 'A3',
            ),
          ),
        ]);
      },
      verify: (c) {
        expect(c.state.phase, ForgePhase.done);
        expect(c.state.warnings.sheetFill?.free, 8);
        expect(c.state.warnings.count, 2, reason: 'upscale ignoré + feuille');
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-3 - A full last sheet leaves no advice',
      build: () => h.build(),
      act: (c) async {
        await forgeWith(c);
        h.pipeline.emitAll(const [
          ParseCompleted(lineCount: 1, cardCount: 1, unrecognized: []),
          ResolveCompleted(notFound: []),
          UpscaleCompleted(),
          ZipStarted(),
          ZipCompleted(path: '/out/d.zip', fileCount: 18, bytes: 1),
          PdfStarted(),
          PdfCompleted(
            documents: [
              PdfResult(
                path: '/out/d.pdf',
                pageCount: 1,
                bytes: 1,
                duplexPages: 0,
              ),
            ],
            fill: SheetFill(
              cards: 18,
              perSheet: 18,
              sheets: 1,
              free: 0,
              paper: 'A3',
            ),
          ),
        ]);
      },
      verify: (c) {
        expect(c.state.warnings.sheetFill, isNull);
        expect(c.state.warnings.isEmpty, isTrue);
      },
    );
  });

  group('ForgeCubit — places libres et réglages (FT-076)', () {
    final bolt = ResolvedCard(
      key: const CardKey('2ed-162'),
      name: 'Lightning Bolt',
      faces: [
        CardFace(side: FaceSide.front, imageUrl: Uri.parse('https://c/b.png')),
      ],
    );
    final shelter = ResolvedCard(
      key: const CardKey('znr-37'),
      name: 'Sejiri Shelter // Sejiri Glacier',
      faces: [
        CardFace(side: FaceSide.front, imageUrl: Uri.parse('https://c/s.png')),
        CardFace(side: FaceSide.back, imageUrl: Uri.parse('https://c/g.png')),
      ],
    );
    // Le cas rapporté : 126 cartes dont 5 MDFC, A3 bord long.
    const text = '121 Lightning Bolt (2ED) 162\n5 Sejiri Shelter (ZNR) 37';

    Future<void> openReported(ForgeCubit c) async {
      await c.start();
      c.pasteText(text);
      when(
        () => h.resolver.resolve(any(), onProgress: any(named: 'onProgress')),
      ).thenAnswer(
        (_) async => ResolveResult(
          resolved: {bolt.key: bolt, shelter.key: shelter},
          notFound: const [],
        ),
      );
      await c.openPreview();
    }

    const pressA3 = SheetFill(
      cards: 126,
      perSheet: 16,
      sheets: 8,
      free: 2,
      paper: 'A3',
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-1 - Switching to Presse recomputes the free slots',
      build: () => h.build(),
      act: (c) async {
        await openReported(c);
        expect(
          c.state.preview!.warnings.sheetFill,
          isNull,
          reason: 'Massicot: 7 full sheets of 18',
        );
        c.setCutLayout(CutLayout.press);
      },
      verify: (c) {
        expect(c.state.preview!.warnings.sheetFill, pressA3);
        expect(c.state.preview!.warnings.count, 1);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-2 - Duplex off counts each DFC back as a slot',
      build: () => h.build(),
      act: (c) async {
        await openReported(c);
        c.setDuplex(Duplex.off);
      },
      verify: (c) {
        expect(
          c.state.preview!.warnings.sheetFill,
          const SheetFill(
            cards: 126,
            perSheet: 18,
            sheets: 8,
            free: 13,
            paper: 'A3',
          ),
        );
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-2 - Changing the paper recomputes on its grid',
      build: () => h.build(),
      act: (c) async {
        await openReported(c);
        c
          ..setCutLayout(CutLayout.press)
          ..setPaper(PaperSize.a4);
      },
      verify: (c) {
        expect(
          c.state.preview!.warnings.sheetFill,
          const SheetFill(
            cards: 126,
            perSheet: 8,
            sheets: 16,
            free: 2,
            paper: 'A4',
          ),
        );
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-2 - A setting without effect on the grid keeps the advice',
      build: () => h.build(),
      act: (c) async {
        await openReported(c);
        c
          ..setCutLayout(CutLayout.press)
          ..setCutMarks(CutMarks.none);
      },
      verify: (c) {
        expect(c.state.preview!.warnings.sheetFill, pressA3);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-3 - ZIP only drops the advice, back to PDF restores it',
      build: () => h.build(),
      act: (c) async {
        await openReported(c);
        c
          ..setCutLayout(CutLayout.press)
          ..setOutput(OutputKind.zip);
        expect(c.state.preview!.warnings.sheetFill, isNull);
        expect(c.state.preview!.warnings.isEmpty, isTrue);
        c.setOutput(OutputKind.pdf);
      },
      verify: (c) {
        expect(c.state.preview!.warnings.sheetFill, pressA3);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-4 - A setting changed before the preview is used when it opens',
      build: () => h.build(),
      act: (c) async {
        await c.start();
        c.setCutLayout(CutLayout.press);
        expect(c.state.preview, isNull);
        await openReported(c);
      },
      verify: (c) {
        expect(c.state.preview!.warnings.sheetFill, pressA3);
      },
    );
  });

  group('ForgeCubit — Jetons (FT-022)', () {
    const treasurePart = RelatedPart(
      id: 'p-treasure',
      name: 'Treasure',
      typeLine: 'Token Artifact — Treasure',
      component: 'token',
    );
    const soldierPart = RelatedPart(
      id: 'p-soldier',
      name: 'Soldier',
      typeLine: 'Token Creature — Soldier',
      component: 'token',
    );
    final bolt = ResolvedCard(
      key: const CardKey('2ed-162'),
      name: 'Lightning Bolt',
      faces: [
        CardFace(side: FaceSide.front, imageUrl: Uri.parse('https://c/b.png')),
      ],
      oracleId: 'O-bolt',
      thumbnailUrl: Uri.parse('https://c/normal/b.jpg'),
      parts: const [treasurePart, soldierPart],
    );
    final treasure = ResolvedCard(
      key: const CardKey('tafr-15'),
      name: 'Treasure',
      faces: [
        CardFace(side: FaceSide.front, imageUrl: Uri.parse('https://c/t.png')),
      ],
      oracleId: 'O-treasure',
      thumbnailUrl: Uri.parse('https://c/normal/t.jpg'),
      set: 'tafr',
      number: '15',
      kind: CardKind.token,
    );
    final soldier = ResolvedCard(
      key: const CardKey('tmkc-3'),
      name: 'Soldier',
      faces: [
        CardFace(side: FaceSide.front, imageUrl: Uri.parse('https://c/s.png')),
      ],
      oracleId: 'O-soldier',
      thumbnailUrl: Uri.parse('https://c/normal/s.jpg'),
      set: 'tmkc',
      number: '3',
      kind: CardKind.token,
    );
    const deck = '4 Lightning Bolt (2ED) 162';

    void resolveTo(Map<CardKey, ResolvedCard> cards) =>
        when(
          () => h.resolver.resolve(any(), onProgress: any(named: 'onProgress')),
        ).thenAnswer(
          (_) async => ResolveResult(resolved: cards, notFound: const []),
        );

    void tokensTo(List<ResolvedCard> tokens) => when(
      () => h.tokens.resolve(
        any(),
        excludeOracleIds: any(named: 'excludeOracleIds'),
      ),
    ).thenAnswer((_) async => tokens);

    Future<ForgeCubit> opened(ForgeCubit c, {String text = deck}) async {
      await c.start();
      c.pasteText(text);
      resolveTo({bolt.key: bolt});
      tokensTo([treasure, soldier]);
      await c.openPreview();
      return c;
    }

    blocTest<ForgeCubit, ForgeState>(
      'AC-2 - Without a section, detected tokens arrive after the cards, checked ×1',
      build: () => h.build(),
      act: (c) async {
        await c.start();
        c.pasteText(deck);
        resolveTo({bolt.key: bolt});
        final gate = Completer<List<ResolvedCard>>();
        when(
          () => h.tokens.resolve(
            any(),
            excludeOracleIds: any(named: 'excludeOracleIds'),
          ),
        ).thenAnswer((_) => gate.future);
        final opening = c.openPreview();
        await Future<void>.delayed(Duration.zero);
        final p = c.state.preview!;
        expect(p.loading, isFalse, reason: 'cards are shown first');
        expect(p.cards.map((x) => x.name), ['Lightning Bolt']);
        expect(p.tokensLoading, isTrue);
        expect(p.tokens, isEmpty);
        gate.complete([treasure, soldier]);
        await opening;
      },
      verify: (c) {
        final p = c.state.preview!;
        verify(
          () => h.tokens.resolve(
            [treasurePart, soldierPart],
            excludeOracleIds: {'O-bolt'},
          ),
        ).called(1);
        expect(p.tokensLoading, isFalse);
        expect(p.tokens, hasLength(2));
        final t = p.tokens.first;
        expect(t.enabled, isTrue);
        expect(t.kind, CardKind.token);
        expect(t.card.qty, 1);
        expect(t.card.name, 'Treasure');
        expect(t.card.code, 'TAFR 15');
        expect(t.card.key, const CardKey('tafr-15'));
        expect(t.card.dfc, isFalse);
        expect(t.card.oracleId, 'O-treasure');
        expect(p.tokenCount, 2);
        expect(p.cards, hasLength(1));
        expect(c.state.input.text, deck, reason: 'no action, no rewrite');
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-3 - With a section, its tokens are checked and proposals unchecked',
      build: () => h.build(),
      act: (c) async {
        await c.start();
        c.pasteText('$deck\n// Jetons\n2 Treasure (TAFR) 15');
        resolveTo({bolt.key: bolt, treasure.key: treasure});
        tokensTo([soldier]);
        await c.openPreview();
      },
      verify: (c) {
        final p = c.state.preview!;
        verify(
          () => h.tokens.resolve(
            [treasurePart, soldierPart],
            excludeOracleIds: {'O-bolt', 'O-treasure'},
          ),
        ).called(1);
        expect(p.cards.map((x) => x.name), ['Lightning Bolt']);
        expect(p.tokens.map((t) => t.card.name), ['Treasure', 'Soldier']);
        expect(p.tokens[0].enabled, isTrue);
        expect(p.tokens[0].card.qty, 2);
        expect(p.tokens[1].enabled, isFalse);
        expect(p.tokenCount, 2);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-4 - Toggling and quantities rewrite the // Jetons section',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        c.toggleToken(const CardKey('tmkc-3'));
        expect(
          c.state.input.text,
          '$deck\n\n// Jetons\n1 Treasure (TAFR) 15\n',
        );
        expect(c.state.preview!.tokens[1].enabled, isFalse);
        expect(c.state.preview!.tokenCount, 1);
        c.setTokenQty(const CardKey('tafr-15'), 3);
        expect(
          c.state.input.text,
          '$deck\n\n// Jetons\n3 Treasure (TAFR) 15\n',
        );
        c.setTokenQty(const CardKey('tafr-15'), 0);
        expect(c.state.preview!.tokens[0].card.qty, 3, reason: 'ignored');
        c.toggleToken(const CardKey('tafr-15'));
        expect(c.state.input.text, '$deck\n\n// Jetons\n');
        c.setAllTokens(true);
        expect(
          c.state.input.text,
          '$deck\n\n// Jetons\n3 Treasure (TAFR) 15\n1 Soldier (TMKC) 3\n',
        );
        c.setAllTokens(false);
      },
      verify: (c) {
        expect(c.state.input.text, '$deck\n\n// Jetons\n');
        expect(c.state.preview!.tokens.every((t) => !t.enabled), isTrue);
        expect(c.state.preview!.tokenCount, 0);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-5 - A token opens the printings panel and can change printing',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        final txln = Printing.fromJson({
          'set': 'txln',
          'set_name': 'Ixalan Tokens',
          'collector_number': '7',
          'lang': 'en',
          'name': 'Treasure',
          'artist': 'Florian de Gesincourt',
          'released_at': '2017-09-29',
          'games': ['paper'],
          'layout': 'token',
          'image_uris': {'normal': 'https://c/normal/txln7.jpg'},
        })!;
        final tafr = Printing.fromJson({
          'set': 'tafr',
          'collector_number': '15',
          'lang': 'en',
          'name': 'Treasure',
          'released_at': '2021-07-23',
          'games': ['paper'],
          'layout': 'token',
          'image_uris': {'normal': 'https://c/normal/t.jpg'},
        })!;
        when(() => h.printings.printings('O-treasure', multilingual: false))
            .thenAnswer((_) async => [txln, tafr]);
        await c.openCard(const CardKey('tafr-15'));
        final p = c.state.preview!;
        expect(p.open, const CardKey('tafr-15'));
        expect(p.openCard!.name, 'Treasure');
        expect(p.openVariants, hasLength(2));
        expect(p.openVariants!.singleWhere((v) => v.isCurrent).set, 'tafr');
        c.selectVariant(p.openVariants!.firstWhere((v) => v.set == 'txln'));
      },
      verify: (c) {
        final p = c.state.preview!;
        final t = p.tokens.first;
        expect(t.card.key, const CardKey('txln-7'));
        expect(t.card.code, 'TXLN 7');
        expect(t.card.thumbnailUrl, Uri.parse('https://c/normal/txln7.jpg'));
        expect(t.card.modified, isTrue);
        expect(p.modifiedCount, 1);
        expect(p.open, const CardKey('txln-7'));
        expect(
          c.state.input.text,
          '$deck\n\n// Jetons\n1 Treasure (TXLN) 7\n1 Soldier (TMKC) 3\n',
        );
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-6 - A Scryfall error on tokens leaves the preview without proposals',
      build: () => h.build(),
      act: (c) async {
        await c.start();
        c.pasteText(deck);
        resolveTo({bolt.key: bolt});
        when(
          () => h.tokens.resolve(
            any(),
            excludeOracleIds: any(named: 'excludeOracleIds'),
          ),
        ).thenThrow(
          const ScryfallNetworkError(attempts: 3, timeoutSeconds: 30),
        );
        await c.openPreview();
      },
      verify: (c) {
        expect(c.state.phase, ForgePhase.preview);
        final p = c.state.preview!;
        expect(p.tokens, isEmpty);
        expect(p.tokensLoading, isFalse);
        expect(p.cards, hasLength(1));
        expect(c.state.failure, isNull);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-7 - The fill advice counts checked tokens',
      build: () => h.build(),
      act: (c) async {
        await c.start();
        c.pasteText(deck);
        resolveTo({bolt.key: bolt});
        tokensTo([treasure]);
        await c.openPreview();
        expect(c.state.preview!.warnings.sheetFill!.cards, 5);
        expect(c.state.preview!.warnings.sheetFill!.free, 13);
        c.toggleToken(const CardKey('tafr-15'));
      },
      verify: (c) {
        expect(c.state.preview!.warnings.sheetFill!.cards, 4);
        expect(c.state.preview!.warnings.sheetFill!.free, 14);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-3 - Back and reopen reads the written section back',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        c.toggleToken(const CardKey('tmkc-3'));
        c.setTokenQty(const CardKey('tafr-15'), 2);
        c.closePreview();
        // La section est désormais dans le texte : Treasure ×2 se résout
        // comme une ligne, Soldier reste une proposition décochée.
        resolveTo({bolt.key: bolt, treasure.key: treasure});
        tokensTo([soldier]);
        await c.openPreview();
      },
      verify: (c) {
        final p = c.state.preview!;
        expect(p.tokens.map((t) => t.card.name), ['Treasure', 'Soldier']);
        expect(p.tokens[0].enabled, isTrue);
        expect(p.tokens[0].card.qty, 2);
        expect(p.tokens[1].enabled, isFalse);
      },
    );
  });

  group('ForgeCubit — paires de jetons (FT-024)', () {
    const treasurePart = RelatedPart(
      id: 'p-treasure',
      name: 'Treasure',
      typeLine: 'Token Artifact — Treasure',
      component: 'token',
    );
    const soldierPart = RelatedPart(
      id: 'p-soldier',
      name: 'Soldier',
      typeLine: 'Token Creature — Soldier',
      component: 'token',
    );
    const foodPart = RelatedPart(
      id: 'p-food',
      name: 'Food',
      typeLine: 'Token Artifact — Food',
      component: 'token',
    );
    ResolvedCard card(
      String key,
      String name, {
      List<RelatedPart> parts = const [],
      String? set,
      String? number,
      CardKind kind = CardKind.card,
    }) => ResolvedCard(
      key: CardKey(key),
      name: name,
      faces: [
        CardFace(
          side: FaceSide.front,
          imageUrl: Uri.parse('https://c/$key.png'),
        ),
      ],
      oracleId: 'O-$key',
      thumbnailUrl: Uri.parse('https://c/normal/$key.jpg'),
      parts: parts,
      set: set,
      number: number,
      kind: kind,
    );
    final bolt = card('2ed-162', 'Lightning Bolt', parts: [treasurePart]);
    final ring = card('c21-263', 'Sol Ring', parts: [soldierPart]);
    final treasure = card(
      'tafr-15',
      'Treasure',
      set: 'tafr',
      number: '15',
      kind: CardKind.token,
    );
    final soldier = card(
      'tmkc-3',
      'Soldier',
      set: 'tmkc',
      number: '3',
      kind: CardKind.token,
    );
    final food = card(
      'tpip-14',
      'Food',
      set: 'tpip',
      number: '14',
      kind: CardKind.token,
    );
    const t = CardKey('tafr-15');
    const sKey = CardKey('tmkc-3');
    const f = CardKey('tpip-14');
    const deck = '4 Lightning Bolt (2ED) 162\n1 Sol Ring (C21) 263';

    void resolveTo(Map<CardKey, ResolvedCard> cards) =>
        when(
          () => h.resolver.resolve(any(), onProgress: any(named: 'onProgress')),
        ).thenAnswer(
          (_) async => ResolveResult(resolved: cards, notFound: const []),
        );

    void tokensTo(List<ResolvedCard> tokens) => when(
      () => h.tokens.resolve(
        any(),
        excludeOracleIds: any(named: 'excludeOracleIds'),
      ),
    ).thenAnswer((_) async => tokens);

    Future<void> opened(
      ForgeCubit c, {
      String text = deck,
      Map<CardKey, ResolvedCard>? cards,
      List<ResolvedCard>? tokens,
    }) async {
      await c.start();
      c.pasteText(text);
      resolveTo(cards ?? {bolt.key: bolt, ring.key: ring});
      tokensTo(tokens ?? [treasure, soldier]);
      await c.openPreview();
    }

    String section(ForgeCubit c) {
      final text = c.state.input.text!;
      return text.substring(text.indexOf('// Jetons\n') + '// Jetons\n'.length);
    }

    blocTest<ForgeCubit, ForgeState>(
      'AC-1 - Without a section, checked tokens are paired automatically',
      build: () => h.build(),
      act: (c) => opened(c),
      verify: (c) {
        final p = c.state.preview!;
        expect(p.tokenDuplex, isTrue);
        expect(p.tokenPins, isEmpty);
        expect(p.tokenPairings, const [
          TokenPairing(front: t, back: sKey, qty: 1),
        ]);
        expect(p.tokenPairCount, 1);
        expect(p.tokenCount, 2);
        expect(p.tokens.first.creators, {const CardKey('2ed-162')});
        expect(c.state.input.text, deck, reason: 'no action, no rewrite');
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-2 - Mode and toggles rewrite pair lines',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        c.toggleToken(sKey);
        expect(section(c), '1 Treasure (TAFR) 15\n');
        c.setTokenDuplex(false);
        c.toggleToken(sKey);
        expect(c.state.preview!.tokenDuplex, isFalse);
        expect(section(c), '1 Treasure (TAFR) 15\n1 Soldier (TMKC) 3\n');
        expect(c.state.preview!.tokenPairCount, 0);
        c.setTokenDuplex(true);
      },
      verify: (c) {
        expect(section(c), '1 Treasure (TAFR) 15 // Soldier (TMKC) 3\n');
        expect(c.state.preview!.tokenPairCount, 1);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-3 - The user picks a back, even against the heuristic',
      build: () => h.build(),
      act: (c) async {
        final boltTF = card(
          '2ed-162',
          'Lightning Bolt',
          parts: [treasurePart, foodPart],
        );
        await opened(
          c,
          cards: {boltTF.key: boltTF, ring.key: ring},
          tokens: [treasure, soldier, food],
        );
        expect(c.state.preview!.tokenPairings, const [
          TokenPairing(front: t, back: sKey, qty: 1),
          TokenPairing(front: f, back: null, qty: 1),
        ]);
        c.setTokenBack(t, f);
        expect(
          section(c),
          '1 Treasure (TAFR) 15 // Food (TPIP) 14\n1 Soldier (TMKC) 3\n',
        );
        c.setTokenBack(t, null);
        expect(
          section(c),
          '1 Treasure (TAFR) 15\n1 Soldier (TMKC) 3 // Food (TPIP) 14\n',
        );
        final before = c.state;
        c.setTokenBack(t, t);
        c.setTokenBack(t, const CardKey('zz-1'));
        expect(c.state, before, reason: 'self and unknown backs are ignored');
      },
      verify: (c) {
        expect(c.state.preview!.tokenPins, {t: null});
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-4 - A section with pairs is read back: quantities, pins, mode',
      build: () => h.build(),
      act: (c) async {
        await opened(
          c,
          text:
              '$deck\n// Jetons\n2 Treasure (TAFR) 15 // Soldier (TMKC) 3\n1 Treasure (TAFR) 15',
          cards: {
            bolt.key: bolt,
            ring.key: ring,
            treasure.key: treasure,
            soldier.key: soldier,
          },
          tokens: const [],
        );
        final p = c.state.preview!;
        expect(p.tokenDuplex, isTrue);
        expect(p.tokens.map((x) => x.card.name), ['Treasure', 'Soldier']);
        expect(p.tokens[0].card.qty, 3);
        expect(p.tokens[1].card.qty, 2);
        expect(p.tokens.every((x) => x.enabled), isTrue);
        expect(p.tokenPins, {t: sKey});
        expect(p.tokenPairings, const [
          TokenPairing(front: t, back: sKey, qty: 2),
          TokenPairing(front: t, back: null, qty: 1),
        ]);
        expect(p.tokenCount, 5);
        expect(p.tokenPairCount, 2);
        c.setTokenQty(t, 4);
      },
      verify: (c) {
        expect(
          section(c),
          '2 Treasure (TAFR) 15 // Soldier (TMKC) 3\n2 Treasure (TAFR) 15\n',
        );
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-5 - A section of single lines opens in single-sided mode',
      build: () => h.build(),
      act: (c) => opened(
        c,
        text: '$deck\n// Jetons\n1 Treasure (TAFR) 15\n1 Soldier (TMKC) 3',
        cards: {
          bolt.key: bolt,
          ring.key: ring,
          treasure.key: treasure,
          soldier.key: soldier,
        },
        tokens: const [],
      ),
      verify: (c) {
        final p = c.state.preview!;
        expect(p.tokenDuplex, isFalse);
        expect(p.tokenPairings, const [
          TokenPairing(front: t, back: null, qty: 1),
          TokenPairing(front: sKey, back: null, qty: 1),
        ]);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-6 - Changing a pinned token printing remaps the pin',
      build: () => h.build(),
      act: (c) async {
        await opened(
          c,
          text:
              '$deck\n// Jetons\n2 Treasure (TAFR) 15 // Soldier (TMKC) 3\n1 Treasure (TAFR) 15',
          cards: {
            bolt.key: bolt,
            ring.key: ring,
            treasure.key: treasure,
            soldier.key: soldier,
          },
          tokens: const [],
        );
        final txln = Printing.fromJson({
          'set': 'txln',
          'collector_number': '7',
          'lang': 'en',
          'name': 'Treasure',
          'released_at': '2017-09-29',
          'games': ['paper'],
          'layout': 'token',
          'image_uris': {'normal': 'https://c/normal/txln7.jpg'},
        })!;
        when(() => h.printings.printings('O-tafr-15', multilingual: false))
            .thenAnswer((_) async => [txln]);
        await c.openCard(t);
        c.selectVariant(c.state.preview!.openVariants!.single);
      },
      verify: (c) {
        expect(c.state.preview!.tokenPins, {const CardKey('txln-7'): sKey});
        expect(
          section(c),
          '2 Treasure (TXLN) 7 // Soldier (TMKC) 3\n1 Treasure (TXLN) 7\n',
        );
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-7 - A pair counts as one card in the fill advice',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        expect(c.state.preview!.warnings.sheetFill!.cards, 6);
        c.setTokenDuplex(false);
      },
      verify: (c) {
        expect(c.state.preview!.warnings.sheetFill!.cards, 7);
      },
    );
  });

  group('ForgeCubit — panneau du dos et tuiles (FT-022 temps 2)', () {
    const treasurePart = RelatedPart(
      id: 'p-t',
      name: 'Treasure',
      typeLine: 'Token',
      component: 'token',
    );
    const soldierPart = RelatedPart(
      id: 'p-s',
      name: 'Soldier',
      typeLine: 'Token',
      component: 'token',
    );
    const foodPart = RelatedPart(
      id: 'p-f',
      name: 'Food',
      typeLine: 'Token',
      component: 'token',
    );
    ResolvedCard card(
      String key,
      String name, {
      List<RelatedPart> parts = const [],
      String? set,
      String? number,
      CardKind kind = CardKind.card,
      int faces = 1,
    }) => ResolvedCard(
      key: CardKey(key),
      name: name,
      faces: [
        for (var i = 0; i < faces; i++)
          CardFace(
            side: i == 0 ? FaceSide.front : FaceSide.back,
            imageUrl: Uri.parse('https://c/$key-$i.png'),
          ),
      ],
      oracleId: 'O-$key',
      thumbnailUrl: Uri.parse('https://c/n/$key.jpg'),
      parts: parts,
      set: set,
      number: number,
      kind: kind,
    );
    final bolt = card('2ed-162', 'Lightning Bolt', parts: [treasurePart]);
    final ring = card('c21-263', 'Sol Ring', parts: [soldierPart]);
    final goose = card('eld-160', 'Gilded Goose', parts: [foodPart]);
    final treasure = card(
      'tafr-15',
      'Treasure',
      set: 'tafr',
      number: '15',
      kind: CardKind.token,
    );
    final soldier = card(
      'tmkc-3',
      'Soldier',
      set: 'tmkc',
      number: '3',
      kind: CardKind.token,
    );
    final food = card(
      'tpip-14',
      'Food',
      set: 'tpip',
      number: '14',
      kind: CardKind.token,
    );
    final theRing = card(
      'tltr-H13',
      'The Ring',
      set: 'tltr',
      number: 'H13',
      kind: CardKind.emblem,
      faces: 2,
    );
    const t = CardKey('tafr-15');
    const sKey = CardKey('tmkc-3');
    const f = CardKey('tpip-14');
    const r = CardKey('tltr-H13');
    const deck =
        '4 Lightning Bolt (2ED) 162\n1 Sol Ring (C21) 263\n1 Gilded Goose (ELD) 160';

    Future<void> opened(ForgeCubit c) async {
      await c.start();
      c.pasteText(deck);
      when(
        () => h.resolver.resolve(any(), onProgress: any(named: 'onProgress')),
      ).thenAnswer(
        (_) async => ResolveResult(
          resolved: {bolt.key: bolt, ring.key: ring, goose.key: goose},
          notFound: const [],
        ),
      );
      when(
        () => h.tokens.resolve(
          any(),
          excludeOracleIds: any(named: 'excludeOracleIds'),
        ),
      ).thenAnswer((_) async => [treasure, soldier, food, theRing]);
      await c.openPreview();
    }

    blocTest<ForgeCubit, ForgeState>(
      'AC-8 - Back picker and printings panel are mutually exclusive',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        when(() => h.printings.printings(any(), multilingual: false))
            .thenAnswer((_) async => const <Printing>[]);
        c.openBackPicker(t);
        expect(c.state.preview!.backPicker, t);
        await c.openCard(sKey);
        expect(
          c.state.preview!.backPicker,
          isNull,
          reason: 'openCard closes it',
        );
        expect(c.state.preview!.open, sKey);
        c.openBackPicker(t);
        expect(
          c.state.preview!.open,
          isNull,
          reason: 'openBackPicker closes printings',
        );
        expect(c.state.preview!.printings, PrintingsLoad.idle);
        c.closeBackPicker();
      },
      verify: (c) => expect(c.state.preview!.backPicker, isNull),
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-8 - backChoices excludes the front and DFC tokens, flags busy backs',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        // Auto : T//S, F seul (Goose ≠ Bolt, mais T a déjà pris S ; F libre).
        c.setTokenBack(f, sKey);
      },
      verify: (c) {
        final p = c.state.preview!;
        expect(p.tokenPairings.map((x) => (x.front.value, x.back?.value)), [
          ('tafr-15', null),
          ('tpip-14', 'tmkc-3'),
          ('tltr-H13', null),
        ]);
        final choices = p.backChoices(t);
        expect(choices.map((x) => x.token.key), [sKey, f]);
        expect(choices[0].selected, isFalse);
        expect(choices[0].busyWith, 'Food');
        expect(choices[1].busyWith, isNull);
        final forFood = p.backChoices(f);
        expect(forFood.map((x) => x.token.key), [t, sKey]);
        expect(forFood[1].selected, isTrue);
        expect(p.backChoices(r), hasLength(3));
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-8 - setPairQty moves both tokens of a pair; toggleTile toggles both',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        final pair = c.state.preview!.tokenPairings.first;
        expect((pair.front, pair.back), (t, sKey));
        c.setPairQty(pair, 3);
        expect(
          c.state.preview!.tokens.singleWhere((x) => x.key == t).card.qty,
          3,
        );
        expect(
          c.state.preview!.tokens.singleWhere((x) => x.key == sKey).card.qty,
          3,
        );
        expect(c.state.preview!.tokenPairings.first.qty, 3);
        c.setPairQty(c.state.preview!.tokenPairings.first, 0);
        expect(c.state.preview!.tokenPairings.first.qty, 3, reason: 'ignored');
        c.toggleTile(c.state.preview!.tokenPairings.first);
        expect(
          c.state.preview!.tokens.where((x) => !x.enabled).map((x) => x.key),
          [t, sKey],
        );
        expect(c.state.input.text, contains('// Jetons'));
        final solo = c.state.preview!.tokenPairings.first;
        expect(solo.front, f);
        c.setPairQty(solo, 2);
      },
      verify: (c) {
        expect(
          c.state.preview!.tokens.singleWhere((x) => x.key == f).card.qty,
          2,
        );
      },
    );
  });

  group('ForgeCubit — répartition des exemplaires (FT-065)', () {
    ResolvedCard plains(String key, {String oracle = 'OP'}) => ResolvedCard(
      key: CardKey(key),
      name: 'Plains',
      faces: [
        CardFace(
          side: FaceSide.front,
          imageUrl: Uri.parse('https://c/$key.png'),
        ),
      ],
      oracleId: oracle,
      thumbnailUrl: Uri.parse('https://c/normal/$key.jpg'),
      set: key.split('-').first,
      number: key.split('-').last,
    );
    final sol = ResolvedCard(
      key: const CardKey('c21-263'),
      name: 'Sol Ring',
      faces: [
        CardFace(
          side: FaceSide.front,
          imageUrl: Uri.parse('https://c/sol.png'),
        ),
      ],
      oracleId: 'OS',
      thumbnailUrl: Uri.parse('https://c/normal/sol.jpg'),
      set: 'c21',
      number: '263',
    );
    Printing printing(String set, String number) => Printing(
      set: set,
      setName: set.toUpperCase(),
      number: number,
      lang: 'en',
      name: 'Plains',
      printedName: null,
      artist: 'A',
      frameEffects: const [],
      releasedAt: DateTime(2024),
      paper: true,
      digital: false,
      thumbnailUrl: Uri.parse('https://c/normal/$set-$number.jpg'),
      layout: 'normal',
    );
    final plainsPrintings = [
      printing('otj', '272'),
      printing('blb', '262'),
      printing('dsk', '272'),
    ];
    const deck = '11 Plains (OTJ) 272\n1 Sol Ring (C21) 263';

    Future<ForgeCubit> opened(
      ForgeCubit c, {
      String text = deck,
      Map<CardKey, ResolvedCard>? resolved,
    }) async {
      await c.start();
      c.pasteText(text);
      final r =
          resolved ??
          {const CardKey('otj-272'): plains('otj-272'), sol.key: sol};
      when(
        () => h.resolver.resolve(any(), onProgress: any(named: 'onProgress')),
      ).thenAnswer((_) async => ResolveResult(resolved: r, notFound: const []));
      when(() => h.printings.printings('OP', multilingual: false))
          .thenAnswer((_) async => plainsPrintings);
      await c.openPreview();
      return c;
    }

    ArtworkVariant variant(ForgeCubit c, String set) =>
        c.state.preview!.openVariants!.singleWhere((v) => v.set == set);

    List<(String, int)> groups(ForgeCubit c) => [
      for (final x in c.state.preview!.cards)
        if (x.name == 'Plains') (x.key.value, x.qty),
    ];

    blocTest<ForgeCubit, ForgeState>(
      'AC-2 - Lines of the same card become adjacent groups',
      build: () => h.build(),
      act: (c) => opened(
        c,
        text: '4 Plains (OTJ) 272\n1 Sol Ring (C21) 263\n7 Plains (BLB) 262',
        resolved: {
          const CardKey('otj-272'): plains('otj-272'),
          sol.key: sol,
          const CardKey('blb-262'): plains('blb-262'),
        },
      ),
      verify: (c) {
        final p = c.state.preview!;
        expect(p.cards.map((x) => (x.key.value, x.qty)), [
          ('otj-272', 4),
          ('blb-262', 7),
          ('c21-263', 1),
        ]);
        expect(p.cards[0].groupId, p.cards[1].groupId);
        expect(p.isSplit(p.cards[0].groupId), isTrue);
        expect(p.isSplit(p.cards[2].groupId), isFalse);
        expect(p.modifiedCount, 0);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-2 - Two lines of one printing stay one group; no oracle id never groups',
      build: () => h.build(),
      act: (c) => opened(
        c,
        text: '4 Plains (OTJ) 272\n2 Plains (OTJ) 272\n1 Mystery (XXX) 1\n1 Mystery (YYY) 2',
        resolved: {
          const CardKey('otj-272'): plains('otj-272'),
          const CardKey('xxx-1'): ResolvedCard(
            key: const CardKey('xxx-1'),
            name: 'Mystery',
            faces: [
              CardFace(
                side: FaceSide.front,
                imageUrl: Uri.parse('https://c/m1.png'),
              ),
            ],
          ),
          const CardKey('yyy-2'): ResolvedCard(
            key: const CardKey('yyy-2'),
            name: 'Mystery',
            faces: [
              CardFace(
                side: FaceSide.front,
                imageUrl: Uri.parse('https://c/m2.png'),
              ),
            ],
          ),
        },
      ),
      verify: (c) {
        final p = c.state.preview!;
        expect(p.cards.map((x) => (x.key.value, x.qty)), [
          ('otj-272', 6),
          ('xxx-1', 1),
          ('yyy-2', 1),
        ]);
        expect(p.cards[1].groupId, isNot(p.cards[2].groupId));
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-3 - The counter starts at N and is clamped to [1, N]',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        await c.openCard(const CardKey('otj-272'));
        expect(c.state.preview!.applyTo, 11);
        c.setApplyCount(0);
        expect(c.state.preview!.applyTo, 1);
        c.setApplyCount(99);
        expect(c.state.preview!.applyTo, 11);
        c.setApplyCount(6);
      },
      verify: (c) => expect(c.state.preview!.applyTo, 6),
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-3 - n = N keeps the FT-009 gesture',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        await c.openCard(const CardKey('otj-272'));
        c.selectVariant(variant(c, 'blb'));
      },
      verify: (c) {
        expect(groups(c), [('blb-262', 11)]);
        expect(c.state.input.text, '11 Plains (BLB) 262\n1 Sol Ring (C21) 263');
        expect(c.state.preview!.open, const CardKey('blb-262'));
        expect(c.state.preview!.modifiedCount, 1);
        expect(c.state.preview!.undo, isNull);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-3 - n < N splits, rewrites the decklist and opens the new group',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        await c.openCard(const CardKey('otj-272'));
        c.setApplyCount(6);
        c.selectVariant(variant(c, 'blb'));
      },
      verify: (c) {
        final p = c.state.preview!;
        expect(groups(c), [('otj-272', 5), ('blb-262', 6)]);
        expect(
          c.state.input.text,
          '5 Plains (OTJ) 272\n6 Plains (BLB) 262\n1 Sol Ring (C21) 263',
        );
        expect(p.open, const CardKey('blb-262'));
        expect(p.applyTo, 6);
        expect(
          p.modifiedCount,
          1,
          reason: 'une carte répartie compte pour une',
        );
        expect(p.cardFor(const CardKey('otj-272'))!.modified, isFalse);
        expect(p.cardFor(const CardKey('blb-262'))!.modified, isTrue);
        expect(p.undo, isNull, reason: 'pas de fusion');
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-3 - A merge can be undone',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        await c.openCard(const CardKey('otj-272'));
        c.setApplyCount(6);
        c.selectVariant(variant(c, 'blb'));
        c.setApplyCount(2);
        c.selectVariant(variant(c, 'dsk'));
        // 5 OTJ, 4 BLB, 2 DSK : les 2 DSK repartent sur BLB.
        c.selectVariant(variant(c, 'blb'));
        expect(groups(c), [('otj-272', 5), ('blb-262', 6)]);
        final undo = c.state.preview!.undo!;
        expect(undo.kind, PreviewUndoKind.merged);
        expect(undo.qty, 6);
        expect(undo.code, 'BLB 262');
        c.undoPreview();
      },
      verify: (c) {
        expect(groups(c), [('otj-272', 5), ('blb-262', 4), ('dsk-272', 2)]);
        expect(
          c.state.input.text,
          '5 Plains (OTJ) 272\n4 Plains (BLB) 262\n2 Plains (DSK) 272\n'
          '1 Sol Ring (C21) 263',
        );
        expect(c.state.preview!.open, const CardKey('dsk-272'));
        expect(c.state.preview!.undo, isNull);
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-3 - Regroup puts every copy on the open printing',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        await c.openCard(const CardKey('otj-272'));
        c.setApplyCount(6);
        c.selectVariant(variant(c, 'blb'));
        await c.openCard(const CardKey('otj-272'));
        c.regroupOpen();
      },
      verify: (c) {
        final p = c.state.preview!;
        expect(groups(c), [('otj-272', 11)]);
        expect(c.state.input.text, deck);
        expect(p.modifiedCount, 0);
        expect(p.undo!.kind, PreviewUndoKind.regrouped);
        expect(p.undo!.qty, 11);
        expect(p.undo!.code, 'OTJ 272');
        expect(p.open, const CardKey('otj-272'));
      },
    );

    blocTest<ForgeCubit, ForgeState>(
      'AC-3 - The undo message is dropped by the next action or on dismiss',
      build: () => h.build(),
      act: (c) async {
        await opened(c);
        await c.openCard(const CardKey('otj-272'));
        c.setApplyCount(6);
        c.selectVariant(variant(c, 'blb'));
        c.regroupOpen();
        expect(c.state.preview!.undo, isNotNull);
        c.setApplyCount(3);
        expect(c.state.preview!.undo, isNull);
        c.regroupOpen();
        c.dismissUndo();
      },
      verify: (c) => expect(c.state.preview!.undo, isNull),
    );
  });
}
