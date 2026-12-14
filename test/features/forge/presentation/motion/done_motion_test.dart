import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/border_color.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/print_planner.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_keys.dart';
import 'package:proxyforge/features/forge/presentation/mobile/screens/mobile_done_screen.dart';
import 'package:proxyforge/features/forge/presentation/motion/done_motion.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_icons.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_motion.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/done_view.dart';

import '../../../../support/forge_fakes.dart';
import '../../../../support/images.dart';
import '../../../../support/motion.dart';

/// FT-128 L2, AC-12 : MA6, l'écran Terminé. Les planches arrivent à leur
/// place (fondu et 16 px vers le haut, 250 ms, cascade 120 ms resserrée
/// au-delà de trois pour partir au plus tard à 240 ms ; une planche : pas
/// de cascade), puis la coche se trace (350 ms), puis les boutons
/// (250 ms), cliquables dès la première image. Réduit : planches ensemble
/// en fondu de 100 ms, coche entière, boutons en fondu de 100 ms.

double _curve(double t) => ForgeMotion.curve.transform(t.clamp(0, 1));

const _a4 = PrintSettings(paper: PaperSize.a4, bleed: Bleed.none);

/// Un PDF A4 recto de [sheets] feuilles pleines. Un nouvel objet à chaque
/// appel : l'écran ne rejoue pas l'animation d'un résultat déjà montré.
ForgeOutcome _outcome(int sheets) {
  final grid = PrintPlanner.grid(_a4.paper, _a4.bleed);
  final plan = PrintPlan(
    grid: grid,
    cardCount: sheets * grid.perPage,
    duplexPageCount: 0,
    pages: [
      for (var s = 0; s < sheets; s++)
        PrintPage(
          side: PageSide.front,
          cutMarks: const [],
          slots: [
            for (var row = 0; row < grid.rows; row++)
              for (var column = 0; column < grid.columns; column++)
                PrintSlot(
                  column: column,
                  row: row,
                  tile: grid.tile(column, row),
                  card: grid.card(column, row),
                  imagePath: '/cache/$s-$row-$column.png',
                  bleedColor: BorderColor.black,
                ),
          ],
        ),
    ],
  );
  return ForgeOutcome(
    pdfs: [
      PdfOutcome(
        path: '/out/deck.pdf',
        pageCount: sheets,
        bytes: 8000000,
        paper: 'A4',
        duplexPages: 0,
        plan: plan,
      ),
    ],
  );
}

ForgeState _done(ForgeOutcome outcome) =>
    const ForgeState(
      settings: ForgeSettings(outputDir: '/out', print: _a4),
      engine: readyEngine,
      cache: sampleCache,
    ).copyWith(
      phase: ForgePhase.done,
      input: const FileDecklist(name: 'deck.txt', text: '1 Sol Ring'),
      outcome: outcome,
    );

enum _Screen { desktop, phone }

class _Taps {
  int reveal = 0;
}

Future<_Taps> _pump(
  WidgetTester tester,
  _Screen screen,
  ForgeState state,
) async {
  tester.view.physicalSize = screen == _Screen.desktop
      ? const Size(1280, 720)
      : const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final taps = _Taps();
  await tester.pumpWidget(_app(screen, state, taps));
  return taps;
}

Widget _app(_Screen screen, ForgeState state, _Taps taps) => MaterialApp(
  theme: forgeTheme(Brightness.dark),
  home: Scaffold(
    body: switch (screen) {
      _Screen.desktop => DoneView(
        state: state,
        thumbnailImage: fakeThumbnail,
        onReveal: () => taps.reveal++,
        onOpenPdfAt: (_) {},
        onNewDecklist: () {},
        onEditDecklist: () {},
      ),
      _Screen.phone => MobileDoneScreen(
        state: state,
        thumbnailImage: fakeThumbnail,
        onSharePdf: () => taps.reveal++,
        onDownloadPdf: () {},
        onNewDecklist: () {},
        isWeb: false,
      ),
    },
  ),
);

Key _primary(_Screen screen) =>
    screen == _Screen.desktop ? ForgeKeys.revealAll : MobileKeys.sharePdfButton;

double _sheetOpacity(WidgetTester tester, int i) =>
    tester.widget<Opacity>(find.byKey(DoneMotionKeys.sheetFade(i))).opacity;

double _sheetDy(WidgetTester tester, int i) => tester
    .widget<Transform>(find.byKey(DoneMotionKeys.sheetSlide(i)))
    .transform
    .getTranslation()
    .y;

