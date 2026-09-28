import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/color_correction.dart';
import 'package:proxyforge/features/forge/domain/models/border_color.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/models/render_sample.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/brand.dart';
import 'package:proxyforge/features/forge/presentation/widgets/corrected_image.dart';

import '../../../support/forge_fakes.dart';
import '../../../support/images.dart';

class MockForgeCubit extends MockCubit<ForgeState> implements ForgeCubit {}

const _windowSize = Size(960, 680 + BrandBar.height);

const _idle = ForgeState(
  settings: ForgeSettings(
    outputDir: '/out',
    model: 'realesrgan-x4plus',
    output: OutputKind.pdf,
  ),
  engine: readyEngine,
  cache: sampleCache,
);

ForgeState _withColor(
  ForgeState s, {
  ColorPreset preset = ColorPreset.neutral,
  OutputKind output = OutputKind.pdf,
  int midtones = 0,
  int vibrance = 0,
}) => s.copyWith(
  settings: s.settings.copyWith(
    output: output,
    print: s.settings.print.copyWith(
      colorPreset: preset,
      customMidtones: midtones,
      customVibrance: vibrance,
    ),
  ),
);

final _sample = RenderSample(
  key: const CardKey('otj-211'),
  name: 'Kambal, Profiteering Mayor',
  code: 'OTJ 211',
  thumbnailUrl: Uri.parse('https://c/kambal.jpg'),
  front: CardFace(side: FaceSide.front, imageUrl: Uri.parse('https://c/k.png')),
  borderColor: BorderColor.black,
);

Future<MockForgeCubit> _pump(WidgetTester tester, ForgeState state) async {
  tester.view.physicalSize = _windowSize;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cubit = MockForgeCubit();
  whenListen(cubit, const Stream<ForgeState>.empty(), initialState: state);
  when(() => cubit.loadRenderSample()).thenAnswer((_) async {});
  when(() => cubit.buildColorSheet()).thenAnswer((_) async {});
  await tester.pumpWidget(
    MaterialApp(
      theme: forgeTheme(Brightness.light),
      themeAnimationDuration: Duration.zero,
      home: BlocProvider<ForgeCubit>.value(
        value: cubit,
        child: const ForgePage(thumbnailImage: fakeThumbnail),
      ),
    ),
  );
  return cubit;
}

Future<MockForgeCubit> _openRender(
  WidgetTester tester,
  ForgeState state,
) async {
  final cubit = await _pump(tester, state.copyWith(settingsOpen: true));
  await tester.tap(find.byKey(ForgeKeys.settingsTab(SettingsTab.render)));
  await tester.pumpAndSettle();
  return cubit;
}

