import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/color_correction.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/engine_status.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/formats.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_text.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/settings_groups.dart';
import 'package:proxyforge/features/forge/presentation/widgets/settings_panel.dart';

import '../../../support/forge_fakes.dart';
import '../../../support/images.dart';

/// FT-100 : panneau Réglages desktop (maquette page 5, S1 à S5).
class _MockCubit extends MockCubit<ForgeState> implements ForgeCubit {
  // FT-105, FT-107 : la planche de l'accueil demande ses premières
  // impressions ; le cubit simulé n'en trouve aucune.
  @override
  Future<Map<String, Uri>> firstPrintings(Set<String> names) async => const {};
}

// Fenêtre de référence (FT-039 : 680 de contenu sous l'ancienne barre de
// 38 ; FT-107 : la barre fait 64).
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

Future<_MockCubit> _pump(WidgetTester tester, ForgeState state) async {
  tester.view.physicalSize = _windowSize;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cubit = _MockCubit();
  whenListen(cubit, const Stream<ForgeState>.empty(), initialState: state);
  when(() => cubit.loadRenderSample()).thenAnswer((_) async {});
  when(() => cubit.chooseOutputDir()).thenAnswer((_) async {});
  when(() => cubit.setPreferredLanguage(any())).thenAnswer((_) async {});
  when(() => cubit.chooseBackPreset(any())).thenAnswer((_) async {});
  await tester.pumpWidget(
    MaterialApp(
      theme: forgeTheme(Brightness.light),
      themeAnimationDuration: Duration.zero,
      home: BlocProvider<ForgeCubit>.value(
        value: cubit,
        child: const ForgePage(thumbnailImage: fakeThumbnail, isWeb: false),
      ),
    ),
  );
  await tester.pump();
  return cubit;
}

/// FT-132 : les onglets laissent place aux groupes.
Future<void> _group(WidgetTester tester, SettingsGroup group) async {
  await tester.tap(find.byKey(ForgeKeys.settingsGroup(group)));
  await tester.pumpAndSettle();
}

Finder _inPanel(Finder f) =>
    find.descendant(of: find.byType(SettingsPanel), matching: f);

double _top(WidgetTester tester, String text) =>
    tester.getTopLeft(_inPanel(find.text(text)).first).dy;

