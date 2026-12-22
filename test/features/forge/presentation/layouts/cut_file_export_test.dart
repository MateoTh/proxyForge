import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/game/card_format.dart';
import 'package:proxyforge/features/forge/domain/models/custom_layout.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/forge_buttons.dart';
import 'package:proxyforge/features/forge/presentation/widgets/layouts/layout_editor.dart';
import 'package:proxyforge/features/forge/presentation/widgets/layouts/layout_keys.dart';
import 'package:proxyforge/l10n/app_strings_en.dart';
import 'package:proxyforge/l10n/app_strings_fr.dart';

import '../../../../support/forge_fakes.dart';
import '../../../../support/images.dart';

class _MockCubit extends MockCubit<ForgeState> implements ForgeCubit {
  @override
  Future<Map<String, Uri>> firstPrintings(Set<String> names) async => const {};
}

/// FT-137 L3 (AC-25, H5) : le bouton « Exporter le fichier de coupe
/// (.studio3) » du pied d'ED7 et le toast qui suit.
void main() {
  CustomLayout copy(CutLayout kind, {PaperSize paper = PaperSize.a4}) =>
      CustomLayout.copyOf(
        kind,
        paper: paper,
        bleed: Bleed.mm1,
        id: 'x',
        name: 'Silhouette serrée',
      );

  late List<String> events;

  Future<void> pumpEditor(
    WidgetTester tester,
    CustomLayout layout, {
    CardFormat format = CardFormat.magic,
  }) async {
    events = [];
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var current = layout;
    await tester.pumpWidget(
      MaterialApp(
        theme: forgeTheme(Brightness.dark),
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => LayoutEditor(
              layout: current,
              bleed: Bleed.mm1,
              format: format,
              takenNames: const {'Massicot', 'Presse', 'Silhouette'},
              onSave: (l) => setState(() => current = l),
              onClose: () => events.add('close'),
              onDuplicate: () => events.add('duplicate'),
              onDelete: () => events.add('delete'),
              onExportCutFile: () => events.add('export'),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  ForgeSecondaryButton exportButton(WidgetTester tester) =>
      tester.widget<ForgeSecondaryButton>(find.byKey(LayoutKeys.exportCutFile));

  testWidgets('ED7 : le bouton est dans le pied, avant « Annuler », et '
      'exporte', (tester) async {
    await pumpEditor(tester, copy(CutLayout.silhouette));
    expect(
      find.text('Exporter le fichier de coupe (.studio3)'),
      findsOneWidget,
    );
    final button = tester.getCenter(find.byKey(LayoutKeys.exportCutFile));
    final cancel = tester.getCenter(find.byKey(LayoutKeys.cancel));
    expect(button.dx, lessThan(cancel.dx));
    expect(button.dy, closeTo(cancel.dy, 1));
    await tester.tap(find.byKey(LayoutKeys.exportCutFile));
    await tester.pump();
    expect(events, ['export']);
    expect(
      find.text(
        'Fichier de coupe : seulement en A4, pour des cartes de '
        '63 × 88 mm.',
      ),
      findsNothing,
    );
  });

  testWidgets('grisé tant qu’il reste des modifications', (tester) async {
    await pumpEditor(tester, copy(CutLayout.silhouette));
    await tester.tap(find.byKey(LayoutKeys.slot(8)));
    await tester.pump();
    expect(exportButton(tester).onPressed, isNull);
    await tester.tap(find.byKey(LayoutKeys.save));
    await tester.pump();
    expect(exportButton(tester).onPressed, isNotNull);
  });

  testWidgets('grisé avec une erreur (hors de la zone des repères)', (
    tester,
  ) async {
    await pumpEditor(tester, copy(CutLayout.silhouette).withGapX(10));
    expect(exportButton(tester).onPressed, isNull);
  });

  testWidgets('cartes Pokémon (63 × 88) : le bouton aussi', (tester) async {
    await pumpEditor(
      tester,
      copy(CutLayout.silhouette),
      format: CardFormat.pokemon,
    );
    expect(find.byKey(LayoutKeys.exportCutFile), findsOneWidget);
  });

  testWidgets('ED12 : copie de Silhouette pour Letter, pas de bouton', (
    tester,
  ) async {
    await pumpEditor(
      tester,
      copy(CutLayout.silhouette, paper: PaperSize.letter),
    );
    expect(find.byKey(LayoutKeys.exportCutFile), findsNothing);
    expect(
      find.text(
        'Fichier de coupe : seulement en A4, pour des cartes de '
        '63 × 88 mm.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('copie de Massicot : pas de bouton', (tester) async {
    await pumpEditor(tester, copy(CutLayout.guillotine));
    expect(find.byKey(LayoutKeys.exportCutFile), findsNothing);
  });

  test('H5 : textes en français et en anglais', () {
    const fr = AppStringsFr();
    const en = AppStringsEn();
    expect(fr.exportCutFile, 'Exporter le fichier de coupe (.studio3)');
    expect(en.exportCutFile, 'Export the cut file (.studio3)');
    expect(fr.cutFileSaved, 'Fichier de coupe enregistré');
    expect(en.cutFileSaved, 'Cut file saved');
    expect(fr.cutFileFailed, 'Le fichier de coupe n’a pas pu être écrit.');
    expect(en.cutFileFailed, 'The cut file could not be written.');
  });

  group('par la page', () {
    final serree = CustomLayout.copyOf(
      CutLayout.silhouette,
      paper: PaperSize.a4,
      bleed: Bleed.mm1,
      id: 'b2',
      name: 'Silhouette serrée',
    );

    ForgeState state({CutFileNotice? notice}) => ForgeState(
      settings: ForgeSettings(
        outputDir: '/out',
        model: 'realesrgan-x4plus',
        print: const PrintSettings(paper: PaperSize.a4).saveLayout(serree),
      ),
      engine: readyEngine,
      cache: sampleCache,
      settingsOpen: true,
      layoutEditor: 'b2',
      cutFileNotice: notice,
    );

    Future<_MockCubit> pump(WidgetTester tester, ForgeState s) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final cubit = _MockCubit();
      whenListen(cubit, const Stream<ForgeState>.empty(), initialState: s);
      when(() => cubit.loadRenderSample()).thenAnswer((_) async {});
      when(() => cubit.exportCutFile(any())).thenAnswer((_) async {});
      await tester.pumpWidget(
        MaterialApp(
          theme: forgeTheme(Brightness.dark),
          themeAnimationDuration: Duration.zero,
          home: BlocProvider<ForgeCubit>.value(
            value: cubit,
            child: ForgePage(thumbnailImage: fakeThumbnail),
          ),
        ),
      );
      await tester.pump();
      return cubit;
    }

    testWidgets('le bouton va au cubit', (tester) async {
      final cubit = await pump(tester, state());
      await tester.tap(find.byKey(LayoutKeys.exportCutFile));
      await tester.pump();
      verify(() => cubit.exportCutFile('b2')).called(1);
    });

    testWidgets('toast « Fichier de coupe enregistré », fermé seul', (
      tester,
    ) async {
      final cubit = await pump(tester, state(notice: CutFileNotice.saved));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(LayoutKeys.cutFileToast), findsOneWidget);
      expect(find.text('Fichier de coupe enregistré'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      verify(cubit.dismissCutFileNotice).called(1);
    });

    testWidgets('toast d’erreur', (tester) async {
      await pump(tester, state(notice: CutFileNotice.failed));
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        find.text('Le fichier de coupe n’a pas pu être écrit.'),
        findsOneWidget,
      );
    });
  });
}
