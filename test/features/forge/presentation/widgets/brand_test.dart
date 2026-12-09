import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_colors.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/brand.dart';

Widget _wrap(Widget child, {Brightness brightness = Brightness.light}) =>
    MaterialApp(
      theme: forgeTheme(brightness),
      home: Scaffold(body: Center(child: child)),
    );

/// FT-091 AC-7 : logo Forge, grille 3 × 3 de carrés de 17 × 18 dans un repère
/// de 64 (colonnes 4, 23,5 et 43 ; rangées 3, 23 et 43), sans arrondi ni
/// tuile de fond ; huit carrés à l'encre, le centre en orange.
const _xs = [4.0, 23.5, 43.0];
const _ys = [3.0, 23.0, 43.0];

RenderObject _markPaint(WidgetTester tester) => tester.renderObject(
  find
      .descendant(
        of: find.byType(ProxyforgeMark),
        matching: find.byType(CustomPaint),
      )
      .first,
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

  for (final b in Brightness.values) {
    testWidgets('AC-7 - ${b.name} : 9 carrés 17 × 18 sans arrondi, le centre '
        'pr, les huit autres fg1', (tester) async {
      final c = b == Brightness.dark ? ForgeColors.dark : ForgeColors.light;
      await tester.pumpWidget(
        _wrap(const ProxyforgeMark(size: 64), brightness: b),
      );
      var pattern = paints;
      for (final y in _ys) {
        for (final x in _xs) {
          final centre = x == 23.5 && y == 23;
          pattern = pattern
            ..rect(
              rect: Rect.fromLTWH(x, y, 17, 18),
              color: centre ? c.pr : c.fg1,
            );
        }
      }
      final render = _markPaint(tester);
      expect(render, pattern);
      expect(render, isNot(paints..rrect()));
      expect(render, paintsExactlyCountTimes(#drawRect, 9));
    });
  }

  testWidgets('AC-7 - ink et accent remplacent card et cell', (tester) async {
    const ink = Color(0xFF111111), accent = Color(0xFF222222);
    await tester.pumpWidget(
      _wrap(const ProxyforgeMark(size: 64, ink: ink, accent: accent)),
    );
    expect(
      _markPaint(tester),
      paints
        ..rect(rect: const Rect.fromLTWH(4, 3, 17, 18), color: ink)
        ..rect(rect: const Rect.fromLTWH(23.5, 3, 17, 18), color: ink)
        ..rect(rect: const Rect.fromLTWH(43, 3, 17, 18), color: ink)
        ..rect(rect: const Rect.fromLTWH(4, 23, 17, 18), color: ink)
        ..rect(rect: const Rect.fromLTWH(23.5, 23, 17, 18), color: accent),
    );
  });

  testWidgets('AC-7 - le logo est mis à l\'échelle sur size', (tester) async {
    await tester.pumpWidget(_wrap(const ProxyforgeMark(size: 32)));
    expect(
      _markPaint(tester),
      paints..rect(rect: const Rect.fromLTWH(2, 1.5, 8.5, 9)),
    );
  });

  testWidgets('AC-1 - la barre de marque est soulignée en bd, pas en hl', (
    tester,
  ) async {
    final c = ForgeColors.light;
    await tester.pumpWidget(
      _wrap(const SizedBox(width: 600, child: BrandBar())),
    );
    final borders = tester
        .widgetList<DecoratedBox>(
          find.descendant(
            of: find.byType(BrandBar),
            matching: find.byType(DecoratedBox),
          ),
        )
        .map((d) => d.decoration)
        .whereType<BoxDecoration>()
        .map((d) => d.border)
        .whereType<Border>();
    expect(borders.map((b) => b.bottom.color), contains(c.bd));
    expect(borders.map((b) => b.bottom.color), isNot(contains(c.hl)));
  });
}
