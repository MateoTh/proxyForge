import 'dart:convert';

import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/engine_status.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/domain/ports/pickers.dart'
    show deckArchiveExtension;
import 'package:proxyforge/features/forge/presentation/deck_transfer_formats.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_keys.dart';
import 'package:proxyforge/features/forge/presentation/mobile/screens/mobile_home_screen.dart';
import 'package:proxyforge/features/forge/presentation/motion/home_motion.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_colors.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_motion.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/forge_buttons.dart';

import '../../../../support/forge_fakes.dart';
import '../../../../support/images.dart';
import '../../../../support/motion.dart';
import '../../../../support/web_home_support.dart';

/// FT-128 L2 : MA7 (analyse de la decklist : compteurs qui roulent, avis
/// qui tremble) et MA9 (dépôt d'un fichier sur la carte decklist).
/// AC-13, AC-15.

double _curve(double t) => ForgeMotion.curve.transform(t.clamp(0, 1));

const _three =
    '4 Lightning Bolt (2ED) 162\n'
    '2 Counterspell (7ED) 67\n'
    '1 Sol Ring (C21) 263';
const _threeLine = '3 lignes, 7 cartes reconnues';

const _withFault =
    '1 Sol Ring (C21) 263\n'
    'SB: 1 Deadly Dispute';

class _TextDrop extends DropItemFile {
  _TextDrop(this._name, this._text) : super('/u/$_name');

  final String _name;
  final String _text;

  @override
  String get name => _name;

  @override
  Future<String> readAsString({Encoding encoding = utf8}) async => _text;

  @override
  Future<Uint8List> readAsBytes() async =>
      Uint8List.fromList(utf8.encode(_text));
}

