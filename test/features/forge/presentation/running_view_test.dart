import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/pipeline/forge_event.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/formats.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_formats.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_colors.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/running_view.dart';

import '../../../support/forge_fakes.dart';
import '../../../support/web_home_support.dart';

/// FT-096 : écran En cours desktop (`refs/maquette/forge-2-desktop-flux`,
/// `#encours`, E3 et E4).

class _MockCubit extends MockCubit<ForgeState> implements ForgeCubit {
  // FT-105, FT-107 : la planche de l'accueil demande ses premières
  // impressions ; le cubit simulé n'en trouve aucune.
  @override
  Future<Map<String, Uri>> firstPrintings(Set<String> names) async => const {};
}

const _idle = ForgeState(
  settings: ForgeSettings(outputDir: '/out', model: 'upscayl-standard-4x'),
  engine: readyEngine,
  cache: sampleCache,
);

StepProgress _step(
  ForgeStep step,
  StepStatus status, [
  String detail = '',
  double? fraction,
]) => StepProgress(
  step: step,
  status: status,
  detail: detail,
  fraction: fraction,
);

List<RunImage> _images(int count, {int downloaded = 0, int ready = 0}) => [
  for (var i = 0; i < count; i++)
    RunImage(
      name: 'Carte ${i + 1}',
      path: i < downloaded ? '/cache/$i.png' : null,
      ready: i < ready,
    ),
];

/// E3 : téléchargement, 11 images sur 19, 7 du cache, 1 carte introuvable.
final _e3 = _idle.copyWith(
  phase: ForgePhase.running,
  input: const FileDecklist(name: 'deck-test.txt', text: '…'),
  summary: const RunSummary(lineCount: 19, cardCount: 23),
  warnings: const ForgeWarnings(
    notFound: [NotFoundCard(name: 'Tibalt, Cosmic Impostor')],
  ),
  steps: [
    _step(ForgeStep.parse, StepStatus.done, '19 lignes, 23 cartes'),
    _step(ForgeStep.resolve, StepStatus.done, '19 cartes uniques, lot 1/1'),
    _step(
      ForgeStep.download,
      StepStatus.active,
      '11 / 19 images (7 depuis le cache)',
      11 / 19,
    ),
    _step(ForgeStep.upscale, StepStatus.todo),
    _step(ForgeStep.pdf, StepStatus.todo),
  ],
  run: RunProgress(
    images: _images(19, downloaded: 11),
    done: 11,
    total: 19,
    fraction: 11 / 19,
    found: 18,
    cacheHits: 7,
    imageCount: 19,
  ),
);

/// E4 : upscale, 6 images prêtes sur 19.
final _e4 = _e3.copyWith(
  steps: [
    _e3.steps[0],
    _e3.steps[1],
    _step(
      ForgeStep.download,
      StepStatus.done,
      '19 / 19 images (7 depuis le cache)',
    ),
    _step(
      ForgeStep.upscale,
      StepStatus.active,
      'upscayl-standard-4x, ×2 · 7 / 19',
      0,
    ),
    _step(ForgeStep.pdf, StepStatus.todo),
  ],
  run: RunProgress(
    images: _images(19, downloaded: 19, ready: 6),
    done: 6,
    total: 19,
    fraction: 6 / 19,
    found: 18,
    cacheHits: 7,
    imageCount: 19,
  ),
);

StepProgress _row(ForgeState s, ForgeStep step) =>
    s.steps.firstWhere((p) => p.step == step);

