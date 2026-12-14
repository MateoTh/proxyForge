import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_keys.dart';
import 'package:proxyforge/features/forge/presentation/mobile/widgets/mobile_footer.dart';
import 'package:proxyforge/features/forge/presentation/mobile/widgets/mobile_top_bar.dart';
import 'package:proxyforge/features/forge/presentation/motion/phase_motion.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_motion.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/web/web_app_bar.dart';

import '../../../../support/forge_fakes.dart';
import '../../../../support/motion.dart';

/// FT-128 L3, AC-18 : MA13, changement d'étape. En avant (P6), l'écran
/// sortant part de 16 px vers la gauche en s'effaçant (200 ms) et l'entrant
/// vient de 16 px à droite en apparaissant (200 ms, décalé de 100 ms) ; en
/// arrière, l'inverse. La barre du haut et le pied ne bougent pas : seul le
/// corps glisse (P15). L'écran sortant est figé, sans pointeur, hors de la
/// sémantique et des `find` usuels (R4). Moins de mouvement : fondu
/// enchaîné de 100 ms, sans glissement (R1 : les deux drapeaux).

class _MockForgeCubit extends MockCubit<ForgeState> implements ForgeCubit {
  @override
  Future<Map<String, Uri>> firstPrintings(Set<String> names) async => const {};
}

double _curve(double t) => ForgeMotion.curve.transform(t.clamp(0, 1));

const _deck = '1 Sol Ring (C21) 263';

const _idle = ForgeState(
  settings: ForgeSettings(outputDir: '/out'),
  engine: readyEngine,
  cache: sampleCache,
  input: PastedDecklist(_deck),
);

final _running = _idle.copyWith(
  phase: ForgePhase.running,
  summary: const RunSummary(lineCount: 1, cardCount: 1),
  steps: const [
    StepProgress(step: ForgeStep.parse, status: StepStatus.done),
    StepProgress(step: ForgeStep.resolve, status: StepStatus.done),
    StepProgress(
      step: ForgeStep.download,
      status: StepStatus.active,
      detail: '0 / 1 images',
      fraction: 0,
    ),
    StepProgress(step: ForgeStep.upscale, status: StepStatus.todo),
    StepProgress(step: ForgeStep.pdf, status: StepStatus.todo),
  ],
);

final _preview = _idle.copyWith(
  phase: ForgePhase.preview,
  preview: const PreviewState(summary: RunSummary(lineCount: 1, cardCount: 1)),
);

final _done = _idle.copyWith(
  phase: ForgePhase.done,
  summary: const RunSummary(lineCount: 1, cardCount: 1),
  outcome: const ForgeOutcome(
    pdfs: [
      PdfOutcome(
        path: '/out/deck.pdf',
        pageCount: 1,
        bytes: 1000000,
        paper: 'A4',
        duplexPages: 0,
      ),
    ],
  ),
);

/// La page et le flux d'états qu'on pousse à la main.
class _Page {
  _Page(this.cubit, this.states);

  final _MockForgeCubit cubit;
  final StreamController<ForgeState> states;
}

Future<_Page> _pump(
  WidgetTester tester,
  ForgeState state, {
  required bool phone,
}) async {
  tester.view.physicalSize = phone
      ? const Size(402, 874)
      : const Size(1280, 720);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cubit = _MockForgeCubit();
  final states = StreamController<ForgeState>();
  addTearDown(states.close);
  whenListen(cubit, states.stream, initialState: state);
  when(cubit.forge).thenAnswer((_) async {});
  when(cubit.cancel).thenAnswer((_) async {});
  await tester.pumpWidget(
    MaterialApp(
      theme: forgeTheme(Brightness.dark),
      themeAnimationDuration: Duration.zero,
      home: BlocProvider<ForgeCubit>.value(
        value: cubit,
        child: phone ? const MobileForgePage() : const ForgePage(),
      ),
    ),
  );
  return _Page(cubit, states);
}

/// Passe à [state] : l'image du changement, puis celle où l'animation
/// part (t = 0).
Future<void> _go(WidgetTester tester, _Page page, ForgeState state) async {
  page.states.add(state);
  await tester.pump();
  await tester.pump();
}

Finder _layer({required bool exiting}) => find.byWidgetPredicate(
  (w) => w is PhaseLayer && w.exiting == exiting,
  skipOffstage: false,
);

