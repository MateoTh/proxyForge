import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/display_language.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/domain/models/related_part.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_cubit.dart';
import 'package:proxyforge/features/forge/presentation/cubit/forge_state.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/forge_page.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/card_tile.dart'
    show ModifiedDot;
import 'package:proxyforge/l10n/app_strings.dart';
import 'package:proxyforge/l10n/app_strings_scope.dart';

import '../../../support/forge_fakes.dart';
import '../../../support/web_home_support.dart';

/// FT-139 AC-8 à AC-10, AC-12 : « Côtés à imprimer » au bout de la ligne des
/// filtres (DC1 à DC4, DC7, DC12 à DC14) et le repère de la tuile (DC5, DC6,
/// DC8).
class _MockCubit extends MockCubit<ForgeState> implements ForgeCubit {
  @override
  Future<Map<String, Uri>> firstPrintings(Set<String> names) async => const {};
}

PreviewCard _card(
  String key,
  String name,
  String oracle, {
  int qty = 1,
  bool dfc = true,
  TwoSidedPrint? sides,
}) {
  final parts = key.split('-');
  return PreviewCard(
    key: CardKey(key),
    originalKey: CardKey(key),
    name: name,
    set: parts[0],
    number: parts[1],
    qty: qty,
    dfc: dfc,
    thumbnailUrl: Uri.parse('https://c/normal/$key.jpg'),
    backThumbnailUrl: dfc ? Uri.parse('https://c/normal/$key-b.jpg') : null,
    identity: oracle,
    sides: sides,
  );
}

Printing _printing(
  String set,
  String number, {
  String artist = 'A',
  bool fullArt = false,
}) => Printing(
  set: set,
  setName: set.toUpperCase(),
  number: number,
  lang: 'en',
  name: 'Valki, God of Lies',
  printedName: null,
  artist: artist,
  frameEffects: const [],
  releasedAt: DateTime(2024),
  paper: true,
  digital: false,
  thumbnailUrl: Uri.parse('https://c/normal/$set-$number.jpg'),
  layout: 'normal',
  fullArt: fullArt,
);

const _key = CardKey('khm-114');

ForgeState _state({
  int qty = 1,
  TwoSidedPrint? sides,
  TwoSidedPrint deck = TwoSidedPrint.both,
  bool open = true,
  bool fullArt = false,
  bool dfc = true,
  bool token = false,
  int plain = 0,
}) {
  final valki = _card(
    'khm-114',
    'Valki, God of Lies',
    'OV',
    qty: qty,
    dfc: dfc,
    sides: sides,
  );
  return ForgeState(
    settings: ForgeSettings(
      outputDir: '/out',
      model: 'upscayl-standard-4x',
      print: PrintSettings(twoSided: deck),
    ),
    engine: readyEngine,
    cache: sampleCache,
  ).copyWith(
    phase: ForgePhase.preview,
    input: const FileDecklist(name: 'deck-test.txt', text: '…'),
    preview: PreviewState(
      summary: const RunSummary(lineCount: 2, cardCount: 2),
      cards: [
        if (!token) plain > 0 ? valki.withSides(sides) : valki,
        // Q8 : les autres exemplaires, sur leur propre ligne.
        if (plain > 0) valki.withSides(null).withQty(plain),
        _card('isd-51', 'Delver of Secrets', 'OD'),
      ],
      tokens: [
        if (token)
          PreviewToken(card: valki, kind: CardKind.token, enabled: true),
      ],
      open: open ? _key : null,
      openCopy: open && qty > 1 ? const CopyRef('OV', 0) : null,
      printings: open ? PrintingsLoad.ready : PrintingsLoad.idle,
      catalogs: {
        'OV': [
          for (var i = 0; i < 12; i++)
            _printing(
              i.isEven ? 'khm' : 'sld',
              '${114 + i}',
              artist: 'Artist $i',
              fullArt: fullArt && i == 3,
            ),
        ],
      },
      fill: const SheetFill(
        cards: 22,
        perSheet: 9,
        sheets: 3,
        free: 5,
        paper: 'A4',
      ),
    ),
  );
}

