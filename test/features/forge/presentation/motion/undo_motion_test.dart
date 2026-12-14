import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/motion/toast_presence.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_colors.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_motion.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/undo_banner.dart';

import '../../../../support/motion.dart';

/// FT-128 L2, AC-14 : MA8, le bandeau « Annuler » monte en 200 ms, son filet
/// d'accent se vide en 6 s (linéaire), il descend en 200 ms.

double _curve(double t) => ForgeMotion.curve.transform(t.clamp(0, 1));

PreviewUndo _undo(int qty) => PreviewUndo(
  kind: PreviewUndoKind.merged,
  name: 'Plains',
  qty: qty,
  code: 'BLB 262',
  previousText: '',
  previous: const PreviewState(summary: RunSummary(lineCount: 1, cardCount: 1)),
);

var _dismissed = 0;
var _undone = 0;

Future<void> _pump(
  WidgetTester tester,
  PreviewUndo? undo, {
  Brightness brightness = Brightness.dark,
}) async {
  tester.view.physicalSize = const Size(1280, 720);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: forgeTheme(brightness),
      home: Scaffold(
        body: Stack(
          children: [
            Positioned(
              left: 0,
              right: 0,
              bottom: 96,
              child: ToastPresence(
                toast: undo == null
                    ? null
                    : Center(
                        child: UndoBanner(
                          undo: undo,
                          undoKey: ForgeKeys.undoButton,
                          onUndo: () => _undone++,
                          onDismiss: () => _dismissed++,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

double _dy(WidgetTester tester) => tester
    .widget<Transform>(find.byKey(ForgeKeys.toastSlide))
    .transform
    .getTranslation()
    .y;

double _opacity(WidgetTester tester) => tester
    .widget<FadeTransition>(find.byKey(ForgeKeys.toastFade))
    .opacity
    .value;

double _filet(WidgetTester tester) => tester
    .widget<FractionallySizedBox>(find.byKey(ForgeKeys.undoFilet))
    .widthFactor!;

bool _ignoring(WidgetTester tester) => tester
    .widgetList<IgnorePointer>(
      find.ancestor(
        of: find.byType(UndoBanner),
        matching: find.byType(IgnorePointer),
      ),
    )
    .any((w) => w.ignoring);

void main() {
  setUp(() {
    _dismissed = 0;
    _undone = 0;
  });

  group('FT-128 AC-14 — MA8 bandeau « Annuler »', () {
    testWidgets('enters: from 80 px below and transparent, in 200 ms; '
        '« Annuler » takes a tap at once', (tester) async {
      await _pump(tester, null);
      await _pump(tester, _undo(7));
      expect(_dy(tester), 80);
      expect(_opacity(tester), 0);
      await tester.tap(find.byKey(ForgeKeys.undoButton));
      expect(_undone, 1);
      await tester.pump();
      final k = _curve(0.5);
      await tester.pump(ms(100));
      expect(_dy(tester), closeTo(80 * (1 - k), 0.5));
      expect(_opacity(tester), closeTo(k, 0.02));
      await tester.pump(ms(100));
      expect(_dy(tester), 0);
      expect(_opacity(tester), 1);
    });

    testWidgets('the accent line empties linearly in 6 s, then dismiss', (
      tester,
    ) async {
      await _pump(tester, _undo(7));
      await tester.pump();
      expect(_filet(tester), 1);
      await tester.pump(const Duration(seconds: 3));
      expect(_filet(tester), closeTo(0.5, 0.01));
      expect(_dismissed, 0);
      // Visible : 3 px de haut, la moitié de la largeur du bandeau.
      final line = tester.getRect(find.byKey(ForgeKeys.undoFilet));
      final banner = tester.getRect(find.byType(UndoBanner));
      expect(line.height, 3);
      expect(line.bottom, banner.bottom);
      expect(line.left, banner.left);
      expect(line.width, closeTo(banner.width / 2, 1));
      await tester.pump(const Duration(seconds: 3));
      expect(_filet(tester), closeTo(0, 0.01));
      expect(_dismissed, 1);
    });

    testWidgets('the line is in the accent, in light theme too', (
      tester,
    ) async {
      await _pump(tester, _undo(7), brightness: Brightness.light);
      final line = tester.widget<ColoredBox>(
        find.descendant(
          of: find.byKey(ForgeKeys.undoFilet),
          matching: find.byType(ColoredBox),
        ),
      );
      final c = ForgeColors.of(tester.element(find.byType(UndoBanner)));
      expect(line.color, c.pr);
    });

    testWidgets('a new action during the countdown: full line, 6 s again', (
      tester,
    ) async {
      await _pump(tester, _undo(7));
      await tester.pump(const Duration(seconds: 3));
      await _pump(tester, _undo(8));
      await tester.pump();
      await tester.pump();
      expect(_filet(tester), closeTo(1, 0.01));
      await tester.pump(const Duration(seconds: 5));
      expect(_dismissed, 0);
      await tester.pump(const Duration(seconds: 1));
      expect(_dismissed, 1);
    });

    testWidgets('leaving (« Annuler », or the end): frozen, no pointer, '
        'down in 200 ms, then out of the tree', (tester) async {
      await _pump(tester, _undo(7));
      await tester.pump(ms(300));
      await _pump(tester, null);
      expect(find.byType(UndoBanner), findsOneWidget);
      expect(_ignoring(tester), isTrue);
      await tester.pump();
      await tester.pump(ms(100));
      expect(_dy(tester), closeTo(80 * _curve(0.5), 0.5));
      await tester.pump(ms(100));
      await tester.pump();
      expect(find.byType(UndoBanner), findsNothing);
    });

    for (final MapEntry(key: name, value: v) in reducedMotionVariants.entries) {
      testWidgets('moins de mouvement ($name): fade of 100 ms without rising; '
          'the line still lasts 6 s', (tester) async {
        setReducedMotion(
          tester,
          reduceMotion: v.reduce,
          disableAnimations: v.disable,
        );
        await _pump(tester, null);
        await _pump(tester, _undo(7));
        await tester.pump();
        await tester.pump(ms(50));
        expect(_dy(tester), 0);
        expect(_opacity(tester), closeTo(_curve(0.5), 0.02));
        await tester.pump(ms(50));
        expect(_opacity(tester), 1);
        await tester.pump(const Duration(milliseconds: 2900));
        expect(_filet(tester), closeTo(0.5, 0.01));
        await tester.pump(const Duration(seconds: 3));
        expect(_dismissed, 1);
        await _pump(tester, null);
        await tester.pump();
        await tester.pump(ms(100));
        await tester.pump();
        expect(find.byType(UndoBanner), findsNothing);
      });
    }
  });
}
