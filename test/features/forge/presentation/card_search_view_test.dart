import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/display_language.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_colors.dart';
import 'package:proxyforge/features/forge/presentation/widgets/undo_banner.dart';

import '../../../support/card_search_fakes.dart';
import '../../../support/card_search_pump.dart';
import '../../../support/web_home_support.dart';

const deck = '1 Sol Ring (C21) 263\n4 Lightning Bolt (2ED) 162\n';

/// FT-140 : le champ et la liste de l'accueil, desktop et web large (AC-7,
/// AC-10 à AC-12).
void main() {
  setUpAll(() async {
    await loadBundledFonts();
  });

  final field = find.byKey(ForgeKeys.cardSearchField);
  final list = find.byKey(ForgeKeys.cardSearchList);
  final header = find.byKey(ForgeKeys.webDecklistHeader);
  Finder row(int i) => find.byKey(ForgeKeys.cardSearchRow(i));

  String textOf(WidgetTester tester, Finder f) => [
    for (final e
        in find.descendant(of: f, matching: find.byType(RichText)).evaluate())
      (e.widget as RichText).text.toPlainText(),
  ].join('|');

  Color rowColor(WidgetTester tester, int i) => tester
      .widget<ColoredBox>(
        find.descendant(of: row(i), matching: find.byType(ColoredBox)).first,
      )
      .color;

  String query(WidgetTester tester) =>
      tester.widget<TextField>(field).controller!.text;

  group('AC-7 field', () {
    for (final (size, web) in const [
      (Size(1280, 800), false),
      (Size(960, 720), false),
      (Size(1280, 800), true),
    ]) {
      testWidgets('$size web=$web: in the header, the mention gives way', (
        tester,
      ) async {
        await pumpCardSearch(
          tester,
          search: FakeCardSearch(),
          size: size,
          isWeb: web,
        );
        final box = tester.getRect(find.byKey(ForgeKeys.cardSearchBox));
        expect(box.height, 28);
        expect(box.width, greaterThan(300));
        expect(tester.getSize(header).height, 42);
        expect(find.text('Chercher une carte'), findsOneWidget);
        expect(textOf(tester, header), isNot(contains('déposez')));
        final tip = tester.widget<Tooltip>(
          find.ancestor(
            of: find.byKey(ForgeKeys.webChooseFile),
            matching: find.byType(Tooltip),
          ),
        );
        expect(tip.message, 'ou déposez un .txt ou un deck .zip');
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('AC-12 a game without a search keeps the header of today', (
      tester,
    ) async {
      await pumpCardSearch(tester, search: null);
      expect(field, findsNothing);
      expect(textOf(tester, header), contains('ou déposez un'));
    });

    testWidgets('AC-4 the source is prepared when the field is touched', (
      tester,
    ) async {
      final search = FakeCardSearch();
      await pumpCardSearch(tester, search: search);
      expect(search.prepared, isEmpty);
      await tester.tap(field);
      await tester.pump();
      expect(search.prepared, [CardLanguage.en]);
    });
  });

  group('AC-7 list', () {
    testWidgets('RC2 searching, then RC3 five cards at most', (tester) async {
      final search = FakeCardSearch()..manual = true;
      await pumpCardSearch(tester, search: search, text: deck);
      final before = tester.getRect(find.byKey(ForgeKeys.decklistField));
      await typeSearch(tester, 'light');
      expect(find.text('Recherche…'), findsOneWidget);
      expect(find.byKey(ForgeKeys.cardSearchSkeleton), findsNWidgets(3));
      expect(row(0), findsNothing);
      search.complete();
      await tester.pump();
      await tester.pump();
      expect(find.text('Recherche…'), findsNothing);
      expect(row(4), findsOneWidget);
      expect(row(5), findsNothing);
      expect(tester.getSize(row(0)).height, 44);
      expect(textOf(tester, row(0)), 'Lightning Bolt|dans le deck · 4');
      expect(textOf(tester, row(1)), 'Lightning Helix');
      // Par-dessus, sans rien déplacer, à la largeur du bloc.
      expect(tester.getRect(find.byKey(ForgeKeys.decklistField)), before);
      final card = tester.getRect(find.byKey(ForgeKeys.webDropTarget));
      final box = tester.getRect(list);
      expect((box.left, box.width), (card.left, card.width));
      expect(box.top, tester.getRect(header).bottom);
      expect(textOf(tester, list), endsWith('fermer|Scryfall'));
    });

    testWidgets('the start typed is bold', (tester) async {
      await pumpCardSearch(tester, search: FakeCardSearch());
      await typeSearch(tester, 'LIGHT');
      final name = tester.widget<RichText>(
        find.descendant(of: row(0), matching: find.byType(RichText)).first,
      );
      final bold = <String>[];
      name.text.visitChildren((s) {
        if (s is TextSpan &&
            s.style?.fontWeight == FontWeight.w700 &&
            // L'axe variable : sans lui, le gras ne se voit pas dans l'app.
            s.style!.fontVariations!.contains(
              const FontVariation('wght', 700),
            )) {
          bold.add(s.text ?? '');
        }
        return true;
      });
      expect(bold, ['Light']);
    });

    testWidgets('AC-6 the French name, then the English one', (tester) async {
      await pumpCardSearch(tester, search: FakeCardSearch());
      await typeSearch(tester, 'foud');
      expect(textOf(tester, row(0)), 'Foudre  Lightning Bolt');
    });

    testWidgets('1280 × 720: the list stops in the window and scrolls', (
      tester,
    ) async {
      final cubit = await pumpCardSearch(
        tester,
        search: FakeCardSearch(),
        size: const Size(1280, 720),
      );
      await typeSearch(tester, 'light');
      expect(tester.getRect(list).bottom, lessThanOrEqualTo(712));
      for (var i = 0; i < 4; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      }
      await tester.pumpAndSettle();
      expect(
        tester.getRect(row(4)).bottom,
        lessThan(tester.getRect(list).bottom),
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(cubit.state.input.text, '1 Lightning Axe');
    });
  });

  group('AC-7 keyboard and mouse', () {
    testWidgets('Down then Enter adds the second card', (tester) async {
      final cubit = await pumpCardSearch(
        tester,
        search: FakeCardSearch(),
        text: deck,
      );
      await typeSearch(tester, 'light');
      final c = ForgeColors.of(tester.element(list));
      expect(rowColor(tester, 0), c.fg1);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      expect(rowColor(tester, 1), c.fg1);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(cubit.state.input.text, '${deck}1 Lightning Helix\n');
      expect(query(tester), '');
      expect(list, findsNothing);
      expect(tester.widget<TextField>(field).focusNode!.hasFocus, isTrue);
    });

    testWidgets('Escape closes the list and keeps the text', (tester) async {
      await pumpCardSearch(tester, search: FakeCardSearch());
      await typeSearch(tester, 'light');
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(list, findsNothing);
      expect(query(tester), 'light');
    });

    testWidgets('a click outside closes the list, a click on a row adds', (
      tester,
    ) async {
      final cubit = await pumpCardSearch(tester, search: FakeCardSearch());
      await typeSearch(tester, 'light');
      await tester.tapAt(const Offset(900, 700));
      await tester.pump();
      expect(list, findsNothing);
      await tester.tap(field);
      await tester.pump();
      expect(list, findsOneWidget);
      await tester.tap(row(2), kind: PointerDeviceKind.mouse);
      await tester.pump();
      expect(cubit.state.input.text, '1 Lightning Greaves');
      expect(tester.widget<TextField>(field).focusNode!.hasFocus, isTrue);
    });

    testWidgets('the mouse changes the current row', (tester) async {
      await pumpCardSearch(tester, search: FakeCardSearch());
      await typeSearch(tester, 'light');
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(tester.getCenter(row(3)));
      await tester.pump();
      expect(rowColor(tester, 3), ForgeColors.of(tester.element(list)).fg1);
    });

    testWidgets('the cross empties the field', (tester) async {
      await pumpCardSearch(tester, search: FakeCardSearch());
      await typeSearch(tester, 'light');
      await tester.tap(find.byKey(ForgeKeys.cardSearchClear));
      await tester.pump();
      expect(query(tester), '');
      expect(list, findsNothing);
      expect(find.byKey(ForgeKeys.cardSearchClear), findsNothing);
    });
  });

  group('AC-10 after adding', () {
    testWidgets('RC4 the line is lit, the text scrolls to it', (tester) async {
      final long = [for (var i = 0; i < 30; i++) '1 Card $i'].join('\n');
      final cubit = await pumpCardSearch(
        tester,
        search: FakeCardSearch(),
        text: long,
      );
      cubit.addCard(lightCards[1]);
      await settle(tester);
      final box = tester.getRect(find.byKey(ForgeKeys.decklistField));
      final lit = tester.getRect(find.byKey(ForgeKeys.decklistHighlight));
      expect(lit.top, greaterThanOrEqualTo(box.top));
      expect(lit.bottom, lessThanOrEqualTo(box.bottom));
      expect(lit.width, box.width);
      expect(find.text('Lightning Helix ajoutée'), findsOneWidget);
      final banner = tester.getRect(find.byType(UndoBanner));
      final card = tester.getRect(find.byKey(ForgeKeys.webDropTarget));
      expect(banner.center.dx, closeTo(card.center.dx, 1));
      expect(banner.bottom, 800 - 72);
      await tester.tap(find.text('Annuler'));
      await tester.pump();
      expect(cubit.state.input.text, long);
      expect(find.byKey(ForgeKeys.decklistHighlight), findsNothing);
    });

    testWidgets('RC5 one more copy', (tester) async {
      final cubit = await pumpCardSearch(
        tester,
        search: FakeCardSearch(),
        text: deck,
      );
      cubit.addCard(lightCards[0]);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Lightning Bolt : 5 exemplaires'), findsOneWidget);
    });

    testWidgets('both leave after six seconds', (tester) async {
      final cubit = await pumpCardSearch(tester, search: FakeCardSearch());
      cubit.addCard(lightCards[0]);
      await settle(tester);
      expect(find.byType(UndoBanner), findsOneWidget);
      await tester.pump(const Duration(seconds: 6));
      await settle(tester);
      expect(find.byType(UndoBanner), findsNothing);
      expect(find.byKey(ForgeKeys.decklistHighlight), findsNothing);
      expect(cubit.state.input.text, '1 Lightning Bolt');
    });

    testWidgets('typing in the decklist removes both', (tester) async {
      final cubit = await pumpCardSearch(tester, search: FakeCardSearch());
      cubit.addCard(lightCards[0]);
      await settle(tester);
      expect(find.byKey(ForgeKeys.decklistHighlight), findsOneWidget);
      await tester.enterText(
        find.byKey(ForgeKeys.decklistField),
        '1 Lightning Bolt\n1 Opt',
      );
      await settle(tester);
      expect(find.byKey(ForgeKeys.decklistHighlight), findsNothing);
      expect(find.byType(UndoBanner), findsNothing);
      expect(cubit.state.input.text, '1 Lightning Bolt\n1 Opt');
    });
  });

  group('AC-11', () {
    testWidgets('RC6 no card', (tester) async {
      await pumpCardSearch(tester, search: FakeCardSearch());
      await typeSearch(tester, 'zzqx');
      expect(find.text('Aucune carte ne correspond'), findsOneWidget);
      expect(
        find.text(
          'Aucune carte Magic ne commence par « zzqx ». Vérifiez '
          "l'orthographe ; le nom peut être en anglais.",
        ),
        findsOneWidget,
      );
    });

    testWidgets('RC7 unavailable, then retry', (tester) async {
      final search = FakeCardSearch()..down = true;
      final cubit = await pumpCardSearch(tester, search: search, text: deck);
      await typeSearch(tester, 'light');
      expect(find.text('Recherche indisponible'), findsOneWidget);
      expect(cubit.state.canForge, isTrue);
      search.down = false;
      await tester.tap(find.byKey(ForgeKeys.cardSearchRetry));
      await tester.pump();
      await tester.pump();
      expect(row(0), findsOneWidget);
    });
  });

  testWidgets('AC-7 in English', (tester) async {
    final search = FakeCardSearch();
    final cubit = await pumpCardSearch(
      tester,
      search: search,
      text: deck,
      language: DisplayLanguage.en,
      brightness: Brightness.dark,
    );
    expect(find.text('Search a card'), findsOneWidget);
    await typeSearch(tester, 'light');
    expect(textOf(tester, row(0)), 'Lightning Bolt|in deck · 4');
    await typeSearch(tester, 'zzqx');
    expect(find.text('No card matches'), findsOneWidget);
    expect(
      find.text('No Magic card starts with “zzqx”. Check the spelling.'),
      findsOneWidget,
    );
    cubit.addCard(lightCards[0]);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Lightning Bolt: 5 copies'), findsOneWidget);
  });

  testWidgets('AC-7 screen readers', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpCardSearch(tester, search: FakeCardSearch());
    expect(
      find.bySemanticsLabel(RegExp('Chercher une carte à ajouter')),
      findsOneWidget,
    );
    await typeSearch(tester, 'light');
    expect(
      find.bySemanticsLabel(RegExp(r'5 cartes\. Lightning Bolt')),
      findsOneWidget,
    );
    semantics.dispose();
  });
}
