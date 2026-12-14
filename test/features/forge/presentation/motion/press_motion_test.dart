import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/presentation/mobile/widgets/mobile_buttons.dart';
import 'package:proxyforge/features/forge/presentation/motion/press_motion.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_colors.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_motion.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/forge_buttons.dart';

import '../../../../support/motion.dart';

/// FT-128 L3, AC-17 : MA12, le bouton principal s'enfonce au clic —
/// échelle 1 → 0,96 en 80 ms à l'appui, retour 200 ms amorti sans
/// dépassement ; le clic n'est jamais retardé ; désactivé : rien ; moins de
/// mouvement : pas d'échelle, le bouton s'éclaircit le temps de l'appui
/// (fondu 100 ms). Desktop (souris) et téléphone (doigt), à l'identique.

double _curve(double t) => ForgeMotion.curve.transform(t.clamp(0, 1));

/// Échelle attendue pour une profondeur d'enfoncement [depth] (0 → 1).
double _scaleAt(double depth) => 1 - (1 - ForgeMotion.buttonScale) * depth;

typedef _Build = Widget Function(VoidCallback? onPressed);

/// Les boutons principaux de R12, avec le type de pointeur de leur
/// plateforme.
final _buttons = <String, ({_Build build, PointerDeviceKind kind})>{
  'desktop': (
    build: (f) => ForgePrimaryButton(label: 'Forger', onPressed: f),
    kind: PointerDeviceKind.mouse,
  ),
  'desktop .screen': (
    build: (f) => ForgePrimaryButton.screen(label: 'Forger', onPressed: f),
    kind: PointerDeviceKind.mouse,
  ),
  'téléphone': (
    build: (f) => MobilePrimaryButton(label: 'Forger', onPressed: f),
    kind: PointerDeviceKind.touch,
  ),
};

Future<void> _pump(WidgetTester tester, Widget button) async {
  tester.view.physicalSize = const Size(800, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: forgeTheme(Brightness.dark),
      home: Scaffold(body: Center(child: button)),
    ),
  );
}

double _scale(WidgetTester tester) => tester
    .widget<Transform>(find.byKey(PressMotionKeys.scale))
    .transform
    .storage[0];

Color? _fill(WidgetTester tester) => tester
    .widget<Material>(
      find
          .ancestor(of: find.text('Forger'), matching: find.byType(Material))
          .first,
    )
    .color;

ForgeColors _colors() => forgeTheme(Brightness.dark).extension<ForgeColors>()!;

Future<TestGesture> _down(WidgetTester tester, PointerDeviceKind kind) async {
  final gesture = await tester.startGesture(
    tester.getCenter(find.text('Forger')),
    kind: kind,
  );
  // Première image : le contrôleur fixe son instant de départ.
  await tester.pump();
  return gesture;
}

