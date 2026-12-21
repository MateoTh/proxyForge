import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/models/display_language.dart';
import 'package:proxyforge/features/forge/domain/models/related_part.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/l10n/app_strings.dart';
import 'package:proxyforge/l10n/app_strings_scope.dart';

import '../../../support/forge_fakes.dart';
import '../../../support/web_home_support.dart';

/// FT-134 : « Exemplaires », le compteur et « Retirer du deck » dans le
/// panneau desktop (QB1 à QB5), le pied et le message (AC-4 à AC-7,
/// AC-11).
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
final _blade = _card('cmm-641', 'Nadier’s Nightblade', 'ON');
final _valki = _card('khm-114', 'Valki, God of Lies', 'OV');
final _treasure = _card('tafr-15', 'Treasure', 'OT', qty: 2);

const _fill = SheetFill(
  cards: 22,
  perSheet: 9,
  sheets: 3,
  free: 5,
  paper: 'A4',
);

ForgeState _state(PreviewState preview) =>
    const ForgeState(
      settings: ForgeSettings(outputDir: '/out', model: 'upscayl-standard-4x'),
      engine: readyEngine,
      cache: sampleCache,
    ).copyWith(
      phase: ForgePhase.preview,
      input: const FileDecklist(name: 'deck-test.txt', text: '…'),
      preview: preview,
    );

PreviewState _preview({
  List<PreviewCard>? cards,
  List<PreviewToken> tokens = const [],
  CardKey? open,
  CopyRef? openCopy,
  PreviewUndo? undo,
  SheetFill? fill = _fill,
}) => PreviewState(
  summary: const RunSummary(lineCount: 20, cardCount: 22),
  cards: cards ?? [_bolt, _blade, _valki],
  tokens: tokens,
  open: open,
  openCopy: openCopy,
  catalogs: {
    'OB': [
      _printing('2ed', '162', 'Lightning Bolt'),
      _printing('m11', '149', 'Lightning Bolt'),
    ],
    'ON': [_printing('cmm', '641', 'Nadier’s Nightblade')],
    'OV': [_printing('khm', '114', 'Valki, God of Lies')],
    'OT': [_printing('tafr', '15', 'Treasure')],
  },
  printings: open == null ? PrintingsLoad.idle : PrintingsLoad.ready,
  undo: undo,
  fill: fill,
);

