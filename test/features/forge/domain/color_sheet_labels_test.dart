import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/border_color.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/print_planner.dart';

void main() {
  PrintPlan sheet(PaperSize paper, List<ColorSheetRow> rows) =>
      const PrintPlanner().colorSheetPlan(
        PrintSettings(paper: paper),
        rows: rows,
        border: BorderColor.black,
        title: 'Kambal, Profiteering Mayor · OTJ 211',
        model: 'realesrgan-x4plus',
      );

  /// Étiquette encadrée posée sur la carte de la case.
  PageText labelOn(PrintPage page, int c, int r) {
    final card = page.slots.firstWhere((s) => s.column == c && s.row == r).card;
    final on = page.texts.where(
      (t) =>
          t.boxed &&
          t.x >= card.x &&
          t.x <= card.right &&
          t.y <= card.bottom &&
          t.y >= card.y,
    );
    expect(on, hasLength(1), reason: 'case $c, $r');
    final t = on.single;
    // Centrée, ligne de base à 1,5 mm du bas, dans les bornes de la carte.
    final width = t.size * 0.52 * t.text.length * 25.4 / 72;
    expect(t.x + width / 2, closeTo(card.x + card.width / 2, 1e-6));
    expect(t.x + width, lessThanOrEqualTo(card.right));
    expect(t.y, closeTo(card.bottom - 1.5, 1e-9));
    expect(t.anchorEnd, isFalse);
    return t;
  }

  group('FT-068 — values printed on each card', () {
    test('AC-1 - A3: every case says its upscale and its correction', () {
      final page = sheet(PaperSize.a3, const [
        ColorSheetRow('Sans', imagePath: '/i/raw.png'),
        ColorSheetRow('×2', imagePath: '/u/x2.png'),
      ]).pages.single;
      expect(labelOn(page, 2, 1).text, '×2 · Tons +10 · Vibrance +40 %');
      expect(labelOn(page, 0, 0).text, '×2 · Tons 0 · Vibrance 0 %');
      expect(labelOn(page, 3, 3).text, '×2 · Tons +30 · Vibrance +60 %');
      for (final s in page.slots) {
        labelOn(page, s.column, s.row);
      }
      expect(page.texts.where((t) => t.boxed), hasLength(16));
      // Le libellé sous la case (FT-066) a disparu.
      expect(page.texts.map((t) => t.text), isNot(contains('+10 · +40 %')));
    });

    test('AC-1 - A3 with the raw image only: "Sans upscale"', () {
      final page = sheet(PaperSize.tabloid, const [
        ColorSheetRow('Sans', imagePath: '/i/raw.png'),
        ColorSheetRow('×2', missing: 'désactivé'),
      ]).pages.single;
      expect(
        labelOn(page, 1, 2).text,
        'Sans upscale · Tons +20 · Vibrance +20 %',
      );
    });

    test('AC-2 - A4: row, column and values on each card', () {
      final page = sheet(PaperSize.a4, const [
        ColorSheetRow('Sans', imagePath: '/i/raw.png'),
        ColorSheetRow('×2', imagePath: '/u/x2.png'),
        ColorSheetRow('×4', imagePath: '/u/x4.png'),
      ]).pages.single;
      expect(
        labelOn(page, 1, 0).text,
        'Sans upscale · Lumineux · Tons +15 · Vibrance +15 %',
      );
      expect(labelOn(page, 0, 1).text, '×2 · Neutre · Tons 0 · Vibrance 0 %');
      expect(labelOn(page, 2, 2).text, '×4 · Vif · Tons +15 · Vibrance +40 %');
      expect(page.texts.where((t) => t.boxed), hasLength(9));
    });

    test('AC-2 - A4: no label on a row without its image', () {
      final page = sheet(PaperSize.letter, const [
        ColorSheetRow('Sans', imagePath: '/i/raw.png'),
        ColorSheetRow('×2', missing: 'indisponible'),
        ColorSheetRow('×4', missing: 'indisponible'),
      ]).pages.single;
      expect(page.texts.where((t) => t.boxed), hasLength(3));
    });
  });
}
