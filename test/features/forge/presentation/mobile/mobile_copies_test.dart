import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/related_part.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_forge_page.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_keys.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/card_fan.dart';

import '../../../../support/forge_fakes.dart';
import '../../../../support/images.dart';

/// FT-126 : la grille mobile en éventails (AC-1, AC-2) et les jetons en
/// éventail sur téléphone (AC-9).
class _MockCubit extends MockCubit<ForgeState> implements ForgeCubit {
  @override
  Future<Map<String, Uri>> firstPrintings(Set<String> names) async => const {};
}

const _phone = Size(390, 844);

PreviewCard _card(
  String key,
  String name, {
  int qty = 1,
  String? oracle,
  String? original,
}) {
  final parts = key.split('-');
  return PreviewCard(
    key: CardKey(key),
    originalKey: CardKey(original ?? key),
    name: name,
    set: parts[0],
    number: parts[1],
    qty: qty,
    dfc: false,
    thumbnailUrl: Uri.parse('https://c/normal/$key.jpg'),
    identity: oracle ?? 'O-$key',
  );
}

PreviewCard _plains(String key, int qty) =>
    _card(key, 'Plains', qty: qty, oracle: 'OP', original: 'otj-272');

final _kambal = _card('otj-211', 'Kambal, Profiteering Mayor');

PreviewToken _token(PreviewCard c, {bool on = true}) =>
    PreviewToken(card: c, kind: CardKind.token, enabled: on);

final _tokens = [
  _token(_card('tafr-15', 'Treasure', qty: 2, oracle: 'OT')),
  _token(_card('tclb-2', 'Treasure', oracle: 'OT', original: 'tafr-15')),
  _token(_card('tmkc-3', 'Soldier', oracle: 'OS')),
];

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

PreviewState _preview(List<PreviewCard> cards, {List<PreviewToken>? tokens}) =>
    PreviewState(
      summary: const RunSummary(lineCount: 3, cardCount: 16),
      cards: cards,
      tokens: tokens ?? const [],
    );

Future<_MockCubit> _pump(WidgetTester tester, ForgeState state) async {
  tester.view.physicalSize = _phone;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cubit = _MockCubit();
  whenListen(cubit, const Stream<ForgeState>.empty(), initialState: state);
  when(() => cubit.openCopy(any(), any())).thenAnswer((_) async {});
  when(() => cubit.openFirstCopy(any())).thenAnswer((_) async {});
  when(() => cubit.openCard(any())).thenAnswer((_) async {});
  await tester.pumpWidget(
    MaterialApp(
      theme: forgeTheme(Brightness.light),
      themeAnimationDuration: Duration.zero,
      home: BlocProvider<ForgeCubit>.value(
        value: cubit,
        child: MobileForgePage(
          thumbnailImage: fakeThumbnail,
          isWeb: false,
          onHome: () {},
        ),
      ),
    ),
  );
  await tester.pump();
  return cubit;
}

Finder _inSection(Finder f) =>
    find.descendant(of: find.byKey(MobileKeys.tokenSection), matching: f);