Future<_MockCubit> _pump(
  WidgetTester tester,
  ForgeState state, {
  Size size = const Size(1280, 720),
  DisplayLanguage language = DisplayLanguage.fr,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cubit = _MockCubit();
  whenListen(cubit, const Stream<ForgeState>.empty(), initialState: state);
  when(() => cubit.stepCardCopies(any(), any())).thenReturn(null);
  when(() => cubit.removeCard(any())).thenReturn(null);
  await tester.pumpWidget(
    MaterialApp(
      theme: forgeTheme(Brightness.dark)
          .copyWith(platform: TargetPlatform.macOS),
      home: AppStringsScope(
        strings: AppStrings.forLanguage(language),
        child: BlocProvider<ForgeCubit>.value(
          value: cubit,
          child: ForgePage(thumbnailImage: ThumbLog().call),
        ),
      ),
    ),
  );
  await tester.pump();
  return cubit;
}

void main() {
  group('FT-134 AC-6 — le panneau desktop', () {
    testWidgets('QB1 — one copy: − disabled, « Retirer du deck » active', (
      tester,
    ) async {
      final cubit = await _pump(tester, _state(_preview(open: _blade.key)));
      expect(find.text('Exemplaires'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(ForgeKeys.copiesStepper),
          matching: find.text('1'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(ForgeKeys.copiesMinus));
      verifyNever(() => cubit.stepCardCopies(any(), any()));
      await tester.tap(find.byKey(ForgeKeys.copiesPlus));
      verify(() => cubit.stepCardCopies('ON', 1)).called(1);
      await tester.tap(find.byKey(ForgeKeys.removeFromDeck));
      verify(() => cubit.removeCard('ON')).called(1);
      expect(find.text('Retirer du deck'), findsOneWidget);
    });

    testWidgets('QB2 — four copies: after the count, on the filters row', (
      tester,
    ) async {
      final cubit = await _pump(
        tester,
        _state(_preview(open: _bolt.key, openCopy: const CopyRef('OB', 1))),
      );
      final bar = tester.getRect(find.byKey(ForgeKeys.filterBar));
      final count = tester.getRect(find.byKey(ForgeKeys.filterCount));
      final stepper = tester.getRect(find.byKey(ForgeKeys.copiesStepper));
      final remove = tester.getRect(find.byKey(ForgeKeys.removeFromDeck));
      expect(bar.contains(stepper.center), isTrue);
      expect(stepper.left, greaterThan(count.right));
      expect(remove.left, greaterThan(stepper.right));
      expect(remove.right, lessThanOrEqualTo(bar.right - 28 + 0.5));
      expect(find.byKey(ForgeKeys.copiesDivider), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(ForgeKeys.copiesStepper),
          matching: find.text('4'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(ForgeKeys.copiesMinus));
      verify(() => cubit.stepCardCopies('OB', -1)).called(1);
    });

    testWidgets('A token open in the panel has none of these controls', (
      tester,
    ) async {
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
      expect(find.byKey(ForgeKeys.filterBar), findsOneWidget);
      expect(find.byKey(ForgeKeys.copiesStepper), findsNothing);
      expect(find.byKey(ForgeKeys.removeFromDeck), findsNothing);
      expect(find.text('Exemplaires'), findsNothing);
    });

    testWidgets('Q3 — the only card of the deck cannot be removed', (
      tester,
    ) async {
      final cubit = await _pump(
        tester,
        _state(_preview(cards: [_blade], open: _blade.key)),
      );
      await tester.tap(find.byKey(ForgeKeys.removeFromDeck));
      verifyNever(() => cubit.removeCard(any()));
      expect(find.byTooltip('C’est la seule carte du deck'), findsOneWidget);
    });
  });

  group('FT-134 AC-7 — fenêtres étroites (Q7)', () {
    for (final size in const [
      Size(1280, 720),
      Size(960, 680),
      Size(800, 600),
    ]) {
      testWidgets(
        '${size.width.toInt()} × ${size.height.toInt()}: no overflow',
        (tester) async {
          await _pump(
            tester,
            _state(_preview(open: _bolt.key, openCopy: const CopyRef('OB', 1))),
            size: size,
          );
          expect(tester.takeException(), isNull);
          expect(find.byKey(ForgeKeys.copiesStepper), findsOneWidget);
          expect(find.byKey(ForgeKeys.removeFromDeck), findsOneWidget);
          final narrow = size.width < 900;
          expect(
            find.text('Exemplaires'),
            narrow ? findsNothing : findsOneWidget,
          );
          expect(
            find.text('Retirer du deck'),
            findsOneWidget,
            reason: 'le mot reste à partir de 800 de large',
          );
        },
      );
    }
  });

  group('FT-134 AC-5 — le pied (Q1)', () {
    testWidgets('« 22 cartes · 3 planches · 5 emplacements libres »', (
      tester,
    ) async {
      await _pump(tester, _state(_preview()));
      expect(
        find.text('22 cartes · 3 planches · 5 emplacements libres'),
        findsOneWidget,
      );
      expect(find.textContaining('modifiée'), findsNothing);
    });

    testWidgets(
      'Singulars and zero: « 1 carte · 1 planche · 0 emplacement libre »',
      (tester) async {
        await _pump(
          tester,
          _state(
            _preview(
              fill: const SheetFill(
                cards: 1,
                perSheet: 1,
                sheets: 1,
                free: 0,
                paper: 'A4',
              ),
            ),
          ),
        );
        expect(
          find.text('1 carte · 1 planche · 0 emplacement libre'),
          findsOneWidget,
        );
      },
    );
  });

  group('FT-134 AC-4 — le message', () {
    testWidgets('QB5 — « Nadier’s Nightblade retirée du deck · Annuler »', (
      tester,
    ) async {
      await _pump(
        tester,
        _state(
          _preview(
            cards: [_bolt, _valki],
            undo: PreviewUndo(
              kind: PreviewUndoKind.removed,
              name: 'Nadier’s Nightblade',
              qty: 1,
              code: 'CMM 641',
              previousText: '…',
              previous: _preview(),
            ),
          ),
        ),
      );
      expect(find.text('Nadier’s Nightblade retirée du deck'), findsOneWidget);
      expect(find.text('Annuler'), findsOneWidget);
    });
  });

  group('FT-134 AC-11 — en anglais', () {
    testWidgets('Copies, Remove from deck, footer and message', (tester) async {
      await _pump(
        tester,
        _state(
          _preview(
            open: _blade.key,
            undo: PreviewUndo(
              kind: PreviewUndoKind.removed,
              name: 'Kaya’s Ghostform',
              qty: 1,
              code: 'WAR 94',
              previousText: '…',
              previous: _preview(),
            ),
          ),
        ),
        language: DisplayLanguage.en,
      );
      expect(find.text('Copies'), findsOneWidget);
      expect(find.text('Remove from deck'), findsOneWidget);
      expect(find.text('22 cards · 3 sheets · 5 free slots'), findsOneWidget);
      expect(
        find.text('Kaya’s Ghostform removed from the deck'),
        findsOneWidget,
      );
    });
  });
}
