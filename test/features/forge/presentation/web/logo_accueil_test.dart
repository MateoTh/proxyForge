import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/forge_failure.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_forge_page.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/web/web_app_bar.dart';
import 'package:proxyforge/features/forge/presentation/web/web_formats.dart';
import 'package:proxyforge/features/forge/presentation/web/web_home_view.dart';
import 'package:proxyforge/features/forge/presentation/widgets/brand.dart';

import '../../../../support/forge_fakes.dart';
import '../../../../support/images.dart';

/// FT-129 : la marque de la barre (desktop et web large) ramène à l'accueil.
void main() {
  const deck = '1 Sol Ring (C21) 263';

  ForgeState preview(ForgeState s) => s.copyWith(
    phase: ForgePhase.preview,
    input: const PastedDecklist(deck),
    preview: PreviewState(
      summary: const RunSummary(lineCount: 1, cardCount: 1),
      cards: [
        PreviewCard(
          key: const CardKey('c21-263'),
          originalKey: const CardKey('c21-263'),
          name: 'Sol Ring',
          set: 'c21',
          number: '263',
          qty: 1,
          dfc: false,
          thumbnailUrl: Uri.parse('https://c/normal/c21-263.jpg'),
          identity: 'O-c21-263',
          lang: CardLanguage.en,
          large: [
            CardFace(
              side: FaceSide.front,
              imageUrl: Uri.parse('https://cards.scryfall.io/png/c21.png'),
            ),
          ],
        ),
      ],
    ),
  );

  ForgeState done(ForgeState s) => s.copyWith(
    phase: ForgePhase.done,
    input: const PastedDecklist(deck),
    summary: const RunSummary(lineCount: 1, cardCount: 1),
    outcome: const ForgeOutcome(
      pdfs: [
        PdfOutcome(
          path: '/out/deck.pdf',
          pageCount: 1,
          bytes: 1000,
          paper: 'A4',
          duplexPages: 0,
        ),
      ],
    ),
  );

  ForgeState running(ForgeState s) => s.copyWith(
    phase: ForgePhase.running,
    input: const PastedDecklist(deck),
    summary: const RunSummary(lineCount: 1, cardCount: 1),
  );

  ForgeState idle(ForgeState s) =>
      s.copyWith(input: const PastedDecklist(deck));

  ForgeState failed(ForgeState s) => s.copyWith(
    phase: ForgePhase.failed,
    input: const PastedDecklist(deck),
    failure: const NoCardRecognized(lineCount: 1),
  );

  /// Des pas de temps fixes : En cours et l'Aperçu ont des animations sans
  /// fin (`pumpAndSettle` n'aboutirait pas).
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
  }

  Future<ForgeCubit> pump(
    WidgetTester tester, {
    required ForgeState Function(ForgeState) state,
    Size size = const Size(1280, 800),
    bool isWeb = false,
    bool narrow = false,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final cubit = ForgeHarness().build();
    addTearDown(cubit.close);
    await cubit.start();
    cubit.setPaper(PaperSize.a4);
    await tester.pumpWidget(
      MaterialApp(
        theme: forgeTheme(Brightness.light),
        home: BlocProvider<ForgeCubit>.value(
          value: cubit,
          child: narrow
              ? const MobileForgePage(
                  isWeb: true,
                  thumbnailImage: fakeThumbnail,
                )
              : ForgePage(isWeb: isWeb, thumbnailImage: fakeThumbnail),
        ),
      ),
    );
    cubit.emit(state(cubit.state));
    await settle(tester);
    return cubit;
  }

  Finder home() => find.byKey(ForgeKeys.webHome);
  Finder mark() => find.descendant(
    of: find.byType(WebAppBar),
    matching: find.byType(ProxyforgeMark),
  );
  Finder word() => find.descendant(
    of: find.byType(WebAppBar),
    matching: find.text('proxyforge'),
  );
  WebAppBar bar(WidgetTester tester) =>
      tester.widget<WebAppBar>(find.byType(WebAppBar));

  test('AC-10 - Copy: one new string', () {
    expect(homeButtonLabel, 'Revenir à l\'accueil');
  });

  for (final isWeb in [false, true]) {
    final where = isWeb ? 'web large' : 'desktop';

    group('FT-129 — $where', () {
      testWidgets('AC-1 - In Aperçu: an enabled, focusable button, read '
          '« Revenir à l\'accueil », hand cursor, 44 high', (tester) async {
        final semantics = tester.ensureSemantics();
        await pump(tester, state: preview, isWeb: isWeb);

        expect(home(), findsOneWidget);
        expect(
          find.descendant(of: home(), matching: find.byType(ProxyforgeMark)),
          findsOneWidget,
        );
        expect(
          find.descendant(of: home(), matching: find.text('proxyforge')),
          findsOneWidget,
        );
        expect(
          tester.getSemantics(find.bySemanticsLabel(homeButtonLabel)),
          matchesSemantics(
            label: homeButtonLabel,
            isButton: true,
            hasEnabledState: true,
            isEnabled: true,
            isFocusable: true,
            hasTapAction: true,
            hasFocusAction: true,
          ),
        );
        expect(tester.getSize(home()).height, greaterThanOrEqualTo(44));

        final mouse = await tester.createGesture(
          kind: PointerDeviceKind.mouse,
          pointer: 1,
        );
        addTearDown(mouse.removePointer);
        await mouse.addPointer(location: Offset.zero);
        await mouse.moveTo(tester.getCenter(mark()));
        await tester.pump();
        expect(
          RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1),
          SystemMouseCursors.click,
        );
        semantics.dispose();
      });

      testWidgets('AC-1 - Keyboard: focus then Entrée goes home', (
        tester,
      ) async {
        final cubit = await pump(tester, state: preview, isWeb: isWeb);

        Focus.of(tester.element(mark())).requestFocus();
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await settle(tester);
        expect(cubit.state.phase, ForgePhase.idle);
      });

      testWidgets('AC-1 - Keyboard: Espace goes home too', (tester) async {
        final cubit = await pump(tester, state: done, isWeb: isWeb);

        Focus.of(tester.element(mark())).requestFocus();
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await settle(tester);
        expect(cubit.state.phase, ForgePhase.idle);
      });

      testWidgets('AC-2 - The mark does not move, whatever the phase', (
        tester,
      ) async {
        await pump(tester, state: idle, isWeb: isWeb);
        final markAt = tester.getRect(mark());
        final wordAt = tester.getRect(word());
        expect(markAt.size, const Size(28, 28));

        for (final to in [preview, done, running]) {
          await pump(tester, state: to, isWeb: isWeb);
          expect(tester.getRect(mark()), markAt);
          expect(tester.getRect(word()), wordAt);
        }
      });

      testWidgets('AC-3 - From Aperçu: back home with the decklist', (
        tester,
      ) async {
        final cubit = await pump(tester, state: preview, isWeb: isWeb);

        await tester.tap(home());
        await settle(tester);
        expect(cubit.state.phase, ForgePhase.idle);
        expect(cubit.state.input.text, deck);
        expect(find.byType(WebHomeView), findsOneWidget);
        expect(home(), findsNothing);
      });

      testWidgets('AC-4 - From Terminé: back home, decklist field focused', (
        tester,
      ) async {
        final cubit = await pump(tester, state: done, isWeb: isWeb);

        await tester.tap(home());
        await settle(tester);
        expect(cubit.state.phase, ForgePhase.idle);
        expect(cubit.state.input.text, deck);
        final field = find.descendant(
          of: find.byKey(ForgeKeys.decklistField),
          matching: find.byType(EditableText),
        );
        expect(
          tester.state<EditableTextState>(field).widget.focusNode.hasFocus,
          isTrue,
        );
      });

      for (final (name, to) in [
        ('Repos', idle),
        ('Erreur', failed),
        (
          'Repos, Réglages open',
          (ForgeState s) => idle(s).copyWith(settingsOpen: true),
        ),
      ]) {
        testWidgets('AC-5 - $name: the mark is not a button', (tester) async {
          final semantics = tester.ensureSemantics();
          await pump(tester, state: to, isWeb: isWeb);

          expect(mark(), findsOneWidget);
          expect(home(), findsNothing);
          expect(find.bySemanticsLabel(homeButtonLabel), findsNothing);
          semantics.dispose();
        });
      }

      testWidgets('AC-6 - En cours: disabled, the run goes on', (tester) async {
        final semantics = tester.ensureSemantics();
        final cubit = await pump(tester, state: running, isWeb: isWeb);

        expect(home(), findsOneWidget);
        expect(bar(tester).onHome, isNull);
        expect(
          tester.getSemantics(find.bySemanticsLabel(homeButtonLabel)),
          matchesSemantics(
            label: homeButtonLabel,
            isButton: true,
            hasEnabledState: true,
            isEnabled: false,
          ),
        );
        await tester.tap(home(), warnIfMissed: false);
        await tester.pump();
        expect(cubit.state.phase, ForgePhase.running);
        semantics.dispose();
      });

      testWidgets('AC-7 - Réglages open in Aperçu: closed, back home', (
        tester,
      ) async {
        final cubit = await pump(
          tester,
          state: (s) => preview(s).copyWith(settingsOpen: true),
          isWeb: isWeb,
        );

        await tester.tap(home());
        await settle(tester);
        expect(cubit.state.settingsOpen, isFalse);
        expect(cubit.state.phase, ForgePhase.idle);
      });

      testWidgets('AC-8 - Under the zoom: disabled', (tester) async {
        await pump(
          tester,
          state: (s) {
            final p = preview(s);
            return p.copyWith(
              preview: p.preview!.copyWith(
                zoom: const ZoomSession(
                  mode: ZoomMode.cards,
                  card: CardKey('c21-263'),
                ),
              ),
            );
          },
          isWeb: isWeb,
        );

        expect(bar(tester).homeButton, isTrue);
        expect(bar(tester).onHome, isNull);
      });
    });
  }

  testWidgets('AC-9 - Web étroit: no home button', (tester) async {
    for (final to in [idle, preview, done]) {
      await pump(tester, state: to, narrow: true, size: const Size(390, 844));
      expect(home(), findsNothing);
      expect(find.byType(WebAppBar), findsNothing);
    }
  });
}
