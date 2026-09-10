import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/brand.dart';

Widget _wrap(Widget child) => MaterialApp(
  theme: forgeTheme(Brightness.light),
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('AC-1 - ProxyforgeMark renders at the requested size', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(const ProxyforgeMark(size: 24)));
    expect(find.byType(ProxyforgeMark), findsOneWidget);
    expect(tester.getSize(find.byType(ProxyforgeMark)), const Size(24, 24));
    expect(tester.takeException(), isNull);
  });

  testWidgets('AC-2 - BrandBar is 38px tall with logo and wordmark', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(const SizedBox(width: 600, child: BrandBar())),
    );
    expect(find.text('proxyforge'), findsOneWidget);
    expect(find.byType(ProxyforgeMark), findsOneWidget);
    expect(tester.getSize(find.byType(BrandBar)).height, 38);
  });
}