TextStyle _style(WidgetTester tester, String text) =>
    tester.widget<Text>(_inPanel(find.text(text)).first).style!;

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

  group('FT-100 — copy', () {
    test('AC-2 - ligne de grille : papier et orientation en tête', () {
      expect(
        gridSlug(const PrintSettings(paper: PaperSize.a4)),
        'A4 portrait · 3 × 3 → 9 cartes par feuille',
      );
      expect(
        gridSlug(const PrintSettings()),
        'A3 paysage · 2 × (3 × 3) → 18 cartes par feuille',
      );
      expect(duplexLabel(Duplex.shortEdge), 'Bord court');
    });

    test('AC-3 - la note du Deck ne garde que ce qui informe', () {
      const off = PrintSettings(paper: PaperSize.a4, duplex: Duplex.off);
      expect(settingsPrintNote(off), isNull);
      const long = PrintSettings(paper: PaperSize.a4);
      expect(settingsPrintNote(long), '${duplexFlipPhrase(long)}.');
      const silhouette = PrintSettings(
        paper: PaperSize.a4,
        duplex: Duplex.off,
        cutLayout: CutLayout.silhouette,
      );
      expect(settingsPrintNote(silhouette), silhouetteNote(PaperSize.a4));
    });

    test('AC-6 - phrase des planches, remplacée par leur état', () {
      expect(
        calibrationInlineHelp,
        'Vérifie l’échelle à 100 % et l’alignement recto-verso.',
      );
      expect(calibrationInlineNote(null), calibrationInlineHelp);
      expect(
        calibrationInlineNote(const CalibrationRunning()),
        'Écriture de la planche…',
      );
      expect(
        calibrationInlineNote(const CalibrationReady('/out/cal.pdf')),
        'Planche écrite : cal.pdf',
      );
      expect(cacheImagesTitle, 'Cache des images');
    });
  });

  // FT-132 : les mesures FT-100 du Deck, réparties dans les groupes
  // Impression, Recto-verso et dos, Cartes et illustration.
  group('FT-100 / FT-132 — Impression, Recto-verso, Cartes', () {
    testWidgets('AC-1 - en-tête et titre du détail en title gras, lignes de '
        'groupe en body gras', (tester) async {
      await _pump(tester, _idle);
      final header = _style(tester, 'Réglages');
      expect(header.fontSize, ForgeSize.title);
      expect(header.fontWeight, FontWeight.w700);
      final detail = tester
          .widget<Text>(find.byKey(ForgeKeys.settingsDetailTitle))
          .style!;
      expect(detail.fontSize, ForgeSize.title);
      expect(detail.fontWeight, FontWeight.w700);
      for (final title in ['Impression', 'Recto-verso et dos']) {
        final s = _style(tester, title);
        expect(s.fontSize, ForgeSize.body, reason: title);
        expect(s.fontWeight, FontWeight.w700, reason: title);
      }
      expect(_inPanel(find.text('IMPRESSION')), findsNothing);
      expect(_style(tester, 'Fond perdu').fontSize, ForgeSize.body);
    });

    testWidgets('AC-2 - ordre du Deck et copy', (tester) async {
      final state = _print((p) => p.copyWith(paper: PaperSize.a4));
      await _pump(tester, state);
      final order = [
        'Papier',
        // FT-137 (Q10) : la liste « Disposition » remplace le segmenté et
        // la ligne de grille.
        'Disposition',
        'Fond perdu',
        'Traits de coupe',
        'Traits aux cartes',
      ];
      for (var i = 1; i < order.length; i++) {
        expect(
          _top(tester, order[i - 1]) < _top(tester, order[i]),
          isTrue,
          reason: '${order[i - 1]} avant ${order[i]}',
        );
      }
      // Recto-verso, dos, langue et calibrage ont leur groupe.
      for (final gone in [
        'Bord court',
        'Dos des cartes',
        'Langue des cartes',
        'Planche de calibrage',
        preferredLanguageLabel,
        preferredLanguageNote,
        'Désactivé : le verso occupe l’emplacement suivant.',
        calibrationHelp,
        'court',
      ]) {
        expect(_inPanel(find.text(gone)), findsNothing, reason: gone);
      }
      expect(
        _inPanel(find.textContaining(registrationMarksNote)),
        findsNothing,
      );
    });

    testWidgets('AC-3 - recto-verso actif : phrase du retournement', (
      tester,
    ) async {
      final state = _print((p) => p.copyWith(paper: PaperSize.a4));
      await _pump(tester, state);
      await _group(tester, SettingsGroup.duplex);
      expect(
        _inPanel(find.text(settingsPrintNote(state.settings.print)!)),
        findsOneWidget,
      );
    });

    testWidgets('AC-3 - Silhouette : consignes, gabarits, lignes grisées', (
      tester,
    ) async {
      final state = _print(
        (p) => p.copyWith(
          paper: PaperSize.a4,
          duplex: Duplex.off,
          cutLayout: CutLayout.silhouette,
        ),
      );
      await _pump(tester, state);
      expect(_inPanel(find.text(silhouetteNote(PaperSize.a4))), findsOneWidget);
      expect(_inPanel(find.text(silhouetteTemplatesNote)), findsOneWidget);
      for (final row in [
        'Fond perdu',
        'Traits de coupe',
        'Traits aux cartes',
      ]) {
        expect(_greyed(tester, row), isTrue, reason: row);
      }
      expect(_greyed(tester, 'Disposition'), isFalse);
    });

    testWidgets('AC-4 - cases du dos : 72 de large, vignette 48 × 67', (
      tester,
    ) async {
      final cubit = await _pump(tester, _idle);
      await _group(tester, SettingsGroup.duplex);
      final cell = find.byKey(ForgeKeys.backPreset(BackPreset.classic));
      expect(tester.getSize(cell).width, 72);
      expect(
        tester.getSize(find.descendant(of: cell, matching: find.byType(Image))),
        const Size(48, 67),
      );
      await tester.ensureVisible(cell);
      await tester.tap(cell);
      verify(() => cubit.chooseBackPreset(BackPreset.classic)).called(1);
      expect(
        _inPanel(find.textContaining('sur tous les versos')),
        findsNothing,
      );
    });

    testWidgets('AC-5 - Langue des cartes : une ligne, menu de 200', (
      tester,
    ) async {
      final cubit = await _pump(tester, _idle);
      await _group(tester, SettingsGroup.cards);
      // FT-132 : libellé de réglage, 14 `fg3` sans gras.
      final label = _style(tester, languageGroupTitle);
      expect(label.fontSize, ForgeSize.body);
      expect(label.fontWeight, isNot(FontWeight.w700));
      final menu = find.byKey(ForgeKeys.languageMenu);
      expect(tester.getSize(menu), const Size(200, 32));
      expect(
        (tester.getCenter(menu).dy - _top(tester, languageGroupTitle)).abs(),
        lessThan(20),
      );
      await tester.ensureVisible(menu);
      await tester.tap(menu);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ForgeKeys.languageOption(CardLanguage.fr)));
      await tester.pumpAndSettle();
      verify(() => cubit.setPreferredLanguage(CardLanguage.fr)).called(1);
    });

    testWidgets('AC-6 - calibrage : bouton et phrase sur une ligne', (
      tester,
    ) async {
      await _pump(tester, _idle);
      await _group(tester, SettingsGroup.duplex);
      final button = find.byKey(ForgeKeys.calibrationButton);
      await tester.ensureVisible(button);
      expect(tester.getSize(button).height, 32);
      expect(
        (tester.getCenter(button).dy -
                tester.getCenter(_inPanel(find.text(calibrationInlineHelp))).dy)
            .abs(),
        lessThan(12),
      );
    });

    testWidgets('AC-6 - calibrage en écriture : l\'état remplace la phrase', (
      tester,
    ) async {
      await _pump(
        tester,
        _idle.copyWith(calibration: const CalibrationRunning()),
      );
      await _group(tester, SettingsGroup.duplex);
      expect(_inPanel(find.text('Écriture de la planche…')), findsOneWidget);
      expect(_inPanel(find.text(calibrationInlineHelp)), findsNothing);
    });
  });

  group('FT-100 — Rendu (S3, S4)', () {
    testWidgets('AC-7 - illustration : valeur dans la ligne titre', (
      tester,
    ) async {
      await _pump(tester, _idle);
      await _group(tester, SettingsGroup.cards);
      final title = _style(tester, illustrationGroupTitle);
      expect(title.fontSize, ForgeSize.body);
      expect(title.fontWeight, FontWeight.w700);
      expect(
        (_top(tester, illustrationGroupTitle) - _top(tester, '100 %')).abs(),
        lessThan(6),
      );
      expect(
        tester.getSize(find.byKey(ForgeKeys.illustrationUpscale)).height,
        20,
      );
      expect(_inPanel(find.text(illustrationMinLabel)), findsOneWidget);
      expect(_inPanel(find.text('COULEUR D’IMPRESSION')), findsNothing);
      expect(_inPanel(find.text(colorGroupTitle)), findsOneWidget);
    });

    testWidgets('AC-7 - Personnalisé : libellés au-dessus, résumé gardé', (
      tester,
    ) async {
      final state = _print(
        (p) => p.copyWith(
          colorPreset: ColorPreset.custom,
          customMidtones: 15,
          customVibrance: 25,
        ),
      );
      final cubit = await _pump(tester, state);
      await _group(tester, SettingsGroup.color);
      // FT-132 : le nom du préréglage résume la ligne du groupe (RB4).
      expect(_inPanel(find.text('Personnalisé')), findsNWidgets(3));
      // FT-132 (RB4) : la note du pilote suit la paire, aussi en Personnalisé.
      expect(_inPanel(find.text(colorActiveNote)), findsOneWidget);
      final slider = find.byKey(ForgeKeys.colorMidtones);
      await tester.ensureVisible(slider);
      expect(tester.getSize(slider).height, 20);
      expect(
        _top(tester, colorMidtonesLabel) < tester.getTopLeft(slider).dy,
        isTrue,
      );
      expect(
        (_top(tester, colorMidtonesLabel) - _top(tester, '+15')).abs(),
        lessThan(6),
      );
      await tester.tapAt(tester.getCenter(slider) + const Offset(60, 0));
      verify(() => cubit.setCustomMidtones(any())).called(greaterThan(0));
    });

    testWidgets('AC-6 - planche couleur : bouton et phrase sur une ligne', (
      tester,
    ) async {
      await _pump(
        tester,
        _idle.copyWith(input: const PastedDecklist('1 Sol Ring')),
      );
      await _group(tester, SettingsGroup.color);
      final button = find.byKey(ForgeKeys.colorSheetButton);
      await tester.ensureVisible(button);
      expect(tester.getSize(button).height, 32);
      expect(
        (tester.getCenter(button).dy -
                tester.getCenter(_inPanel(find.text(colorSheetHelp))).dy)
            .abs(),
        lessThan(12),
      );
    });
  });

  group('FT-100 — Installation (S5)', () {
    testWidgets('AC-8 - moteur intégré et modèle, cache des images', (
      tester,
    ) async {
      final cubit = await _pump(tester, _idle);
      await _group(tester, SettingsGroup.files);
      expect(_inPanel(find.text(bundledEnginePath)), findsOneWidget);
      expect(_inPanel(find.text('realesrgan-x4plus')), findsOneWidget);
      expect(_inPanel(find.text(cacheImagesTitle)), findsOneWidget);
      // FT-132 : les licences vont dans « À propos ».
      expect(_inPanel(find.text('Licences')), findsNothing);
      expect(_inPanel(find.text(skipUpscaleLabel)), findsOneWidget);
      for (final gone in [engineAutoLabel, skipUpscaleHelp, 'CACHE']) {
        expect(_inPanel(find.text(gone)), findsNothing, reason: gone);
      }
      expect(_style(tester, 'Dossier de sortie').fontWeight, FontWeight.w700);
      await tester.tap(_inPanel(find.text('Modifier…')));
      verify(() => cubit.chooseOutputDir()).called(1);
    });

    testWidgets('AC-8 - moteur indisponible', (tester) async {
      await _pump(tester, _idle.copyWith(engine: const EngineUnavailable()));
      await _group(tester, SettingsGroup.files);
      expect(_inPanel(find.text(engineUnavailableLabel)), findsOneWidget);
      expect(_inPanel(find.text('realesrgan-x4plus')), findsNothing);
    });
  });
}