void main() {
  test('la courbe commune ne dépasse jamais 1 (pas de rebond)', () {
    for (var i = 0; i <= 1000; i++) {
      final v = ForgeMotion.curve.transform(i / 1000);
      expect(v, inInclusiveRange(0, 1), reason: 't = ${i / 1000}');
    }
  });

  for (final MapEntry(key: name, value: b) in _buttons.entries) {
    group('MA12 $name', () {
      testWidgets('appui : 1 → 0,96 en 80 ms (courbe commune), taille de mise '
          'en page inchangée', (tester) async {
        await _pump(tester, b.build(() {}));
        expect(_scale(tester), 1);
        final size = tester.getSize(find.byType(FilledButton));
        final gesture = await _down(tester, b.kind);
        final scales = await sampleAt(
          tester,
          at: [ms(40), ms(80)],
          read: () => _scale(tester),
        );
        expect(scales[0], moreOrLessEquals(_scaleAt(_curve(.5))));
        expect(scales[1], moreOrLessEquals(ForgeMotion.buttonScale));
        // Échelle seulement : la taille posée ne bouge pas.
        expect(tester.getSize(find.byType(FilledButton)), size);
        await tester.pump(ms(200));
        expect(_scale(tester), moreOrLessEquals(ForgeMotion.buttonScale));
        await gesture.up();
        await tester.pump(ms(300));
      });

      testWidgets('relâchement : retour à 1 en 200 ms, amorti, jamais au-delà '
          'de 1', (tester) async {
        await _pump(tester, b.build(() {}));
        final gesture = await _down(tester, b.kind);
        await tester.pump(ms(120));
        await gesture.up();
        await tester.pump();
        final scales = await sampleAt(
          tester,
          at: [ms(100), ms(200)],
          read: () => _scale(tester),
        );
        expect(
          scales[0],
          moreOrLessEquals(_scaleAt(1 - _curve(.5))),
          reason: 'à mi-retour',
        );
        expect(scales[1], moreOrLessEquals(1));
        await tester.pump(ms(100));
        expect(_scale(tester), 1, reason: 'au repos après le retour');
      });

      testWidgets('jamais au-delà de 1 ni en deçà de 0,96, image par image', (
        tester,
      ) async {
        await _pump(tester, b.build(() {}));
        final seen = <double>[];
        final gesture = await _down(tester, b.kind);
        for (var i = 0; i < 10; i++) {
          await tester.pump(ms(16));
          seen.add(_scale(tester));
        }
        await gesture.up();
        for (var i = 0; i < 20; i++) {
          await tester.pump(ms(16));
          seen.add(_scale(tester));
        }
        for (final s in seen) {
          expect(s, lessThanOrEqualTo(1));
          expect(s, greaterThanOrEqualTo(ForgeMotion.buttonScale - 1e-9));
        }
        expect(seen.last, moreOrLessEquals(1));
      });

      testWidgets('appui très court : l\'enfoncement va jusqu\'à 0,96 puis '
          'revient en 200 ms', (tester) async {
        await _pump(tester, b.build(() {}));
        final gesture = await _down(tester, b.kind);
        await tester.pump(ms(30));
        await gesture.up();
        await tester.pump(ms(50));
        expect(_scale(tester), moreOrLessEquals(ForgeMotion.buttonScale));
        await tester.pump();
        await tester.pump(ms(100));
        expect(_scale(tester), moreOrLessEquals(_scaleAt(1 - _curve(.5))));
        await tester.pump(ms(100));
        expect(_scale(tester), moreOrLessEquals(1));
      });

      testWidgets('onPressed : une fois, au relâchement, tout de suite', (
        tester,
      ) async {
        var taps = 0;
        await _pump(tester, b.build(() => taps++));
        final gesture = await _down(tester, b.kind);
        await tester.pump(ms(80));
        expect(taps, 0, reason: 'rien à l\'appui');
        await gesture.up();
        expect(taps, 1, reason: 'au relâchement, sans attendre une image');
        await tester.pump(ms(300));
        expect(taps, 1);
      });

      testWidgets('appui annulé : retour à 1 en 200 ms, sans clic', (
        tester,
      ) async {
        var taps = 0;
        await _pump(tester, b.build(() => taps++));
        final gesture = await _down(tester, b.kind);
        await tester.pump(ms(100));
        expect(_scale(tester), moreOrLessEquals(ForgeMotion.buttonScale));
        await gesture.cancel();
        await tester.pump();
        await tester.pump(ms(200));
        expect(_scale(tester), moreOrLessEquals(1));
        expect(taps, 0);
      });

      testWidgets('désactivé : ni échelle ni éclaircissement', (tester) async {
        await _pump(tester, b.build(null));
        final fill = _fill(tester);
        final gesture = await _down(tester, b.kind);
        for (final t in [40, 80, 120]) {
          await tester.pump(ms(40));
          expect(_scale(tester), 1, reason: '$t ms');
          expect(_fill(tester), fill, reason: '$t ms');
        }
        await gesture.up();
        await tester.pump(ms(200));
        expect(_scale(tester), 1);
      });

      testWidgets('mouvement normal : la couleur ne change pas', (
        tester,
      ) async {
        await _pump(tester, b.build(() {}));
        final gesture = await _down(tester, b.kind);
        await tester.pump(ms(80));
        expect(_fill(tester), _colors().pr);
        await gesture.up();
        await tester.pump(ms(200));
      });

      for (final MapEntry(key: flag, value: v)
          in reducedMotionVariants.entries) {
        testWidgets('moins de mouvement ($flag) : pas d\'échelle, '
            's\'éclaircit en 100 ms à l\'appui, revient en 100 ms', (
          tester,
        ) async {
          setReducedMotion(
            tester,
            reduceMotion: v.reduce,
            disableAnimations: v.disable,
          );
          var taps = 0;
          await _pump(tester, b.build(() => taps++));
          final c = _colors();
          expect(_fill(tester), c.pr);
          final light = Color.lerp(c.pr, c.paper, PressMotion.lightness)!;
          final gesture = await _down(tester, b.kind);
          final down = await sampleAt(
            tester,
            at: [ms(50), ms(100)],
            read: () => (_scale(tester), _fill(tester)!),
          );
          expect(down[0].$1, 1);
          expect(down[1].$1, 1);
          expect(
            down[0].$2,
            Color.lerp(c.pr, c.paper, PressMotion.lightness * _curve(.5)),
          );
          expect(down[1].$2, light);
          expect(
            light.computeLuminance(),
            greaterThan(c.pr.computeLuminance()),
            reason: 'le bouton s\'éclaircit',
          );
          await tester.pump(ms(200));
          expect(_fill(tester), light, reason: 'tant que l\'appui dure');
          // Rien n'assombrit l'éclaircissement : ni voile d'appui ni encre
          // (vu sur les vidéos de L3, le bouton s'assombrissait).
          final style = tester
              .widget<ButtonStyleButton>(
                find.byWidgetPredicate((w) => w is ButtonStyleButton),
              )
              .style!;
          expect(style.overlayColor!.resolve({WidgetState.pressed})!.a, 0);
          expect(style.splashFactory, NoSplash.splashFactory);
          await gesture.up();
          expect(taps, 1, reason: 'clic tout de suite');
          await tester.pump();
          final up = await sampleAt(
            tester,
            at: [ms(50), ms(100)],
            read: () => (_scale(tester), _fill(tester)!),
          );
          expect(up[0].$1, 1);
          expect(
            up[0].$2,
            Color.lerp(c.pr, c.paper, PressMotion.lightness * (1 - _curve(.5))),
          );
          expect(up[1].$1, 1);
          expect(up[1].$2, c.pr);
        });

        testWidgets('moins de mouvement ($flag) : appui très court, '
            'l\'éclaircissement va jusqu\'au bout puis revient', (
          tester,
        ) async {
          setReducedMotion(
            tester,
            reduceMotion: v.reduce,
            disableAnimations: v.disable,
          );
          await _pump(tester, b.build(() {}));
          final c = _colors();
          final gesture = await _down(tester, b.kind);
          await tester.pump(ms(20));
          await gesture.up();
          await tester.pump(ms(80));
          expect(
            _fill(tester),
            Color.lerp(c.pr, c.paper, PressMotion.lightness),
          );
          await tester.pump();
          await tester.pump(ms(100));
          expect(_fill(tester), c.pr);
          expect(_scale(tester), 1);
        });
      }
    });
  }
}