Future<_MockCubit> _pump(
  WidgetTester tester,
  ForgeState state, {
  Size size = const Size(960, 680),
  bool isWeb = false,
  Brightness brightness = Brightness.dark,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cubit = _MockCubit();
  whenListen(cubit, const Stream<ForgeState>.empty(), initialState: state);
  when(cubit.cancel).thenAnswer((_) async {});
  await tester.pumpWidget(
    MaterialApp(
      theme: forgeTheme(brightness),
      home: BlocProvider<ForgeCubit>.value(
        value: cubit,
        child: ForgePage(thumbnailImage: ThumbLog().call, isWeb: isWeb),
      ),
    ),
  );
  await tester.pump();
  return cubit;
}

List<RunTileLook> _looks(WidgetTester tester) => [
  for (final t in tester.widgetList<RunTileView>(find.byType(RunTileView)))
    t.tile.look,
];

void main() {
  setUpAll(loadBundledFonts);

  group('FT-096 AC-1 — titre de l\'étape 1', () {
    test('AC-1 - « Lecture de la decklist » sur desktop, web et mobile', () {
      expect(stepTitle(ForgeStep.parse), 'Lecture de la decklist');
      expect(mobileStepTitle(ForgeStep.parse), 'Lecture de la decklist');
    });

    test('AC-1 - « Parsing » n\'est plus un texte de l\'application', () {
      final offenders = [
        for (final f in Directory('lib').listSync(recursive: true))
          if (f is File && f.path.endsWith('.dart'))
            for (final line in f.readAsLinesSync())
              if (RegExp(r'''['"][^'"]*Parsing[^'"]*['"]''').hasMatch(line))
                '${f.path}: ${line.trim()}',
      ];
      expect(offenders, isEmpty);
    });
  });

  group('FT-096 AC-4 — compteur (fonction pure)', () {
    test('AC-4 - Téléchargement : « 11 / 19 » images', () {
      expect(runCounter(_e3), (value: '11 / 19', unit: 'images'));
    });

    test('AC-4 - Upscale : « 6 / 19 » images', () {
      expect(runCounter(_e4), (value: '6 / 19', unit: 'images'));
    });

    test('AC-4 - Decklist lue, pas encore d\'images : « 23 » cartes', () {
      final s = _e3.copyWith(run: const RunProgress());
      expect(runCounter(s), (value: '23', unit: 'cartes'));
    });

    test('AC-4 - Avant la lecture : rien', () {
      final s = _e3.copyWith(run: const RunProgress(), summary: null);
      expect(runCounter(s), isNull);
    });
  });

  group('FT-096 AC-5 — détail des étapes (fonction pure)', () {
    test('AC-5 - E3 : les cinq détails de la maquette', () {
      expect(
        [for (final s in _e3.steps) runStepDetail(s, _e3)],
        [
          '19 lignes, 23 cartes',
          '18 trouvées, 1 introuvable',
          '7 depuis le cache',
          '×2',
          '',
        ],
      );
    });

    test('AC-5 - E4 : téléchargement fait, upscale en cours', () {
      expect(
        [for (final s in _e4.steps) runStepDetail(s, _e4)],
        [
          '19 lignes, 23 cartes',
          '18 trouvées, 1 introuvable',
          '19 / 19 images',
          '×2',
          '',
        ],
      );
    });

    test('AC-5 - Résolution : accords, sans introuvable', () {
      expect(resolvedDetail(19, 0), '19 trouvées');
      expect(resolvedDetail(1, 0), '1 trouvée');
      expect(resolvedDetail(18, 2), '18 trouvées, 2 introuvables');
      expect(resolvedDetail(1, 1), '1 trouvée, 1 introuvable');
    });

    test('AC-5 - Résolution en cours : détail inchangé', () {
      final step = _step(
        ForgeStep.resolve,
        StepStatus.active,
        '83 cartes uniques, lot 1/2',
      );
      expect(runStepDetail(step, _e3), '83 cartes uniques, lot 1/2');
    });

    test('AC-5 - Téléchargement en cours sans image du cache : rien', () {
      final s = _e3.copyWith(
        run: RunProgress(images: _images(19), done: 2, total: 19),
      );
      expect(runStepDetail(_row(s, ForgeStep.download), s), '');
    });

    test('AC-5 - Upscale désactivé : rien ; sauté : rien', () {
      final off = _e3.copyWith(
        settings: _e3.settings.copyWith(skipUpscale: true),
      );
      expect(runStepDetail(_row(off, ForgeStep.upscale), off), '');
      final skipped = _step(ForgeStep.upscale, StepStatus.skipped);
      expect(runStepDetail(skipped, _e4), '');
    });

    test('AC-5 - Mélange : « ×2 · illustration 50 % »', () {
      final s = _e4.copyWith(
        run: RunProgress(
          images: _images(19, downloaded: 19, ready: 19),
          done: 3,
          total: 19,
          blendPercent: 50,
        ),
      );
      expect(
        runStepDetail(_row(s, ForgeStep.upscale), s),
        '×2 · illustration 50 %',
      );
    });
  });

  group('FT-096 AC-6 — vignettes (fonction pure)', () {
    test('AC-6 - E3 : onze images, une en cours, sept à venir', () {
      final tiles = runTiles(_e3);
      expect(tiles.map((t) => t.look), [
        for (var i = 0; i < 11; i++) RunTileLook.image,
        RunTileLook.current,
        for (var i = 0; i < 7; i++) RunTileLook.pending,
      ]);
      expect(tiles[11].name, 'Carte 12');
      expect(tiles[0].path, '/cache/0.png');
    });

    test('AC-6 - E4 : six nettes, treize atténuées, aucune en cours', () {
      expect(runTiles(_e4).map((t) => t.look), [
        for (var i = 0; i < 6; i++) RunTileLook.image,
        for (var i = 0; i < 13; i++) RunTileLook.dimmed,
      ]);
    });

    test('AC-6 - Upscale fini ou sauté, mise en page : toutes nettes', () {
      for (final status in [StepStatus.done, StepStatus.skipped]) {
        final s = _e4.copyWith(
          steps: [
            ..._e4.steps.take(3),
            _step(ForgeStep.upscale, status),
            _step(ForgeStep.pdf, StepStatus.active),
          ],
        );
        expect(
          runTiles(s).every((t) => t.look == RunTileLook.image),
          isTrue,
          reason: '$status',
        );
      }
    });

    test('AC-6 - Avant la fin de la résolution : aucune vignette', () {
      expect(runTiles(_e3.copyWith(run: const RunProgress())), isEmpty);
    });
  });

  group('FT-096 AC-7 — ajustement de la grille (fonction pure)', () {
    const box = Size(448, 600);

    double height(int count, ({int columns, double tileWidth}) fit) {
      final rows = (count / fit.columns).ceil();
      return rows * fit.tileWidth * 88 / 63 + (rows - 1) * 12;
    }

    double width(({int columns, double tileWidth}) fit) =>
        fit.columns * fit.tileWidth + (fit.columns - 1) * 10;

    test('AC-7 - 19 images : 5 colonnes de 81,6', () {
      final fit = fitRunGrid(19, box);
      expect(fit.columns, 5);
      expect(fit.tileWidth, closeTo(81.6, .01));
    });

    test('AC-7 - 100 images : plus de colonnes, rien ne dépasse', () {
      final fit = fitRunGrid(100, box);
      expect(fit.columns, greaterThan(5));
      expect(width(fit), lessThanOrEqualTo(448 + 1e-6));
      expect(height(100, fit), lessThanOrEqualTo(600 + 1e-6));
      expect(fit.tileWidth, greaterThan(30));
    });

    test('AC-7 - Colonne large et basse : la hauteur borne les vignettes', () {
      final fit = fitRunGrid(19, const Size(900, 400));
      expect(height(19, fit), lessThanOrEqualTo(400 + 1e-6));
      expect(width(fit), lessThanOrEqualTo(900 + 1e-6));
    });

    test('AC-7 - Trois images : 5 colonnes quand même', () {
      expect(fitRunGrid(3, box).columns, 5);
    });
  });

  group('FT-096 — écran (960 × 680)', () {
    testWidgets('AC-4 - Compteur, unité et barre du téléchargement', (
      tester,
    ) async {
      await _pump(tester, _e3);

      expect(find.text('11 / 19'), findsOneWidget);
      expect(find.text('images'), findsOneWidget);
      expect(find.text('deck-test.txt'), findsOneWidget);
      final bar = tester.widget<LinearProgressIndicator>(
        find.byKey(ForgeKeys.runBar),
      );
      expect(bar.value, closeTo(11 / 19, 1e-9));
      expect(tester.getSize(find.byKey(ForgeKeys.runBar)).height, 6);
      // Le compteur n'est ni coupé ni replié.
      final counter = tester.getRect(find.byKey(ForgeKeys.runCounter));
      final left = tester.getRect(find.byKey(ForgeKeys.runLeft));
      expect(counter.right, lessThanOrEqualTo(left.right + .01));
      expect(tester.takeException(), isNull);
    });

    testWidgets('AC-4 - Sans fraction, la barre est indéterminée', (
      tester,
    ) async {
      await _pump(
        tester,
        _e4.copyWith(
          run: RunProgress(images: _images(19, downloaded: 19, ready: 19)),
        ),
      );
      final bar = tester.widget<LinearProgressIndicator>(
        find.byKey(ForgeKeys.runBar),
      );
      expect(bar.value, isNull);
    });

    testWidgets('AC-5 - Cinq lignes de 38, sans cadre ni barre par étape', (
      tester,
    ) async {
      await _pump(tester, _e3);

      for (final step in ForgeStep.values) {
        expect(
          tester.getSize(find.byKey(ForgeKeys.runStep(step))).height,
          38,
          reason: '$step',
        );
      }
      for (final text in [
        'Lecture de la decklist',
        'Résolution Scryfall',
        'Téléchargement',
        'Upscale',
        'Mise en page du PDF',
        '01',
        '05',
        '19 lignes, 23 cartes',
        '18 trouvées, 1 introuvable',
        '7 depuis le cache',
        '×2',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      // Une seule barre : celle du compteur.
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
    });

    testWidgets('AC-5 - L\'étape en cours seule est en gras et en `prt`', (
      tester,
    ) async {
      await _pump(tester, _e3);
      final c = ForgeColors.of(tester.element(find.byType(RunningView)));

      TextStyle style(String text) =>
          tester.widget<Text>(find.text(text)).style!;
      expect(style('Téléchargement').fontWeight, FontWeight.w700);
      expect(style('Téléchargement').color, c.prt);
      expect(style('Lecture de la decklist').fontWeight, FontWeight.w400);
      expect(style('Lecture de la decklist').color, c.fg1);
      expect(style('Upscale').color, c.fg3);
    });

    testWidgets('AC-6 - E3 : une vignette par image, une seule en orange', (
      tester,
    ) async {
      await _pump(tester, _e3);

      final looks = _looks(tester);
      expect(looks, hasLength(19));
      expect(looks.where((l) => l == RunTileLook.current), hasLength(1));
      expect(looks.where((l) => l == RunTileLook.pending), hasLength(7));
      // Le nom de la carte en cours, dans sa vignette.
      expect(find.text('Carte 12'), findsOneWidget);
      expect(find.text('Carte 1'), findsNothing);
    });

    testWidgets('AC-6 - E4 : aucune vignette en orange, treize atténuées', (
      tester,
    ) async {
      await _pump(tester, _e4);

      final looks = _looks(tester);
      expect(looks.where((l) => l == RunTileLook.current), isEmpty);
      expect(looks.where((l) => l == RunTileLook.dimmed), hasLength(13));
      expect(find.text('6 / 19'), findsOneWidget);
      expect(find.text('19 / 19 images'), findsOneWidget);
    });

    testWidgets('AC-6 - Avant les images : colonne droite vide', (
      tester,
    ) async {
      await _pump(tester, _e3.copyWith(run: const RunProgress()));

      expect(find.byType(RunTileView), findsNothing);
      expect(find.text('23'), findsOneWidget);
      expect(find.text('cartes'), findsOneWidget);
    });

    testWidgets('AC-7 - 420 à gauche, 5 colonnes, la grille tient', (
      tester,
    ) async {
      await _pump(tester, _e3);

      // FT-107 : barre de 64, marges du cadre web (16 / 20 / 28).
      final left = tester.getRect(find.byKey(ForgeKeys.runLeft));
      expect(left.left, 20);
      expect(left.width, 420);
      final tiles = [
        for (final e in find.byType(RunTileView).evaluate())
          tester.getRect(find.byWidget(e.widget)),
      ];
      final firstRow = tiles.where((r) => r.top == tiles.first.top);
      expect(firstRow, hasLength(5));
      expect(tiles.first.left, closeTo(20 + 420 + 36, .01));
      expect(tiles.first.width, closeTo(84.8, .01));
      expect(tiles.first.height, closeTo(84.8 * 88 / 63, .01));
      for (final r in tiles) {
        expect(r.right, lessThanOrEqualTo(960 - 20 + .01));
        expect(r.bottom, lessThanOrEqualTo(680 - 28 + .01));
        expect(r.top, greaterThanOrEqualTo(64 + 16 - .01));
      }
      // Centrée en hauteur dans la colonne.
      final mid = (tiles.first.top + tiles.last.bottom) / 2;
      expect(mid, closeTo((64 + 16 + 680 - 28) / 2, .5));
    });

    testWidgets('AC-7 - Cent images : tout tient, sans défilement', (
      tester,
    ) async {
      await _pump(
        tester,
        _e3.copyWith(
          run: RunProgress(
            images: _images(100, downloaded: 40),
            done: 40,
            total: 100,
            fraction: .4,
          ),
        ),
      );

      expect(find.text('40 / 100'), findsOneWidget);
      final tiles = [
        for (final e in find.byType(RunTileView).evaluate())
          tester.getRect(find.byWidget(e.widget)),
      ];
      expect(tiles, hasLength(100));
      for (final r in tiles) {
        expect(r.right, lessThanOrEqualTo(960 - 28 + .01));
        expect(r.bottom, lessThanOrEqualTo(680 - 20 + .01));
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('AC-7 - Fenêtre étroite : la grille disparaît', (tester) async {
      await _pump(tester, _e3, size: const Size(660, 680));

      expect(find.byType(RunTileView), findsNothing);
      expect(find.text('11 / 19'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('AC-7 - Fenêtre basse : la colonne gauche défile', (
      tester,
    ) async {
      await _pump(tester, _e3, size: const Size(960, 360));
      expect(tester.takeException(), isNull);
    });

    testWidgets('AC-8 - « Annuler » annule', (tester) async {
      final cubit = await _pump(tester, _e3);

      expect(tester.getSize(find.byKey(ForgeKeys.cancelButton)).height, 32);
      await tester.tap(find.byKey(ForgeKeys.cancelButton));
      verify(cubit.cancel).called(1);
    });

    // FT-106 (W5) : le web large passe aussi par `RunningView`.
    testWidgets('AC-8 - Le web large passe par RunningView (FT-106)', (
      tester,
    ) async {
      await _pump(tester, _e3, isWeb: true, size: const Size(1280, 800));

      expect(find.byType(RunningView), findsOneWidget);
      expect(find.text('Lecture de la decklist'), findsOneWidget);
    });
  });
}
