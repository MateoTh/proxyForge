import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/custom_layout.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/print_planner.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_colors.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/sheet_view.dart';

/// FT-137 L2 (AC-19, ED8) : la planche montre l'emplacement vide hachuré
/// « vide », avec son numéro ; les cartes vont aux emplacements utilisables.
void main() {
  final coin = CustomLayout.copyOf(
    CutLayout.guillotine,
    paper: PaperSize.a4,
    bleed: Bleed.mm1,
    id: 'a1',
    name: 'Massicot sans le coin',
  ).toggleBlank((2, 2));
  final print = const PrintSettings(paper: PaperSize.a4)
      .saveLayout(coin)
      .withLayout('a1');
  final grid = PrintPlanner.gridFor(print);

  test('SheetDrawing : 8 cellules, un vide n° 9 sur la carte (2, 2)', () {
    final d = SheetDrawing.of(grid, print.cutLayout);
    expect(d.cells, hasLength(8));
    expect(d.blanks, hasLength(1));
    expect(d.blanks.single.number, 9);
    final card = grid.card(2, 2);
    expect(d.blanks.single.rect.x, closeTo(card.x, 1e-9));
    expect(d.blanks.single.rect.width, closeTo(card.width, 1e-9));
  });

  test('fixes : aucun vide, rien ne change', () {
    final d = SheetDrawing.of(
      PrintPlanner.grid(PaperSize.a4, Bleed.mm1),
      CutLayout.guillotine,
    );
    expect(d.cells, hasLength(9));
    expect(d.blanks, isEmpty);
  });

  test('cardRects : ordre de lecture, l’emplacement vide sauté', () {
    final rects = sheetCardRects(grid);
    expect(rects, hasLength(8));
    expect(rects.last.x, closeTo(grid.card(1, 2).x, 1e-9));
  });

  testWidgets('le peintre écrit « vide » et le numéro', (tester) async {
    final d = SheetDrawing.of(grid, print.cutLayout);
    final painter = SheetPainter(
      drawing: d,
      paper: ForgeColors.dark.paper,
      ink: ForgeColors.dark.ink,
      line: ForgeColors.dark.pln,
      emptyLabel: 'vide',
    );
    expect(painter.blankTexts, [('9', 'vide')]);
    await tester.pumpWidget(
      MaterialApp(
        theme: forgeTheme(Brightness.dark),
        home: Center(
          child: CustomPaint(size: const Size(210, 297), painter: painter),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
