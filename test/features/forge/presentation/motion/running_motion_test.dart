import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/mobile/screens/mobile_running_screen.dart';
import 'package:proxyforge/features/forge/presentation/motion/running_motion.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_motion.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/running_view.dart';

import '../../../../support/forge_fakes.dart';
import '../../../../support/images.dart';
import '../../../../support/motion.dart';

/// FT-128 L2, AC-11 : MA5, l'écran En cours. Chaque vignette apparaît quand
/// son image arrive (200 ms, opacité 0 → 1, échelle 0,94 → 1) ; les images
/// arrivées ensemble apparaissent ensemble ; P1 : une vignette grisée qui
/// devient prête passe de 0,38 à 1 sans échelle ; P2 : la barre glisse au
/// sein d'une étape (200 ms), saute au changement d'étape ; réduit : fondu
/// de 100 ms sans échelle, barre inchangée.

double _curve(double t) => ForgeMotion.curve.transform(t.clamp(0, 1));

const _idle = ForgeState(
  settings: ForgeSettings(outputDir: '/out', model: 'upscayl-standard-4x'),
  engine: readyEngine,
  cache: sampleCache,
);

StepProgress _step(ForgeStep step, StepStatus status) =>
    StepProgress(step: step, status: status);

/// Téléchargement de [count] images, dont [downloaded] arrivées.
ForgeState _download(int downloaded, {int count = 6, double? fraction}) =>
    _idle.copyWith(
      phase: ForgePhase.running,
      input: const FileDecklist(name: 'deck.txt', text: '…'),
      steps: [
        _step(ForgeStep.parse, StepStatus.done),
        _step(ForgeStep.resolve, StepStatus.done),
        _step(ForgeStep.download, StepStatus.active),
        _step(ForgeStep.upscale, StepStatus.todo),
        _step(ForgeStep.pdf, StepStatus.todo),
      ],
      run: RunProgress(
        images: [
          for (var i = 0; i < count; i++)
            RunImage(
              name: 'Carte $i',
              path: i < downloaded ? '/cache/$i.png' : null,
            ),
        ],
        done: downloaded,
        total: count,
        fraction: fraction ?? downloaded / count,
        imageCount: count,
      ),
    );

/// Upscale de 6 images téléchargées, dont [ready] prêtes.
ForgeState _upscale(int ready, {double? fraction}) => _idle.copyWith(
  phase: ForgePhase.running,
  input: const FileDecklist(name: 'deck.txt', text: '…'),
  steps: [
    _step(ForgeStep.parse, StepStatus.done),
    _step(ForgeStep.resolve, StepStatus.done),
    _step(ForgeStep.download, StepStatus.done),
    _step(ForgeStep.upscale, StepStatus.active),
    _step(ForgeStep.pdf, StepStatus.todo),
  ],
  run: RunProgress(
    images: [
      for (var i = 0; i < 6; i++)
        RunImage(name: 'Carte $i', path: '/cache/$i.png', ready: i < ready),
    ],
    done: ready,
    total: 6,
    fraction: fraction ?? ready / 6,
    imageCount: 6,
  ),
);

enum _Screen { desktop, phone }

Future<void> _pump(WidgetTester tester, _Screen screen, ForgeState state) {
  tester.view.physicalSize = screen == _Screen.desktop
      ? const Size(1280, 720)
      : const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  return tester.pumpWidget(
    MaterialApp(
      theme: forgeTheme(Brightness.dark),
      home: Scaffold(
        body: switch (screen) {
          _Screen.desktop => RunningView(
            state: state,
            thumbnailImage: fakeThumbnail,
            onCancel: () {},
          ),
          _Screen.phone => MobileRunningScreen(
            state: state,
            thumbnailImage: fakeThumbnail,
            onCancel: () {},
          ),
        },
      ),
    ),
  );
}

double _opacity(WidgetTester tester, int i) =>
    tester.widget<Opacity>(find.byKey(RunningMotionKeys.tileFade(i))).opacity;

double _scale(WidgetTester tester, int i) => tester
    .widget<Transform>(find.byKey(RunningMotionKeys.tileScale(i)))
    .transform
    .entry(0, 0);

double? _bar(WidgetTester tester) =>
    tester.widget<LinearProgressIndicator>(find.byKey(ForgeKeys.runBar)).value;

