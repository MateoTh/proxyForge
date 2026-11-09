import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/models/cache_stats.dart';
import 'package:proxyforge/features/forge/domain/models/engine_status.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/formats.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_formats.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_keys.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';

import '../../../../support/images.dart';

class MockForgeCubit extends MockCubit<ForgeState> implements ForgeCubit {}

const _phone = Size(402, 874);

const _settings = ForgeSettings(
  outputDir: '/data/user/0/dev.thiebaultmateo.proxyforge/app_flutter/Documents/proxyforge',
  skipUpscale: true,
  output: OutputKind.pdf,
  print: PrintSettings(
    paper: PaperSize.a4,
    bleed: Bleed.mm1,
    duplex: Duplex.longEdge,
    backPreset: BackPreset.classic,
    backImagePath: '/cache/backs/classic.jpg',
  ),
);

const _cache = CacheStats(path: '/c', bytes: 1300000000, imageCount: 412);

const _open = ForgeState(
  settings: _settings,
  engine: EngineUnavailable(),
  cache: _cache,
  settingsOpen: true,
  input: PastedDecklist('1 Sol Ring (C21) 263'),
);

final _duplexOff = _open.copyWith(
  settings: _settings.copyWith(
    print: _settings.print.copyWith(duplex: Duplex.off),
  ),
);

Widget _app(ForgeCubit cubit) => MaterialApp(
  theme: forgeTheme(Brightness.light),
  home: BlocProvider<ForgeCubit>.value(
    value: cubit,
    child: const MobileForgePage(thumbnailImage: fakeThumbnail),
  ),
);

Future<MockForgeCubit> _pump(WidgetTester tester, ForgeState state) async {
  tester.view.physicalSize = _phone;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cubit = MockForgeCubit();
  whenListen(cubit, const Stream<ForgeState>.empty(), initialState: state);
  await tester.pumpWidget(_app(cubit));
  return cubit;
}

