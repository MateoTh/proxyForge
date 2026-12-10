import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_event.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/formats.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/running_view.dart';

import '../../../support/forge_fakes.dart';
import '../../../support/images.dart';

/// FT-109 : temps restant pendant l'upscale (desktop).
void main() {
  group('FT-109 AC-1 — remainingLabel', () {
    test('AC-1 - copy', () {
      expect(estimatingLabel, 'Estimation…');
      expect(remainingLabel(null), 'Estimation…');
      expect(remainingLabel(Duration.zero), "moins d'une minute");
      expect(remainingLabel(const Duration(seconds: 59)), "moins d'une minute");
      expect(remainingLabel(const Duration(seconds: 60)), 'environ 1 min');
      expect(
        remainingLabel(const Duration(minutes: 12, seconds: 29)),
        'environ 12 min',
      );
      expect(
        remainingLabel(const Duration(minutes: 12, seconds: 31)),
        'environ 13 min',
      );
      expect(
        remainingLabel(const Duration(minutes: 59, seconds: 40)),
        'environ 1 h 00',
      );
      expect(remainingLabel(const Duration(minutes: 65)), 'environ 1 h 05');
    });
  });

  group('FT-109 AC-2 / AC-3 — cubit', () {
    late ForgeHarness h;
    late ForgeCubit c;
    var now = DateTime(2026, 12, 10, 10);

    setUp(() async {
      now = DateTime(2026, 12, 10, 10);
      h = ForgeHarness();
      c = h.build(now: () => now);
      await c.start();
      c.pasteText('1 Sol Ring (C21) 263');
      await c.forge();
      h.pipeline.emitAll(const [
        ParseCompleted(lineCount: 1, cardCount: 1, unrecognized: []),
        ResolveCompleted(notFound: [], found: 1),
        DownloadStarted(names: ['Ring']),
        UpscaleStarted(model: 'm', scale: Scale.x2, reused: 3),
      ]);
    });

    tearDown(() => c.close());

    StepEta? eta() =>
        c.state.steps.firstWhere((s) => s.step == ForgeStep.upscale).eta;

    void after(int seconds, ForgeEvent event) {
      now = DateTime(2026, 12, 10, 10).add(Duration(seconds: seconds));
      h.pipeline.emit(event);
    }

    test('AC-2 - The first progress is still an estimation', () {
      after(0, const UpscaleProgress(done: 0, total: 10, fraction: 0.1));
      expect(eta(), const StepEta());
    });

    test('AC-2 - One image after 10 s: still an estimation', () {
      after(0, const UpscaleProgress(done: 0, total: 10, fraction: 0));
      after(10, const UpscaleProgress(done: 1, total: 10, fraction: 0));
      expect(eta(), const StepEta());
    });

    test('AC-2 - Two images after 20 s: 80 s left', () {
      after(0, const UpscaleProgress(done: 0, total: 10, fraction: 0));
      after(20, const UpscaleProgress(done: 2, total: 10, fraction: 0));
      expect(eta(), const StepEta(Duration(seconds: 80)));
    });

    test('AC-2 - One image after 25 s: 225 s left (cache excluded)', () {
      after(0, const UpscaleProgress(done: 0, total: 10, fraction: 0));
      after(25, const UpscaleProgress(done: 1, total: 10, fraction: 0));
      expect(eta(), const StepEta(Duration(seconds: 225)));
    });

    test('AC-3 - The blend starts its own estimation', () {
      after(0, const UpscaleProgress(done: 0, total: 10, fraction: 0));
      after(100, const UpscaleProgress(done: 10, total: 10, fraction: 0));
      after(101, const UpscaleCompleted());
      expect(eta(), isNull);

      after(200, const BlendProgress(done: 0, total: 4, percent: 60));
      expect(eta(), const StepEta());
      after(220, const BlendProgress(done: 2, total: 4, percent: 60));
      expect(eta(), const StepEta(Duration(seconds: 20)));
      after(240, const BlendProgress(done: 4, total: 4, percent: 60));
      expect(eta(), isNull);
    });

    test('AC-6 - Other steps carry no estimation', () {
      after(0, const UpscaleProgress(done: 0, total: 10, fraction: 0));
      for (final s in c.state.steps.where((s) => s.step != ForgeStep.upscale)) {
        expect(s.eta, isNull, reason: '${s.step}');
      }
    });
  });

  group('FT-109 AC-4 / AC-5 — ligne Upscale', () {
    const detail = 'realesrgan-x4plus, ×3 · 17 / 98';

    ForgeState running(StepStatus status, {StepEta? eta}) => ForgeState(
      settings: const ForgeSettings(outputDir: '/out'),
      engine: readyEngine,
      cache: sampleCache,
      phase: ForgePhase.running,
      input: const FileDecklist(name: 'deck-test.txt', text: '…'),
      summary: const RunSummary(lineCount: 92, cardCount: 113),
      steps: [
        const StepProgress(step: ForgeStep.parse, status: StepStatus.done),
        const StepProgress(step: ForgeStep.resolve, status: StepStatus.done),
        const StepProgress(step: ForgeStep.download, status: StepStatus.done),
        StepProgress(
          step: ForgeStep.upscale,
          status: status,
          detail: detail,
          fraction: .4,
          eta: eta,
        ),
        const StepProgress(step: ForgeStep.pdf, status: StepStatus.todo),
      ],
      run: const RunProgress(done: 30, total: 102, fraction: 30 / 102),
    );

    Future<void> pump(
      WidgetTester tester,
      ForgeState state, {
      Size size = const Size(1280, 800),
      bool isWeb = false,
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: forgeTheme(Brightness.light),
          home: Scaffold(
            body: RunningView(
              state: state,
              thumbnailImage: fakeThumbnail,
              onCancel: () {},
              isWeb: isWeb,
            ),
          ),
        ),
      );
    }

    String etaText(WidgetTester tester) =>
        tester.widget<Text>(find.byKey(ForgeKeys.stepEta)).data!;

    testWidgets('AC-4 - Active upscale: detail then the time left', (
      tester,
    ) async {
      await pump(
        tester,
        running(StepStatus.active, eta: const StepEta(Duration(minutes: 12))),
      );
      // FT-096 : sur desktop, la ligne montre l'échelle (« ×2 »).
      expect(find.text(Scale.x2.label), findsOneWidget);
      expect(etaText(tester), '· environ 12 min');
    });

    testWidgets('AC-4 - Estimation at first', (tester) async {
      await pump(tester, running(StepStatus.active, eta: const StepEta()));
      expect(etaText(tester), '· Estimation…');
    });

    testWidgets('AC-4 - Nothing once done or skipped', (tester) async {
      for (final status in [StepStatus.done, StepStatus.skipped]) {
        await pump(
          tester,
          running(status, eta: const StepEta(Duration(minutes: 12))),
        );
        expect(find.byKey(ForgeKeys.stepEta), findsNothing, reason: '$status');
      }
    });

    testWidgets('AC-4 - Nothing on the web', (tester) async {
      await pump(
        tester,
        running(StepStatus.active, eta: const StepEta(Duration(minutes: 12))),
        isWeb: true,
      );
      expect(find.byKey(ForgeKeys.stepEta), findsNothing);
    });

    testWidgets('AC-5 - 960 × 680: the time left stays whole', (tester) async {
      await pump(
        tester,
        running(StepStatus.active, eta: const StepEta(Duration(minutes: 65))),
        size: const Size(960, 680),
      );
      expect(tester.takeException(), isNull);
      final paragraph = tester.renderObject<RenderParagraph>(
        find.descendant(
          of: find.byKey(ForgeKeys.stepEta),
          matching: find.byType(RichText),
        ),
      );
      expect(paragraph.didExceedMaxLines, isFalse);
      expect(etaText(tester), '· environ 1 h 05');
    });
  });
}
