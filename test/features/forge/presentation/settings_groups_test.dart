// FT-132 R1 (AC-4 à AC-9) : les Réglages du grand écran en liste de groupes
// puis détail (maquette refs/reglages-refonte, RB1 à RB7, RB11 à RB13,
// RB15).
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/color_correction.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/formats.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/settings_groups.dart';
import 'package:proxyforge/features/forge/presentation/widgets/settings_panel.dart';

import '../../../support/forge_fakes.dart';
import '../../../support/images.dart';

class _MockCubit extends MockCubit<ForgeState> implements ForgeCubit {
  @override
  Future<Map<String, Uri>> firstPrintings(Set<String> names) async => const {};
}

const _windowSize = Size(960, 718);

const _idle = ForgeState(
  settings: ForgeSettings(outputDir: '/out', model: 'realesrgan-x4plus'),
  engine: readyEngine,
  cache: sampleCache,
  settingsOpen: true,
);

ForgeState _print(PrintSettings Function(PrintSettings) edit) => _idle.copyWith(
  settings: _idle.settings.copyWith(print: edit(_idle.settings.print)),
);

Future<_MockCubit> _pump(
  WidgetTester tester,
  ForgeState state, {
  bool isWeb = false,
  Size size = _windowSize,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cubit = _MockCubit();
  whenListen(cubit, const Stream<ForgeState>.empty(), initialState: state);
  when(() => cubit.loadRenderSample()).thenAnswer((_) async {});
  when(() => cubit.setPreferredLanguage(any())).thenAnswer((_) async {});
  await tester.pumpWidget(
    MaterialApp(
      theme: forgeTheme(Brightness.dark),
      themeAnimationDuration: Duration.zero,
      home: BlocProvider<ForgeCubit>.value(
        value: cubit,
        child: ForgePage(thumbnailImage: fakeThumbnail, isWeb: isWeb),
      ),
    ),
  );
  await tester.pump();
  return cubit;
}

Finder _inPanel(Finder f) =>
    find.descendant(of: find.byType(SettingsPanel), matching: f);

Future<void> _open(WidgetTester tester, SettingsGroup group) async {
  await tester.tap(find.byKey(ForgeKeys.settingsGroup(group)));
  await tester.pumpAndSettle();
}

String _detailTitle(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(ForgeKeys.settingsDetailTitle)).data!;

bool _selected(WidgetTester tester, SettingsGroup group) => tester
    .widget<SettingsGroupRow>(find.byKey(ForgeKeys.settingsGroup(group)))
    .selected;

String _summary(WidgetTester tester, SettingsGroup group) => tester
    .widget<SettingsGroupRow>(find.byKey(ForgeKeys.settingsGroup(group)))
    .summary;

double _top(WidgetTester tester, String text) =>
    tester.getTopLeft(_inPanel(find.text(text)).first).dy;

bool _greyed(WidgetTester tester, String text) => tester
    .widgetList<Opacity>(
      find.ancestor(
        of: _inPanel(find.text(text)).first,
        matching: find.byType(Opacity),
      ),
    )
    .any((o) => o.opacity == SettingsPanel.greyedOpacity);

void main() {
  setUpAll(() {
    registerFallbackValue(BackPreset.classic);
    registerFallbackValue(CardLanguage.en);
  });

  group('FT-132 AC-4 — tiroir, liste et détail', () {
    testWidgets('AC-4 - ouverture sur Impression, tiroir de 720', (
      tester,
    ) async {
      await _pump(tester, _idle);
      expect(tester.getSize(find.byType(SettingsPanel)).width, 720);
      expect(SettingsPanel.width, 720);
      expect(
        tester.getSize(find.byKey(ForgeKeys.settingsGroupList)).width,
        SettingsPanel.listWidth,
      );
      expect(SettingsPanel.listWidth, 232);
      expect(_detailTitle(tester), 'Impression');
      expect(_selected(tester, SettingsGroup.print), isTrue);
      expect(_selected(tester, SettingsGroup.duplex), isFalse);
      expect(_inPanel(find.text('Cette impression')), findsOneWidget);
      expect(_inPanel(find.text('Application')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('AC-4 - cliquer une ligne affiche son groupe', (tester) async {
      await _pump(tester, _idle);
      await _open(tester, SettingsGroup.duplex);
      expect(_detailTitle(tester), 'Recto-verso et dos');
      expect(_selected(tester, SettingsGroup.duplex), isTrue);
      expect(_selected(tester, SettingsGroup.print), isFalse);
      expect(_inPanel(find.text('Recto-verso')), findsOneWidget);
      expect(_inPanel(find.text('Alignement du recto-verso')), findsOneWidget);
      expect(_inPanel(find.text('Dos des cartes')), findsOneWidget);
      expect(find.byKey(ForgeKeys.calibrationButton), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('FT-132 AC-5 — contenu des groupes', () {
    testWidgets('AC-5 - plus d’onglets Deck, Rendu, Installation', (
      tester,
    ) async {
      await _pump(tester, _idle);
      for (final tab in ['Deck', 'Rendu', 'Installation']) {
        expect(_inPanel(find.text(tab)), findsNothing);
      }
    });

    testWidgets('AC-5 - Impression : ordre du contrat', (tester) async {
      await _pump(tester, _print((p) => p.copyWith(paper: PaperSize.a4)));
      final order = [
        'Papier',
        // FT-137 (Q10) : la liste remplace le segmenté et la ligne de grille.
        'Disposition',
        'A4 portrait · 3 × 3 · 9 cartes',
        'Selon la disposition · Massicot',
        'Fond perdu',
        'Traits de coupe',
        'Traits aux cartes',
        'Les petits traits aux coins de chaque carte.',
      ];
      for (var i = 1; i < order.length; i++) {
        expect(
          _top(tester, order[i]),
          greaterThan(_top(tester, order[i - 1])),
          reason: order[i],
        );
      }
      expect(_inPanel(find.text('A4 · 210 × 297 mm')), findsOneWidget);
      // Q1 : « Perso » masquée.
      expect(_inPanel(find.text('Perso')), findsNothing);
      // Le recto-verso est dans son propre groupe.
      expect(_inPanel(find.text('Recto-verso')), findsNothing);
      expect(_inPanel(find.text('Dos des cartes')), findsNothing);
    });

    testWidgets('AC-5 - Recto-verso et dos : dos, note grisée sans verso', (
      tester,
    ) async {
      await _pump(tester, _print((p) => p.copyWith(duplex: Duplex.off)));
      await _open(tester, SettingsGroup.duplex);
      expect(_inPanel(find.text('Dos intégrés')), findsOneWidget);
      expect(_inPanel(find.text('Image choisie')), findsOneWidget);
      expect(find.byKey(ForgeKeys.backNone), findsOneWidget);
      expect(
        find.byKey(ForgeKeys.backPreset(BackPreset.classic)),
        findsWidgets,
      );
      expect(_greyed(tester, 'Dos intégrés'), isTrue);
      expect(_greyed(tester, 'Recto-verso'), isFalse);
      expect(
        _inPanel(find.text('Sans recto-verso, aucun verso n’est imprimé.')),
        findsOneWidget,
      );
    });

    testWidgets('AC-5 - Cartes et illustration (desktop)', (tester) async {
      await _pump(tester, _idle);
      await _open(tester, SettingsGroup.cards);
      expect(_detailTitle(tester), 'Cartes et illustration');
      expect(find.byKey(ForgeKeys.languageMenu), findsOneWidget);
      expect(find.byKey(ForgeKeys.illustrationUpscale), findsOneWidget);
      expect(
        _top(tester, 'Upscale de l’illustration'),
        greaterThan(_top(tester, 'Langue des cartes')),
      );
    });

    testWidgets('AC-5 - Langue de l’app', (tester) async {
      await _pump(tester, _idle);
      await _open(tester, SettingsGroup.language);
      expect(_detailTitle(tester), 'Langue de l’app');
      expect(find.byKey(ForgeKeys.displayLanguageRow), findsOneWidget);
    });

    testWidgets('AC-5 - Fichiers et moteur', (tester) async {
      await _pump(tester, _idle);
      await _open(tester, SettingsGroup.files);
      expect(_detailTitle(tester), 'Fichiers et moteur');
      for (final t in ['Dossier de sortie', 'Moteur d’upscale']) {
        expect(_inPanel(find.text(t)), findsOneWidget, reason: t);
      }
      expect(find.byKey(ForgeKeys.settingsSkipUpscale), findsOneWidget);
      expect(_inPanel(find.text('Vider le cache')), findsOneWidget);
      expect(_inPanel(find.text('Licences')), findsNothing);
    });

    testWidgets('AC-5 - À propos', (tester) async {
      await _pump(tester, _idle);
      await _open(tester, SettingsGroup.about);
      expect(_detailTitle(tester), 'À propos');
      expect(_inPanel(find.text('Licences')), findsOneWidget);
      expect(_inPanel(find.text('Dossier de sortie')), findsNothing);
    });
  });

  group('FT-132 AC-6 — grisés', () {
    testWidgets('AC-6 - Silhouette grise fond perdu et traits', (tester) async {
      await _pump(
        tester,
        _print((p) => p.copyWith(cutLayout: CutLayout.silhouette)),
      );
      for (final t in ['Fond perdu', 'Traits de coupe', 'Traits aux cartes']) {
        expect(_greyed(tester, t), isTrue, reason: t);
      }
      expect(_greyed(tester, 'Papier'), isFalse);
      expect(
        _inPanel(
          find.text(
            'Repères d’angle lus par la machine : fond perdu et traits sont '
            'désactivés.',
          ),
        ),
        findsOneWidget,
      );
      expect(
        _inPanel(find.text('Selon la disposition · Silhouette')),
        findsOneWidget,
      );
    });

    // R3 (AC-15, E2) : les traits aux cartes ne dépendent plus des traits de
    // coupe ; le grisé de R1 est levé.
    testWidgets('AC-6 / AC-15 - sans traits de coupe, rien n’est grisé', (
      tester,
    ) async {
      await _pump(tester, _print((p) => p.copyWith(cutMarks: CutMarks.none)));
      expect(_greyed(tester, 'Traits aux cartes'), isFalse);
      expect(_greyed(tester, 'Fond perdu'), isFalse);
      expect(_greyed(tester, 'Traits de coupe'), isFalse);
    });
  });

  group('FT-132 AC-7 — Couleur', () {
    testWidgets('AC-7 - ouvrir Couleur charge la carte d’exemple', (
      tester,
    ) async {
      final cubit = await _pump(tester, _idle);
      verifyNever(() => cubit.loadRenderSample());
      await _open(tester, SettingsGroup.duplex);
      verifyNever(() => cubit.loadRenderSample());
      await _open(tester, SettingsGroup.color);
      verify(() => cubit.loadRenderSample()).called(1);
      expect(_detailTitle(tester), 'Couleur');
      expect(find.byKey(ForgeKeys.colorSheetButton), findsOneWidget);
      expect(
        _inPanel(find.text('Chargez un deck pour voir l’aperçu.')),
        findsOneWidget,
      );
    });

    testWidgets('AC-7 - Personnalisé : bloc et curseurs', (tester) async {
      await _pump(
        tester,
        _print((p) => p.copyWith(colorPreset: ColorPreset.custom)),
      );
      await _open(tester, SettingsGroup.color);
      expect(find.byKey(ForgeKeys.colorMidtones), findsOneWidget);
      expect(find.byKey(ForgeKeys.colorVibrance), findsOneWidget);
    });
  });

  group('FT-132 AC-8 — web large', () {
    testWidgets('AC-8 - Cartes, Ce navigateur, calibrage au recto-verso', (
      tester,
    ) async {
      await _pump(tester, _idle, isWeb: true, size: const Size(1280, 800));
      expect(
        tester
            .widget<SettingsGroupRow>(
              find.byKey(ForgeKeys.settingsGroup(SettingsGroup.cards)),
            )
            .title,
        'Cartes',
      );
      expect(
        tester
            .widget<SettingsGroupRow>(
              find.byKey(ForgeKeys.settingsGroup(SettingsGroup.files)),
            )
            .title,
        'Ce navigateur',
      );
      await _open(tester, SettingsGroup.cards);
      expect(find.byKey(ForgeKeys.illustrationUpscale), findsNothing);
      await _open(tester, SettingsGroup.files);
      expect(find.byKey(ForgeKeys.calibrationButton), findsNothing);
      expect(_inPanel(find.text('Images')), findsOneWidget);
      expect(_inPanel(find.text('Dossier de sortie')), findsNothing);
      await _open(tester, SettingsGroup.duplex);
      expect(find.byKey(ForgeKeys.calibrationButton), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('FT-132 AC-9 — résumés', () {
    testWidgets('AC-9 - résumés des lignes', (tester) async {
      await _pump(
        tester,
        _print(
          (p) => p.copyWith(paper: PaperSize.a4, backPreset: BackPreset.proxy),
        ),
      );
      expect(_summary(tester, SettingsGroup.print), 'A4 · Massicot · 1 mm');
      expect(_summary(tester, SettingsGroup.duplex), 'Bord long · Proxy');
      expect(_summary(tester, SettingsGroup.cards), 'Anglais · 100 %');
      expect(_summary(tester, SettingsGroup.color), 'Neutre');
      expect(_summary(tester, SettingsGroup.language), 'Français');
      // Insécable entre le nombre et l'unité (A8).
      expect(
        _summary(tester, SettingsGroup.files),
        '${formatBytes(sampleCache.bytes)} de cache',
      );
    });

    testWidgets('AC-9 - Silhouette et recto seul', (tester) async {
      await _pump(
        tester,
        _print(
          (p) =>
              p.copyWith(cutLayout: CutLayout.silhouette, duplex: Duplex.off),
        ),
      );
      expect(_summary(tester, SettingsGroup.print), 'A3 · Silhouette');
      expect(_summary(tester, SettingsGroup.duplex), 'Désactivé');
    });
  });
}