/// Les tuiles de dos portent un squelette animé en boucle tant que l'asset
/// n'est pas décodé : `pumpAndSettle` ne rendrait jamais la main.
Future<void> _settle(WidgetTester tester) async {
  // Une frame pour monter la route / le widget, une autre pour finir ses
  // animations (feuille modale : 250 ms).
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> _tapInstallation(WidgetTester tester) async {
  await tester.tap(
    find.byKey(MobileKeys.settingsTab(SettingsTab.installation)),
  );
  await _settle(tester);
}

void main() {
  setUpAll(() {
    registerFallbackValue(PaperSize.a4);
    registerFallbackValue(Bleed.mm1);
    registerFallbackValue(Duplex.off);
    registerFallbackValue(CutLayout.guillotine);
    registerFallbackValue(CardMarks.straight);
    registerFallbackValue(BackPreset.classic);
  });
  setUp(TestWidgetsFlutterBinding.ensureInitialized);

  testWidgets('FT-060 AC-11 - Mobile keeps two tabs, no Rendu', (tester) async {
    await _pump(tester, _open);
    expect(find.text('Deck'), findsOneWidget);
    expect(find.text('Installation'), findsOneWidget);
    expect(find.text('Rendu'), findsNothing);
    expect(
      find.byKey(MobileKeys.settingsTab(SettingsTab.render)),
      findsNothing,
    );
  });

  group('FT-047 AC-1 — page et onglets', () {
    testWidgets('AC-1 - Settings replace the phase screen and switch tabs', (
      tester,
    ) async {
      final cubit = await _pump(tester, _open);

      expect(find.text('Réglages'), findsOneWidget);
      expect(find.text('Deck'), findsOneWidget);
      expect(find.text('Installation'), findsOneWidget);
      expect(find.text('IMPRESSION'), findsOneWidget);
      expect(find.text('IMAGE DU DOS'), findsOneWidget);
      expect(find.text('DECKLIST'), findsNothing);
      expect(find.byKey(MobileKeys.forgeButton), findsNothing);

      await _tapInstallation(tester);

      expect(find.text('FICHIERS'), findsOneWidget);
      expect(find.text('CACHE'), findsOneWidget);
      expect(find.text('UPSCALE'), findsOneWidget);
      expect(find.text('IMPRESSION'), findsNothing);

      await tester.tap(find.byKey(MobileKeys.settingsBack));
      verify(cubit.closeSettings).called(1);
    });
  });

  group('FT-047 AC-2 — Impression', () {
    testWidgets('AC-2 - Paper and bleed open option sheets', (tester) async {
      final cubit = await _pump(tester, _open);

      expect(find.text('Papier'), findsOneWidget);
      expect(find.text('A4'), findsOneWidget);
      expect(find.text('Fond perdu'), findsOneWidget);
      expect(find.text('1 mm'), findsOneWidget);

      await tester.tap(find.byKey(MobileKeys.rowPaper));
      await _settle(tester);
      expect(
        find.byKey(MobileKeys.paperOption(PaperSize.letter)),
        findsOneWidget,
      );
      await tester.tap(find.byKey(MobileKeys.paperOption(PaperSize.letter)));
      await _settle(tester);
      verify(() => cubit.setPaper(PaperSize.letter)).called(1);
      expect(
        find.byKey(MobileKeys.paperOption(PaperSize.letter)),
        findsNothing,
      );

      await tester.tap(find.byKey(MobileKeys.rowBleed));
      await _settle(tester);
      await tester.tap(find.byKey(MobileKeys.bleedOption(Bleed.mm2)));
      await _settle(tester);
      verify(() => cubit.setBleed(Bleed.mm2)).called(1);
    });

    testWidgets('FT-058 AC-6 - Découpe row opens a sheet and picks Presse', (
      tester,
    ) async {
      final cubit = await _pump(tester, _open);

      expect(find.text(cutLayoutRowLabel), findsOneWidget);
      expect(find.text(cutLayoutLabel(CutLayout.guillotine)), findsOneWidget);
      expect(find.text(cutLayoutTooltip(CutLayout.guillotine)), findsOneWidget);

      await tester.tap(find.byKey(MobileKeys.rowCutLayout));
      await _settle(tester);
      expect(
        find.byKey(MobileKeys.cutLayoutOption(CutLayout.press)),
        findsOneWidget,
      );
      await tester.tap(find.byKey(MobileKeys.cutLayoutOption(CutLayout.press)));
      await _settle(tester);
      verify(() => cubit.setCutLayout(CutLayout.press)).called(1);
    });

    testWidgets('FT-081 AC-9 - Silhouette option, inert mark rows, notes', (
      tester,
    ) async {
      final cubit = await _pump(tester, _open);
      await tester.tap(find.byKey(MobileKeys.rowCutLayout));
      await _settle(tester);
      expect(
        find.byKey(MobileKeys.cutLayoutOption(CutLayout.silhouette)),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(MobileKeys.cutLayoutOption(CutLayout.silhouette)),
      );
      await _settle(tester);
      verify(() => cubit.setCutLayout(CutLayout.silhouette)).called(1);

      final silhouette = await _pump(
        tester,
        _open.copyWith(
          settings: _settings.copyWith(
            print: _settings.print.copyWith(cutLayout: CutLayout.silhouette),
          ),
        ),
      );
      expect(find.text(cutLayoutLabel(CutLayout.silhouette)), findsOneWidget);
      expect(find.text(cutLayoutTooltip(CutLayout.silhouette)), findsOneWidget);
      expect(find.text(silhouetteTemplatesNote), findsOneWidget);
      for (final row in [MobileKeys.rowBleed, MobileKeys.rowCardMarks]) {
        expect(
          tester
              .widget<Opacity>(
                find
                    .ancestor(
                      of: find.byKey(row),
                      matching: find.byType(Opacity),
                    )
                    .first,
              )
              .opacity,
          0.5,
          reason: '$row',
        );
        await tester.tap(find.byKey(row), warnIfMissed: false);
        await _settle(tester);
      }
      expect(find.byKey(MobileKeys.bleedOption(Bleed.mm2)), findsNothing);
      verifyNever(() => silhouette.setBleed(any()));
      verifyNever(() => silhouette.setCardMarks(any()));
    });

    testWidgets(
      'FT-059 AC-5 - Traits aux cartes row opens a sheet and picks Arrondis',
      (tester) async {
        final cubit = await _pump(tester, _open);

        expect(find.text(cardMarksRowLabel), findsOneWidget);
        expect(find.text(cardMarksLabel(CardMarks.straight)), findsOneWidget);

        await tester.tap(find.byKey(MobileKeys.rowCardMarks));
        await _settle(tester);
        for (final m in CardMarks.values) {
          expect(find.byKey(MobileKeys.cardMarksOption(m)), findsOneWidget);
        }
        await tester.tap(
          find.byKey(MobileKeys.cardMarksOption(CardMarks.rounded)),
        );
        await _settle(tester);
        verify(() => cubit.setCardMarks(CardMarks.rounded)).called(1);
      },
    );

    testWidgets('AC-2 - Duplex switch reflects and toggles the setting', (
      tester,
    ) async {
      final cubit = await _pump(tester, _open);

      expect(
        tester
            .widget<CupertinoSwitch>(find.byKey(MobileKeys.duplexSwitch))
            .value,
        isTrue,
      );
      expect(find.text(duplexNote(_settings.print)), findsOneWidget);

      await tester.tap(find.byKey(MobileKeys.duplexSwitch));
      verify(() => cubit.setDuplex(Duplex.off)).called(1);
    });

    testWidgets(
      'FT-055 AC-4 - The flip-edge row opens a sheet and picks the edge',
      (tester) async {
        final cubit = await _pump(tester, _open);

        expect(find.text(duplexEdgeRowLabel), findsOneWidget);
        expect(find.text('Bord long'), findsOneWidget);

        await tester.tap(find.byKey(MobileKeys.rowDuplexEdge));
        await _settle(tester);
        expect(
          find.byKey(MobileKeys.duplexEdgeOption(Duplex.longEdge)),
          findsOneWidget,
        );
        await tester.tap(
          find.byKey(MobileKeys.duplexEdgeOption(Duplex.shortEdge)),
        );
        await _settle(tester);
        verify(() => cubit.setDuplex(Duplex.shortEdge)).called(1);
      },
    );

    testWidgets('AC-2 - Duplex off: switch off, note, re-enable to long edge', (
      tester,
    ) async {
      final cubit = await _pump(tester, _duplexOff);

      expect(
        tester
            .widget<CupertinoSwitch>(find.byKey(MobileKeys.duplexSwitch))
            .value,
        isFalse,
      );
      expect(find.text(backImageHelpNoDuplex), findsOneWidget);
      expect(
        find.byKey(MobileKeys.rowDuplexEdge),
        findsNothing,
        reason: 'FT-055 : pas de sens de retournement sans recto-verso',
      );

      await tester.tap(find.byKey(MobileKeys.duplexSwitch));
      verify(() => cubit.setDuplex(Duplex.longEdge)).called(1);
    });
  });

  group('FT-047 AC-3 — Image du dos', () {
    testWidgets('AC-3 - Five tiles, selection and actions', (tester) async {
      final cubit = await _pump(tester, _open);
      when(() => cubit.chooseBackPreset(any())).thenAnswer((_) async {});
      when(cubit.chooseBackImage).thenAnswer((_) async {});

      for (final p in BackPreset.values) {
        expect(find.text(p.label), findsOneWidget);
      }
      expect(find.text('Aucune'), findsOneWidget);
      expect(find.text('Personnalisée'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(MobileKeys.backTile(BackPreset.classic)),
          matching: find.byIcon(Icons.check),
        ),
        findsOneWidget,
      );

      // FT-079 : le groupe « Langue des cartes » est en tête ; les dos
      // passent sous le pli.
      await tester.ensureVisible(
        find.byKey(MobileKeys.backTile(BackPreset.proxy)),
      );
      await _settle(tester);
      await tester.tap(find.byKey(MobileKeys.backTile(BackPreset.proxy)));
      verify(() => cubit.chooseBackPreset(BackPreset.proxy)).called(1);
      await tester.tap(find.byKey(MobileKeys.backTileNone));
      verify(cubit.clearBackImage).called(1);
      // La tuile Personnalisée dépasse l'écran : on fait défiler la liste.
      await tester.drag(
        find.byKey(MobileKeys.backTile(BackPreset.proxy)),
        const Offset(-250, 0),
      );
      await _settle(tester);
      await tester.tap(find.byKey(MobileKeys.backTileCustom));
      verify(cubit.chooseBackImage).called(1);
    });

    testWidgets('AC-3 - Custom image selects the custom tile', (tester) async {
      await _pump(
        tester,
        _open.copyWith(
          settings: _settings.copyWith(
            print: _settings.print.copyWith(
              backPreset: null,
              backImagePath: '/photos/mine.jpg',
            ),
          ),
        ),
      );

      expect(
        find.descendant(
          of: find.byKey(MobileKeys.backTileCustom),
          matching: find.byIcon(Icons.check),
        ),
        findsOneWidget,
      );
    });

    testWidgets('AC-3 - Duplex off makes the group inert', (tester) async {
      final cubit = await _pump(tester, _duplexOff);

      await tester.tap(
        find.byKey(MobileKeys.backTile(BackPreset.proxy)),
        warnIfMissed: false,
      );
      verifyNever(() => cubit.chooseBackPreset(any()));
      expect(
        tester
            .widget<Opacity>(
              find
                  .ancestor(
                    of: find.byKey(MobileKeys.backTile(BackPreset.proxy)),
                    matching: find.byType(Opacity),
                  )
                  .first,
            )
            .opacity,
        0.5,
      );
    });
  });

  group('FT-047 AC-4 — Installation', () {
    testWidgets('FT-057 AC-7 - The print group offers the calibration sheet', (
      tester,
    ) async {
      final cubit = await _pump(tester, _open);
      when(() => cubit.buildCalibrationSheet()).thenAnswer((_) async {});
      await _settle(tester);

      expect(find.text(calibrationButtonLabel), findsOneWidget);
      expect(find.text(calibrationNote(null)), findsOneWidget);

      final button = find.byKey(MobileKeys.calibrationButton);
      await tester.ensureVisible(button);
      await _settle(tester);
      await tester.tap(button);
      await _settle(tester);

      verify(() => cubit.buildCalibrationSheet()).called(1);
    });

    testWidgets('AC-4 - Files, cache and upscale', (tester) async {
      final cubit = await _pump(tester, _open);
      when(cubit.clearCache).thenAnswer((_) async {});
      await _tapInstallation(tester);

      expect(find.text('Enregistrer les PDF dans'), findsOneWidget);
      expect(find.text('Documents/proxyforge'), findsOneWidget);
      expect(find.text('Images Scryfall'), findsOneWidget);
      expect(
        find.text('${formatBytes(1300000000)} · 412 images'),
        findsOneWidget,
      );
      expect(find.textContaining('Indisponible sur mobile'), findsOneWidget);
      expect(find.textContaining('via Upscayl'), findsNothing);

      await tester.tap(find.byKey(MobileKeys.clearCacheButton));
      verify(cubit.clearCache).called(1);
    });
  });

  group('FT-047 AC-5 — blocs retirés', () {
    testWidgets('AC-5 - Removed blocks are absent on both tabs', (
      tester,
    ) async {
      await _pump(tester, _open);
      for (final tab in [false, true]) {
        if (tab) await _tapInstallation(tester);
        expect(find.text('ZIP'), findsNothing);
        expect(find.text('Suffixe'), findsNothing);
        expect(find.text("Proposer l'impression à la fin"), findsNothing);
        expect(find.text('Repères de coupe'), findsNothing);
      }
    });
  });
}
