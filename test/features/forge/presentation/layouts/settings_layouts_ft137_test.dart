import 'package:flutter/gestures.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/models/custom_layout.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/layout_source.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_forge_page.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/forge_segmented.dart';
import 'package:proxyforge/features/forge/presentation/widgets/layouts/layout_editor.dart';
import 'package:proxyforge/features/forge/presentation/widgets/layouts/layout_keys.dart';
import 'package:proxyforge/features/forge/presentation/widgets/layouts/layout_list.dart';
import 'package:proxyforge/features/forge/presentation/widgets/settings_groups.dart';

import '../../../../support/forge_fakes.dart';
import '../../../../support/images.dart';

class _MockCubit extends MockCubit<ForgeState> implements ForgeCubit {
  @override
  Future<Map<String, Uri>> firstPrintings(Set<String> names) async => const {};
}

/// FT-137 L2 (AC-12, AC-14, AC-17, AC-20) : la liste dans les Réglages,
/// l'éditeur plein écran, le toast et le téléphone, par la page.
void main() {
  setUpAll(() {
    registerFallbackValue(const FixedLayoutSource(CutLayout.guillotine));
  });

  final coin = CustomLayout.copyOf(
    CutLayout.guillotine,
    paper: PaperSize.a4,
    bleed: Bleed.mm1,
    id: 'a1',
    name: 'Massicot sans le coin',
  ).toggleBlank((2, 2));
  final serree = CustomLayout.copyOf(
    CutLayout.silhouette,
    paper: PaperSize.a4,
    bleed: Bleed.mm1,
    id: 'b2',
    name: 'Silhouette serrée',
  );

  ForgeState state({String? active = 'a1'}) {
    var print = const PrintSettings(paper: PaperSize.a4)
        .saveLayout(coin)
        .saveLayout(serree);
    if (active != null) print = print.withLayout(active);
    return ForgeState(
      settings: ForgeSettings(
        outputDir: '/out',
        model: 'realesrgan-x4plus',
        print: print,
      ),
      engine: readyEngine,
      cache: sampleCache,
      settingsOpen: true,
    );
  }

  Future<_MockCubit> pump(
    WidgetTester tester,
    ForgeState s, {
    bool mobile = false,
  }) async {
    tester.view.physicalSize = mobile
        ? const Size(402, 874)
        : const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final cubit = _MockCubit();
    whenListen(cubit, const Stream<ForgeState>.empty(), initialState: s);
    when(() => cubit.loadRenderSample()).thenAnswer((_) async {});
    await tester.pumpWidget(
      MaterialApp(
        theme: forgeTheme(Brightness.dark),
        themeAnimationDuration: Duration.zero,
        home: BlocProvider<ForgeCubit>.value(
          value: cubit,
          child: mobile
              ? MobileForgePage(thumbnailImage: fakeThumbnail)
              : ForgePage(thumbnailImage: fakeThumbnail),
        ),
      ),
    );
    await tester.pump();
    return cubit;
  }

  testWidgets('AC-12 : la liste remplace le segmenté (Q10) ; résumé, bloc', (
    tester,
  ) async {
    await pump(tester, state());
    expect(find.byType(LayoutList), findsOneWidget);
    expect(find.byType(ForgeSegmented<CutLayout>), findsNothing);
    expect(find.textContaining('cartes par feuille'), findsNothing);
    expect(find.text('Disposition'), findsOneWidget);
    expect(
      find.text('Selon la disposition · Massicot sans le coin'),
      findsOneWidget,
    );
    final row = tester.widget<SettingsGroupRow>(
      find.byKey(ForgeKeys.settingsGroup(SettingsGroup.print)),
    );
    expect(row.summary, 'A4 · Massicot sans le coin · 1 mm');
  });

  testWidgets('AC-12 : les gestes de la liste vont au cubit', (tester) async {
    final cubit = await pump(tester, state());
    await tester.tap(find.byKey(LayoutKeys.custom('b2')));
    verify(() => cubit.selectLayout('b2')).called(1);
    await tester.tap(find.byKey(LayoutKeys.fixed(CutLayout.press)));
    verify(() => cubit.setCutLayout(CutLayout.press)).called(1);
    await tester.tap(find.byKey(LayoutKeys.edit('a1')));
    verify(() => cubit.openLayoutEditor('a1')).called(1);
    await tester.tap(find.byKey(LayoutKeys.duplicate('a1')));
    verify(() => cubit.duplicateLayout(const CustomLayoutSource('a1')))
        .called(1);
  });

  testWidgets('AC-13 : « Nouvelle disposition… » puis « Créer et modifier »', (
    tester,
  ) async {
    final cubit = await pump(tester, state());
    await tester.tap(find.byKey(LayoutKeys.newLayout));
    await tester.pumpAndSettle();
    expect(find.text('Nouvelle disposition'), findsOneWidget);
    await tester.tap(find.byKey(LayoutKeys.createAndEdit));
    await tester.pumpAndSettle();
    verify(
      () => cubit.createLayout(
        const FixedLayoutSource(CutLayout.guillotine),
        name: 'Massicot — copie',
      ),
    ).called(1);
    expect(find.text('Nouvelle disposition'), findsNothing);
  });

  testWidgets('AC-17 : supprimer la perso en cours demande confirmation', (
    tester,
  ) async {
    final cubit = await pump(tester, state());
    await tester.tap(find.byKey(LayoutKeys.delete('a1')));
    await tester.pumpAndSettle();
    expect(find.text('Supprimer cette disposition ?'), findsOneWidget);
    expect(
      find.text(
        '« Massicot sans le coin » est la disposition en cours. Après la '
        'suppression, l’impression revient à Massicot.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    verifyNever(() => cubit.deleteLayout(any()));
    await tester.tap(find.byKey(LayoutKeys.delete('a1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(LayoutKeys.confirmDelete));
    await tester.pumpAndSettle();
    verify(() => cubit.deleteLayout('a1')).called(1);
  });

  testWidgets('AC-17 : une autre se supprime sans dialogue ; le toast', (
    tester,
  ) async {
    final cubit = await pump(tester, state(active: null));
    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await gesture.addPointer(location: Offset.zero);
    addTearDown(gesture.removePointer);
    await gesture.moveTo(tester.getCenter(find.byKey(LayoutKeys.custom('b2'))));
    await tester.pump();
    await tester.tap(find.byKey(LayoutKeys.delete('b2')));
    await tester.pumpAndSettle();
    expect(find.text('Supprimer cette disposition ?'), findsNothing);
    verify(() => cubit.deleteLayout('b2')).called(1);

    final toast = await pump(
      tester,
      state(active: null)
          .copyWith(layoutUndo: LayoutUndo(layout: serree, index: 1)),
    );
    expect(find.text('« Silhouette serrée » supprimée'), findsOneWidget);
    // Le toast monte en 200 ms (FT-128, MA8).
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(LayoutKeys.undoDelete));
    verify(toast.undoLayoutDelete).called(1);
  });

  testWidgets('AC-14 : l’éditeur occupe la fenêtre', (tester) async {
    final cubit = await pump(tester, state().copyWith(layoutEditor: 'a1'));
    expect(find.byType(LayoutEditor), findsOneWidget);
    expect(find.text('Massicot sans le coin'), findsWidgets);
    await tester.tap(find.byKey(LayoutKeys.slot(9)));
    await tester.pump();
    await tester.tap(find.byKey(LayoutKeys.save));
    await tester.pump();
    verify(() => cubit.saveLayout(coin.filled())).called(1);
    await tester.tap(find.byKey(LayoutKeys.cancel));
    verify(cubit.closeLayoutEditor).called(1);
  });

  testWidgets('AC-20 : téléphone, liste sans actions, note', (tester) async {
    final cubit = await pump(tester, state(), mobile: true);
    expect(find.byType(LayoutList), findsOneWidget);
    expect(find.byKey(LayoutKeys.newLayout), findsNothing);
    expect(find.byKey(LayoutKeys.edit('a1')), findsNothing);
    expect(
      find.text(
        'Créer ou modifier une disposition : sur ordinateur, dans '
        'proxyforge Desktop ou sur le web.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(LayoutKeys.custom('b2')));
    verify(() => cubit.selectLayout('b2')).called(1);
  });
}
