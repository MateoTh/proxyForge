// FT-132 R3 (AC-13, AC-15) : la ligne « Détail » des traits aux cartes et
// son bloc (maquette refs/reglages-refonte RB1, RB2, RB16), grand et petit
// écran. R4 (AC-16) : « Cartes à deux côtés » (RB5, RB14, RB15).
import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_keys.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/settings_groups.dart';

import '../../../support/forge_fakes.dart';
import '../../../support/images.dart';

class _MockCubit extends MockCubit<ForgeState> implements ForgeCubit {
  @override
  Future<Map<String, Uri>> firstPrintings(Set<String> names) async => const {};
}

const _idle = ForgeState(
  settings: ForgeSettings(
    outputDir: '/out',
    model: 'realesrgan-x4plus',
    print: PrintSettings(paper: PaperSize.a4, bleed: Bleed.mm1),
  ),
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
  bool phone = false,
}) async {
  tester.view.physicalSize = phone
      ? const Size(390, 844)
      : const Size(960, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cubit = _MockCubit();
  whenListen(cubit, const Stream<ForgeState>.empty(), initialState: state);
  when(() => cubit.loadRenderSample()).thenAnswer((_) async {});
  await tester.pumpWidget(
    MaterialApp(
      theme: forgeTheme(Brightness.dark),
      themeAnimationDuration: Duration.zero,
      home: BlocProvider<ForgeCubit>.value(
        value: cubit,
        child: phone
            ? const MobileForgePage(thumbnailImage: fakeThumbnail, isWeb: false)
            : const ForgePage(thumbnailImage: fakeThumbnail, isWeb: false),
      ),
    ),
  );
  await tester.pump();
  if (phone) {
    await tester.tap(find.byKey(ForgeKeys.settingsGroup(SettingsGroup.print)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }
  return cubit;
}

Future<void> _tap(WidgetTester tester, Key key) async {
  await tester.ensureVisible(find.byKey(key));
  await tester.pump();
  await tester.tap(find.byKey(key));
  await tester.pump();
}

bool _ignored(WidgetTester tester, Finder f) => find
    .ancestor(of: f, matching: find.byType(IgnorePointer))
    .evaluate()
    .any((e) => (e.widget as IgnorePointer).ignoring);

void main() {
  setUpAll(() {
    registerFallbackValue(CardMarkPlacement.outside);
    registerFallbackValue(CardMarkColor.black);
    registerFallbackValue(TwoSidedPrint.both);
  });

  group('FT-132 AC-13 — ligne Détail', () {
    testWidgets('folded on open, with its summary (RB1)', (tester) async {
      await _pump(tester, _idle);
      final row = find.byKey(ForgeKeys.cardMarkDetail);
      expect(row, findsOneWidget);
      expect(
        find.descendant(of: row, matching: find.text('Détail')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: row,
          matching: find.text('Dehors · 2,5 mm · 0,1 mm · noir'),
        ),
        findsOneWidget,
      );
      expect(find.text('Détail des traits aux cartes'), findsNothing);
      expect(find.text('Placement'), findsNothing);
      // Sous « Traits aux cartes » et sa note, avant la note de disposition.
      expect(
        tester.getTopLeft(row).dy,
        greaterThan(
          tester
              .getTopLeft(
                find.text('Les petits traits aux coins de chaque carte.'),
              )
              .dy,
        ),
      );
    });

    testWidgets('unfolds on Placement, Longueur, Épaisseur, Couleur (RB2)', (
      tester,
    ) async {
      final cubit = await _pump(tester, _idle);
      await _tap(tester, ForgeKeys.cardMarkDetail);
      expect(find.text('Détail des traits aux cartes'), findsOneWidget);
      for (final label in ['Placement', 'Longueur', 'Épaisseur', 'Couleur']) {
        expect(find.text(label), findsWidgets, reason: label);
      }
      for (final value in [
        ...CardMarkPlacement.values,
        ...CardMarkColor.values,
      ]) {
        expect(find.byKey(ForgeKeys.segment(value)), findsOneWidget);
      }
      for (final label in ['Dehors', 'Dedans', 'Les deux', 'Noir', 'Gris']) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(find.text('2,5 mm'), findsOneWidget);
      expect(find.text('0,1 mm'), findsOneWidget);

      await _tap(tester, ForgeKeys.segment(CardMarkPlacement.inside));
      verify(() => cubit.setCardMarkPlacement(CardMarkPlacement.inside));
      await _tap(tester, ForgeKeys.segment(CardMarkColor.gray));
      verify(() => cubit.setCardMarkColor(CardMarkColor.gray));
      await _tap(tester, ForgeKeys.cardMarkLengthPlus);
      verify(() => cubit.setCardMarkLength(3));
      await _tap(tester, ForgeKeys.cardMarkLengthMinus);
      verify(() => cubit.setCardMarkLength(2));
      await _tap(tester, ForgeKeys.cardMarkWidthMinus);
      verify(() => cubit.setCardMarkWidth(0.05));
      await _tap(tester, ForgeKeys.cardMarkWidthPlus);
      verify(() => cubit.setCardMarkWidth(0.15));
    });

    testWidgets('folded again after another group or a reopening (Q2.5)', (
      tester,
    ) async {
      final states = StreamController<ForgeState>();
      addTearDown(states.close);
      tester.view.physicalSize = const Size(960, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final cubit = _MockCubit();
      whenListen(cubit, states.stream, initialState: _idle);
      when(() => cubit.loadRenderSample()).thenAnswer((_) async {});
      await tester.pumpWidget(
        MaterialApp(
          theme: forgeTheme(Brightness.dark),
          themeAnimationDuration: Duration.zero,
          home: BlocProvider<ForgeCubit>.value(
            value: cubit,
            child: const ForgePage(thumbnailImage: fakeThumbnail, isWeb: false),
          ),
        ),
      );
      await tester.pump();
      const legend = 'Détail des traits aux cartes';

      await _tap(tester, ForgeKeys.cardMarkDetail);
      expect(find.text(legend), findsOneWidget);
      await tester.tap(
        find.byKey(ForgeKeys.settingsGroup(SettingsGroup.duplex)),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(ForgeKeys.settingsGroup(SettingsGroup.print)),
      );
      await tester.pumpAndSettle();
      expect(find.text(legend), findsNothing, reason: 'autre groupe');

      await _tap(tester, ForgeKeys.cardMarkDetail);
      expect(find.text(legend), findsOneWidget);
      states.add(_idle.copyWith(settingsOpen: false));
      await tester.pumpAndSettle();
      states.add(_idle);
      await tester.pumpAndSettle();
      expect(find.byKey(ForgeKeys.cardMarkDetail), findsOneWidget);
      expect(find.text(legend), findsNothing, reason: 'Réglages rouverts');

      // La légende du bloc le replie.
      await _tap(tester, ForgeKeys.cardMarkDetail);
      await _tap(tester, ForgeKeys.cardMarkDetail);
      expect(find.text(legend), findsNothing);
    });

    testWidgets('the steppers stop at their bounds', (tester) async {
      final cubit = await _pump(
        tester,
        _print((p) => p.copyWith(cardMarkLength: 6, cardMarkWidth: 0.05)),
      );
      await _tap(tester, ForgeKeys.cardMarkDetail);
      expect(find.text('6 mm'), findsOneWidget);
      expect(find.text('0,05 mm'), findsOneWidget);
      await _tap(tester, ForgeKeys.cardMarkLengthPlus);
      await _tap(tester, ForgeKeys.cardMarkWidthMinus);
      verifyNever(() => cubit.setCardMarkLength(any()));
      verifyNever(() => cubit.setCardMarkWidth(any()));
    });

    testWidgets('« Aucun » greys the detail (RB16), Silhouette too', (
      tester,
    ) async {
      await _pump(tester, _print((p) => p.copyWith(cardMarks: CardMarks.none)));
      expect(_ignored(tester, find.byKey(ForgeKeys.cardMarkDetail)), isTrue);
      expect(
        _ignored(tester, find.byKey(ForgeKeys.segment(CardMarks.straight))),
        isFalse,
        reason: 'le choix Aucun / Droits / Arrondis reste actif',
      );

      await _pump(
        tester,
        _print((p) => p.copyWith(cutLayout: CutLayout.silhouette)),
      );
      expect(_ignored(tester, find.byKey(ForgeKeys.cardMarkDetail)), isTrue);
      expect(
        _ignored(tester, find.byKey(ForgeKeys.segment(CardMarks.straight))),
        isTrue,
      );
    });

    testWidgets('phone: the detail row, then labels above', (tester) async {
      final cubit = await _pump(tester, _idle, phone: true);
      await _tap(tester, ForgeKeys.cardMarkDetail);
      final placement = find.byKey(
        ForgeKeys.segment(CardMarkPlacement.outside),
      );
      await tester.ensureVisible(placement);
      await tester.pump();
      expect(
        tester.getTopLeft(find.text('Placement')).dy,
        lessThan(tester.getTopLeft(placement).dy),
      );
      await _tap(tester, ForgeKeys.cardMarkLengthPlus);
      verify(() => cubit.setCardMarkLength(3));
    });
  });

  group('FT-132 AC-16 — Cartes à deux côtés', () {
    Future<void> openDuplex(WidgetTester tester) async {
      await tester.tap(
        find.byKey(ForgeKeys.settingsGroup(SettingsGroup.duplex)),
      );
      await tester.pumpAndSettle();
    }

    const note =
        'Pour les cartes qui ont deux faces de jeu, comme Valki. Sans '
        'recto-verso, les deux faces sont imprimées côte à côte.';

    testWidgets('last line of Recto-verso et dos, with its note (RB5)', (
      tester,
    ) async {
      final cubit = await _pump(tester, _idle);
      await openDuplex(tester);
      final both = find.byKey(ForgeKeys.segment(TwoSidedPrint.both));
      await tester.ensureVisible(both);
      await tester.pump();
      expect(find.text('Cartes à deux côtés'), findsOneWidget);
      for (final label in ['Avant', 'Arrière', 'Les deux']) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(find.text(note), findsOneWidget);
      // Dernière ligne du groupe : sous le dos des cartes.
      expect(
        tester.getTopLeft(find.text('Cartes à deux côtés')).dy,
        greaterThan(tester.getTopLeft(find.text('Dos des cartes')).dy),
      );
      await _tap(tester, ForgeKeys.segment(TwoSidedPrint.back));
      verify(() => cubit.setTwoSided(TwoSidedPrint.back));
    });

    testWidgets('never greyed, duplex off included (Q3.4)', (tester) async {
      await _pump(tester, _print((p) => p.copyWith(duplex: Duplex.off)));
      await openDuplex(tester);
      expect(
        find.byKey(ForgeKeys.segment(TwoSidedPrint.front)),
        findsOneWidget,
      );
      expect(
        _ignored(tester, find.byKey(ForgeKeys.segment(TwoSidedPrint.front))),
        isFalse,
      );
    });

    testWidgets('phone: label above a full-width control (RB14)', (
      tester,
    ) async {
      final cubit = await _pump(tester, _idle, phone: true);
      await tester.tap(find.byKey(MobileKeys.settingsBack));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(ForgeKeys.settingsGroup(SettingsGroup.duplex)),
      );
      await tester.pumpAndSettle();
      final front = find.byKey(ForgeKeys.segment(TwoSidedPrint.front));
      await tester.ensureVisible(front);
      await tester.pump();
      expect(
        tester.getTopLeft(find.text('Cartes à deux côtés')).dy,
        lessThan(tester.getTopLeft(front).dy),
      );
      expect(find.text(note), findsOneWidget);
      await _tap(tester, ForgeKeys.segment(TwoSidedPrint.front));
      verify(() => cubit.setTwoSided(TwoSidedPrint.front));
    });
  });

  group('FT-132 AC-15 — indépendants des traits de coupe (E2)', () {
    testWidgets('without cut marks, the corner marks stay active', (
      tester,
    ) async {
      final cubit = await _pump(
        tester,
        _print((p) => p.copyWith(cutMarks: CutMarks.none)),
      );
      expect(
        _ignored(tester, find.byKey(ForgeKeys.segment(CardMarks.rounded))),
        isFalse,
      );
      expect(_ignored(tester, find.byKey(ForgeKeys.cardMarkDetail)), isFalse);
      await _tap(tester, ForgeKeys.segment(CardMarks.rounded));
      verify(() => cubit.setCardMarks(CardMarks.rounded));
    });
  });
}
