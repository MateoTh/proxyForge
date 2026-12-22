import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/color_correction.dart';
import 'package:proxyforge/features/forge/domain/models/cache_stats.dart';
import 'package:proxyforge/features/forge/domain/models/engine_status.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/widgets/layouts/layout_keys.dart';
import 'package:proxyforge/features/forge/presentation/formats.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_keys.dart';
import 'package:proxyforge/features/forge/presentation/mobile/widgets/mobile_top_bar.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/web/web_formats.dart';
import 'package:proxyforge/features/forge/presentation/widgets/forge_segmented.dart';
import 'package:proxyforge/features/forge/presentation/widgets/settings_groups.dart';

import '../../../../support/images.dart';

/// FT-132 R2 (AC-10 à AC-12) : Réglages du téléphone et du web étroit en
/// liste puis détail (maquette refs/reglages-refonte RB8, RB9, RB10, RB14).
class MockForgeCubit extends MockCubit<ForgeState> implements ForgeCubit {
  // FT-105, FT-107 : la planche de l'accueil demande ses premières
  // impressions ; le cubit simulé n'en trouve aucune.
  @override
  Future<Map<String, Uri>> firstPrintings(Set<String> names) async => const {};
}

const _phone = Size(402, 874);

const _settings = ForgeSettings(
  outputDir: '/data/user/0/dev.thiebaultmateo.proxyforge/app_flutter/Documents/proxyforge',
  skipUpscale: true,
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

ForgeState _print(PrintSettings Function(PrintSettings) edit) =>
    _open.copyWith(settings: _settings.copyWith(print: edit(_settings.print)));

Future<MockForgeCubit> _pump(
  WidgetTester tester,
  ForgeState state, {
  bool web = false,
  Size size = _phone,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cubit = MockForgeCubit();
  whenListen(cubit, const Stream<ForgeState>.empty(), initialState: state);
  when(cubit.clearCache).thenAnswer((_) async {});
  when(() => cubit.buildCalibrationSheet()).thenAnswer((_) async {});
  when(() => cubit.chooseBackPreset(any())).thenAnswer((_) async {});
  await tester.pumpWidget(
    MaterialApp(
      theme: forgeTheme(Brightness.light),
      home: BlocProvider<ForgeCubit>.value(
        value: cubit,
        child: MobileForgePage(thumbnailImage: fakeThumbnail, isWeb: web),
      ),
    ),
  );
  await _settle(tester);
  return cubit;
}

/// Les tuiles de dos portent un squelette animé en boucle tant que l'asset
/// n'est pas décodé : `pumpAndSettle` ne rendrait jamais la main.
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> _openGroup(WidgetTester tester, SettingsGroup group) async {
  final row = find.byKey(ForgeKeys.settingsGroup(group));
  await tester.ensureVisible(row);
  await _settle(tester);
  await tester.tap(row);
  await _settle(tester);
}

Finder _barTitle(String text) =>
    find.descendant(of: find.byType(MobileTopBar), matching: find.text(text));

double _top(WidgetTester tester, Finder f) => tester.getTopLeft(f.first).dy;

bool _ignored(WidgetTester tester, Finder f) => find
    .ancestor(of: f, matching: find.byType(IgnorePointer))
    .evaluate()
    .any((e) => (e.widget as IgnorePointer).ignoring);

void main() {
  setUpAll(() {
    registerFallbackValue(PaperSize.a4);
    registerFallbackValue(Bleed.mm1);
    registerFallbackValue(Duplex.off);
    registerFallbackValue(CutLayout.guillotine);
    registerFallbackValue(CardMarks.straight);
    registerFallbackValue(BackPreset.classic);
    registerFallbackValue(ColorPreset.neutral);
  });

  group('FT-132 AC-10 — premier niveau', () {
    testWidgets('AC-10 - Papier, Disposition, then the two families', (
      tester,
    ) async {
      final cubit = await _pump(tester, _open);

      expect(_barTitle('Réglages'), findsOneWidget);
      expect(find.text('DECKLIST'), findsNothing);
      expect(find.byKey(MobileKeys.forgeButton), findsNothing);

      final paper = find.byKey(ForgeKeys.paperMenu);
      expect(
        find.descendant(of: paper, matching: find.text('A4 · 210 × 297 mm')),
        findsOneWidget,
      );
      // Libellé au-dessus, menu pleine largeur (marges 16).
      expect(_top(tester, find.text('Papier')), lessThan(_top(tester, paper)));
      expect(tester.getSize(paper).width, _phone.width - 32);
      // FT-137 (Q10, ED9) : la liste de choix remplace le segmenté.
      final layout = find.byKey(LayoutKeys.fixed(CutLayout.guillotine));
      expect(
        _top(tester, find.text('Disposition')),
        lessThan(_top(tester, layout)),
      );
      expect(find.text('Perso'), findsNothing);
      expect(find.text('Fond perdu'), findsNothing);

      final first = find.byKey(ForgeKeys.settingsGroup(SettingsGroup.print));
      expect(_top(tester, layout), lessThan(_top(tester, first)));
      expect(
        _top(tester, find.text('Cette impression')),
        lessThan(_top(tester, first)),
      );
      expect(tester.getSize(first).height, 57, reason: '56 + filet');

      for (final (group, title, summary) in [
        (SettingsGroup.print, 'Impression', 'A4 · Massicot · 1 mm'),
        (SettingsGroup.duplex, 'Recto-verso et dos', 'Bord long · Officiel'),
        (SettingsGroup.cards, 'Cartes', 'Anglais'),
        (SettingsGroup.color, 'Couleur', 'Neutre'),
        (SettingsGroup.language, 'Langue de l’app', 'Français'),
        (SettingsGroup.files, 'Fichiers', formatBytes(1300000000)),
        (SettingsGroup.about, 'À propos', null),
      ]) {
        final row = find.byKey(ForgeKeys.settingsGroup(group));
        await tester.ensureVisible(row);
        await _settle(tester);
        expect(
          find.descendant(of: row, matching: find.text(title)),
          findsOneWidget,
          reason: title,
        );
        if (summary != null) {
          expect(
            find.descendant(of: row, matching: find.textContaining(summary)),
            findsOneWidget,
            reason: summary,
          );
        }
      }
      expect(
        _top(tester, find.text('Application')),
        lessThan(
          _top(
            tester,
            find.byKey(ForgeKeys.settingsGroup(SettingsGroup.language)),
          ),
        ),
      );
      // Pied du premier niveau sur téléphone (app).
      expect(
        find.textContaining('Upscale indisponible sur mobile'),
        findsOneWidget,
      );

      // Disposition agit depuis le premier niveau.
      final press = find.byKey(LayoutKeys.fixed(CutLayout.press));
      await tester.ensureVisible(press);
      await _settle(tester);
      await tester.tap(press);
      verify(() => cubit.setCutLayout(CutLayout.press)).called(1);
    });

    testWidgets('AC-10 - Web narrow: « Ce navigateur », no upscale line', (
      tester,
    ) async {
      await _pump(tester, _open, web: true, size: const Size(390, 844));
      final files = find.byKey(ForgeKeys.settingsGroup(SettingsGroup.files));
      await tester.ensureVisible(files);
      await _settle(tester);
      expect(
        find.descendant(of: files, matching: find.text('Ce navigateur')),
        findsOneWidget,
      );
      expect(
        find.textContaining('Upscale indisponible sur mobile'),
        findsNothing,
      );
      await _openGroup(tester, SettingsGroup.files);
      expect(_barTitle('Ce navigateur'), findsOneWidget);
      expect(find.text(webImagesTitle), findsOneWidget);
      expect(find.text('Vider le cache'), findsOneWidget);
    });
  });

  group('FT-132 AC-11 — détail et retour', () {
    testWidgets('AC-11 - A row opens its detail, back returns, back again '
        'closes', (tester) async {
      final cubit = await _pump(tester, _open);

      await _openGroup(tester, SettingsGroup.duplex);
      expect(_barTitle('Recto-verso et dos'), findsOneWidget);
      expect(_barTitle('Réglages'), findsNothing);
      expect(
        find.byKey(ForgeKeys.settingsGroup(SettingsGroup.duplex)),
        findsNothing,
      );
      expect(find.text('Alignement du recto-verso'), findsOneWidget);
      expect(find.text('Dos intégrés'), findsOneWidget);

      await tester.tap(find.byKey(MobileKeys.settingsBack));
      await _settle(tester);
      verifyNever(cubit.closeSettings);
      expect(_barTitle('Réglages'), findsOneWidget);
      expect(
        find.byKey(ForgeKeys.settingsGroup(SettingsGroup.duplex)),
        findsOneWidget,
      );

      await tester.tap(find.byKey(MobileKeys.settingsBack));
      verify(cubit.closeSettings).called(1);
    });
  });

  group('FT-132 AC-12 — détail sur écran étroit', () {
    testWidgets('AC-12 - Impression: Papier and Disposition again, labels '
        'above full-width controls', (tester) async {
      final cubit = await _pump(tester, _open);
      await _openGroup(tester, SettingsGroup.print);

      expect(_barTitle('Impression'), findsOneWidget);
      expect(find.byKey(ForgeKeys.paperMenu), findsOneWidget);
      expect(find.text('Disposition'), findsOneWidget);
      expect(find.text('Selon la disposition · Massicot'), findsOneWidget);
      expect(
        find.text('Les petits traits aux coins de chaque carte.'),
        findsOneWidget,
      );

      final bleed = find.byType(ForgeSegmented<Bleed>);
      expect(
        _top(tester, find.text('Fond perdu')),
        lessThan(_top(tester, bleed)),
      );
      // Pleine largeur dans le bloc rattaché : 402 − 2 × 16 − (5 + 2 + 14).
      expect(tester.getSize(bleed).width, closeTo(402 - 32 - 21, 1));

      await tester.tap(find.byKey(ForgeKeys.segment(Bleed.mm3)));
      verify(() => cubit.setBleed(Bleed.mm3)).called(1);
    });

    testWidgets('AC-12 - Silhouette greys fond perdu and traits', (
      tester,
    ) async {
      await _pump(
        tester,
        _print((p) => p.copyWith(cutLayout: CutLayout.silhouette)),
      );
      await _openGroup(tester, SettingsGroup.print);
      for (final value in <Object>[
        Bleed.mm1,
        CutMarks.front,
        CardMarks.straight,
      ]) {
        expect(
          _ignored(tester, find.byKey(ForgeKeys.segment(value))),
          isTrue,
          reason: '$value',
        );
      }
      expect(find.text(silhouetteTemplatesNote), findsOneWidget);
    });

    testWidgets('AC-12 - Recto-verso et dos: calibration and back tiles', (
      tester,
    ) async {
      final cubit = await _pump(tester, _open);
      await _openGroup(tester, SettingsGroup.duplex);

      final calibration = find.byKey(ForgeKeys.calibrationButton);
      await tester.ensureVisible(calibration);
      await _settle(tester);
      await tester.tap(calibration);
      await _settle(tester);
      verify(() => cubit.buildCalibrationSheet()).called(1);

      final proxy = find.byKey(ForgeKeys.backPreset(BackPreset.proxy));
      await tester.ensureVisible(proxy);
      await _settle(tester);
      await tester.tap(proxy);
      verify(() => cubit.chooseBackPreset(BackPreset.proxy)).called(1);
    });

    testWidgets('AC-12 - Duplex off greys the backs, with its note', (
      tester,
    ) async {
      await _pump(tester, _print((p) => p.copyWith(duplex: Duplex.off)));
      await _openGroup(tester, SettingsGroup.duplex);
      expect(find.text(backImageHelpNoDuplex), findsOneWidget);
      expect(_ignored(tester, find.text('Dos intégrés')), isTrue);
    });

    testWidgets('AC-12 - Couleur: three presets only (E6)', (tester) async {
      final cubit = await _pump(tester, _open);
      await _openGroup(tester, SettingsGroup.color);
      expect(_barTitle('Couleur'), findsOneWidget);
      for (final p in [
        ColorPreset.neutral,
        ColorPreset.bright,
        ColorPreset.vivid,
      ]) {
        expect(find.byKey(ForgeKeys.segment(p)), findsOneWidget);
      }
      expect(find.byKey(ForgeKeys.segment(ColorPreset.custom)), findsNothing);
      expect(find.byKey(ForgeKeys.colorSheetButton), findsNothing);
      await tester.tap(find.byKey(ForgeKeys.segment(ColorPreset.vivid)));
      verify(() => cubit.setColorPreset(ColorPreset.vivid)).called(1);
    });

    testWidgets('AC-12 - Fichiers: folder, card images, clear', (tester) async {
      final cubit = await _pump(tester, _open);
      await _openGroup(tester, SettingsGroup.files);
      expect(_barTitle('Fichiers'), findsOneWidget);
      expect(find.text('Enregistrer les PDF dans'), findsOneWidget);
      expect(find.text('Documents/proxyforge'), findsOneWidget);
      expect(find.text('Images des cartes'), findsOneWidget);
      expect(find.text('Moteur d’upscale'), findsNothing);
      await tester.tap(find.byKey(ForgeKeys.clearCacheButton));
      verify(cubit.clearCache).called(1);
    });

    testWidgets('AC-12 - À propos: version and Licences', (tester) async {
      await _pump(tester, _open);
      await _openGroup(tester, SettingsGroup.about);
      expect(_barTitle('À propos'), findsOneWidget);
      expect(find.textContaining('proxyforge'), findsWidgets);
      final licences = find.text('Licences');
      expect(licences, findsOneWidget);
      await tester.tap(licences);
      await tester.pumpAndSettle();
      expect(find.byType(LicensePage), findsOneWidget);
    });
  });

  testWidgets('FT-047 AC-5 - Removed blocks are absent', (tester) async {
    await _pump(tester, _open);
    for (final gone in [
      'ZIP',
      'Suffixe',
      'Deck',
      'Installation',
      'Rendu',
      'Repères de coupe',
    ]) {
      expect(find.text(gone), findsNothing, reason: gone);
    }
  });
}
