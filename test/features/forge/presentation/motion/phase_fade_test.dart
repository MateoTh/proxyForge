import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/presentation/motion/phase_motion.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_motion.dart';

import '../../../../support/motion.dart';

/// FT-128 L3, E2 (décision de Matéo) : les traits du fond suivent MA13 —
/// ils s'effacent en 200 ms avec l'écran qui sort, apparaissent de 100 à
/// 300 ms avec l'écran qui entre ; fondu de 100 ms en moins de mouvement.

double _curve(double t) => ForgeMotion.curve.transform(t.clamp(0, 1));

const _strokes = SizedBox(key: Key('strokes'), width: 10, height: 10);

Future<void> _pump(WidgetTester tester, bool shown) => tester.pumpWidget(
  Directionality(
    textDirection: TextDirection.ltr,
    child: PhaseFade(shown: shown, child: _strokes),
  ),
);

double _opacity(WidgetTester tester) =>
    tester.widget<Opacity>(find.byKey(PhaseFade.fadeKey)).opacity;

void main() {
  group('FT-128 E2 — les traits du fond suivent MA13', () {
    testWidgets('first display: as is, no fade', (tester) async {
      await _pump(tester, true);
      expect(_opacity(tester), 1);
      await _pump(tester, false);
      await tester.pump(const Duration(seconds: 1));
      await _pump(tester, false);
      expect(find.byKey(const Key('strokes')), findsNothing);
    });

    testWidgets('hidden: fade out in 200 ms from the start, then out of '
        'the tree', (tester) async {
      await _pump(tester, true);
      await _pump(tester, false);
      expect(_opacity(tester), 1);
      await tester.pump();
      await tester.pump(ms(100));
      expect(_opacity(tester), closeTo(1 - _curve(0.5), 0.02));
      await tester.pump(ms(100));
      await tester.pump();
      expect(find.byKey(const Key('strokes')), findsNothing);
    });

    testWidgets('shown: in the tree at once, fade in from 100 to 300 ms', (
      tester,
    ) async {
      await _pump(tester, false);
      await _pump(tester, true);
      expect(_opacity(tester), 0);
      await tester.pump();
      final values = await sampleAt(
        tester,
        at: [ms(100), ms(200), ms(300)],
        read: () => _opacity(tester),
      );
      expect(values[0], closeTo(0, 0.001));
      expect(values[1], closeTo(_curve(0.5), 0.02));
      expect(values[2], 1);
    });

    for (final MapEntry(key: name, value: v) in reducedMotionVariants.entries) {
      testWidgets('moins de mouvement ($name): fade of 100 ms both ways', (
        tester,
      ) async {
        setReducedMotion(
          tester,
          reduceMotion: v.reduce,
          disableAnimations: v.disable,
        );
        await _pump(tester, false);
        await _pump(tester, true);
        await tester.pump();
        await tester.pump(ms(50));
        expect(_opacity(tester), closeTo(_curve(0.5), 0.02));
        await tester.pump(ms(50));
        expect(_opacity(tester), 1);
        await _pump(tester, false);
        await tester.pump();
        await tester.pump(ms(50));
        expect(_opacity(tester), closeTo(1 - _curve(0.5), 0.02));
        await tester.pump(ms(50));
        await tester.pump();
        expect(find.byKey(const Key('strokes')), findsNothing);
      });
    }
  });
}