/// Part de la coche révélée, de gauche à droite (0 à 1).
double _check(WidgetTester tester) {
  final clip = tester.renderObject<RenderClipRect>(
    find.byKey(DoneMotionKeys.check),
  );
  final size = clip.size;
  final rect = clip.clipper?.getClip(size) ?? Offset.zero & size;
  expect(rect.left, 0);
  expect(rect.height, size.height);
  return rect.width / size.width;
}

double _buttons(WidgetTester tester) =>
    tester.widget<Opacity>(find.byKey(DoneMotionKeys.buttons)).opacity;

void main() {
  for (final screen in _Screen.values) {
    group('FT-128 AC-12 — MA6 ${screen.name}', () {
      testWidgets('three sheets: 250 ms each, 120 ms cascade, then the check '
          '(350 ms), then the buttons (250 ms, from 840 ms)', (tester) async {
        await _pump(tester, screen, _done(_outcome(3)));
        for (final i in [0, 1, 2]) {
          expect(_sheetOpacity(tester, i), 0, reason: '$i');
          expect(_sheetDy(tester, i), closeTo(16, 1e-9), reason: '$i');
        }
        expect(_check(tester), 0);
        expect(_buttons(tester), 0);
        // La coche est le glyphe de toujours, dans l'arbre dès t = 0.
        expect(
          find.descendant(
            of: find.byKey(DoneMotionKeys.check),
            matching: find.byIcon(ForgeIcons.checkCircle),
          ),
          findsOneWidget,
        );
        await tester.pump();
        final k = _curve(0.5);
        final samples = await sampleAt(
          tester,
          at: [ms(125), ms(245), ms(365), ms(490), ms(665), ms(840)],
          read: () => (
            s: [
              for (final i in [0, 1, 2]) _sheetOpacity(tester, i),
            ],
            dy: [
              for (final i in [0, 1, 2]) _sheetDy(tester, i),
            ],
            check: _check(tester),
            buttons: _buttons(tester),
          ),
        );
        // 125 ms : la première à mi-course, la deuxième part (120 ms).
        expect(samples[0].s[0], closeTo(k, 0.02));
        expect(samples[0].dy[0], closeTo(16 * (1 - k), 0.3));
        expect(samples[0].s[1], closeTo(_curve(5 / 250), 0.02));
        expect(samples[0].s[2], 0);
        // 245 ms : la deuxième à mi-course, la troisième vient de partir.
        expect(samples[1].s[1], closeTo(k, 0.02));
        expect(samples[1].s[2], closeTo(_curve(5 / 250), 0.02));
        // 365 ms : la troisième à mi-course ; la coche n'a pas commencé.
        expect(samples[2].s[0], 1);
        expect(samples[2].s[2], closeTo(k, 0.02));
        expect(samples[2].check, 0);
        // 490 ms : planches en place, la coche part.
        expect(samples[3].s, [1, 1, 1]);
        expect(samples[3].dy, [0, 0, 0]);
        expect(samples[3].check, 0);
        // 665 ms : la coche à mi-tracé, les boutons attendent.
        expect(samples[4].check, closeTo(k, 0.02));
        expect(samples[4].buttons, 0);
        // 840 ms : coche entière, les boutons partent.
        expect(samples[5].check, 1);
        expect(samples[5].buttons, 0);
        await tester.pump(ms(125));
        expect(_buttons(tester), closeTo(k, 0.02));
        await tester.pump(ms(125));
        expect(_buttons(tester), 1);
        // Dessin final identique : la coche n'est plus rognée.
        expect(_check(tester), 1);
      });

      testWidgets('buttons and sheets are clickable from the first frame', (
        tester,
      ) async {
        final taps = await _pump(tester, screen, _done(_outcome(3)));
        expect(_buttons(tester), 0);
        // Rien n'ignore le pointeur au-dessus du bouton (Opacity seule).
        expect(
          tester
              .widgetList<IgnorePointer>(
                find.ancestor(
                  of: find.byKey(_primary(screen)),
                  matching: find.byType(IgnorePointer),
                ),
              )
              .where((w) => w.ignoring),
          isEmpty,
        );
        await tester.tap(find.byKey(_primary(screen)));
        expect(taps.reveal, 1);
        await tester.pumpAndSettle();
      });

      testWidgets('P3: one sheet, no cascade; the check at 250 ms, the '
          'buttons at 600 ms', (tester) async {
        await _pump(tester, screen, _done(_outcome(1)));
        await tester.pump();
        final samples = await sampleAt(
          tester,
          at: [ms(125), ms(250), ms(425), ms(600), ms(725), ms(850)],
          read: () => (
            s: _sheetOpacity(tester, 0),
            check: _check(tester),
            buttons: _buttons(tester),
          ),
        );
        final k = _curve(0.5);
        expect(samples[0].s, closeTo(k, 0.02));
        expect(samples[1].s, 1);
        expect(samples[1].check, 0);
        expect(samples[2].check, closeTo(k, 0.02));
        expect(samples[3].check, 1);
        expect(samples[3].buttons, 0);
        expect(samples[4].buttons, closeTo(k, 0.02));
        expect(samples[5].buttons, 1);
      });

      testWidgets('P3: five sheets, the gap shrinks so the last one leaves '
          'at 240 ms', (tester) async {
        await _pump(tester, screen, _done(_outcome(5)));
        await tester.pump();
        final samples = await sampleAt(
          tester,
          at: [ms(125), ms(240), ms(365), ms(490), ms(840)],
          read: () => (
            s: [for (var i = 0; i < 5; i++) _sheetOpacity(tester, i)],
            check: _check(tester),
            buttons: _buttons(tester),
          ),
        );
        final k = _curve(0.5);
        // Écart de 60 ms : à 125 ms, la troisième (120 ms) part tout juste.
        expect(samples[0].s[1], closeTo(_curve(65 / 250), 0.02));
        expect(samples[0].s[2], closeTo(_curve(5 / 250), 0.02));
        expect(samples[1].s[4], 0);
        expect(samples[2].s[4], closeTo(k, 0.02));
        expect(samples[3].s, everyElement(1.0));
        expect(samples[3].check, 0);
        expect(samples[4].check, 1);
        expect(samples[4].buttons, 0);
      });

      testWidgets('P10: each sheet arrives at its place (resting layout '
          'unchanged)', (tester) async {
        await _pump(tester, screen, _done(_outcome(3)));
        await tester.pump();
        final during = [
          for (final i in [0, 1, 2])
            tester.getRect(find.byKey(ForgeKeys.doneSheet(i))),
        ];
        await tester.pumpAndSettle();
        final after = [
          for (final i in [0, 1, 2])
            tester.getRect(find.byKey(ForgeKeys.doneSheet(i))),
        ];
        for (final i in [0, 1, 2]) {
          // Même place, 16 px plus bas au départ : pas de pile.
          expect(during[i].left, after[i].left, reason: '$i');
          expect(during[i].top, closeTo(after[i].top + 16, 1e-6));
          expect(during[i].size, after[i].size);
        }
        expect(after[1].left, isNot(after[0].left));
      });

      testWidgets('back on an already shown Done: no animation', (
        tester,
      ) async {
        final state = _done(_outcome(3));
        await _pump(tester, screen, state);
        await tester.pumpAndSettle();
        await tester.pumpWidget(const SizedBox());
        await _pump(tester, screen, state);
        expect(_sheetOpacity(tester, 2), 1);
        expect(_sheetDy(tester, 2), 0);
        expect(_check(tester), 1);
        expect(_buttons(tester), 1);
      });

      for (final MapEntry(key: name, value: v)
          in reducedMotionVariants.entries) {
        testWidgets('moins de mouvement ($name): sheets together in a '
            '100 ms fade, whole check, buttons in a 100 ms fade', (
          tester,
        ) async {
          setReducedMotion(
            tester,
            reduceMotion: v.reduce,
            disableAnimations: v.disable,
          );
          final taps = await _pump(tester, screen, _done(_outcome(3)));
          for (final i in [0, 1, 2]) {
            expect(_sheetOpacity(tester, i), 0, reason: '$i');
            expect(_sheetDy(tester, i), 0, reason: '$i');
          }
          expect(_check(tester), 1);
          expect(_buttons(tester), 0);
          await tester.tap(find.byKey(_primary(screen)));
          expect(taps.reveal, 1);
          await tester.pump();
          final k = _curve(0.5);
          final samples = await sampleAt(
            tester,
            at: [ms(50), ms(100), ms(150), ms(200)],
            read: () => (
              s: [
                for (final i in [0, 1, 2]) _sheetOpacity(tester, i),
              ],
              dy: [
                for (final i in [0, 1, 2]) _sheetDy(tester, i),
              ],
              buttons: _buttons(tester),
            ),
          );
          for (final i in [0, 1, 2]) {
            expect(samples[0].s[i], closeTo(k, 0.02), reason: '$i');
          }
          expect(samples[0].dy, [0, 0, 0]);
          expect(samples[1].s, [1, 1, 1]);
          expect(samples[1].buttons, 0);
          expect(samples[2].buttons, closeTo(k, 0.02));
          expect(samples[3].buttons, 1);
          expect(_check(tester), 1);
        });
      }
    });
  }
}