Finder _in(Finder layer, Finder matching) =>
    find.descendant(of: layer, matching: matching, skipOffstage: false);

double _opacity(WidgetTester tester, {required bool exiting}) => tester
    .widget<Opacity>(
      _in(
        _layer(exiting: exiting),
        find.byKey(PhaseMotion.fadeKey, skipOffstage: false),
      ),
    )
    .opacity;

double _dx(WidgetTester tester, {required bool exiting}) => tester
    .widget<Transform>(
      _in(
        _layer(exiting: exiting),
        find.byKey(PhaseMotion.slideKey, skipOffstage: false),
      ),
    )
    .transform
    .getTranslation()
    .x;

/// Une valeur de l'écran sortant (`null` : il n'est plus là) et une de
/// l'entrant.
typedef _Sample = ({
  double? outOpacity,
  double? outDx,
  double inOpacity,
  double inDx,
});

_Sample _sample(WidgetTester tester) {
  final gone = _layer(exiting: true).evaluate().isEmpty;
  return (
    outOpacity: gone ? null : _opacity(tester, exiting: true),
    outDx: gone ? null : _dx(tester, exiting: true),
    inOpacity: _opacity(tester, exiting: false),
    inDx: _dx(tester, exiting: false),
  );
}

/// Les instants clés en mouvement normal, [sign] : 1 en avant (le sortant
/// part vers la gauche), −1 en arrière.
Future<void> _expectSlide(WidgetTester tester, {required double sign}) async {
  final samples = await sampleAt(
    tester,
    at: [ms(0), ms(100), ms(200), ms(300)],
    read: () => _sample(tester),
  );
  final half = _curve(0.5);
  // t = 0 : le sortant en place et plein, l'entrant à 16 px et transparent.
  expect(samples[0].outOpacity, 1);
  expect(samples[0].outDx, 0);
  expect(samples[0].inOpacity, 0);
  expect(samples[0].inDx, closeTo(sign * 16, 0.01));
  // t = 100 : le sortant à mi-course, l'entrant n'est pas encore parti.
  expect(samples[1].outOpacity, closeTo(1 - half, 0.02));
  expect(samples[1].outDx, closeTo(-sign * 16 * half, 0.2));
  expect(samples[1].inOpacity, closeTo(0, 0.01));
  expect(samples[1].inDx, closeTo(sign * 16, 0.2));
  // t = 200 : le sortant est parti (effacé, 16 px), l'entrant à mi-course.
  expect(samples[2].outOpacity, closeTo(0, 0.01));
  expect(samples[2].outDx, closeTo(-sign * 16, 0.2));
  expect(samples[2].inOpacity, closeTo(half, 0.02));
  expect(samples[2].inDx, closeTo(sign * 16 * (1 - half), 0.2));
  // t = 300 : le sortant a quitté l'arbre, l'entrant est en place.
  expect(samples[3].outOpacity, isNull);
  expect(samples[3].inOpacity, 1);
  expect(samples[3].inDx, 0);
}

/// Fondu enchaîné de 100 ms, sans glissement.
Future<void> _expectCrossFade(WidgetTester tester) async {
  final samples = await sampleAt(
    tester,
    at: [ms(0), ms(50), ms(100)],
    read: () => _sample(tester),
  );
  final half = _curve(0.5);
  expect(samples[0].outOpacity, 1);
  expect(samples[0].inOpacity, 0);
  expect(samples[1].outOpacity, closeTo(1 - half, 0.02));
  expect(samples[1].inOpacity, closeTo(half, 0.02));
  for (final s in samples.take(2)) {
    expect(s.outDx, 0);
    expect(s.inDx, 0);
  }
  expect(samples[2].outOpacity, isNull);
  expect(samples[2].inOpacity, 1);
  expect(samples[2].inDx, 0);
}

bool _ignored(WidgetTester tester, Finder target) => tester
    .widgetList<IgnorePointer>(
      find.ancestor(
        of: target,
        matching: find.byType(IgnorePointer, skipOffstage: false),
      ),
    )
    .any((w) => w.ignoring);

bool _semanticsExcluded(WidgetTester tester, Finder target) => tester
    .widgetList<ExcludeSemantics>(
      find.ancestor(
        of: target,
        matching: find.byType(ExcludeSemantics, skipOffstage: false),
      ),
    )
    .any((w) => w.excluding);

