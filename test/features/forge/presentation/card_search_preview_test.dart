import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_colors.dart';
import 'package:proxyforge/features/forge/presentation/widgets/card_zoom_view.dart';

import '../../../support/card_search_fakes.dart';
import '../../../support/card_search_pump.dart';
import '../../../support/web_home_support.dart';

/// FT-140 AC-16, AC-17 (RC14, RC14b) : la carte de la ligne en cours, en
/// grand à côté de la liste.
void main() {
  setUpAll(loadBundledFonts);

  final list = find.byKey(ForgeKeys.cardSearchList);
  final preview = find.byKey(ForgeKeys.cardSearchPreview);
  Finder row(int i) => find.byKey(ForgeKeys.cardSearchRow(i));
  ZoomImage shown(WidgetTester tester) => tester.widget<ZoomImage>(
    find.descendant(of: preview, matching: find.byType(ZoomImage)),
  );
  Uri small(int i) => Uri.parse('https://c/$i-s.jpg');
  Uri large(int i) => Uri.parse('https://c/$i-l.jpg');

  Future<TestGesture> hover(WidgetTester tester, int i) async {
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(row(i)));
    await tester.pump();
    return mouse;
  }

  group('AC-16', () {
    testWidgets('the first card is there with the results', (tester) async {
      final log = ThumbLog();
      await pumpCardSearch(
        tester,
        search: FakeCardSearch(picturedCards),
        thumbnails: log.call,
      );
      expect(preview, findsNothing);
      await typeSearch(tester, 'light');
      // La vignette d'abord, floutée ; l'image grande 150 ms plus tard.
      expect(shown(tester).thumbnail, small(0));
      expect(shown(tester).image, isNull);
      expect(shown(tester).pending, isTrue);
      expect(log.urls, isNot(contains(large(0))));
      await tester.pump(const Duration(milliseconds: 150));
      expect(shown(tester).image, large(0));
    });

    testWidgets('the arrows and the mouse change it', (tester) async {
      await pumpCardSearch(tester, search: FakeCardSearch(picturedCards));
      await typeSearch(tester, 'light');
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      expect(shown(tester).thumbnail, small(1));
      await tester.pump(const Duration(milliseconds: 150));
      expect(shown(tester).image, large(1));
      await hover(tester, 3);
      expect(shown(tester).thumbnail, small(3));
      await tester.pump(const Duration(milliseconds: 150));
      expect(shown(tester).image, large(3));
    });

    testWidgets('cards passed quickly are not downloaded', (tester) async {
      final log = ThumbLog();
      await pumpCardSearch(
        tester,
        search: FakeCardSearch(picturedCards),
        thumbnails: log.call,
      );
      await typeSearch(tester, 'light');
      for (var i = 0; i < 3; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.pump(const Duration(milliseconds: 150));
      expect(log.urls.where((u) => u.path.endsWith('-l.jpg')).toSet(), {
        large(3),
      });
    });

    testWidgets('a card already seen comes back at once', (tester) async {
      await pumpCardSearch(tester, search: FakeCardSearch(picturedCards));
      await typeSearch(tester, 'light');
      await tester.pump(const Duration(milliseconds: 150));
      await tester.runAsync(
        () => precacheImage(ThumbLog()(large(0)), tester.element(preview)),
      );
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      expect(shown(tester).image, isNull);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pump();
      expect(shown(tester).image, large(0));
    });

    testWidgets('it leaves with the list', (tester) async {
      final cubit = await pumpCardSearch(
        tester,
        search: FakeCardSearch(picturedCards),
      );
      await typeSearch(tester, 'light');
      expect(preview, findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(preview, findsNothing);
      await typeSearch(tester, 'lightn');
      expect(preview, findsOneWidget);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(cubit.state.input.text, '1 Lightning Bolt');
      expect(preview, findsNothing);
      await typeSearch(tester, 'zzqx');
      expect(preview, findsNothing);
    });

    testWidgets('the sheet does not show through before the thumbnail', (
      tester,
    ) async {
      await pumpCardSearch(
        tester,
        search: FakeCardSearch(picturedCards),
        thumbnails: ThumbLog(pending: true).call,
      );
      await typeSearch(tester, 'light');
      final box = tester.widget<DecoratedBox>(
        find.descendant(of: preview, matching: find.byType(DecoratedBox)).first,
      );
      expect(
        (box.decoration as BoxDecoration).color,
        ForgeColors.of(tester.element(preview)).sf2,
      );
    });

    testWidgets('no image, no large card', (tester) async {
      await pumpCardSearch(tester, search: FakeCardSearch());
      await typeSearch(tester, 'light');
      await tester.pump(const Duration(seconds: 1));
      expect(list, findsOneWidget);
      expect(preview, findsNothing);
    });
  });

  group('AC-18 image asked apart (Yu-Gi-Oh! on the web)', () {
    testWidgets('after 600 ms on the same card', (tester) async {
      final search = FakeLateCardSearch();
      await pumpCardSearch(tester, search: search);
      await typeSearch(tester, 'light');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 599));
      expect(search.imagesAsked, isEmpty);
      expect(preview, findsNothing);
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump();
      expect(search.imagesAsked, ['Lightning Helix']);
      expect(shown(tester).image, search.image);
    });

    testWidgets('an image that fails closes it', (tester) async {
      await pumpCardSearch(
        tester,
        search: FakeLateCardSearch(),
        thumbnails: ThumbLog(fail: true).call,
      );
      await typeSearch(tester, 'light');
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump();
      await tester.pump();
      await tester.pump();
      expect(preview, findsNothing);
      expect(list, findsOneWidget);
    });
  });

  group('AC-17 place', () {
    for (final (size, web, width) in const [
      (Size(1280, 720), false, 400.0),
      (Size(1280, 800), true, 400.0),
      (Size(960, 720), false, 292.0),
      (Size(1920, 1080), true, 400.0),
    ]) {
      testWidgets('$size web=$web: $width wide, beside the list', (
        tester,
      ) async {
        await pumpCardSearch(
          tester,
          search: FakeCardSearch(picturedCards),
          size: size,
          isWeb: web,
        );
        await typeSearch(tester, 'light');
        final box = tester.getRect(list);
        final card = tester.getRect(preview);
        expect(card.left, box.right + 12);
        expect(card.width, closeTo(width, .5));
        expect(card.height, closeTo(width * 559 / 400, .5));
        expect(card.bottom, closeTo(box.bottom, .5));
        expect(card.top, greaterThanOrEqualTo(8));
        // Une seule carte : la liste raccourcit, l'aperçu ne bouge pas.
        await typeSearch(tester, 'lightning b');
        expect(tester.getRect(list).height, lessThan(box.height));
        expect(tester.getRect(preview), card);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('too narrow: none', (tester) async {
      await pumpCardSearch(
        tester,
        search: FakeCardSearch(picturedCards),
        size: const Size(800, 720),
        isWeb: true,
      );
      await typeSearch(tester, 'light');
      expect(list, findsOneWidget);
      expect(preview, findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('it takes no click: the list closes', (tester) async {
      final cubit = await pumpCardSearch(
        tester,
        search: FakeCardSearch(picturedCards),
      );
      await typeSearch(tester, 'light');
      await tester.tapAt(tester.getCenter(preview));
      await tester.pump();
      expect(list, findsNothing);
      expect(preview, findsNothing);
      expect(cubit.state.input.text ?? '', isEmpty);
    });

    testWidgets('screen readers do not read it', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpCardSearch(
        tester,
        search: FakeCardSearch(picturedCards),
        thumbnails: ThumbLog(pending: true).call,
      );
      await typeSearch(tester, 'light');
      expect(find.textContaining("l'image HD"), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp("l'image HD")), findsNothing);
      semantics.dispose();
    });
  });
}
