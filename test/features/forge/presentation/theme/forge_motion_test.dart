import 'package:flutter/animation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_motion.dart';

import '../../../../support/motion.dart';

/// FT-128 L0 : le socle des micro-animations (`refs/micro-animations/`).
void main() {
  group('FT-128 AC-1 — courbe et durées', () {
    test('the common curve is cubic-bezier(.2, .8, .2, 1)', () {
      const curve = ForgeMotion.curve;
      expect(curve, isA<Cubic>());
      final cubic = curve as Cubic;
      expect([cubic.a, cubic.b, cubic.c, cubic.d], [0.2, 0.8, 0.2, 1.0]);
    });

    test('the curve never overshoots and never goes back (no bounce)', () {
      var previous = 0.0;
      for (var i = 0; i <= 1000; i++) {
        final v = ForgeMotion.curve.transform(i / 1000);
        expect(v, inInclusiveRange(0.0, 1.0));
        expect(v, greaterThanOrEqualTo(previous - 1e-9));
        previous = v;
      }
      expect(ForgeMotion.curve.transform(1), 1.0);
    });

    test('durations are those of the .md (one per line)', () {
      // MA1
      expect(ForgeMotion.artFade, ms(150));
      expect(ForgeMotion.waveStep, ms(60));
      expect(ForgeMotion.waveCap, ms(600));
      // MA2
      expect(ForgeMotion.panel, ms(200));
      expect(ForgeMotion.sheet, ms(250));
      expect(ForgeMotion.panelOutlineLead, ms(50));
      // MA3
      expect(ForgeMotion.categoryTiles, ms(100));
      expect(ForgeMotion.categoryWidth, ms(200));
      expect(ForgeMotion.categoryTitle, ms(100));
      // MA4
      expect(ForgeMotion.copyLift, ms(200));
      expect(ForgeMotion.copyLiftDistance, 10);
      expect(ForgeMotion.strip, ms(250));
      expect(ForgeMotion.stripOffset, 14);
      expect(ForgeMotion.stripOpacityFrom, 0.3);
      // MA5
      expect(ForgeMotion.runTile, ms(200));
      expect(ForgeMotion.runTileScaleFrom, 0.94);
      // MA6
      expect(ForgeMotion.doneSheet, ms(250));
      expect(ForgeMotion.doneCascade, ms(120));
      expect(ForgeMotion.doneCheck, ms(350));
      expect(ForgeMotion.doneButtons, ms(250));
      // MA7
      expect(ForgeMotion.counterMax, const Duration(seconds: 1));
      expect(ForgeMotion.shake, ms(300));
      expect(ForgeMotion.shakeAmplitude, 5);
      // MA8
      expect(ForgeMotion.toast, ms(200));
      expect(ForgeMotion.undoCountdown, const Duration(seconds: 6));
      // MA9
      expect(ForgeMotion.breathe, ms(600));
      expect(ForgeMotion.dropText, ms(200));
      // MA10
      expect(ForgeMotion.gameColors, ms(250));
      expect(ForgeMotion.strokesOut, ms(300));
      expect(ForgeMotion.strokesIn, ms(300));
      expect(ForgeMotion.strokesOverlap, ms(200));
      // MA11
      expect(ForgeMotion.hover, ms(150));
      expect(ForgeMotion.hoverLift, 3);
      expect(ForgeMotion.pressOpacity, 0.85);
      expect(ForgeMotion.pressIn, ms(100));
      expect(ForgeMotion.pressOut, ms(150));
      // MA12
      expect(ForgeMotion.buttonScale, 0.96);
      expect(ForgeMotion.buttonDown, ms(80));
      expect(ForgeMotion.buttonUp, ms(200));
      // MA13
      expect(ForgeMotion.stepOffset, 16);
      expect(ForgeMotion.stepOut, ms(200));
      expect(ForgeMotion.stepIn, ms(200));
      expect(ForgeMotion.stepInDelay, ms(100));
      // MA14
      expect(ForgeMotion.theme, ms(200));
      // Moins de mouvement
      expect(ForgeMotion.reduced, ms(100));
    });

    test('every normal duration stays between 50 ms and 1 s, except the '
        'countdown and the breathing (loops and information)', () {
      for (final d in ForgeMotion.all) {
        expect(d, inInclusiveRange(ms(50), const Duration(seconds: 1)));
      }
    });
  });

  group('FT-128 AC-2 — moins de mouvement', () {
    test('reduced if either Flutter flag or the system flag is set', () {
      bool r({
        bool reduce = false,
        bool disable = false,
        bool system = false,
      }) => ForgeMotion.reducedFrom(
        FakeAccessibilityFeatures(
          reduceMotion: reduce,
          disableAnimations: disable,
        ),
        system: system,
      );
      expect(r(), isFalse);
      expect(r(reduce: true), isTrue);
      expect(r(disable: true), isTrue);
      expect(r(system: true), isTrue);
    });

    testWidgets('MotionScope wins over MediaQuery', (tester) async {
      late BuildContext inner;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(),
          child: MotionScope(
            reduced: true,
            child: Builder(
              builder: (context) {
                inner = context;
                return const SizedBox();
              },
            ),
          ),
        ),
      );
      expect(ForgeMotion.reducedOf(inner), isTrue);
    });

    for (final MapEntry(key: name, value: v) in reducedMotionVariants.entries) {
      testWidgets('without MotionScope, falls back on MediaQuery ($name)', (
        tester,
      ) async {
        setReducedMotion(
          tester,
          reduceMotion: v.reduce,
          disableAnimations: v.disable,
        );
        late BuildContext inner;
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) {
                inner = context;
                return const SizedBox();
              },
            ),
          ),
        );
        expect(ForgeMotion.reducedOf(inner), isTrue);
      });
    }

    testWidgets('no scope, no MediaQuery: normal motion, no error', (
      tester,
    ) async {
      late BuildContext inner;
      await tester.pumpWidget(
        Builder(
          builder: (context) {
            inner = context;
            return const SizedBox();
          },
        ),
      );
      expect(ForgeMotion.reducedOf(inner), isFalse);
    });

    testWidgets('a change of the system flag is seen at once', (tester) async {
      late BuildContext inner;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              inner = context;
              return const SizedBox();
            },
          ),
        ),
      );
      expect(ForgeMotion.reducedOf(inner), isFalse);
      setReducedMotion(tester, reduceMotion: true);
      await tester.pump();
      expect(ForgeMotion.reducedOf(inner), isTrue);
    });
  });

  group('FT-128 AC-4 — durées réelles sous disableAnimations (R1)', () {
    testWidgets('a ForgeMotion controller keeps its whole duration', (
      tester,
    ) async {
      setReducedMotion(tester, disableAnimations: true);
      await tester.pumpWidget(const SizedBox());
      final controller = ForgeMotion.controller(
        vsync: tester,
        duration: ms(100),
      );
      addTearDown(controller.dispose);
      controller.forward();
      await tester.pump();
      await tester.pump(ms(50));
      expect(controller.value, closeTo(0.5, 0.02));
      await tester.pump(ms(50));
      expect(controller.value, 1.0);
    });

    testWidgets('a 6 s countdown lasts 6 s under disableAnimations', (
      tester,
    ) async {
      setReducedMotion(tester, disableAnimations: true);
      await tester.pumpWidget(const SizedBox());
      final controller = ForgeMotion.controller(
        vsync: tester,
        duration: ForgeMotion.undoCountdown,
      );
      addTearDown(controller.dispose);
      controller.forward();
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));
      expect(controller.value, closeTo(0.5, 0.01));
      expect(controller.isAnimating, isTrue);
    });

    test('the fade duration is the reduced one when reduced', () {
      expect(ForgeMotion.pick(ms(150), reduced: false), ms(150));
      expect(ForgeMotion.pick(ms(150), reduced: true), ms(100));
      // Une durée normale déjà plus courte reste la sienne (« au plus »).
      expect(ForgeMotion.pick(ms(80), reduced: true), ms(80));
    });
  });
}
