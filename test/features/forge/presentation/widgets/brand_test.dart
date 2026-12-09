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

/// FT-091 AC-7 : logo Forge figé (`refs/theme-forge/logo/geometrie-logo.txt`),
/// grille 3 × 3 de carrés de 16 aux positions 4, 24 et 44 d'un repère de 64,
/// sans arrondi ni tuile de fond ; huit carrés à l'encre, le centre en orange.
/// Aux petites tailles, les carrés sont calés au pixel.
final _snapped = <double, (double, List<double>)>{
  16: (4, [1, 6, 11]),
  24: (6, [2, 9, 16]),
  32: (8, [2, 12, 22]),
  48: (12, [3, 18, 33]),
  64: (16, [4, 24, 44]),
};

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
    testWidgets('AC-7 - ${b.name} : 9 carrés de 16 aux positions 4, 24 et 44, '
        'sans arrondi, le centre pr, les huit autres fg1', (tester) async {
      final c = b == Brightness.dark ? ForgeColors.dark : ForgeColors.light;
      await tester.pumpWidget(
        _wrap(const ProxyforgeMark(size: 64), brightness: b),
      );
      var pattern = paints;
      for (final y in const [4.0, 24.0, 44.0]) {
        for (final x in const [4.0, 24.0, 44.0]) {
          final centre = x == 24 && y == 24;
          pattern = pattern
            ..rect(
              rect: Rect.fromLTWH(x, y, 16, 16),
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

  for (final MapEntry(key: size, value: (side, at)) in _snapped.entries) {
    testWidgets('AC-7 - calé au pixel en $size : côté $side, positions '
        '${at.join(', ')}', (tester) async {
      await tester.pumpWidget(_wrap(ProxyforgeMark(size: size)));
      var pattern = paints;
      for (final y in at) {
        for (final x in at) {
          pattern = pattern..rect(rect: Rect.fromLTWH(x, y, side, side));
        }
      }
      expect(_markPaint(tester), pattern);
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
        ..rect(rect: const Rect.fromLTWH(4, 4, 16, 16), color: ink)
        ..rect(rect: const Rect.fromLTWH(24, 4, 16, 16), color: ink)
        ..rect(rect: const Rect.fromLTWH(44, 4, 16, 16), color: ink)
        ..rect(rect: const Rect.fromLTWH(4, 24, 16, 16), color: ink)
        ..rect(rect: const Rect.fromLTWH(24, 24, 16, 16), color: accent),
    );
  });

  testWidgets('AC-7 - hors des tailles calées, le repère 64 est mis à '
      'l\'échelle', (tester) async {
    await tester.pumpWidget(_wrap(const ProxyforgeMark(size: 40)));
    // 40 / 64 = 0,625 : carrés de 10 aux positions 2,5, 15 et 27,5.
    expect(
      _markPaint(tester),
      paints..rect(rect: const Rect.fromLTWH(2.5, 2.5, 10, 10)),
    );
  });

  testWidgets('AC-7 - logotype : Archivo 700 fg1, interlettrage −1 %, marque '
      'de 16 à 6 px du texte', (tester) async {
    final c = ForgeColors.light;
    await tester.pumpWidget(
      _wrap(const SizedBox(width: 600, child: BrandBar())),
    );
    final style = tester.widget<Text>(find.text('proxyforge')).style!;
    expect(style.fontFamily, 'Archivo');
    expect(style.fontWeight, FontWeight.w700);
    expect(style.fontSize, 13);
    expect(style.color, c.fg1);
    expect(style.letterSpacing, closeTo(-0.13, 1e-9));
    final mark = tester.getRect(find.byType(ProxyforgeMark));
    expect(mark.size, const Size(16, 16));
    final text = tester.getRect(find.text('proxyforge'));
    expect(text.left - mark.right, 6);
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