void main() {
  setUpAll(() {
    registerFallbackValue(const CardKey('x'));
  });

  group('FT-126 AC-1 — éventail dans la grille mobile', () {
    testWidgets('Eleven copies: one fan, whole row, code-only legend', (
      tester,
    ) async {
      await _pump(tester, _state(_preview([_kambal, _plains('otj-272', 11)])));
      final fan = find.byKey(ForgeKeys.copyFan('OP'));
      expect(fan, findsOneWidget);
      expect(find.byKey(ForgeKeys.copyTile('OP', 10)), findsOneWidget);
      // Étalé sur toute la largeur (390 − 2 × 16).
      final first = tester.getRect(find.byKey(ForgeKeys.copyTile('OP', 0)));
      final last = tester.getRect(find.byKey(ForgeKeys.copyTile('OP', 10)));
      expect(first.left, closeTo(16, 1));
      expect(last.right, closeTo(374, 1));
      // Légende en code seul (écart 1).
      expect(
        find.descendant(of: fan, matching: find.text('OTJ 272')),
        findsOneWidget,
      );
      expect(find.text('11 exemplaires · OTJ 272'), findsNothing);
      expect(find.byType(CardFan), findsOneWidget);
    });

    testWidgets('A single card before a fan stays alone on its row', (
      tester,
    ) async {
      await _pump(tester, _state(_preview([_kambal, _plains('otj-272', 11)])));
      final kambal = tester.getRect(
        find.byKey(MobileKeys.cardTile(_kambal.key)),
      );
      final fan = tester.getRect(find.byKey(ForgeKeys.copyTile('OP', 0)));
      expect(
        fan.top,
        greaterThan(kambal.bottom - 1),
        reason: 'rangée suivante',
      );
      expect(kambal.left, closeTo(16, 1));
    });

    testWidgets('Two copies sit side by side on the row', (tester) async {
      await _pump(tester, _state(_preview([_plains('otj-272', 2)])));
      final a = tester.getRect(find.byKey(ForgeKeys.copyTile('OP', 0)));
      final b = tester.getRect(find.byKey(ForgeKeys.copyTile('OP', 1)));
      expect(b.right, closeTo(374, 1));
      expect(
        b.left,
        greaterThanOrEqualTo(a.right - 1),
        reason: 'sans chevauchement',
      );
    });

    testWidgets('Several arts: split legend; no split-card frame', (
      tester,
    ) async {
      await _pump(
        tester,
        _state(_preview([_plains('otj-272', 4), _plains('blb-262', 3)])),
      );
      expect(find.text('4 × OTJ 272 · 3 × BLB 262'), findsOneWidget);
      expect(find.byKey(MobileKeys.cardGroup('OP')), findsNothing);
      expect(find.byType(CardFan), findsOneWidget);
    });
  });

  group('FT-126 AC-2 — toucher', () {
    testWidgets('A slice opens that copy; a single tile its copy', (
      tester,
    ) async {
      final cubit = await _pump(
        tester,
        _state(_preview([_kambal, _plains('otj-272', 11)])),
      );
      await tester.tap(find.byKey(ForgeKeys.copyTile('OP', 10)));
      verify(() => cubit.openCopy('OP', 10)).called(1);
      await tester.tap(find.byKey(MobileKeys.cardTile(_kambal.key)));
      verify(() => cubit.openFirstCopy(_kambal.key)).called(1);
    });
  });

  group('FT-126 AC-9 — jetons sur téléphone', () {
    Future<void> toTokens(WidgetTester tester) async {
      await tester.scrollUntilVisible(
        find.byKey(MobileKeys.tokenSection),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
    }

    testWidgets('Simple face: a fan per token, its checkbox and counter', (
      tester,
    ) async {
      final cubit = await _pump(
        tester,
        _state(_preview([_kambal], tokens: _tokens)),
      );
      when(() => cubit.setTokenGroupEnabled(any(), any())).thenReturn(null);
      when(() => cubit.stepTokenGroup(any(), any())).thenReturn(null);
      await toTokens(tester);
      expect(_inSection(find.byKey(ForgeKeys.copyFan('OT'))), findsOneWidget);
      expect(
        _inSection(find.byKey(ForgeKeys.copyTile('OT', 2))),
        findsOneWidget,
      );
      // Soldier, un exemplaire : sa tuile actuelle.
      expect(
        _inSection(find.byKey(const ValueKey('mobile-token-tmkc-3-null'))),
        findsOneWidget,
      );
      final fan = ForgeKeys.tokenFanTile('OT');
      await tester.ensureVisible(find.byKey(ForgeKeys.tokenCheckbox(fan)));
      await tester.pump();
      await tester.tap(find.byKey(ForgeKeys.tokenCheckbox(fan)));
      verify(() => cubit.setTokenGroupEnabled('OT', false)).called(1);
      await tester.ensureVisible(find.byKey(ForgeKeys.tokenPlus(fan)));
      await tester.pump();
      await tester.tap(find.byKey(ForgeKeys.tokenPlus(fan)));
      verify(() => cubit.stepTokenGroup('OT', 1)).called(1);
      await tester.tap(find.byKey(ForgeKeys.copyTile('OT', 1)));
      verify(() => cubit.openCopy('OT', 1)).called(1);
    });

    testWidgets('Recto-verso: pairs unchanged, opening the first copy', (
      tester,
    ) async {
      final cubit = await _pump(
        tester,
        _state(
          _preview([_kambal], tokens: _tokens).copyWith(tokenDuplex: true),
        ),
      );
      await toTokens(tester);
      expect(_inSection(find.byType(CardFan)), findsNothing);
      final pair = find.byWidgetPredicate(
        (w) =>
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>).value.startsWith(
              'mobile-token-tafr-15-',
            ),
      );
      expect(pair, findsWidgets);
      final image = find.descendant(
        of: pair.first,
        matching: find.byWidgetPredicate(
          (w) =>
              w.key is ValueKey<String> &&
              (w.key! as ValueKey<String>).value.endsWith('.image'),
        ),
      );
      await tester.ensureVisible(image.first);
      await tester.pump();
      await tester.tap(image.first);
      verify(() => cubit.openFirstCopy(const CardKey('tafr-15'))).called(1);
    });
  });
}
