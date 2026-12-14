import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/art_filters.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/domain/models/related_part.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/back_picker_panel.dart';
import 'package:proxyforge/features/forge/presentation/widgets/printings_panel.dart';

import '../../../support/forge_fakes.dart';
import '../../../support/web_home_support.dart';

/// FT-125 : la section Jetons et le panneau d'un jeton (AC-4 à AC-10).
class _MockCubit extends MockCubit<ForgeState> implements ForgeCubit {
  @override
  Future<Map<String, Uri>> firstPrintings(Set<String> names) async => const {};
}

final _thumb = Uri.parse('https://c/normal/x.jpg');

PreviewCard _card(String key, String name, String identity, int qty) {
  final parts = key.split('-');
  return PreviewCard(
    key: CardKey(key),
    originalKey: CardKey(key),
    name: name,
    set: parts[0],
    number: parts[1],
    qty: qty,
    dfc: false,
    thumbnailUrl: _thumb,
    identity: identity,
  );
}

PreviewToken _token(PreviewCard card, {bool enabled = true}) =>
    PreviewToken(card: card, kind: CardKind.token, enabled: enabled);

const _tafr = CardKey('tafr-15');
const _tclb = CardKey('tclb-2');
const _tmkc = CardKey('tmkc-3');

Printing _printing(String set, String number, String artist) => Printing(
  set: set,
  setName: 'Set ${set.toUpperCase()}',
  number: number,
  lang: 'en',
  name: 'Treasure',
  printedName: null,
  artist: artist,
  frameEffects: const [],
  releasedAt: DateTime(2021),
  paper: true,
  digital: false,
  thumbnailUrl: Uri.parse('https://c/normal/$set-$number.jpg'),
  layout: 'token',
);

final _bolt = PreviewCard(
  key: const CardKey('2ed-162'),
  originalKey: const CardKey('2ed-162'),
  name: 'Lightning Bolt',
  set: '2ed',
  number: '162',
  qty: 1,
  dfc: false,
  thumbnailUrl: _thumb,
  identity: 'O-bolt',
);

/// 2 × Treasure TAFR 15, 1 × Treasure TCLB 2 (un jeton), 1 × Soldier.
ForgeState _state({
  bool duplex = false,
  bool treasureOn = true,
  CardKey? open,
  CopyRef? copy,
  CardKey? backPicker,
  ArtFilters filters = ArtFilters.none,
}) =>
    const ForgeState(
      settings: ForgeSettings(outputDir: '/out', model: 'upscayl-standard-4x'),
      engine: readyEngine,
      cache: sampleCache,
    ).copyWith(
      phase: ForgePhase.preview,
      input: const FileDecklist(name: 'deck-test.txt', text: '1 Sol Ring'),
      preview: PreviewState(
        summary: const RunSummary(lineCount: 2, cardCount: 5),
        cards: [_bolt],
        tokens: [
          _token(_card('tafr-15', 'Treasure', 'OT', 2), enabled: treasureOn),
          _token(_card('tclb-2', 'Treasure', 'OT', 1), enabled: treasureOn),
          _token(_card('tmkc-3', 'Soldier', 'OS', 1)),
        ],
        tokenDuplex: duplex,
        open: open,
        openCopy: copy,
        backPicker: backPicker,
        catalogs: {
          'OT': [
            _printing('tclb', '2', 'Bram'),
            _printing('tafr', '15', 'Alba'),
          ],
        },
        printings: open == null ? PrintingsLoad.idle : PrintingsLoad.ready,
        filters: filters,
      ),
    );

