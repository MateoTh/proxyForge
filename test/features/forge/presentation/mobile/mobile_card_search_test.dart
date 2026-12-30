import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/mobile/mobile_keys.dart';
import 'package:proxyforge/features/forge/presentation/mobile/widgets/mobile_top_bar.dart';
import 'package:proxyforge/features/forge/presentation/widgets/undo_banner.dart';

import '../../../../support/card_search_fakes.dart';
import '../../../../support/card_search_pump.dart';
import '../../../../support/web_home_support.dart';

/// FT-140 AC-14 : la recherche au téléphone et sur le web étroit (RC11 à
/// RC13, tableau T1 à T8 de la spec).
void main() {
  setUpAll(loadBundledFonts);

  final box = find.byKey(ForgeKeys.cardSearchBox);
  final field = find.byKey(ForgeKeys.cardSearchField);
  final list = find.byKey(ForgeKeys.cardSearchList);
  Finder row(int i) => find.byKey(ForgeKeys.cardSearchRow(i));

  for (final web in const [false, true]) {
    testWidgets('AC-17 web=$web: no large card', (tester) async {
      await pumpCardSearch(
        tester,
        search: FakeCardSearch(picturedCards),
        size: const Size(375, 844),
        phone: true,
        isWeb: web,
      );
      await typeSearch(tester, 'light');
      await tester.pump(const Duration(seconds: 1));
      expect(row(0), findsOneWidget);
      expect(find.byKey(ForgeKeys.cardSearchPreview), findsNothing);
    });

    testWidgets('RC13 web=$web: first line of the block, 40 high', (
      tester,
    ) async {
      await pumpCardSearch(
        tester,
        search: FakeCardSearch(),
        size: const Size(375, 844),
        phone: true,
        isWeb: web,
      );
      expect(tester.getSize(box).height, 40);
      final decklist = tester.getRect(find.byKey(MobileKeys.decklistField));
      expect(decklist.height, 118);
      // Marge 6, puis le filet.
      expect(decklist.top - tester.getRect(box).bottom, 7);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a game without a search has no field', (tester) async {
    await pumpCardSearch(
      tester,
      search: null,
      size: const Size(375, 844),
      phone: true,
    );
    expect(field, findsNothing);
  });

  for (final (size, keyboard) in const [
    (Size(375, 844), 336.0),
    (Size(360, 640), 260.0),
  ]) {
    testWidgets('AC-14 $size keyboard open: block up, list above the keys', (
      tester,
    ) async {
      final cubit = await pumpCardSearch(
        tester,
        search: FakeCardSearch(),
        size: size,
        phone: true,
      );
      await tester.showKeyboard(field);
      tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
      await tester.pump();
      await tester.pumpAndSettle();
      final bar = tester.getRect(find.byType(MobileTopBar));
      // 6 de marge et 1 de contour au-dessus du champ.
      expect(tester.getRect(box).top - bar.bottom, closeTo(8 + 7, 1));
      await typeSearch(tester, 'light');
      expect(tester.getSize(row(0)).height, 52);
      expect(
        tester.getRect(list).bottom,
        lessThanOrEqualTo(size.height - keyboard),
      );
      // Pas de rappel des touches.
      expect(find.text('parcourir'), findsNothing);
      await tester.dragUntilVisible(row(4), list, const Offset(0, -40));
      await tester.pumpAndSettle();
      await tester.tap(row(4));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(cubit.state.input.text, '1 Lightning Axe');
      expect(
        tester.getRect(find.byType(UndoBanner)).bottom,
        lessThanOrEqualTo(size.height - keyboard),
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('RC12 the line is lit and undo works', (tester) async {
    final cubit = await pumpCardSearch(
      tester,
      search: FakeCardSearch(),
      size: const Size(375, 844),
      phone: true,
      text: '1 Sol Ring',
    );
    cubit.addCard(lightCards[1]);
    await settle(tester);
    expect(find.byKey(ForgeKeys.decklistHighlight), findsOneWidget);
    await tester.tap(find.text('Annuler'));
    await tester.pump();
    expect(cubit.state.input.text, '1 Sol Ring');
  });

  testWidgets('AC-14 « done » closes the keyboard when nothing can be added', (
    tester,
  ) async {
    final cubit = await pumpCardSearch(
      tester,
      search: FakeCardSearch(),
      size: const Size(375, 844),
      phone: true,
    );
    await typeSearch(tester, 'light');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settle(tester);
    expect(cubit.state.input.text, '1 Lightning Bolt');
    expect(tester.testTextInput.isVisible, isTrue);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settle(tester);
    expect(cubit.state.input.text, '1 Lightning Bolt');
    expect(tester.testTextInput.isVisible, isFalse);
  });
}
