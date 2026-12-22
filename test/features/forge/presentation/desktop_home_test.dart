import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/engine_status.dart';
import 'package:proxyforge/features/forge/domain/models/forge_failure.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/formats.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/web/web_app_bar.dart';
import 'package:proxyforge/features/forge/presentation/web/web_formats.dart';
import 'package:proxyforge/features/forge/presentation/widgets/brand.dart';
import 'package:proxyforge/features/forge/presentation/widgets/done_view.dart';
import 'package:proxyforge/features/forge/presentation/widgets/error_card.dart';
import 'package:proxyforge/features/forge/presentation/widgets/running_view.dart';

import '../../../support/forge_fakes.dart';
import '../../../support/web_home_support.dart';

/// FT-107 : le design web sur desktop (barre de 64, accueil du web avec
/// l'échelle, Erreur dans l'accueil, En cours et Terminé dans le cadre web).
void main() {
  setUpAll(() async {
    registerFallbackValue(<DeckEntry>[]);
    await loadBundledFonts();
  });

  const demo =
      '1 Sol Ring (C21) 263\n'
      '4 Lightning Bolt (2ED) 162\n'
      'SB: 1 Deadly Dispute';

  Future<({ForgeCubit cubit, ForgeHarness h})> pumpDesktop(
    WidgetTester tester, {
    Size size = const Size(1280, 800),
    bool isWeb = false,
    TargetPlatform platform = TargetPlatform.macOS,
    EngineStatus engine = readyEngine,
    String? text,
    ForgeState Function(ForgeState)? state,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final h = ForgeHarness(engine: engine);
    final cubit = h.build();
    addTearDown(cubit.close);
    await cubit.start();
    cubit.setPaper(PaperSize.a4);
    await tester.pumpWidget(
      MaterialApp(
        theme: forgeTheme(Brightness.light).copyWith(platform: platform),
        home: BlocProvider<ForgeCubit>.value(
          value: cubit,
          child: ForgePage(isWeb: isWeb, thumbnailImage: ThumbLog().call),
        ),
      ),
    );
    if (text != null) cubit.pasteText(text);
    if (state != null) cubit.emit(state(cubit.state));
    await tester.pump(Duration.zero);
    return (cubit: cubit, h: h);
  }

  Finder inCard(Finder matching) => find.descendant(
    of: find.byKey(ForgeKeys.webDropTarget),
    matching: matching,
  );

  ForgeState failed(ForgeState s) => s.copyWith(
    phase: ForgePhase.failed,
    input: const PastedDecklist('1 Sol Ring (C21) 263'),
    failure: const SourceUnreachable(attempts: 3, timeoutSeconds: 30),
  );

  ForgeState running(ForgeState s) => s.copyWith(
    phase: ForgePhase.running,
    input: const FileDecklist(name: 'deck-test.txt', text: '1 Sol Ring'),
    summary: const RunSummary(lineCount: 19, cardCount: 23),
    steps: const [
      StepProgress(step: ForgeStep.parse, status: StepStatus.done),
      StepProgress(step: ForgeStep.resolve, status: StepStatus.done),
      StepProgress(step: ForgeStep.download, status: StepStatus.active),
      StepProgress(step: ForgeStep.upscale, status: StepStatus.todo),
      StepProgress(step: ForgeStep.pdf, status: StepStatus.todo),
    ],
    run: const RunProgress(done: 11, total: 19, fraction: 11 / 19),
  );

  ForgeState done(ForgeState s) => s.copyWith(
    phase: ForgePhase.done,
    input: const FileDecklist(name: 'deck-test.txt', text: '1 Sol Ring'),
    summary: const RunSummary(lineCount: 19, cardCount: 23),
    outcome: const ForgeOutcome(
      pdfs: [
        PdfOutcome(
          path: '/out/deck-test.pdf',
          pageCount: 3,
          bytes: 8000000,
          paper: 'A4',
          duplexPages: 0,
        ),
      ],
    ),
  );

  test('FT-107 — copy', () {
    expect(
      desktopStepsLine.last,
      'Upscale ×2 à ×4 sur votre machine, seul Scryfall est contacté.',
    );
    expect(desktopStepsLine.sublist(0, 6), webStepsLine.sublist(0, 6));
  });

  group('FT-107 AC-1 — barre', () {
    testWidgets('AC-1 - Bar 64, mark at 80 on macOS, Réglages opens the '
        'desktop panel', (tester) async {
      final app = await pumpDesktop(tester);

      expect(tester.getSize(find.byType(WebAppBar)).height, 64);
      expect(find.text('proxyforge'), findsOneWidget);
      expect(
        tester
            .getTopLeft(
              find.descendant(
                of: find.byType(WebAppBar),
                matching: find.byType(ProxyforgeMark),
              ),
            )
            .dx,
        80,
      );
      expect(find.text('Réglages…'), findsNothing);

      await tester.tap(find.byKey(ForgeKeys.webSettings));
      await tester.pump(Duration.zero);
      expect(app.cubit.state.settingsOpen, isTrue);
      // FT-132 : le tiroir des groupes, desktop (« Fichiers et moteur »).
      expect(find.text('Fichiers et moteur'), findsOneWidget);
    });

    testWidgets('AC-1 - Windows: the web margin', (tester) async {
      await pumpDesktop(tester, platform: TargetPlatform.windows);
      expect(
        tester
            .getTopLeft(
              find.descendant(
                of: find.byType(WebAppBar),
                matching: find.byType(ProxyforgeMark),
              ),
            )
            .dx,
        48,
      );
    });

    testWidgets('AC-1 - Réglages is off during a run', (tester) async {
      await pumpDesktop(tester, state: running);
      expect(
        tester
            .widget<ButtonStyleButton>(
              find.descendant(
                of: find.byKey(ForgeKeys.webSettings),
                matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
              ),
            )
            .enabled,
        isFalse,
      );
    });
  });

  group('FT-107 AC-2 — accueil vide', () {
    testWidgets('AC-2 - Title, card with the scale, steps, mention, sheet', (
      tester,
    ) async {
      final app = await pumpDesktop(tester);

      expect(find.byKey(ForgeKeys.webTitle), findsOneWidget);
      expect(find.text(webHeroLine), findsOneWidget);
      expect(inCard(find.byKey(ForgeKeys.decklistField)), findsOneWidget);
      expect(inCard(find.byKey(ForgeKeys.scaleSegmented)), findsOneWidget);
      expect(inCard(find.text('Échelle')), findsOneWidget);
      expect(inCard(find.byKey(ForgeKeys.previewButton)), findsOneWidget);
      expect(inCard(find.byKey(ForgeKeys.forgeButton)), findsOneWidget);
      expect(find.text(webTryExampleLabel), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(ForgeKeys.webSteps),
          matching: find.textContaining(
            'Upscale ×2 à ×4 sur votre machine',
            findRichText: true,
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.textContaining('rien à installer', findRichText: true),
        findsNothing,
      );
      expect(find.text(webMentionLong), findsOneWidget);
      expect(find.byKey(ForgeKeys.webStrokes), findsOneWidget);
      expect(tester.getTopLeft(find.byKey(ForgeKeys.webSheet)).dx, 692);

      await tester.tap(
        find.descendant(
          of: find.byKey(ForgeKeys.scaleSegmented),
          matching: find.text('×3'),
        ),
      );
      await tester.pump(Duration.zero);
      expect(app.cubit.state.settings.scale, Scale.x3);
      expect(tester.takeException(), isNull);
    });
  });

  group('FT-107 AC-3 — decklist collée', () {
    testWidgets('AC-3 - Count line, notice under the card, no steps', (
      tester,
    ) async {
      await pumpDesktop(tester, text: demo);
      await tester.pump(const Duration(seconds: 1));

      expect(find.byKey(ForgeKeys.webCountLine), findsOneWidget);
      final notice = find.byKey(ForgeKeys.decklistNotice);
      expect(notice, findsOneWidget);
      expect(
        tester.getRect(notice).top,
        greaterThan(tester.getRect(find.byKey(ForgeKeys.webDropTarget)).bottom),
      );
      expect(find.byKey(ForgeKeys.webSteps), findsNothing);
    });

    testWidgets('AC-3 - Engine unavailable: notice, then « Continuer sans »', (
      tester,
    ) async {
      final app = await pumpDesktop(
        tester,
        engine: const EngineUnavailable(),
        text: '1 Sol Ring (C21) 263',
      );
      expect(find.byKey(ForgeKeys.engineNotice), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byKey(ForgeKeys.engineNotice),
          matching: find.text('Continuer sans upscale', findRichText: true),
        ),
      );
      await tester.pump(Duration.zero);
      expect(app.cubit.state.settings.skipUpscale, isTrue);
    });
  });

  // Retour de Matéo (2026-12-10) : « Continuer sans upscale » coche un
  // réglage persistant ; l'accueil doit dire que l'upscale est coupé.
  group('FT-107 — upscale désactivé', () {
    test('copy', () {
      expect(upscaleOffLabel, 'Upscale désactivé');
      expect(reactivateUpscaleLabel, 'Réactiver');
    });

    testWidgets('AC-3 - Upscale off: notice and « Réactiver »', (tester) async {
      final app = await pumpDesktop(tester);
      app.cubit.setSkipUpscale(true);
      await tester.pump(Duration.zero);

      final notice = find.byKey(ForgeKeys.upscaleOffNotice);
      expect(notice, findsOneWidget);
      expect(
        find.descendant(
          of: notice,
          matching: find.textContaining(upscaleOffLabel, findRichText: true),
        ),
        findsOneWidget,
      );
      expect(find.byKey(ForgeKeys.webSteps), findsNothing);

      await tester.tap(
        find.descendant(
          of: notice,
          matching: find.text(reactivateUpscaleLabel, findRichText: true),
        ),
      );
      await tester.pump(Duration.zero);
      expect(app.cubit.state.settings.skipUpscale, isFalse);
      expect(find.byKey(ForgeKeys.upscaleOffNotice), findsNothing);
    });

    testWidgets('AC-3 - The web says nothing', (tester) async {
      final app = await pumpDesktop(tester, isWeb: true);
      app.cubit.setSkipUpscale(true);
      await tester.pump(Duration.zero);
      expect(find.byKey(ForgeKeys.upscaleOffNotice), findsNothing);
    });
  });

  group('FT-107 AC-4 — Erreur', () {
    for (final isWeb in [false, true]) {
      testWidgets('AC-4 - Error card under the card (isWeb: $isWeb)', (
        tester,
      ) async {
        await pumpDesktop(tester, isWeb: isWeb, state: failed);

        expect(find.byKey(ForgeKeys.webTitle), findsOneWidget);
        final error = find.byType(ErrorCard);
        expect(error, findsOneWidget);
        expect(
          tester.getRect(error).top,
          greaterThan(
            tester.getRect(find.byKey(ForgeKeys.webDropTarget)).bottom,
          ),
        );
        expect(find.byKey(ForgeKeys.webSteps), findsNothing);
        expect(find.text('Scryfall injoignable'), findsOneWidget);

        // FT-120 : à 1280 × 800, le lien est juste sous le pli.
        await tester.ensureVisible(find.text('Modifier la decklist'));
        await tester.pump();
        await tester.tap(find.text('Modifier la decklist'));
        await tester.pump(Duration.zero);
        final field = tester.widget<EditableText>(
          find.descendant(
            of: find.byKey(ForgeKeys.decklistField),
            matching: find.byType(EditableText),
          ),
        );
        expect(field.focusNode.hasFocus, isTrue);
        // FIX FT-112 : l'erreur se referme ; la decklist, encore bonne,
        // reste.
        expect(find.byType(ErrorCard), findsNothing);
        expect(field.controller.text, '1 Sol Ring (C21) 263');
        expect(tester.takeException(), isNull);
      });

      testWidgets(
        'FIX FT-112 - « Modifier la decklist » after « Aucune carte reconnue » '
        'empties the field (isWeb: $isWeb)',
        (tester) async {
          await pumpDesktop(
            tester,
            isWeb: isWeb,
            state: (s) => s.copyWith(
              phase: ForgePhase.failed,
              input: const PastedDecklist('4 Lightning Bolt (2ED) 162'),
              failure: const NoCardRecognized(lineCount: 1),
            ),
          );
          // FT-120 : à 1280 × 800, le lien est juste sous le pli.
          await tester.ensureVisible(find.text('Modifier la decklist'));
          await tester.pump();
          await tester.tap(find.text('Modifier la decklist'));
          await tester.pump(Duration.zero);
          final field = tester.widget<EditableText>(
            find.descendant(
              of: find.byKey(ForgeKeys.decklistField),
              matching: find.byType(EditableText),
            ),
          );
          expect(find.byType(ErrorCard), findsNothing);
          expect(field.controller.text, isEmpty);
          expect(field.focusNode.hasFocus, isTrue);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });

  group('FT-107 AC-5 — En cours et Terminé', () {
    testWidgets('AC-5 - Running: column of 1000, strokes, desktop steps', (
      tester,
    ) async {
      await pumpDesktop(tester, state: running);
      final r = tester.getRect(find.byType(RunningView));
      expect((r.left, r.width), (140, 1000));
      expect(find.byKey(ForgeKeys.webStrokes), findsOneWidget);
      expect(find.text('deck-test.txt'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(ForgeKeys.runStep(ForgeStep.pdf)),
          matching: find.text('05'),
        ),
        findsOneWidget,
      );
      expect(find.byKey(ForgeKeys.webRunNote), findsNothing);
    });

    testWidgets('AC-5 - Done: column of 1000, strokes, « Révéler »', (
      tester,
    ) async {
      await pumpDesktop(tester, state: done);
      final r = tester.getRect(find.byType(DoneView));
      expect((r.left, r.width), (140, 1000));
      expect(find.byKey(ForgeKeys.webStrokes), findsOneWidget);
      expect(find.textContaining('Révéler'), findsOneWidget);
      expect(find.byKey(ForgeKeys.webPrintReminder), findsNothing);
      expect(find.byKey(ForgeKeys.webOpenInTab), findsNothing);
    });
  });

  group('FT-107 AC-6 — 960 × 680', () {
    for (final (name, edit) in <(String, ForgeState Function(ForgeState))>[
      ('accueil', (s) => s),
      ('erreur', failed),
      ('en cours', running),
      ('terminé', done),
    ]) {
      testWidgets('AC-6 - $name: nothing overflows', (tester) async {
        await pumpDesktop(
          tester,
          size: const Size(960, 680),
          text: demo,
          state: edit,
        );
        await tester.pump(const Duration(seconds: 1));
        expect(tester.takeException(), isNull);
      });
    }
  });
}
