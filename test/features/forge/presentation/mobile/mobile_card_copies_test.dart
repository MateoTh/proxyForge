import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/domain/models/related_part.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_keys.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';

import '../../../../support/forge_fakes.dart';
import '../../../../support/images.dart';

/// FT-134 : la ligne « Exemplaires » de la feuille (QB6 à QB9), le
/// sous-titre et le pied (AC-5, AC-8).
class _MockCubit extends MockCubit<ForgeState> implements ForgeCubit {
  @override
  Future<Map<String, Uri>> firstPrintings(Set<String> names) async => const {};
}

PreviewCard _card(String key, String name, String oracle, {int qty = 1}) {
  final parts = key.split('-');
  return PreviewCard(
    key: CardKey(key),
    originalKey: CardKey(key),
    name: name,
    set: parts[0],
    number: parts[1],
    qty: qty,
    dfc: false,
    thumbnailUrl: Uri.parse('https://c/normal/$key.jpg'),
    identity: oracle,
  );
}

Printing _printing(String set, String number, String name) => Printing(
  set: set,
  setName: set.toUpperCase(),
  number: number,
  lang: 'en',
  name: name,
  printedName: null,
  artist: 'A',
  frameEffects: const [],
  releasedAt: DateTime(2024),
  paper: true,
  digital: false,
  thumbnailUrl: Uri.parse('https://c/normal/$set-$number.jpg'),
  layout: 'normal',
);

final _bolt = _card('2ed-162', 'Lightning Bolt', 'OB', qty: 4);
final _valki = _card('khm-114', 'Valki, God of Lies', 'OV');
final _treasure = _card('tafr-15', 'Treasure', 'OT', qty: 2);

PreviewState _preview({
  CardKey? open,
  CopyRef? openCopy,
  PreviewUndo? undo,
  List<PreviewToken> tokens = const [],
}) => PreviewState(
  summary: const RunSummary(lineCount: 20, cardCount: 22),
  cards: [_bolt, _valki],
  tokens: tokens,
  open: open,
  openCopy: openCopy,
  printings: open == null ? PrintingsLoad.idle : PrintingsLoad.ready,
  catalogs: {
    'OB': [_printing('2ed', '162', 'Lightning Bolt')],
    'OV': [_printing('khm', '114', 'Valki, God of Lies')],
    'OT': [_printing('tafr', '15', 'Treasure')],
  },
  undo: undo,
  fill: const SheetFill(
    cards: 22,
    perSheet: 9,
    sheets: 3,
    free: 5,
    paper: 'A4',
  ),
);

ForgeState _state(PreviewState preview) =>
    const ForgeState(
      settings: ForgeSettings(outputDir: '/out'),
      engine: readyEngine,
      cache: sampleCache,
    ).copyWith(
      phase: ForgePhase.preview,
      input: const FileDecklist(name: 'deck-test.txt', text: '…'),
      preview: preview,
    );

Future<_MockCubit> _pump(
  WidgetTester tester,
  ForgeState state, {
  bool web = false,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cubit = _MockCubit();
  whenListen(cubit, const Stream<ForgeState>.empty(), initialState: state);
  when(() => cubit.openCopy(any(), any())).thenAnswer((_) async {});
  when(() => cubit.stepCardCopies(any(), any())).thenReturn(null);
  when(() => cubit.removeCard(any())).thenReturn(null);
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

void main() {
  group('FT-134 AC-8 — la feuille', () {
    testWidgets('QB6 — under the copies row, 40 high, + / − / remove', (
      tester,
    ) async {
      final cubit = await _pump(
        tester,
        _state(_preview(open: _bolt.key, openCopy: const CopyRef('OB', 1))),
      );
      final copies = tester.getRect(find.byKey(MobileKeys.sheetCopies));
      final row = tester.getRect(find.byKey(MobileKeys.sheetCopiesStepperRow));
      expect(row.top, greaterThanOrEqualTo(copies.bottom - 0.5));
      expect(find.text('Exemplaires'), findsOneWidget);
      expect(
        tester.getSize(find.byKey(MobileKeys.sheetCopiesStepper)).height,
        40,
      );
      expect(
        tester.getSize(find.byKey(MobileKeys.sheetRemoveFromDeck)).height,
        44,
      );
      await tester.tap(find.byKey(MobileKeys.sheetCopiesPlus));
      verify(() => cubit.stepCardCopies('OB', 1)).called(1);
      await tester.tap(find.byKey(MobileKeys.sheetCopiesMinus));
      verify(() => cubit.stepCardCopies('OB', -1)).called(1);
      await tester.tap(find.byKey(MobileKeys.sheetRemoveFromDeck));
      verify(() => cubit.removeCard('OB')).called(1);
    });

    testWidgets('QB7 — one copy: right under the header, − disabled', (
      tester,
    ) async {
      final cubit = await _pump(tester, _state(_preview(open: _valki.key)));
      expect(find.byKey(MobileKeys.sheetCopies), findsNothing);
      expect(find.byKey(MobileKeys.sheetCopiesStepperRow), findsOneWidget);
      await tester.tap(find.byKey(MobileKeys.sheetCopiesMinus));
      verifyNever(() => cubit.stepCardCopies(any(), any()));
    });

    testWidgets('A token sheet has no copies row', (tester) async {
      await _pump(
        tester,
        _state(
          _preview(
            tokens: [
              PreviewToken(
                card: _treasure,
                kind: CardKind.token,
                enabled: true,
              ),
            ],
            open: _treasure.key,
            openCopy: const CopyRef('OT', 0),
          ),
        ),
      );
      expect(find.byKey(MobileKeys.sheetCopiesStepperRow), findsNothing);
    });

    testWidgets('QB8 — web narrow: same row', (tester) async {
      await _pump(
        tester,
        _state(_preview(open: _bolt.key, openCopy: const CopyRef('OB', 3))),
        web: true,
      );
      expect(find.byKey(MobileKeys.sheetCopiesStepperRow), findsOneWidget);
    });
  });

  group('FT-134 AC-5 — sous-titre et pied (Q1)', () {
    testWidgets('« 22 cartes · 3 planches » and « 5 emplacements libres »', (
      tester,
    ) async {
      await _pump(tester, _state(_preview()));
      expect(find.text('22 cartes · 3 planches'), findsOneWidget);
      expect(find.text('5 emplacements libres'), findsOneWidget);
      expect(find.textContaining('exemplaires'), findsNothing);
      expect(
        find.text('Toucher une carte pour changer son illustration'),
        findsNothing,
      );
    });

    testWidgets('QB9 — the message after a removal', (tester) async {
      await _pump(
        tester,
        _state(
          _preview(
            undo: PreviewUndo(
              kind: PreviewUndoKind.removed,
              name: 'Lightning Bolt',
              qty: 4,
              code: '2ED 162',
              previousText: '…',
              previous: _preview(),
            ),
          ),
        ),
      );
      expect(find.text('Lightning Bolt retirée du deck'), findsOneWidget);
      expect(find.text('Annuler'), findsOneWidget);
    });
  });
}
