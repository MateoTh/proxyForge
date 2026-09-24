import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/horizontal_strip.dart';

int taps = 0;

Widget _wrap() => MaterialApp(
  theme: forgeTheme(Brightness.light),
  home: Scaffold(
    body: SizedBox(
      width: 600,
      height: 264,
      child: HorizontalStrip(
        itemCount: 20,
        itemBuilder: (_, i) => GestureDetector(
          key: ValueKey('tile-$i'),
          behavior: HitTestBehavior.opaque,
          onTap: () => taps++,
          child: const SizedBox(width: 136, height: 200),
        ),
      ),
    ),
  ),
);

double _offset(WidgetTester tester) =>
    tester.state<ScrollableState>(find.byType(Scrollable)).position.pixels;

void main() {
  setUp(() => taps = 0);

  testWidgets('la molette verticale fait défiler la bande', (tester) async {
    await tester.pumpWidget(_wrap());
    final center = tester.getCenter(find.byType(HorizontalStrip));
    final mouse = TestPointer(1, PointerDeviceKind.mouse);
    await tester.sendEventToBinding(mouse.hover(center));
    await tester.sendEventToBinding(mouse.scroll(const Offset(0, 120)));
    await tester.pump();
    expect(_offset(tester), 120);

    await tester.sendEventToBinding(mouse.scroll(const Offset(0, -500)));
    await tester.pump();
    expect(_offset(tester), 0, reason: 'bornée au début');
  });

  testWidgets('le pad (défilement horizontal) fonctionne toujours', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap());
    final center = tester.getCenter(find.byType(HorizontalStrip));
    final mouse = TestPointer(1, PointerDeviceKind.mouse);
    await tester.sendEventToBinding(mouse.hover(center));
    await tester.sendEventToBinding(mouse.scroll(const Offset(80, 0)));
    await tester.pump();
    expect(_offset(tester), 80);
  });

  testWidgets('glisser à la souris fait défiler, un clic reste un tap', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap());
    await tester.tap(
      find.byKey(const ValueKey('tile-1')),
      kind: PointerDeviceKind.mouse,
    );
    expect(taps, 1);

    await tester.drag(
      find.byType(HorizontalStrip),
      const Offset(-200, 0),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    expect(_offset(tester), greaterThan(100));
    expect(taps, 1, reason: 'le glisser ne déclenche pas de tap');
  });

  testWidgets('l\'ascenseur est toujours visible', (tester) async {
    await tester.pumpWidget(_wrap());
    await tester.pump();
    final bar = tester.widget<RawScrollbar>(find.byType(RawScrollbar));
    expect(bar.thumbVisibility, isTrue);
    expect(find.byType(Scrollbar), findsNothing, reason: 'pas de doublon');
  });
}