void main() {
  setUpAll(() => registerFallbackValue(ColorPreset.neutral));

  group('Réglages — onglet Rendu (FT-060 AC-6, AC-7)', () {
    testWidgets('Three tabs in order, opening Rendu loads the sample', (
      tester,
    ) async {
      final cubit = await _pump(tester, _idle.copyWith(settingsOpen: true));
      final deck = tester.getTopLeft(find.text('Deck')).dx;
      final render = tester.getTopLeft(find.text('Rendu')).dx;
      final install = tester.getTopLeft(find.text('Installation')).dx;
      expect(deck < render && render < install, isTrue);

      await tester.tap(find.byKey(ForgeKeys.settingsTab(SettingsTab.render)));
      await tester.pumpAndSettle();
      verify(() => cubit.loadRenderSample()).called(1);
    });

    testWidgets('Neutral defaults, no deck', (tester) async {
      await _openRender(tester, _idle);
      for (final copy in [
        'COULEUR D’IMPRESSION',
        '0 · 0 %',
        'Neutre',
        'Lumineux',
        'Vif',
        'Personnalisé',
        'Couleurs telles quelles.',
        'Chargez un deck pour voir l’aperçu.',
        'Planche couleur',
        'Chargez un deck : la planche utilise sa première carte.',
      ]) {
        expect(find.text(copy), findsOneWidget, reason: copy);
      }
      expect(find.byKey(ForgeKeys.settingsTabDot), findsNothing);
      expect(find.byKey(ForgeKeys.colorMidtones), findsNothing);
      final button = tester.widget<ButtonStyleButton>(
        find.ancestor(
          of: find.text('Planche couleur'),
          matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
        ),
      );
      expect(button.enabled, isFalse);
    });

    testWidgets('A preset shows its values, the note and the tab dot', (
      tester,
    ) async {
      final cubit = await _openRender(
        tester,
        _withColor(_idle, preset: ColorPreset.vivid),
      );
      expect(find.text('+15 · +40 %'), findsOneWidget);
      expect(
        find.text(
          'Corrige les impressions sombres. N’ajoutez pas de correction de '
          'couleur dans le pilote de l’imprimante : les deux '
          's’additionneraient.',
        ),
        findsOneWidget,
      );
      expect(find.byKey(ForgeKeys.settingsTabDot), findsOneWidget);

      await tester.tap(find.text('Lumineux'));
      verify(() => cubit.setColorPreset(ColorPreset.bright)).called(1);
    });

    testWidgets('Custom shows both sliders with their values', (tester) async {
      await _openRender(
        tester,
        _withColor(
          _idle,
          preset: ColorPreset.custom,
          midtones: 20,
          vibrance: 15,
        ),
      );
      expect(find.byKey(ForgeKeys.colorMidtones), findsOneWidget);
      expect(find.byKey(ForgeKeys.colorVibrance), findsOneWidget);
      for (final copy in ['Tons moyens', '+20', 'Vibrance', '+15 %']) {
        expect(find.text(copy), findsOneWidget, reason: copy);
      }
      expect(find.text('+20 · +15 %'), findsNothing);
      // FT-062 AC-3 : la vibrance va jusqu'à +80 %.
      final vibrance = tester.widget<Slider>(
        find.descendant(
          of: find.byKey(ForgeKeys.colorVibrance),
          matching: find.byType(Slider),
        ),
      );
      expect(vibrance.max, 80);
      expect(vibrance.divisions, 16);
    });

    testWidgets('A ready sample shows Avant / Après, Après corrected', (
      tester,
    ) async {
      await _openRender(
        tester,
        _withColor(
          _idle.copyWith(
            input: const PastedDecklist('1 Kambal (OTJ) 211'),
            renderSample: RenderSampleReady(_sample),
          ),
          preset: ColorPreset.vivid,
        ),
      );
      expect(find.text('Avant'), findsOneWidget);
      expect(find.text('Après'), findsOneWidget);
      final corrected = tester
          .widgetList<Image>(find.byType(Image))
          .where((i) => i.image is CorrectedImage);
      expect(corrected, hasLength(1));
      expect(
        (corrected.single.image as CorrectedImage).correction,
        ColorPreset.vivid.fixed,
      );
      expect(
        find.text('Imprimez, plastifiez, comparez, puis choisissez ci-dessus.'),
        findsOneWidget,
      );
    });

    testWidgets('Loading and failure states', (tester) async {
      await _openRender(
        tester,
        _idle.copyWith(
          input: const PastedDecklist('1 Kambal (OTJ) 211'),
          renderSample: const RenderSampleFailed('hors ligne'),
        ),
      );
      expect(
        find.text(
          'Aperçu indisponible : aucune carte du deck n’a pu être chargée.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('ZIP only greys the group and the button', (tester) async {
      final cubit = await _openRender(
        tester,
        _withColor(
          _idle.copyWith(input: const PastedDecklist('1 Kambal (OTJ) 211')),
          preset: ColorPreset.bright,
          output: OutputKind.zip,
        ),
      );
      expect(find.text('Le ZIP garde les couleurs d’origine.'), findsOneWidget);
      await tester.tap(find.text('Vif'), warnIfMissed: false);
      verifyNever(() => cubit.setColorPreset(any()));
      final button = tester.widget<ButtonStyleButton>(
        find.ancestor(
          of: find.text('Planche couleur'),
          matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
        ),
      );
      expect(button.enabled, isFalse);
    });

    testWidgets('FT-061 AC-5 - Legend while the sample is upscaled', (
      tester,
    ) async {
      await _openRender(
        tester,
        _idle.copyWith(
          input: const PastedDecklist('1 Kambal (OTJ) 211'),
          colorSheet: const ColorSheetRunning(upscaling: true),
        ),
      );
      expect(
        find.text('Upscale de la carte d’exemple (×2, ×4)…'),
        findsOneWidget,
      );
    });

    testWidgets('FT-067 AC-3 - Legend names the A3 upscale', (tester) async {
      await _openRender(
        tester,
        _idle.copyWith(
          input: const PastedDecklist('1 Kambal (OTJ) 211'),
          colorSheet: const ColorSheetRunning(upscaling: true, scales: '×2'),
        ),
      );
      expect(find.text('Upscale de la carte d’exemple (×2)…'), findsOneWidget);
    });

    testWidgets('Sheet status legends', (tester) async {
      await _openRender(
        tester,
        _idle.copyWith(
          input: const PastedDecklist('1 Kambal (OTJ) 211'),
          colorSheet: const ColorSheetReady(
            '/out/proxyforge-planche-couleur.pdf',
          ),
        ),
      );
      expect(
        find.text('Planche écrite : proxyforge-planche-couleur.pdf'),
        findsOneWidget,
      );
    });
  });

  group('Aperçu — couleurs d’impression (FT-060 AC-12)', () {
    ForgeState preview({required ColorPreset preset, bool on = false}) =>
        _withColor(
          _idle.copyWith(
            phase: ForgePhase.preview,
            input: const FileDecklist(name: 'deck-test.txt', text: '…'),
            preview: PreviewState(
              summary: const RunSummary(lineCount: 1, cardCount: 1),
              cards: [
                PreviewCard(
                  key: const CardKey('otj-211'),
                  originalKey: const CardKey('otj-211'),
                  name: 'Kambal, Profiteering Mayor',
                  set: 'otj',
                  number: '211',
                  qty: 1,
                  dfc: false,
                  thumbnailUrl: Uri.parse('https://c/kambal.jpg'),
                ),
              ],
              printColors: on,
            ),
          ),
          preset: preset,
        );

    testWidgets('Neutral: no toggle, no footer', (tester) async {
      await _pump(tester, preview(preset: ColorPreset.neutral));
      expect(find.byKey(ForgeKeys.previewPrintColors), findsNothing);
      expect(find.text('Vignettes en couleurs d’impression'), findsNothing);
    });

    testWidgets('A preset shows the toggle, off by default', (tester) async {
      final cubit = await _pump(tester, preview(preset: ColorPreset.vivid));
      expect(find.byKey(ForgeKeys.previewPrintColors), findsOneWidget);
      expect(find.text('Couleurs d’impression'), findsOneWidget);
      expect(find.text('Vignettes en couleurs d’impression'), findsNothing);
      expect(
        tester
            .widgetList<Image>(find.byType(Image))
            .where((i) => i.image is CorrectedImage),
        isEmpty,
      );
      await tester.tap(find.byKey(ForgeKeys.previewPrintColors));
      verify(() => cubit.togglePreviewPrintColors()).called(1);
    });

    testWidgets('On: corrected thumbnails and the footer', (tester) async {
      await _pump(tester, preview(preset: ColorPreset.vivid, on: true));
      expect(find.text('Vignettes en couleurs d’impression'), findsOneWidget);
      expect(find.text('Vif · +15 · +40 %'), findsOneWidget);
      expect(
        tester
            .widgetList<Image>(find.byType(Image))
            .where((i) => i.image is CorrectedImage),
        isNotEmpty,
      );
    });
  });
}