Future<ForgeCubit> _pumpPage(
  WidgetTester tester, {
  bool isWeb = false,
  bool reduce = false,
  bool disable = false,
}) async {
  tester.view.physicalSize = const Size(1280, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  if (reduce || disable) {
    setReducedMotion(tester, reduceMotion: reduce, disableAnimations: disable);
  }
  final h = ForgeHarness();
  final cubit = h.build();
  addTearDown(cubit.close);
  await cubit.start();
  cubit.setPaper(PaperSize.a4);
  await tester.pumpWidget(
    MaterialApp(
      theme: forgeTheme(Brightness.light),
      home: BlocProvider<ForgeCubit>.value(
        value: cubit,
        child: ForgePage(isWeb: isWeb, thumbnailImage: ThumbLog().call),
      ),
    ),
  );
  await tester.pump(Duration.zero);
  return cubit;
}

/// Le Cubit livre l'état (micro-tâche), puis la première image de
/// l'animation (instant 0).
Future<void> _settleState(WidgetTester tester) async {
  await tester.pump(Duration.zero);
  await tester.pump();
}

Finder get _rolling => find.byType(RollingNumber);

List<RollingNumber> _numbers(WidgetTester tester) =>
    tester.widgetList<RollingNumber>(_rolling).toList();

double _shakeX(WidgetTester tester) => tester
    .widget<Transform>(find.byKey(HomeMotion.shakeSlide))
    .transform
    .getTranslation()
    .x;

double _opacityOf(WidgetTester tester, Key key) {
  final w = tester.widget(find.byKey(key));
  return switch (w) {
    Opacity(:final opacity) => opacity,
    FadeTransition(:final opacity) => opacity.value,
    _ => throw StateError('$w'),
  };
}

DropTarget _target(WidgetTester tester) => tester.widget<DropTarget>(
  find.descendant(
    of: find.byKey(ForgeKeys.webDropTarget),
    matching: find.byType(DropTarget),
  ),
);

DropEventDetails get _at =>
    DropEventDetails(localPosition: Offset.zero, globalPosition: Offset.zero);

void main() {
  group('FT-128 AC-13 — MA7 règles', () {
    test('a paste of several lines or a file rolls; typing never does', () {
      bool rolls(String before, String after, {bool file = false}) =>
          HomeMotion.rollsOnChange(
            before: before,
            after: after,
            fromFile: file,
          );
      expect(rolls('', '1 S'), isFalse, reason: 'frappe');
      expect(rolls('1 Sol Ring', '1 Sol Ring\n'), isFalse, reason: 'Entrée');
      expect(rolls('1 Sol Ring\n', '1 Sol Ring\n4'), isFalse);
      expect(rolls('', _three), isTrue, reason: 'collage');
      expect(rolls('1 Sol Ring', '1 Sol Ring\n2 Opt\n3 Ponder'), isTrue);
      expect(rolls('', '1 Sol Ring', file: true), isTrue, reason: 'fichier');
      expect(rolls(_three, _three, file: true), isFalse, reason: 'inchangé');
      expect(
        rolls(_three, '4 Lightning Bolt (2ED) 162'),
        isFalse,
        reason: 'lignes supprimées : pas un collage',
      );
    });

    test('duration: min(1 s, 400 ms + 20 ms × the largest value) (R7)', () {
      expect(HomeMotion.countDuration(const [3, 7]), ms(540));
      expect(HomeMotion.countDuration(const [0]), ms(400));
      expect(HomeMotion.countDuration(const [12, 30]), ms(1000));
      expect(HomeMotion.countDuration(const [60, 100]), ms(1000));
    });

    test('shake: 300 ms, ±5 px, one oscillation that returns to 0', () {
      final xs = [
        for (final t in [0.0, 0.2, 0.4, 0.6, 0.8, 1.0]) HomeMotion.shakeAt(t),
      ];
      expect(xs, [0, -5, 5, -4, 3, 0]);
      for (var t = 0.0; t <= 1; t += 0.01) {
        expect(HomeMotion.shakeAt(t).abs(), lessThanOrEqualTo(5));
      }
    });
  });

  group('FT-128 AC-13 — MA7 CountRoll', () {
    Future<void> pumpRoll(WidgetTester tester, MotionCue? cue) =>
        tester.pumpWidget(
          MaterialApp(
            home: Material(
              child: Center(
                child: SizedBox(
                  width: 400,
                  child: CountRoll(
                    text: _threeLine,
                    style: const TextStyle(fontSize: 14),
                    cue: cue,
                  ),
                ),
              ),
            ),
          ),
        );

    testWidgets('digits roll from 0 in 540 ms, words final at once', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpRoll(tester, MotionCue());
      // Texte final et lisible dès la première image.
      expect(find.text(_threeLine), findsOneWidget);
      expect(find.bySemanticsLabel(_threeLine), findsOneWidget);
      await tester.pump();
      expect(_numbers(tester).map((n) => n.value), [0, 0]);

      await tester.pump(ms(270));
      final k = _curve(0.5);
      final n = _numbers(tester);
      expect(n[0].value, closeTo(3 * k, 0.01));
      expect(n[1].value, closeTo(7 * k, 0.01));
      // Translation verticale : la bande des chiffres monte de la partie
      // décimale.
      final strip = tester.widget<Transform>(
        find.descendant(
          of: find.byWidget(n[1]),
          matching: find.byKey(HomeMotion.rollStrip),
        ),
      );
      final v = n[1].value;
      expect(
        strip.transform.getTranslation().y,
        closeTo(-(v - v.floor()) * n[1].height, 0.01),
      );
      expect(find.text(_threeLine), findsOneWidget);

      await tester.pump(ms(270));
      expect(_rolling, findsNothing, reason: 'au repos à 540 ms');
      expect(find.text(_threeLine), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('no cue: no roll', (tester) async {
      await pumpRoll(tester, null);
      await tester.pump();
      await tester.pump(ms(10));
      expect(_rolling, findsNothing);
      expect(find.text(_threeLine), findsOneWidget);
    });

    for (final MapEntry(key: name, value: v) in reducedMotionVariants.entries) {
      testWidgets('moins de mouvement ($name): value at once, 100 ms fade', (
        tester,
      ) async {
        setReducedMotion(
          tester,
          reduceMotion: v.reduce,
          disableAnimations: v.disable,
        );
        await pumpRoll(tester, MotionCue());
        await tester.pump();
        expect(_rolling, findsNothing);
        expect(find.text(_threeLine), findsOneWidget);
        await tester.pump(ms(50));
        expect(
          _opacityOf(tester, HomeMotion.countFade),
          closeTo(_curve(0.5), 0.02),
        );
        await tester.pump(ms(50));
        // Au repos : le texte d'avant, sans fondu.
        expect(find.byKey(HomeMotion.countFade), findsNothing);
        expect(find.text(_threeLine), findsOneWidget);
      });
    }
  });

  group('FT-128 AC-13 — MA7 accueil desktop', () {
    testWidgets('a paste rolls the counters; Forger is active at once', (
      tester,
    ) async {
      final cubit = await _pumpPage(tester);
      cubit.pasteText(_three);
      await _settleState(tester);
      expect(find.text(_threeLine), findsOneWidget);
      expect(
        tester
            .widget<ForgePrimaryButton>(find.byKey(ForgeKeys.forgeButton))
            .onPressed,
        isNotNull,
      );
      expect(_numbers(tester), hasLength(2));
      await tester.pump(ms(540));
      expect(_rolling, findsNothing);
    });

    testWidgets('typing never rolls', (tester) async {
      final cubit = await _pumpPage(tester);
      for (final t in ['1', '1 ', '1 S', '1 So']) {
        cubit.pasteText(t);
        await _settleState(tester);
        expect(_rolling, findsNothing);
      }
      cubit.pasteText(_three);
      await _settleState(tester);
      await tester.pump(ms(600));
      cubit.pasteText('${_three}x');
      await _settleState(tester);
      expect(_rolling, findsNothing);
    });

    testWidgets('a file rolls, even of one line', (tester) async {
      final cubit = await _pumpPage(tester);
      cubit.loadFile(name: 'deck.txt', text: '4 Lightning Bolt (2ED) 162');
      await _settleState(tester);
      expect(_numbers(tester), hasLength(2));
    });

    testWidgets('web: « Essayer un exemple » does not roll', (tester) async {
      await _pumpPage(tester, isWeb: true);
      // Le geste du bouton (sous le pli sans les polices embarquées).
      tester
          .widget<ForgeSecondaryButton>(find.byKey(ForgeKeys.webTryExample))
          .onPressed!();
      await _settleState(tester);
      await tester.pump(ms(10));
      expect(_rolling, findsNothing);
      expect(find.byKey(ForgeKeys.webExampleStrip), findsOneWidget);
    });

    testWidgets('a new faulty line shakes the notice once', (tester) async {
      final cubit = await _pumpPage(tester);
      cubit.pasteText(_withFault);
      await _settleState(tester);
      expect(find.byKey(ForgeKeys.decklistNotice), findsOneWidget);
      final xs = await sampleAt(
        tester,
        at: [ms(0), ms(60), ms(120), ms(180), ms(240), ms(300)],
        read: () => _shakeX(tester),
      );
      expect(xs[0], closeTo(0, 0.01));
      expect(xs[1], closeTo(-5, 0.01));
      expect(xs[2], closeTo(5, 0.01));
      expect(xs[3], closeTo(-4, 0.01));
      expect(xs[4], closeTo(3, 0.01));
      expect(xs[5], closeTo(0, 0.01));
      await tester.pump(ms(30));
      expect(_shakeX(tester), 0);

      // Une frappe sans nouvelle ligne fautive : pas de tremblement.
      cubit.pasteText('${_withFault}x');
      await _settleState(tester);
      await tester.pump(ms(60));
      expect(_shakeX(tester), 0);

      // Une seconde ligne fautive : il tremble de nouveau.
      cubit.pasteText('${_withFault}x\nSB: 2 Opt');
      await _settleState(tester);
      await tester.pump(ms(60));
      expect(_shakeX(tester), closeTo(-5, 0.01));
    });

    testWidgets('normal motion: no left rule on the notice', (tester) async {
      final cubit = await _pumpPage(tester);
      cubit.pasteText(_withFault);
      await _settleState(tester);
      expect(find.byKey(HomeMotion.shakeRule), findsNothing);
    });

    for (final MapEntry(key: name, value: v) in reducedMotionVariants.entries) {
      testWidgets('moins de mouvement ($name): no shake, 2 px wa rule', (
        tester,
      ) async {
        final cubit = await _pumpPage(
          tester,
          reduce: v.reduce,
          disable: v.disable,
        );
        cubit.pasteText(_withFault);
        await _settleState(tester);
        for (final t in [60, 60, 60]) {
          await tester.pump(ms(t));
          expect(_shakeX(tester), 0);
        }
        final rule = find.byKey(HomeMotion.shakeRule);
        expect(rule, findsOneWidget);
        final painter =
            tester.widget<CustomPaint>(rule).foregroundPainter!
                as NoticeRulePainter;
        final c = ForgeColors.of(tester.element(rule));
        expect(painter.color, c.wa);
        expect(NoticeRulePainter.width, 2);
        // Aucune taille de repos ne change.
        expect(
          tester.getSize(rule),
          tester.getSize(find.byKey(ForgeKeys.decklistNotice)),
        );
        expect(_rolling, findsNothing);
      });
    }
  });

  group('FT-128 AC-13 — MA7 téléphone', () {
    const idle = ForgeState(
      settings: ForgeSettings(outputDir: '/docs', skipUpscale: true),
      engine: EngineUnavailable(),
    );

    Future<void> pumpPhone(WidgetTester tester, String text) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: forgeTheme(Brightness.light),
          home: Material(
            child: MobileHomeScreen(
              state: idle.copyWith(
                input: text.isEmpty ? const NoDecklist() : PastedDecklist(text),
              ),
              thumbnailImage: fakeThumbnail,
              onText: (_) {},
              onForge: () {},
              onSettings: () {},
              onRetry: () {},
              onPreview: () {},
            ),
          ),
        ),
      );
    }

    testWidgets('paste rolls, a new faulty line shakes once', (tester) async {
      await pumpPhone(tester, '');
      await pumpPhone(tester, _withFault);
      expect(find.byKey(MobileKeys.unrecognizedLine), findsOneWidget);
      expect(_numbers(tester), hasLength(2));
      await tester.pump();
      await tester.pump(ms(60));
      expect(_shakeX(tester), closeTo(-5, 0.01));
      await tester.pump(ms(240));
      expect(_shakeX(tester), closeTo(0, 0.01));
      // Frappe : ni roulement ni tremblement.
      await tester.pump(ms(1000));
      await pumpPhone(tester, '${_withFault}x');
      await tester.pump();
      await tester.pump(ms(60));
      expect(_rolling, findsNothing);
      expect(_shakeX(tester), 0);
    });

    for (final MapEntry(key: name, value: v) in reducedMotionVariants.entries) {
      testWidgets('moins de mouvement ($name): rule, no shake', (tester) async {
        setReducedMotion(
          tester,
          reduceMotion: v.reduce,
          disableAnimations: v.disable,
        );
        await pumpPhone(tester, '');
        await pumpPhone(tester, _withFault);
        await tester.pump();
        await tester.pump(ms(60));
        expect(_shakeX(tester), 0);
        expect(find.byKey(HomeMotion.shakeRule), findsOneWidget);
      });
    }
  });

  group('FT-128 AC-15 — MA9 dépôt d\'un fichier', () {
    double contour(WidgetTester tester) =>
        _opacityOf(tester, HomeMotion.dropContour);

    testWidgets('accent contour breathes 0.6 s each way while hovering', (
      tester,
    ) async {
      await _pumpPage(tester);
      final idleTickers = tester.binding.transientCallbackCount;
      expect(find.byKey(ForgeKeys.importDropHover), findsNothing);

      _target(tester).onDragEntered!(_at);
      await tester.pump();
      // Copy de l'app gardée (P12).
      expect(find.text(dropHoverTitle), findsOneWidget);
      final border = tester.widget<DecoratedBox>(
        find.descendant(
          of: find.byKey(HomeMotion.dropContour),
          matching: find.byType(DecoratedBox),
        ),
      );
      final c = ForgeColors.of(
        tester.element(find.byKey(HomeMotion.dropContour)),
      );
      final box = border.decoration as BoxDecoration;
      expect((box.border! as Border).top.color, c.pr, reason: 'Q4 : accent');
      expect((box.border! as Border).top.width, 2);

      double ease(double t) => Curves.easeInOut.transform(t);
      final xs = await sampleAt(
        tester,
        at: [ms(0), ms(300), ms(600), ms(900), ms(1200), ms(1500)],
        read: () => contour(tester),
      );
      expect(xs[0], closeTo(0.3, 0.01));
      expect(xs[1], closeTo(0.3 + 0.7 * ease(0.5), 0.01));
      expect(xs[2], closeTo(1, 0.01));
      expect(xs[3], closeTo(0.3 + 0.7 * ease(0.5), 0.01));
      expect(xs[4], closeTo(0.3, 0.01));
      expect(xs[5], closeTo(0.3 + 0.7 * ease(0.5), 0.01));

      _target(tester).onDragExited!(_at);
      await tester.pump();
      expect(find.byKey(ForgeKeys.importDropHover), findsNothing);
      await tester.pump(ms(16));
      expect(
        tester.binding.transientCallbackCount,
        idleTickers,
        reason: 'la respiration ne survit pas au survol',
      );
    });

    testWidgets('dropping a text file: its text fades in over 200 ms (P4)', (
      tester,
    ) async {
      final cubit = await _pumpPage(tester);
      final target = _target(tester);
      target.onDragEntered!(_at);
      await tester.pump();
      target.onDragDone!(
        DropDoneDetails(
          files: [_TextDrop('deck.txt', _three)],
          localPosition: Offset.zero,
          globalPosition: Offset.zero,
        ),
      );
      await _settleState(tester);
      expect(cubit.state.input.text, _three, reason: 'action jamais retardée');
      expect(find.byKey(ForgeKeys.importDropHover), findsNothing);
      expect(_opacityOf(tester, HomeMotion.fieldFade), 0);
      await tester.pump(ms(100));
      expect(
        _opacityOf(tester, HomeMotion.fieldFade),
        closeTo(_curve(0.5), 0.02),
      );
      await tester.pump(ms(100));
      expect(_opacityOf(tester, HomeMotion.fieldFade), 1);
    });

    testWidgets('a deck .zip: no text appearance', (tester) async {
      final cubit = await _pumpPage(tester);
      expect(cubit.state.deckTransfer, isTrue);
      _target(tester).onDragDone!(
        DropDoneDetails(
          files: [_TextDrop('deck.$deckArchiveExtension', 'PK')],
          localPosition: Offset.zero,
          globalPosition: Offset.zero,
        ),
      );
      await _settleState(tester);
      await tester.pump(ms(50));
      expect(_opacityOf(tester, HomeMotion.fieldFade), 1);
    });

    for (final MapEntry(key: name, value: v) in reducedMotionVariants.entries) {
      testWidgets('moins de mouvement ($name): fixed contour, 100 ms fades', (
        tester,
      ) async {
        final cubit = await _pumpPage(
          tester,
          reduce: v.reduce,
          disable: v.disable,
        );
        final target = _target(tester);
        target.onDragEntered!(_at);
        await tester.pump();
        expect(_opacityOf(tester, HomeMotion.dropFade), 0);
        await tester.pump(ms(50));
        expect(
          _opacityOf(tester, HomeMotion.dropFade),
          closeTo(_curve(0.5), 0.02),
        );
        expect(contour(tester), 1);
        await tester.pump(ms(50));
        expect(_opacityOf(tester, HomeMotion.dropFade), 1);
        for (final t in [300, 300, 300]) {
          await tester.pump(ms(t));
          expect(contour(tester), 1, reason: 'pas de respiration');
        }

        target.onDragExited!(_at);
        await tester.pump();
        await tester.pump(ms(50));
        expect(
          _opacityOf(tester, HomeMotion.dropFade),
          closeTo(1 - _curve(0.5), 0.02),
        );
        await tester.pump(ms(50));
        await tester.pump();
        expect(find.byKey(ForgeKeys.importDropHover), findsNothing);

        // Texte déposé : fondu de 100 ms.
        target.onDragDone!(
          DropDoneDetails(
            files: [_TextDrop('deck.txt', _three)],
            localPosition: Offset.zero,
            globalPosition: Offset.zero,
          ),
        );
        await _settleState(tester);
        expect(cubit.state.input.text, _three);
        await tester.pump(ms(50));
        expect(
          _opacityOf(tester, HomeMotion.fieldFade),
          closeTo(_curve(0.5), 0.02),
        );
        await tester.pump(ms(50));
        expect(_opacityOf(tester, HomeMotion.fieldFade), 1);
      });
    }
  });
}
