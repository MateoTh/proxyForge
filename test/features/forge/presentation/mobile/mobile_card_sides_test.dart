import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_keys.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';

import '../../../../support/forge_fakes.dart';
import '../../../../support/images.dart';
import '../../../../support/web_home_support.dart';

/// FT-139 AC-11 : « Côtés à imprimer » dans la feuille (DC9, DC10), le
/// repère de la grille (DC11), l'écran court (Q5).
class _MockCubit extends MockCubit<ForgeState> implements ForgeCubit {
  @override
  Future<Map<String, Uri>> firstPrintings(Set<String> names) async => const {};
}

const _key = CardKey('khm-114');

ForgeState _state({
  int qty = 1,
  TwoSidedPrint? sides,
  bool dfc = true,
  bool open = true,
  int plain = 0,
}) =>
    const ForgeState(
      settings: ForgeSettings(outputDir: '/out'),
      engine: readyEngine,
      cache: sampleCache,
    ).copyWith(
      phase: ForgePhase.preview,
      input: const FileDecklist(name: 'deck-test.txt', text: '…'),
      preview: PreviewState(
        summary: const RunSummary(lineCount: 1, cardCount: 1),
        cards: [
          for (final (n, s) in [(qty, sides), if (plain > 0) (plain, null)])
            PreviewCard(
              key: _key,
              originalKey: _key,
              name: 'Valki, God of Lies',
              set: 'khm',
              number: '114',
              qty: n,
              dfc: dfc,
              thumbnailUrl: Uri.parse('https://c/normal/khm-114.jpg'),
              backThumbnailUrl: dfc
                  ? Uri.parse('https://c/normal/khm-114-b.jpg')
                  : null,
              identity: 'OV',
              sides: plain > 0 ? null : s,
            ).withSides(plain > 0 ? s : sides),
        ],
        open: open ? _key : null,
        openCopy: open && qty > 1 ? const CopyRef('OV', 0) : null,
        printings: open ? PrintingsLoad.ready : PrintingsLoad.idle,
        catalogs: const {'OV': []},
      ),
    );

Future<_MockCubit> _pump(
  WidgetTester tester,
  ForgeState state, {
  Size size = const Size(390, 844),
  bool web = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cubit = _MockCubit();
  whenListen(cubit, const Stream<ForgeState>.empty(), initialState: state);
  when(() => cubit.setCardSides(any(), any())).thenReturn(null);
  await tester.pumpWidget(
    MaterialApp(
      theme: forgeTheme(Brightness.dark),
      themeAnimationDuration: Duration.zero,
      home: BlocProvider<ForgeCubit>.value(
        value: cubit,
        child: MobileForgePage(
          thumbnailImage: fakeThumbnail,
          isWeb: web,
          onHome: () {},
        ),
      ),
    ),
  );
  await tester.pump();
  return cubit;
}

/// Durée fixe : une vignette en attente anime son squelette sans fin.
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}

void main() {
  setUpAll(loadBundledFonts);

  final row = find.byKey(MobileKeys.sheetSidesRow);
  final menu = find.byKey(MobileKeys.sheetSides);

  for (final web in [false, true]) {
    testWidgets('Scenario: téléphone (DC9)${web ? ', web étroit' : ''}', (
      tester,
    ) async {
      await _pump(tester, _state(), web: web);
      final copies = tester.getRect(
        find.byKey(MobileKeys.sheetCopiesStepperRow),
      );
      final r = tester.getRect(row);
      expect(r.top, closeTo(copies.bottom, 0.5));
      expect(tester.getSize(menu).height, 36);
      expect(tester.getRect(menu).right, closeTo(390 - 16, 0.5));
      expect(find.text('Côtés à imprimer'), findsOneWidget);
      expect(find.text('Selon le réglage (les deux)'), findsOneWidget);
      expect(find.text('Vaut pour cette carte.'), findsOneWidget);
      expect(
        r.bottom,
        lessThanOrEqualTo(tester.getRect(find.byKey(ForgeKeys.filterBar)).top),
      );
    });
  }

  testWidgets('DC10 — the menu opens on the four values', (tester) async {
    final cubit = await _pump(tester, _state(qty: 2));
    expect(find.text('Vaut pour cet exemplaire.'), findsOneWidget);
    await tester.tap(menu);
    await _settle(tester);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(ForgeKeys.sidesOption(TwoSidedPrint.back)));
    await _settle(tester);
    verify(() => cubit.setCardSides('OV', TwoSidedPrint.back)).called(1);
  });

  testWidgets('a one-sided card has no row', (tester) async {
    await _pump(tester, _state(dfc: false));
    expect(row, findsNothing);
  });

  testWidgets('a short screen: the row scrolls with the arts (Q5)', (
    tester,
  ) async {
    await _pump(tester, _state(qty: 3), size: const Size(360, 640));
    expect(tester.takeException(), isNull);
    expect(
      find.descendant(of: find.byKey(MobileKeys.sheetBody), matching: row),
      findsOneWidget,
    );
    await _pump(tester, _state(qty: 3), size: const Size(360, 700));
    expect(
      find.descendant(of: find.byKey(MobileKeys.sheetBody), matching: row),
      findsNothing,
    );
  });

  testWidgets('DC11 — the grid', (tester) async {
    await _pump(tester, _state(open: false, sides: TwoSidedPrint.front));
    expect(find.text('Avant seul'), findsOneWidget);
    await _pump(tester, _state(open: false, qty: 2, sides: TwoSidedPrint.back));
    expect(find.text('Arrière seul'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Q8 — two copies side by side, one in exception', (tester) async {
    await _pump(
      tester,
      _state(open: false, plain: 1, sides: TwoSidedPrint.back),
    );
    expect(tester.takeException(), isNull);
    final word = tester.getRect(find.text('Arrière seul'));
    final next = tester.getRect(find.byKey(ForgeKeys.copyTile('OV', 1)));
    expect(word.right, lessThan(next.left));
    expect(find.text('KHM 114 · 1 arrière'), findsOneWidget);
  });
}
