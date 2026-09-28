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

ForgeState _illu(ForgeState s, {int percent = 100, bool skip = false}) =>
    s.copyWith(
      settings: s.settings.copyWith(
        illustrationUpscale: percent,
        skipUpscale: skip,
      ),
    );

ForgeState _preview({int percent = 100}) => _illu(
  _idle.copyWith(
    phase: ForgePhase.preview,
    input: const FileDecklist(name: 'deck-test.txt', text: '…'),
    preview: PreviewState(
      summary: const RunSummary(lineCount: 3, cardCount: 3),
      cards: [
        for (final (k, name, unknown) in [
          ('otj-211', 'Kambal, Profiteering Mayor', false),
          ('c21-263', 'Sol Ring', true),
          ('2ed-162', 'Lightning Bolt', true),
        ])
          PreviewCard(
            key: CardKey(k),
            originalKey: CardKey(k),
            name: name,
            set: k.split('-')[0],
            number: k.split('-')[1],
            qty: 1,
            dfc: false,
            thumbnailUrl: Uri.parse('https://c/$k.jpg'),
            unknownFrame: unknown,
          ),
      ],
    ),
  ),
  percent: percent,
);

void main() {
  setUpAll(() => registerFallbackValue(ColorPreset.neutral));

  group('FT-063 AC-5 — Rendu tab, illustration upscale', () {
    testWidgets('Default: 100 %, bounds, note, no dot, above Couleur', (
      tester,
    ) async {
      await _openRender(tester, _idle);
      for (final copy in [
        'Upscale de l’illustration',
        '100 %',
        'Texte seul',
        'Toute la carte',
        'Le texte est toujours upscalé. En baissant ce réglage, '
            'l’illustration garde le grain de l’image d’origine.',
      ]) {
        expect(find.text(copy), findsOneWidget, reason: copy);
      }
      expect(find.byKey(ForgeKeys.illustrationUpscale), findsOneWidget);
      expect(find.byKey(ForgeKeys.settingsTabDot), findsNothing);
      expect(
        tester.getTopLeft(find.text('Upscale de l’illustration')).dy <
            tester.getTopLeft(find.text('Couleur d’impression')).dy,
        isTrue,
      );
    });

    testWidgets('30 %: value, dot, and the slider calls the Cubit', (
      tester,
    ) async {
      final cubit = await _openRender(tester, _illu(_idle, percent: 30));
      expect(find.text('30 %'), findsOneWidget);
      expect(find.byKey(ForgeKeys.settingsTabDot), findsOneWidget);
      final slider = tester.widget<Slider>(
        find.descendant(
          of: find.byKey(ForgeKeys.illustrationUpscale),
          matching: find.byType(Slider),
        ),
      );
      expect(slider.divisions, 10);
      slider.onChanged!(70);
      verify(() => cubit.setIllustrationUpscale(70)).called(1);
    });

    testWidgets('"Ne pas upscaler": greyed with its note', (tester) async {
      await _openRender(tester, _illu(_idle, percent: 30, skip: true));
      expect(find.text('Upscale désactivé dans Installation.'), findsOneWidget);
      expect(
        find.ancestor(
          of: find.byKey(ForgeKeys.illustrationUpscale),
          matching: find.byType(IgnorePointer),
        ),
        findsWidgets,
      );
      final ignoring = tester
          .widgetList<IgnorePointer>(
            find.ancestor(
              of: find.byKey(ForgeKeys.illustrationUpscale),
              matching: find.byType(IgnorePointer),
            ),
          )
          .any((w) => w.ignoring);
      expect(ignoring, isTrue);
    });

    testWidgets('Below 100 %, unrecognised frames are counted', (tester) async {
      await _openRender(tester, _preview(percent: 30));
      expect(find.text('2 cartes en upscale complet'), findsOneWidget);
    });

    testWidgets('At 100 %, no count', (tester) async {
      await _openRender(tester, _preview());
      expect(find.textContaining('en upscale complet'), findsNothing);
    });
  });

  group('FT-063 AC-6 — preview badge', () {
    testWidgets('Below 100 %: badge on unrecognised frames only', (
      tester,
    ) async {
      await _pump(tester, _preview(percent: 30));
      expect(
        find.byKey(ForgeKeys.cardFrameBadge(const CardKey('c21-263'))),
        findsOneWidget,
      );
      expect(
        find.byKey(ForgeKeys.cardFrameBadge(const CardKey('otj-211'))),
        findsNothing,
      );
      expect(
        find.byTooltip('Cadre non reconnu : upscale complet'),
        findsNWidgets(2),
      );
    });

    testWidgets('At 100 %: no badge', (tester) async {
      await _pump(tester, _preview());
      expect(
        find.byTooltip('Cadre non reconnu : upscale complet'),
        findsNothing,
      );
    });
  });
}