Future<_MockCubit> _pump(
  WidgetTester tester,
  ForgeState state, {
  double width = 1280,
  DisplayLanguage language = DisplayLanguage.fr,
}) async {
  tester.view.physicalSize = Size(width, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cubit = _MockCubit();
  whenListen(cubit, const Stream<ForgeState>.empty(), initialState: state);
  when(() => cubit.setCardSides(any(), any())).thenReturn(null);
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

final _menu = find.byKey(ForgeKeys.sidesMenu);
Finder _in(Finder f, String text) =>
    find.descendant(of: f, matching: find.text(text));

/// Durée fixe : une vignette en attente anime son squelette sans fin.
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}

void main() {
  setUpAll(loadBundledFonts);

  group('FT-139 AC-8 — le menu', () {
    testWidgets('Scenario: le menu d’une carte à deux côtés (DC1)', (
      tester,
    ) async {
      await _pump(tester, _state(qty: 2));
      expect(find.text('Côtés à imprimer'), findsOneWidget);
      expect(_in(_menu, 'Selon le réglage (les deux)'), findsOneWidget);
      expect(find.text('pour cet exemplaire'), findsOneWidget);
      expect(tester.getSize(_menu), const Size(236, 28));
      final count = tester.getRect(find.byKey(ForgeKeys.filterCount));
      final label = tester.getRect(find.text('Côtés à imprimer'));
      final menu = tester.getRect(_menu);
      final stepper = tester.getRect(find.byKey(ForgeKeys.copiesStepper));
      expect(label.left, greaterThan(count.right));
      expect(menu.left, greaterThan(label.right));
      expect(stepper.left, greaterThan(menu.right));
      expect(find.byKey(ForgeKeys.sidesDivider), findsOneWidget);
      expect(find.byKey(ForgeKeys.copiesDivider), findsOneWidget);
    });

    testWidgets('DC2 — open: four values, the chosen one ticked', (
      tester,
    ) async {
      final cubit = await _pump(tester, _state());
      expect(find.text('pour cette carte'), findsOneWidget);
      await tester.tap(_menu);
      await _settle(tester);
      for (final v in [null, ...TwoSidedPrint.values]) {
        final row = find.byKey(ForgeKeys.sidesOption(v));
        expect(tester.getSize(row).height, 36);
        expect(
          find.descendant(of: row, matching: find.byIcon(Icons.check)),
          v == null ? findsOneWidget : findsNothing,
        );
      }
      final first = tester.getRect(find.byKey(ForgeKeys.sidesOption(null)));
      final field = tester.getRect(_menu);
      expect(first.top, closeTo(field.bottom + 5, 0.5));
      expect(first.right, closeTo(field.right - 1, 0.5));
      await tester.tap(find.byKey(ForgeKeys.sidesOption(TwoSidedPrint.front)));
      await _settle(tester);
      verify(() => cubit.setCardSides('OV', TwoSidedPrint.front)).called(1);
      expect(find.byKey(ForgeKeys.sidesOption(null)), findsNothing);
    });

    testWidgets('Escape and a click outside close it', (tester) async {
      final cubit = await _pump(tester, _state());
      final option = find.byKey(ForgeKeys.sidesOption(null));
      await tester.tap(_menu);
      await _settle(tester);
      expect(option, findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await _settle(tester);
      expect(option, findsNothing);
      expect(find.byKey(ForgeKeys.printingsPanel), findsOneWidget);
      await tester.tap(_menu);
      await _settle(tester);
      await tester.tapAt(const Offset(600, 760));
      await _settle(tester);
      expect(option, findsNothing);
      verifyNever(() => cubit.setCardSides(any(), any()));
    });

    testWidgets('DC3, DC7 — an exception is bold; back to the setting', (
      tester,
    ) async {
      final cubit = await _pump(
        tester,
        _state(sides: TwoSidedPrint.both, deck: TwoSidedPrint.front),
      );
      final text = tester.widget<Text>(_in(_menu, 'Les deux'));
      expect(text.style!.fontWeight, FontWeight.w700);
      await tester.tap(_menu);
      await _settle(tester);
      expect(find.text('Selon le réglage (avant)'), findsOneWidget);
      await tester.tap(find.byKey(ForgeKeys.sidesOption(null)));
      await _settle(tester);
      verify(() => cubit.setCardSides('OV', null)).called(1);
    });

    testWidgets('DC4 — a one-sided card has no menu; nor a token', (
      tester,
    ) async {
      await _pump(tester, _state(dfc: false));
      expect(find.byKey(ForgeKeys.copiesStepper), findsOneWidget);
      expect(_menu, findsNothing);
      expect(find.byKey(ForgeKeys.sidesDivider), findsNothing);
      await _pump(tester, _state(token: true));
      expect(_menu, findsNothing);
    });
  });

  group('FT-139 AC-9 — la largeur', () {
    for (final (width, full, copies, remove) in [
      (1280.0, true, true, true),
      (1200.0, true, true, true),
      (1199.0, false, true, true),
      (960.0, false, true, true),
      (880.0, false, false, true),
      (800.0, false, false, true),
      (740.0, false, false, false),
    ]) {
      testWidgets('two filters, $width px (DC14)', (tester) async {
        await _pump(tester, _state(qty: 2), width: width);
        expect(tester.takeException(), isNull);
        expect(
          find.text('Côtés à imprimer'),
          full ? findsOneWidget : findsNothing,
        );
        expect(
          _in(_menu, 'Réglage (les deux)'),
          full ? findsNothing : findsOneWidget,
        );
        expect(tester.getSize(_menu).width, full ? 236 : 196);
        expect(
          find.text('Exemplaires'),
          copies ? findsOneWidget : findsNothing,
        );
        expect(
          find.text('Retirer du deck'),
          remove ? findsOneWidget : findsNothing,
        );
      });
    }

    for (final (width, text, copies, remove) in [
      (1370.0, 'Selon le réglage (les deux)', true, true),
      (1369.0, 'Réglage (les deux)', true, true),
      (1280.0, 'Réglage (les deux)', true, true),
      (1080.0, 'Réglage (les deux)', true, true),
      (1079.0, 'Réglage', true, true),
      (1000.0, 'Réglage', true, true),
      (960.0, 'Réglage', false, true),
      (910.0, 'Réglage', false, true),
      (880.0, 'Réglage', false, false),
      (800.0, 'Réglage', false, false),
    ]) {
      testWidgets('three filters, $width px (Q4)', (tester) async {
        await _pump(tester, _state(qty: 2, fullArt: true), width: width);
        expect(tester.takeException(), isNull);
        expect(find.text('Pleine illustration'), findsOneWidget);
        expect(_in(_menu, text), findsOneWidget);
        expect(
          find.text('Exemplaires'),
          copies ? findsOneWidget : findsNothing,
        );
        expect(
          find.text('Retirer du deck'),
          remove ? findsOneWidget : findsNothing,
        );
        // Les trois filtres sont visibles sans défiler.
        final artist = tester.getRect(find.byKey(ForgeKeys.filterArtist));
        final count = tester.getRect(find.byKey(ForgeKeys.filterCount));
        expect(artist.right, lessThanOrEqualTo(count.left));
      });
    }

    testWidgets('the shortest form still opens the four full values', (
      tester,
    ) async {
      await _pump(tester, _state(fullArt: true), width: 960);
      await tester.tap(_menu);
      await _settle(tester);
      expect(find.text('Selon le réglage (les deux)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('short forms: the label and the scope for a screen reader', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, _state(qty: 2), width: 960);
      expect(
        find.bySemanticsLabel(
          RegExp(
            r'Côtés à imprimer.*Selon le réglage \(les deux\).*'
            r'pour cet exemplaire',
            dotAll: true,
          ),
        ),
        findsOneWidget,
      );
      handle.dispose();
    });

    for (final width in [1280.0, 960.0, 880.0, 800.0, 740.0]) {
      testWidgets('English, $width px: nothing overflows', (tester) async {
        await _pump(
          tester,
          _state(qty: 2, fullArt: true, sides: TwoSidedPrint.both),
          width: width,
          language: DisplayLanguage.en,
        );
        expect(tester.takeException(), isNull);
        expect(_in(_menu, 'Both'), findsOneWidget);
      });
    }
  });

  group('FT-139 AC-10 — le repère de la tuile', () {
    testWidgets('DC5 — « Avant seul » on Valki, nothing on Delver', (
      tester,
    ) async {
      await _pump(tester, _state(open: false, sides: TwoSidedPrint.front));
      expect(find.text('Avant seul'), findsOneWidget);
      expect(find.byKey(ForgeKeys.cardFlip(_key)), findsOneWidget);
      expect(find.byType(ModifiedDot), findsNothing);
      await tester.tap(find.text('Avant seul'));
      await tester.pump();
      expect(find.text('Avant seul'), findsOneWidget);
    });

    testWidgets('DC6, DC8 and English', (tester) async {
      await _pump(tester, _state(open: false, sides: TwoSidedPrint.back));
      expect(find.text('Arrière seul'), findsOneWidget);
      await _pump(
        tester,
        _state(
          open: false,
          sides: TwoSidedPrint.both,
          deck: TwoSidedPrint.front,
        ),
        language: DisplayLanguage.en,
      );
      expect(find.text('Both sides'), findsOneWidget);
    });

    testWidgets('Scenario: même valeur que le réglage', (tester) async {
      await _pump(
        tester,
        _state(
          open: false,
          sides: TwoSidedPrint.front,
          deck: TwoSidedPrint.front,
        ),
      );
      expect(find.text('Avant seul'), findsNothing);
      expect(find.byKey(ForgeKeys.cardFlip(_key)), findsOneWidget);
    });

    testWidgets('a fan: the word on the top copy only, beside ×11', (
      tester,
    ) async {
      await _pump(
        tester,
        _state(open: false, qty: 11, sides: TwoSidedPrint.back),
      );
      expect(tester.takeException(), isNull);
      final word = find.text('Arrière seul');
      expect(word, findsOneWidget);
      expect(
        tester.getRect(word).right,
        lessThanOrEqualTo(
          tester.getRect(find.byKey(ForgeKeys.cardQty(_key))).left,
        ),
      );
    });

    testWidgets('Q8 — a mixed fan: the word on its copy, the legend counts', (
      tester,
    ) async {
      await _pump(
        tester,
        _state(open: false, plain: 2, sides: TwoSidedPrint.back),
      );
      expect(tester.takeException(), isNull);
      final word = find.text('Arrière seul');
      expect(word, findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(ForgeKeys.copyTile('OV', 0)),
          matching: word,
        ),
        findsOneWidget,
      );
      expect(find.text('KHM 114 · 1 arrière'), findsOneWidget);
      expect(find.byType(ModifiedDot), findsNothing);
      expect(
        find.bySemanticsLabel(RegExp('exemplaire 1.*Arrière seul')),
        findsOneWidget,
      );
      await _pump(
        tester,
        _state(open: false, plain: 1, sides: TwoSidedPrint.both),
        language: DisplayLanguage.en,
      );
      // Même valeur que le réglage : ni mot ni compte.
      expect(find.text('Both sides'), findsNothing);
      expect(find.text('KHM 114'), findsOneWidget);
    });
  });
}