Future<_MockCubit> _pump(
  WidgetTester tester,
  ForgeState state, {
  Size size = const Size(1280, 800),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cubit = _MockCubit();
  whenListen(cubit, const Stream<ForgeState>.empty(), initialState: state);
  when(() => cubit.openCard(any())).thenAnswer((_) async {});
  when(() => cubit.openFirstCopy(any())).thenAnswer((_) async {});
  when(() => cubit.openCopy(any(), any())).thenAnswer((_) async {});
  await tester.pumpWidget(
    MaterialApp(
      theme: forgeTheme(Brightness.dark)
          .copyWith(platform: TargetPlatform.macOS),
      home: BlocProvider<ForgeCubit>.value(
        value: cubit,
        child: ForgePage(thumbnailImage: ThumbLog().call),
      ),
    ),
  );
  await tester.pump();
  return cubit;
}

Future<void> _toTokens(WidgetTester tester) async {
  await tester.ensureVisible(find.byKey(ForgeKeys.tokenSection));
  await tester.pump();
}

Finder _tile(CardKey front, [CardKey? back]) =>
    find.byKey(ValueKey('token-${ForgeKeys.tokenTile(front, back)}'));

final _fan = ForgeKeys.tokenFanTile('OT');

void main() {
  setUpAll(() => registerFallbackValue(const CardKey('x')));

  group('FT-125 AC-4 — éventail en simple face', () {
    testWidgets('One fan per token, single tiles stay', (tester) async {
      final cubit = await _pump(tester, _state());
      await _toTokens(tester);
      expect(find.byKey(ForgeKeys.copyFan('OT')), findsOneWidget);
      for (var i = 0; i < 3; i++) {
        expect(find.byKey(ForgeKeys.copyTile('OT', i)), findsOneWidget);
      }
      expect(_tile(_tafr), findsNothing);
      expect(_tile(_tmkc), findsOneWidget, reason: 'Soldier: one copy');
      await tester.tap(find.byKey(ForgeKeys.copyTile('OT', 2)));
      verify(() => cubit.openCopy('OT', 2)).called(1);
    });

    testWidgets('Duplex: pair tiles, no fan', (tester) async {
      await _pump(tester, _state(duplex: true));
      await _toTokens(tester);
      expect(find.byKey(ForgeKeys.copyFan('OT')), findsNothing);
      expect(find.byKey(ForgeKeys.copyTile('OT', 0)), findsNothing);
    });
  });

  group('FT-125 AC-5 — case', () {
    testWidgets('One checkbox for the fan', (tester) async {
      final cubit = await _pump(tester, _state());
      await _toTokens(tester);
      await tester.tap(find.byKey(ForgeKeys.tokenCheckbox(_fan)));
      verify(() => cubit.setTokenGroupEnabled('OT', false)).called(1);
    });

    testWidgets('Unchecked fan comes after the checked tokens', (tester) async {
      final cubit = await _pump(tester, _state(treasureOn: false));
      await _toTokens(tester);
      final fan = tester.getTopLeft(find.byKey(ForgeKeys.copyFan('OT')));
      final soldier = tester.getTopLeft(_tile(_tmkc));
      expect(
        fan.dy > soldier.dy || (fan.dy == soldier.dy && fan.dx > soldier.dx),
        isTrue,
      );
      await tester.tap(find.byKey(ForgeKeys.tokenCheckbox(_fan)));
      verify(() => cubit.setTokenGroupEnabled('OT', true)).called(1);
    });
  });

  group('FT-125 AC-6 — compteur', () {
    testWidgets('One stepper for the fan', (tester) async {
      final cubit = await _pump(tester, _state());
      await _toTokens(tester);
      expect(
        find.descendant(
          of: find.byKey(ForgeKeys.tokenStepper(_fan)),
          matching: find.text('3'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(ForgeKeys.tokenPlus(_fan)));
      verify(() => cubit.stepTokenGroup('OT', 1)).called(1);
      await tester.tap(find.byKey(ForgeKeys.tokenMinus(_fan)));
      verify(() => cubit.stepTokenGroup('OT', -1)).called(1);
    });
  });

  group('FT-125 AC-7 — panneau d\'un jeton', () {
    testWidgets('Categories, filters, copy nav, apply to all, no counter', (
      tester,
    ) async {
      await _pump(tester, _state(open: _tafr, copy: const CopyRef('OT', 1)));
      expect(find.byKey(ForgeKeys.filterBar), findsOneWidget);
      expect(find.byKey(ForgeKeys.thisCopy), findsOneWidget);
      expect(
        find.byKey(ForgeKeys.categoryToggle(ArtCategory.printings)),
        findsOneWidget,
      );
      expect(find.byKey(ForgeKeys.appliedArt(0)), findsOneWidget);
      expect(find.byKey(ForgeKeys.copyNext), findsOneWidget);
      expect(find.byKey(ForgeKeys.applyAll), findsOneWidget);
      expect(find.byKey(ForgeKeys.applyPlus), findsNothing);
      expect(
        tester.getSize(find.byKey(ForgeKeys.printingsPanel)).height,
        PrintingsPanel.height,
      );
    });

    testWidgets('Compact under 720 high', (tester) async {
      await _pump(
        tester,
        _state(open: _tafr, copy: const CopyRef('OT', 0)),
        size: const Size(1280, 700),
      );
      expect(
        tester.getSize(find.byKey(ForgeKeys.printingsPanel)).height,
        PrintingsPanel.compactHeight,
      );
    });
  });

  group('FT-125 AC-8 — ouverture depuis une paire', () {
    testWidgets('A pair tile opens the first copy of its front', (
      tester,
    ) async {
      final cubit = await _pump(tester, _state(duplex: true));
      await _toTokens(tester);
      final pair = find.byWidgetPredicate(
        (w) =>
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>).value.startsWith('token-') &&
            (w.key! as ValueKey<String>).value.contains('tafr-15'),
      );
      expect(pair, findsOneWidget);
      final id = (tester.widget(pair).key! as ValueKey<String>).value.substring(
        'token-'.length,
      );
      await tester.tap(find.byKey(ForgeKeys.tokenImage(id)));
      verify(() => cubit.openFirstCopy(_tafr)).called(1);
    });
  });

  group('FT-125 AC-9 — « Au dos de »', () {
    testWidgets('Unchanged: 344', (tester) async {
      await _pump(tester, _state(duplex: true, backPicker: _tafr));
      expect(
        tester.getSize(find.byType(BackPickerPanel)).height,
        PrintingsPanel.tokenHeight,
      );
      expect(find.byKey(ForgeKeys.filterBar), findsNothing);
    });
  });

  group('FT-125 AC-10 — vue grande carte', () {
    test('A token zooms through the filtered printings', () {
      final p = _state(
        open: _tafr,
        copy: const CopyRef('OT', 0),
        filters: const ArtFilters(artist: 'Bram'),
      ).preview!;
      expect([for (final v in p.zoomPrintings) v.key], [_tclb]);
    });
  });
}