void main() {
  for (final screen in _Screen.values) {
    group('FT-128 AC-11 — MA5 ${screen.name}', () {
      testWidgets('first display: tiles already there, no animation', (
        tester,
      ) async {
        await _pump(tester, screen, _download(2));
        for (final i in [0, 1, 2]) {
          expect(_opacity(tester, i), 1, reason: '$i');
          expect(_scale(tester, i), 1, reason: '$i');
        }
      });

      testWidgets('images arriving together appear together: 200 ms, '
          '0 → 1, 0.94 → 1', (tester) async {
        await _pump(tester, screen, _download(2));
        await _pump(tester, screen, _download(4));
        // État final dans l'arbre dès la première image ; les deux images
        // arrivées partent ensemble, les autres ne bougent pas.
        for (final i in [2, 3]) {
          expect(_opacity(tester, i), 0, reason: '$i');
          expect(_scale(tester, i), closeTo(0.94, 1e-9), reason: '$i');
        }
        expect(_opacity(tester, 1), 1);
        await tester.pump();
        final k = _curve(0.5);
        await tester.pump(ms(100));
        for (final i in [2, 3]) {
          expect(_opacity(tester, i), closeTo(k, 0.02), reason: '$i');
          expect(_scale(tester, i), closeTo(0.94 + 0.06 * k, 0.002));
        }
        expect(_opacity(tester, 1), 1);
        expect(_opacity(tester, 4), 1, reason: 'pas encore là : tireté');
        await tester.pump(ms(100));
        for (final i in [2, 3]) {
          expect(_opacity(tester, i), 1, reason: '$i');
          expect(_scale(tester, i), 1, reason: '$i');
        }
      });

      testWidgets('P1: a dimmed tile becoming ready fades 0.38 → 1 in '
          '200 ms, without scale', (tester) async {
        await _pump(tester, screen, _upscale(1));
        await _pump(tester, screen, _upscale(2));
        expect(_opacity(tester, 1), closeTo(0.38, 1e-9));
        expect(_scale(tester, 1), 1);
        await tester.pump();
        await tester.pump(ms(100));
        expect(_opacity(tester, 1), closeTo(0.38 + 0.62 * _curve(0.5), 0.02));
        expect(_scale(tester, 1), 1);
        await tester.pump(ms(100));
        expect(_opacity(tester, 1), 1);
        expect(_opacity(tester, 0), 1);
      });

      testWidgets('P2: the bar glides within a step (200 ms)', (tester) async {
        await _pump(tester, screen, _download(1, fraction: 0.2));
        expect(_bar(tester), closeTo(0.2, 1e-9));
        await _pump(tester, screen, _download(3, fraction: 0.6));
        expect(_bar(tester), closeTo(0.2, 1e-9));
        await tester.pump();
        await tester.pump(ms(100));
        expect(_bar(tester), closeTo(0.2 + 0.4 * _curve(0.5), 0.005));
        await tester.pump(ms(100));
        expect(_bar(tester), closeTo(0.6, 1e-9));
      });

      testWidgets('P2: no transition on a step change, null or reset', (
        tester,
      ) async {
        await _pump(tester, screen, _download(6, fraction: 1));
        // Étape suivante : l'upscale repart de ce qui est prêt.
        await _pump(tester, screen, _upscale(2, fraction: 0.3));
        expect(_bar(tester), closeTo(0.3, 1e-9));
        // Indéterminée : tout de suite.
        await _pump(
          tester,
          screen,
          _upscale(2).copyWith(run: _upscale(2).run.copyWith(fraction: null)),
        );
        expect(_bar(tester), isNull);
        // Remise à 0 : tout de suite.
        await _pump(tester, screen, _upscale(2, fraction: 0.5));
        await _pump(tester, screen, _upscale(2, fraction: 0));
        expect(_bar(tester), 0);
      });

      for (final MapEntry(key: name, value: v)
          in reducedMotionVariants.entries) {
        testWidgets('moins de mouvement ($name): fade of 100 ms, no scale', (
          tester,
        ) async {
          setReducedMotion(
            tester,
            reduceMotion: v.reduce,
            disableAnimations: v.disable,
          );
          await _pump(tester, screen, _download(2));
          await _pump(tester, screen, _download(3));
          expect(_opacity(tester, 2), 0);
          expect(_scale(tester, 2), 1);
          await tester.pump();
          await tester.pump(ms(50));
          expect(_opacity(tester, 2), closeTo(_curve(0.5), 0.02));
          expect(_scale(tester, 2), 1);
          await tester.pump(ms(50));
          expect(_opacity(tester, 2), 1);
        });

        testWidgets('moins de mouvement ($name): P1 in 100 ms', (tester) async {
          setReducedMotion(
            tester,
            reduceMotion: v.reduce,
            disableAnimations: v.disable,
          );
          await _pump(tester, screen, _upscale(1));
          await _pump(tester, screen, _upscale(2));
          expect(_opacity(tester, 1), closeTo(0.38, 1e-9));
          await tester.pump();
          await tester.pump(ms(50));
          expect(_opacity(tester, 1), closeTo(0.38 + 0.62 * _curve(0.5), 0.02));
          await tester.pump(ms(50));
          expect(_opacity(tester, 1), 1);
        });

        testWidgets('moins de mouvement ($name): the bar still glides in '
            '200 ms (information)', (tester) async {
          setReducedMotion(
            tester,
            reduceMotion: v.reduce,
            disableAnimations: v.disable,
          );
          await _pump(tester, screen, _download(1, fraction: 0.2));
          await _pump(tester, screen, _download(3, fraction: 0.6));
          await tester.pump();
          await tester.pump(ms(100));
          expect(_bar(tester), closeTo(0.2 + 0.4 * _curve(0.5), 0.005));
          await tester.pump(ms(100));
          expect(_bar(tester), closeTo(0.6, 1e-9));
        });
      }
    });
  }
}