void main() {
  group('FT-128 AC-18 — MA13 desktop', () {
    testWidgets('forward (Accueil → En cours): out to the left in 200 ms, '
        'in from the right in 200 ms after 100 ms', (tester) async {
      final page = await _pump(tester, _idle, phone: false);
      await _go(tester, page, _running);
      await _expectSlide(tester, sign: 1);
    });

    testWidgets('forward (Accueil → Aperçu, Aperçu → En cours), backward '
        '(Retour, Annuler, Nouvelle decklist): P6 direction', (tester) async {
      final page = await _pump(tester, _idle, phone: false);
      for (final (state, sign) in [
        (_preview, 1.0), // Accueil → Aperçu
        (_running, 1.0), // Aperçu → En cours
        (_idle, -1.0), // Annuler
        (_preview, 1.0),
        (_idle, -1.0), // Retour
        (_running, 1.0),
        (_done, 1.0), // En cours → Terminé
        (_idle, -1.0), // Nouvelle decklist
      ]) {
        await _go(tester, page, state);
        expect(_dx(tester, exiting: false), closeTo(sign * 16, 0.01));
        await tester.pump(ms(100));
        final out = _dx(tester, exiting: true);
        expect(out.sign, -sign, reason: '$state');
        await tester.pump(ms(250));
        expect(_layer(exiting: true), findsNothing);
      }
    });

    testWidgets('backward (Aperçu → Retour): out to the right, in from the '
        'left; the outgoing Aperçu is frozen (no preview re-read)', (
      tester,
    ) async {
      final page = await _pump(tester, _preview, phone: false);
      await _go(tester, page, _idle);
      expect(tester.takeException(), isNull);
      expect(
        _in(
          _layer(exiting: true),
          find.byKey(ForgeKeys.previewBar, skipOffstage: false),
        ),
        findsOneWidget,
      );
      await _expectSlide(tester, sign: -1);
    });

    testWidgets('the bar never moves nor fades; on the Aperçu, the footer '
        'stays in place while the body slides', (tester) async {
      final page = await _pump(tester, _idle, phone: false);
      final bar = tester.getRect(find.byType(WebAppBar));
      await _go(tester, page, _preview);
      final forge = find.byKey(ForgeKeys.forgeButton);
      final rest = <Rect>[];
      for (var i = 0; i < 4; i++) {
        expect(tester.getRect(find.byType(WebAppBar)), bar);
        expect(
          find.ancestor(
            of: find.byType(WebAppBar),
            matching: _layer(exiting: false),
          ),
          findsNothing,
        );
        rest.add(tester.getRect(forge));
        await tester.pump(ms(100));
      }
      // Le pied (bouton « Forger » de l'Aperçu) ne glisse pas…
      expect(rest.toSet(), hasLength(1));
      // … alors que le corps, si.
      await _go(tester, page, _idle);
      await _go(tester, page, _preview);
      expect(_dx(tester, exiting: false), closeTo(16, 0.01));
    });

    testWidgets('the outgoing screen is frozen, ignores the pointer and is '
        'out of the usual finders and of semantics', (tester) async {
      final page = await _pump(tester, _idle, phone: false);
      await _go(tester, page, _running);
      final outForge = _in(
        _layer(exiting: true),
        find.byKey(ForgeKeys.forgeButton, skipOffstage: false),
      );
      expect(outForge, findsOneWidget);
      expect(find.byKey(ForgeKeys.forgeButton), findsNothing);
      expect(find.text(_deck), findsNothing);
      expect(_ignored(tester, outForge), isTrue);
      expect(_semanticsExcluded(tester, outForge), isTrue);
      // L'entrant : actif et lisible dès la première image.
      final cancel = find.byKey(ForgeKeys.cancelButton);
      expect(cancel, findsOneWidget);
      expect(_ignored(tester, cancel), isFalse);
      expect(_semanticsExcluded(tester, cancel), isFalse);
      await tester.tap(cancel);
      verify(page.cubit.cancel).called(1);
      // Figé : un nouvel état n'atteint pas l'écran sortant.
      page.states.add(_running.copyWith(input: const PastedDecklist('x')));
      await tester.pump();
      expect(outForge, findsOneWidget);
    });

    testWidgets('a second « Forger » during the transition forges nothing '
        'more', (tester) async {
      final page = await _pump(tester, _idle, phone: false);
      final forge = find.byKey(ForgeKeys.forgeButton);
      // Sous le pli à 720 : la page défile jusqu'au bouton.
      await tester.ensureVisible(forge);
      await tester.pump();
      final at = tester.getCenter(forge);
      await tester.tap(forge);
      verify(page.cubit.forge).called(1);
      await _go(tester, page, _running);
      for (final t in [0, 50, 100, 150]) {
        await tester.pump(ms(t == 0 ? 0 : 50));
        await tester.tapAt(at);
      }
      verifyNever(page.cubit.forge);
    });

    for (final MapEntry(key: name, value: flags)
        in reducedMotionVariants.entries) {
      testWidgets('reduced motion ($name): 100 ms cross-fade, no slide', (
        tester,
      ) async {
        setReducedMotion(
          tester,
          reduceMotion: flags.reduce,
          disableAnimations: flags.disable,
        );
        final page = await _pump(tester, _idle, phone: false);
        await _go(tester, page, _running);
        await _expectCrossFade(tester);
      });
    }
  });

  group('FT-128 AC-18 — MA13 téléphone (P15)', () {
    testWidgets('forward (Forger): out to the left, in from the right', (
      tester,
    ) async {
      final page = await _pump(tester, _idle, phone: true);
      await tester.tap(find.byKey(MobileKeys.forgeButton));
      verify(page.cubit.forge).called(1);
      await _go(tester, page, _running);
      await _expectSlide(tester, sign: 1);
    });

    testWidgets('backward (Nouvelle decklist): out to the right, in from '
        'the left', (tester) async {
      final page = await _pump(tester, _done, phone: true);
      await _go(tester, page, _idle);
      await _expectSlide(tester, sign: -1);
    });

    testWidgets('backward (Retour of the Aperçu): frozen, no preview '
        're-read', (tester) async {
      final page = await _pump(tester, _preview, phone: true);
      await _go(tester, page, _idle);
      expect(tester.takeException(), isNull);
      await _expectSlide(tester, sign: -1);
    });

    testWidgets('top bar and footer stay in place; only the body slides', (
      tester,
    ) async {
      final page = await _pump(tester, _idle, phone: true);
      await _go(tester, page, _running);
      Finder of(Type type, {required bool exiting}) =>
          _in(_layer(exiting: exiting), find.byType(type, skipOffstage: false));
      final inBar = of(MobileTopBar, exiting: false);
      final outBar = of(MobileTopBar, exiting: true);
      final inFoot = of(MobileFooter, exiting: false);
      // Le corps, lui, glisse.
      expect(_dx(tester, exiting: false), closeTo(16, 0.01));
      for (var i = 0; i < 3; i++) {
        expect(tester.getRect(inBar).left, 0);
        expect(tester.getRect(outBar).left, 0);
        expect(tester.getRect(inFoot).left, 0);
        await tester.pump(ms(100));
      }
    });

    testWidgets('the outgoing screen ignores the pointer: a second '
        '« Forger » forges nothing more', (tester) async {
      final page = await _pump(tester, _idle, phone: true);
      final forge = find.byKey(MobileKeys.forgeButton);
      final at = tester.getCenter(forge);
      await tester.tap(forge);
      verify(page.cubit.forge).called(1);
      await _go(tester, page, _running);
      final outForge = _in(
        _layer(exiting: true),
        find.byKey(MobileKeys.forgeButton, skipOffstage: false),
      );
      expect(outForge, findsOneWidget);
      expect(find.byKey(MobileKeys.forgeButton), findsNothing);
      expect(_ignored(tester, outForge), isTrue);
      expect(_semanticsExcluded(tester, outForge), isTrue);
      await tester.tapAt(at, kind: PointerDeviceKind.touch);
      await tester.pump(ms(100));
      await tester.tapAt(at, kind: PointerDeviceKind.touch);
      verifyNever(page.cubit.forge);
      // L'entrant répond pendant la transition.
      await tester.tap(find.byKey(MobileKeys.cancelButton));
      verify(page.cubit.cancel).called(1);
    });

    for (final MapEntry(key: name, value: flags)
        in reducedMotionVariants.entries) {
      testWidgets('reduced motion ($name): 100 ms cross-fade, no slide', (
        tester,
      ) async {
        setReducedMotion(
          tester,
          reduceMotion: flags.reduce,
          disableAnimations: flags.disable,
        );
        final page = await _pump(tester, _idle, phone: true);
        await _go(tester, page, _running);
        await _expectCrossFade(tester);
      });
    }
  });
}
