import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/app/app.dart';
import 'package:proxyforge/features/forge/domain/game/game_catalog.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_keys.dart';
import 'package:proxyforge/features/forge/presentation/motion/theme_motion.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_colors.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_motion.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_shadow.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/web/web_strokes.dart';
import 'package:proxyforge/features/forge/presentation/widgets/copied_toast.dart';
import 'package:proxyforge/features/forge/presentation/widgets/game_scope.dart';

import '../../../../support/forge_fakes.dart';
import '../../../../support/game_fakes.dart';
import '../../../../support/motion.dart';
import '../../../../support/orchestrator_fakes.dart';

/// FT-128 L3, AC-16 (MA10) et AC-19 (MA14) : changement de jeu et de thème
/// du système. Un seul fondu de thème (R3) : 250 ms si le jeu change,
/// 200 ms si seule la luminosité change, 250 ms si les deux ; 100 ms en
/// moins de mouvement. Q5 : les couleurs lues pendant le fondu (traits,
/// ombres) ne sautent pas à mi-chemin. MA10 : les traits de l'accueil
/// s'effacent en 300 ms et se redessinent de bas en haut en 300 ms, 200 ms
/// de chevauchement (400 ms en tout).

double _curve(double t) => ForgeMotion.curve.transform(t.clamp(0, 1));

Matcher _near(Color c) => predicate<Color>(
  (x) =>
      (x.r - c.r).abs() < 2e-3 &&
      (x.g - c.g).abs() < 2e-3 &&
      (x.b - c.b).abs() < 2e-3 &&
      (x.a - c.a).abs() < 2e-3,
  'proche de $c',
);

Color _mix(Color a, Color b, double t) => Color.lerp(a, b, t)!;

final _magicLight = ForgeColors.forGame(Brightness.light, GameId.magic);
final _magicDark = ForgeColors.forGame(Brightness.dark, GameId.magic);
final _pokemonLight = ForgeColors.forGame(Brightness.light, GameId.pokemon);
final _pokemonDark = ForgeColors.forGame(Brightness.dark, GameId.pokemon);

void _setBrightness(WidgetTester tester, Brightness b) {
  tester.platformDispatcher.platformBrightnessTestValue = b;
  addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
}

/// L'app desktop (accueil, traits compris) en Magic, à 1280 × 720.
Future<ForgeCubit> _pumpApp(
  WidgetTester tester, {
  Brightness brightness = Brightness.light,
  bool reduce = false,
  bool disable = false,
  Widget? home,
}) async {
  tester.view.physicalSize = const Size(1280, 720);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  _setBrightness(tester, brightness);
  if (reduce || disable) {
    setReducedMotion(tester, reduceMotion: reduce, disableAnimations: disable);
  }
  final h = ForgeHarness();
  final cubit = h.build(
    games: GameCatalog({
      GameId.magic: () => h.magic,
      GameId.pokemon: () => fakeGame(resolver: FakeResolver()),
    }),
  );
  addTearDown(cubit.close);
  await tester.pumpWidget(ProxyforgeApp(cubit: cubit, home: home));
  await cubit.start();
  await tester.pump(const Duration(seconds: 1));
  return cubit;
}

/// Choisit Pokémon. Le Cubit émet tout de suite ; `BlocBuilder` le reçoit
/// au prochain tour de microtâches : une pompe (sans avancer l'horloge) le
/// livre, l'image suivante (t = 0) construit le changement.
Future<void> _select(WidgetTester tester, ForgeCubit cubit) async {
  cubit.selectGame(GameId.pokemon);
  await tester.pump();
}

ForgeColors _colorsAt(WidgetTester tester, Finder at) =>
    ForgeColors.of(tester.element(at.first));

ForgeColors _colors(WidgetTester tester) =>
    _colorsAt(tester, find.byType(ForgePage));

/// Après le geste : une image (t = 0), puis le fondu [from] → [to] doit
/// durer exactement [d], sur la courbe commune.
Future<void> _expectFade(
  WidgetTester tester, {
  required Duration d,
  required ForgeColors from,
  required ForgeColors to,
}) async {
  await tester.pump();
  expect(_colors(tester).pr, _near(from.pr), reason: 't = 0');
  final half = Duration(microseconds: d.inMicroseconds ~/ 2);
  final values = await sampleAt(
    tester,
    at: [half, d - ms(1), d],
    read: () => _colors(tester),
  );
  expect(values[0].pr, _near(_mix(from.pr, to.pr, _curve(.5))), reason: 'mi');
  expect(values[0].bg, _near(_mix(from.bg, to.bg, _curve(.5))));
  expect(
    values[1].pr == to.pr && values[1].bg == to.bg,
    isFalse,
    reason: 'pas encore fini à ${d - ms(1)}',
  );
  expect(values[2].pr, to.pr, reason: 'fini à $d');
  expect(values[2].bg, to.bg);
  expect(values[2].strokes, to.strokes);
  expect(values[2].shadow, to.shadow);
}

