import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/motion/copy_shift.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_motion.dart';

import '../../../../support/motion.dart';

/// FT-128 L1, AC-8 : MA4, la bande d'arts glisse de 14 px dans le sens de
/// la navigation et passe de 0,3 à 1 d'opacité en 250 ms.

double _curve(double t) => ForgeMotion.curve.transform(t.clamp(0, 1));

Future<void> _pump(WidgetTester tester, CopyRef? copy) => tester.pumpWidget(
  Directionality(
    textDirection: TextDirection.ltr,
    child: CopyShift(copy: copy, child: const SizedBox(width: 100, height: 50)),
  ),
);

double _dx(WidgetTester tester) => tester
    .widget<Transform>(find.byKey(ForgeKeys.stripSlide))
    .transform
    .getTranslation()
    .x;

double _opacity(WidgetTester tester) =>
    tester.widget<Opacity>(find.byKey(ForgeKeys.stripFade)).opacity;

void main() {
  group('FT-128 AC-8 — MA4 la bande d\'arts', () {
    testWidgets('next copy: from 14 px on the right, 0.3 → 1, 250 ms', (
      tester,
    ) async {
      await _pump(tester, const CopyRef('OP', 1));
      expect(_dx(tester), 0);
      expect(_opacity(tester), 1);
      await _pump(tester, const CopyRef('OP', 2));
      await tester.pump();
      final k = _curve(0.5);
      await tester.pump(ms(125));
      expect(_dx(tester), closeTo(14 * (1 - k), 0.2));
      expect(_opacity(tester), closeTo(0.3 + 0.7 * k, 0.02));
      await tester.pump(ms(125));
      expect(_dx(tester), 0);
      expect(_opacity(tester), 1);
    });

    testWidgets('previous copy: from the left', (tester) async {
      await _pump(tester, const CopyRef('OP', 2));
      await _pump(tester, const CopyRef('OP', 1));
      await tester.pump();
      await tester.pump(ms(1));
      expect(_dx(tester), lessThan(-13));
    });

    testWidgets('another card, or opening: no slide', (tester) async {
      await _pump(tester, null);
      await _pump(tester, const CopyRef('OP', 0));
      await tester.pump();
      await tester.pump(ms(1));
      expect(_dx(tester), 0);
      await _pump(tester, const CopyRef('SOL', 3));
      await tester.pump();
      await tester.pump(ms(1));
      expect(_dx(tester), 0);
      expect(_opacity(tester), 1);
    });

    for (final MapEntry(key: name, value: v) in reducedMotionVariants.entries) {
      testWidgets('moins de mouvement ($name): fade of 100 ms, no slide', (
        tester,
      ) async {
        setReducedMotion(
          tester,
          reduceMotion: v.reduce,
          disableAnimations: v.disable,
        );
        await _pump(tester, const CopyRef('OP', 1));
        await _pump(tester, const CopyRef('OP', 2));
        await tester.pump();
        await tester.pump(ms(50));
        expect(_dx(tester), 0);
        expect(_opacity(tester), closeTo(0.3 + 0.7 * _curve(0.5), 0.02));
        await tester.pump(ms(50));
        expect(_opacity(tester), 1);
      });
    }
  });
}