/// Couleurs des barres de la zone [zone] (et d'un calque, si [layer]).
List<Color> _barColors(WidgetTester tester, Key zone, {Key? layer}) => tester
    .widgetList<ColoredBox>(
      find.descendant(
        of: find.byKey(layer ?? zone),
        matching: find.byType(ColoredBox),
      ),
    )
    .map((b) => b.color)
    .toList();

StrokeClip _clip(WidgetTester tester, Key layer) =>
    tester.widget<ClipRect>(find.byKey(layer)).clipper! as StrokeClip;

void main() {
  group('Q5 — ForgeColors porte les traits et les ombres', () {
    test('valeurs au repos inchangées : traits pr en sombre, prt en clair', () {
      expect(ForgeColors.dark.strokes, ForgeColors.dark.pr);
      expect(ForgeColors.light.strokes, ForgeColors.light.prt);
      expect(ForgeColors.light.strokes, const Color(0xFFA8480A));
      expect(_pokemonLight.strokes, const Color(0xFF1F55C8));
      expect(_pokemonDark.strokes, const Color(0xFF5AA9FF));
      for (final game in GameId.values) {
        final d = ForgeColors.forGame(Brightness.dark, game);
        final l = ForgeColors.forGame(Brightness.light, game);
        expect(d.strokes, d.pr, reason: game.name);
        expect(l.strokes, l.prt, reason: game.name);
      }
    });

    test('valeurs claires de la maquette = couleurs des jeux de l\'app', () {
      // MA10, thème clair : texte et traits #A8480A → #1F55C8, bouton
      // #FF8C1A → #3B7BFF.
      expect(_magicLight.prt, const Color(0xFFA8480A));
      expect(_magicLight.strokes, const Color(0xFFA8480A));
      expect(_pokemonLight.prt, const Color(0xFF1F55C8));
      expect(_magicLight.pr, const Color(0xFFFF8C1A));
      expect(_pokemonLight.pr, const Color(0xFF3B7BFF));
    });

    test('ombres : mêmes valeurs qu\'avant, lues dans ForgeColors', () {
      expect(ForgeColors.dark.shadow, const Color.fromRGBO(0, 0, 0, .45));
      expect(ForgeColors.light.shadow, const Color.fromRGBO(20, 17, 13, .18));
      expect(ForgeColors.dark.hoverShadow, const Color.fromRGBO(0, 0, 0, .55));
      expect(
        ForgeColors.light.hoverShadow,
        const Color.fromRGBO(20, 17, 13, .18),
      );
      for (final b in Brightness.values) {
        final c = b == Brightness.dark ? ForgeColors.dark : ForgeColors.light;
        expect(ForgeShadow.ofColors(c), ForgeShadow.of(b));
        expect(ForgeShadow.hoverOfColors(c), ForgeShadow.hoverOf(b));
        expect(
          forgeTheme(b, game: GameId.pokemon).extension<ForgeColors>()!.shadow,
          c.shadow,
        );
      }
    });

    test('lerp : traits et ombres se fondent', () {
      final mid = ForgeColors.light.lerp(ForgeColors.dark, .5);
      expect(
        mid.strokes,
        _mix(ForgeColors.light.strokes, ForgeColors.dark.strokes, .5),
      );
      expect(
        mid.shadow,
        _mix(ForgeColors.light.shadow, ForgeColors.dark.shadow, .5),
      );
      expect(
        mid.hoverShadow,
        _mix(ForgeColors.light.hoverShadow, ForgeColors.dark.hoverShadow, .5),
      );
      expect(
        ForgeColors.light.copyWith(strokes: const Color(0xFF000001)).strokes,
        const Color(0xFF000001),
      );
    });
  });

  group('R3 — un seul fondu de thème, durée selon le changement', () {
    test('durationFor : 250 / 200 / 250, 100 en réduit', () {
      expect(
        ThemeFade.durationFor(game: true, brightness: false, reduced: false),
        ms(250),
      );
      expect(
        ThemeFade.durationFor(game: false, brightness: true, reduced: false),
        ms(200),
      );
      expect(
        ThemeFade.durationFor(game: true, brightness: true, reduced: false),
        ms(250),
      );
      for (final (g, b) in [(true, false), (false, true), (true, true)]) {
        expect(
          ThemeFade.durationFor(game: g, brightness: b, reduced: true),
          ms(100),
        );
      }
    });

    testWidgets('MA10 : changement de jeu, 250 ms, courbe commune', (
      tester,
    ) async {
      final cubit = await _pumpApp(tester);
      expect(_colors(tester), _magicLight);
      await _select(tester, cubit);
      // L'état final est dans le Cubit tout de suite.
      expect(cubit.game.id, GameId.pokemon);
      await _expectFade(
        tester,
        d: ms(250),
        from: _magicLight,
        to: _pokemonLight,
      );
    });

    testWidgets('MA14 : clair → sombre, 200 ms', (tester) async {
      await _pumpApp(tester);
      _setBrightness(tester, Brightness.dark);
      await _expectFade(tester, d: ms(200), from: _magicLight, to: _magicDark);
    });

    testWidgets('MA14 : sombre → clair, 200 ms aussi', (tester) async {
      await _pumpApp(tester, brightness: Brightness.dark);
      expect(_colors(tester), _magicDark);
      _setBrightness(tester, Brightness.light);
      await _expectFade(tester, d: ms(200), from: _magicDark, to: _magicLight);
    });

    testWidgets('jeu et luminosité ensemble : 250 ms', (tester) async {
      final cubit = await _pumpApp(tester);
      _setBrightness(tester, Brightness.dark);
      await _select(tester, cubit);
      await _expectFade(
        tester,
        d: ms(250),
        from: _magicLight,
        to: _pokemonDark,
      );
    });

    for (final MapEntry(key: name, value: v) in reducedMotionVariants.entries) {
      testWidgets('réduit ($name) : jeu en 100 ms', (tester) async {
        final cubit = await _pumpApp(
          tester,
          reduce: v.reduce,
          disable: v.disable,
        );
        await _select(tester, cubit);
        await _expectFade(
          tester,
          d: ms(100),
          from: _magicLight,
          to: _pokemonLight,
        );
      });

      testWidgets('réduit ($name) : luminosité en 100 ms', (tester) async {
        await _pumpApp(tester, reduce: v.reduce, disable: v.disable);
        _setBrightness(tester, Brightness.dark);
        await _expectFade(
          tester,
          d: ms(100),
          from: _magicLight,
          to: _magicDark,
        );
      });
    }

    testWidgets('dialogues : même fondu (au-dessus du navigateur)', (
      tester,
    ) async {
      await _pumpApp(tester);
      final context = tester.element(find.byType(ForgePage));
      showDialog<void>(
        context: context,
        builder: (_) => const SizedBox(key: Key('test.dialog')),
      );
      await tester.pump(const Duration(milliseconds: 300));
      _setBrightness(tester, Brightness.dark);
      await tester.pump();
      await tester.pump(ms(100));
      final c = _colorsAt(tester, find.byKey(const Key('test.dialog')));
      expect(c.bg, _near(_mix(_magicLight.bg, _magicDark.bg, _curve(.5))));
    });
  });

  group('Q5 — rien ne saute à mi-fondu (clair → sombre)', () {
    testWidgets('traits de l\'accueil : couleur intermédiaire, sans redessin', (
      tester,
    ) async {
      await _pumpApp(tester);
      expect(_barColors(tester, ForgeKeys.webStrokes).toSet(), {
        _magicLight.strokes,
      });
      _setBrightness(tester, Brightness.dark);
      await tester.pump();
      for (final t in [50, 100, 150]) {
        await tester.pump(ms(50));
        final expected = _mix(
          _magicLight.strokes,
          _magicDark.strokes,
          _curve(t / 200),
        );
        final colors = _barColors(tester, ForgeKeys.webStrokes);
        expect(colors, isNotEmpty);
        for (final c in colors) {
          expect(c, _near(expected), reason: '$t ms');
        }
        // Une luminosité seule ne redessine pas les traits.
        expect(find.byKey(ThemeMotionKeys.strokesOut), findsNothing);
        expect(find.byKey(ThemeMotionKeys.strokesIn), findsNothing);
      }
      await tester.pump(ms(50));
      expect(_barColors(tester, ForgeKeys.webStrokes).toSet(), {
        _magicDark.strokes,
      });
    });

    testWidgets('ombre d\'un élément flottant : intermédiaire à mi-fondu', (
      tester,
    ) async {
      await _pumpApp(
        tester,
        home: const Scaffold(body: Center(child: CopiedToast())),
      );
      Color shadow() =>
          (tester
                      .widget<Container>(find.byKey(ForgeKeys.copiedToast))
                      .decoration!
                  as BoxDecoration)
              .boxShadow!
              .single
              .color;
      expect(shadow(), ForgeColors.light.shadow);
      _setBrightness(tester, Brightness.dark);
      await tester.pump();
      await tester.pump(ms(100));
      final mid = shadow();
      expect(
        mid,
        _near(
          _mix(ForgeColors.light.shadow, ForgeColors.dark.shadow, _curve(.5)),
        ),
      );
      expect(mid, isNot(ForgeColors.light.shadow));
      expect(mid, isNot(ForgeColors.dark.shadow));
      await tester.pump(ms(100));
      expect(shadow(), ForgeColors.dark.shadow);
    });
  });

  group('MA10 — traits de l\'accueil effacés puis redessinés', () {
    testWidgets('desktop : 300 ms d\'effacement, 300 ms de redessin de bas '
        'en haut, 200 ms de chevauchement', (tester) async {
      final cubit = await _pumpApp(tester);
      expect(find.byKey(ThemeMotionKeys.strokesOut), findsNothing);
      await _select(tester, cubit);
      await tester.pump();

      // t = 0 : anciens traits entiers, nouveaux pas encore dessinés.
      expect(find.byKey(ThemeMotionKeys.strokesOut), findsOneWidget);
      expect(find.byKey(ThemeMotionKeys.strokesIn), findsOneWidget);
      expect(_clip(tester, ThemeMotionKeys.strokesOut).bottom, 0);
      expect(_clip(tester, ThemeMotionKeys.strokesOut).top, 0);
      expect(_clip(tester, ThemeMotionKeys.strokesIn).top, 1);
      expect(_clip(tester, ThemeMotionKeys.strokesIn).bottom, 0);
      expect(
        _barColors(
          tester,
          ForgeKeys.webStrokes,
          layer: ThemeMotionKeys.strokesOut,
        ).toSet(),
        {_magicLight.strokes},
      );
      expect(
        _barColors(
          tester,
          ForgeKeys.webStrokes,
          layer: ThemeMotionKeys.strokesIn,
        ).toSet(),
        {_pokemonLight.strokes},
      );
      // Aucune taille ne change : la zone garde sa place.
      final zone = tester.getRect(find.byKey(ForgeKeys.webStrokes));
      expect(tester.getRect(find.byKey(ThemeMotionKeys.strokesOut)), zone);
      expect(tester.getRect(find.byKey(ThemeMotionKeys.strokesIn)), zone);

      final samples = await sampleAt(
        tester,
        at: [ms(50), ms(100), ms(150), ms(300), ms(350), ms(399)],
        read: () => (
          out: find.byKey(ThemeMotionKeys.strokesOut).evaluate().isEmpty
              ? 1.0
              : _clip(tester, ThemeMotionKeys.strokesOut).bottom,
          into: _clip(tester, ThemeMotionKeys.strokesIn).top,
        ),
      );
      // Effacement : le bas disparaît d'abord, 300 ms, courbe commune.
      expect(samples[0].out, closeTo(_curve(50 / 300), 1e-3));
      expect(samples[0].into, closeTo(1, 1e-9));
      expect(samples[1].out, closeTo(_curve(100 / 300), 1e-3));
      expect(samples[1].into, closeTo(1, 1e-9));
      // Redessin de bas en haut, à partir de 100 ms (chevauchement 200 ms).
      expect(samples[2].out, closeTo(_curve(150 / 300), 1e-3));
      expect(samples[2].into, closeTo(1 - _curve(50 / 300), 1e-3));
      expect(samples[3].out, closeTo(1, 1e-3));
      expect(samples[3].into, closeTo(1 - _curve(200 / 300), 1e-3));
      expect(samples[4].into, closeTo(1 - _curve(250 / 300), 1e-3));
      expect(samples[5].into, greaterThan(0));

      // 400 ms : au repos, une seule couche, dans la nouvelle couleur.
      await tester.pump(ms(1));
      expect(find.byKey(ThemeMotionKeys.strokesOut), findsNothing);
      expect(find.byKey(ThemeMotionKeys.strokesIn), findsNothing);
      expect(_barColors(tester, ForgeKeys.webStrokes).toSet(), {
        _pokemonLight.strokes,
      });
      expect(tester.getRect(find.byKey(ForgeKeys.webStrokes)), zone);
    });

    testWidgets('jeu et luminosité ensemble : redessin aussi, dans la '
        'couleur finale', (tester) async {
      final cubit = await _pumpApp(tester);
      _setBrightness(tester, Brightness.dark);
      await _select(tester, cubit);
      await tester.pump();
      expect(find.byKey(ThemeMotionKeys.strokesIn), findsOneWidget);
      expect(
        _barColors(
          tester,
          ForgeKeys.webStrokes,
          layer: ThemeMotionKeys.strokesIn,
        ).toSet(),
        {_pokemonDark.strokes},
      );
      await tester.pump(ms(400));
      expect(find.byKey(ThemeMotionKeys.strokesIn), findsNothing);
      expect(_barColors(tester, ForgeKeys.webStrokes).toSet(), {
        _pokemonDark.strokes,
      });
    });

    for (final MapEntry(key: name, value: v) in reducedMotionVariants.entries) {
      testWidgets('réduit ($name) : couleur en fondu 100 ms, sans redessin', (
        tester,
      ) async {
        final cubit = await _pumpApp(
          tester,
          reduce: v.reduce,
          disable: v.disable,
        );
        await _select(tester, cubit);
        await tester.pump();
        expect(find.byKey(ThemeMotionKeys.strokesOut), findsNothing);
        expect(find.byKey(ThemeMotionKeys.strokesIn), findsNothing);
        await tester.pump(ms(50));
        expect(find.byKey(ThemeMotionKeys.strokesIn), findsNothing);
        for (final c in _barColors(tester, ForgeKeys.webStrokes)) {
          expect(
            c,
            _near(_mix(_magicLight.strokes, _pokemonLight.strokes, _curve(.5))),
          );
        }
        await tester.pump(ms(50));
        expect(_barColors(tester, ForgeKeys.webStrokes).toSet(), {
          _pokemonLight.strokes,
        });
      });
    }

    group('P8 — traits du téléphone : WebStrokes s\'anime seul', () {
      Future<void> pumpPhone(WidgetTester tester, GameId game) =>
          tester.pumpWidget(
            MaterialApp(
              theme: forgeTheme(Brightness.light, game: game),
              themeAnimationStyle: AnimationStyle.noAnimation,
              builder: (context, child) => ThemeFade(
                game: game,
                child: GameScope(
                  game: game,
                  games: const [GameId.magic, GameId.pokemon],
                  onSelect: null,
                  child: child!,
                ),
              ),
              home: const Scaffold(
                body: SizedBox(
                  width: 390,
                  height: 600,
                  child: WebStrokes(
                    bars: WebStrokes.phone,
                    length: 1200,
                    zoneKey: MobileKeys.webStrokes,
                  ),
                ),
              ),
            ),
          );

      testWidgets('même animation que le desktop', (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await pumpPhone(tester, GameId.magic);
        expect(_barColors(tester, MobileKeys.webStrokes).toSet(), {
          _magicLight.strokes,
        });
        await pumpPhone(tester, GameId.pokemon);
        expect(_clip(tester, ThemeMotionKeys.strokesOut).bottom, 0);
        expect(_clip(tester, ThemeMotionKeys.strokesIn).top, 1);
        await tester.pump(ms(150));
        expect(
          _clip(tester, ThemeMotionKeys.strokesOut).bottom,
          closeTo(_curve(.5), 1e-3),
        );
        expect(
          _clip(tester, ThemeMotionKeys.strokesIn).top,
          closeTo(1 - _curve(50 / 300), 1e-3),
        );
        await tester.pump(ms(250));
        expect(find.byKey(ThemeMotionKeys.strokesIn), findsNothing);
        expect(_barColors(tester, MobileKeys.webStrokes).toSet(), {
          _pokemonLight.strokes,
        });
      });

      for (final MapEntry(key: name, value: v)
          in reducedMotionVariants.entries) {
        testWidgets('réduit ($name) : sans redessin', (tester) async {
          setReducedMotion(
            tester,
            reduceMotion: v.reduce,
            disableAnimations: v.disable,
          );
          await pumpPhone(tester, GameId.magic);
          await pumpPhone(tester, GameId.pokemon);
          expect(find.byKey(ThemeMotionKeys.strokesIn), findsNothing);
          await tester.pump(ms(100));
          expect(_barColors(tester, MobileKeys.webStrokes).toSet(), {
            _pokemonLight.strokes,
          });
        });
      }
    });
  });
}
