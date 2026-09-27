import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/color_correction.dart';
import 'package:proxyforge/features/forge/domain/models/border_color.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/print_planner.dart';

void main() {
  const rows = [
    ColorSheetRow('Sans', imagePath: '/i/raw.png'),
    ColorSheetRow('×2', imagePath: '/u/x2.png'),
    ColorSheetRow('×4', imagePath: '/u/x4.png'),
  ];

  PrintPlan sheet(
    PrintSettings settings, {
    List<ColorSheetRow> sheetRows = rows,
  }) => const PrintPlanner().colorSheetPlan(
    settings,
    rows: sheetRows,
    border: BorderColor.black,
    title: 'Kambal, Profiteering Mayor · OTJ 211',
    model: 'realesrgan-x4plus',
  );

  List<String> texts(PrintPlan plan) => [
    for (final t in plan.pages.single.texts) t.text,
  ];

  String footer(PrintPlan plan) =>
      texts(plan).singleWhere((t) => t.contains('imprimer à 100 %'));

  group('PrintPlanner.colorSheetPlan — FT-066 A3', () {
    test('AC-1 - Sixteen cards, midtones in rows, vibrance in columns', () {
      final plan = sheet(
        const PrintSettings(
          paper: PaperSize.a3,
          colorPreset: ColorPreset.vivid,
        ),
      );
      expect(plan.pages, hasLength(1));
      expect(plan.grid.pageWidth, 297);
      expect(plan.grid.pageHeight, 420);
      expect(plan.grid.orientation, PageOrientation.portrait);
      expect(plan.grid.bleed, 0);
      final page = plan.pages.single;
      expect(page.cutMarks, isEmpty);
      expect(page.cornerMarks, isEmpty);
      expect(page.label, isNull);
      expect(page.slots, hasLength(16));
      expect(plan.cardCount, 16);
      for (final s in page.slots) {
        expect(
          s.color,
          ColorCorrection(midtones: 10 * s.row, vibrance: 20 * s.column),
        );
        expect(s.card.width, 63);
        expect(s.card.height, 88);
        expect(s.tile, s.card);
      }
      RectMm at(int c, int r) =>
          page.slots.firstWhere((s) => s.column == c && s.row == r).card;
      expect(at(1, 0).x - at(0, 0).right, closeTo(3, 1e-9));
      expect(at(0, 1).y - at(0, 0).bottom, closeTo(3.5, 1e-9));
      expect(at(0, 0).x, closeTo(297 - at(3, 0).right, 1e-9));
      expect(
        texts(plan),
        containsAll(<String>[
          'proxyforge — Planche couleur · Kambal, Profiteering Mayor · '
              'OTJ 211 · lignes : tons moyens · colonnes : vibrance',
          'Vibrance 0 %',
          'Vibrance +20 %',
          'Vibrance +40 %',
          'Vibrance +60 %',
          '0',
          '+10',
          '+20',
          '+30',
          '0 · 0 %',
          '+30 · +60 %',
          '+10 · +40 %',
          'Gris (% d’encre) · CMJN purs · RVB',
          'A3 · imprimer à 100 %, sans mise à l’échelle · upscale ×4 '
              'realesrgan-x4plus · plastifiez avant de comparer : la '
              'plastification assombrit les tons moyens.',
        ]),
      );
    });

    test('AC-1 - The preset does not change the grid', () {
      final a = sheet(const PrintSettings(paper: PaperSize.a3));
      final b = sheet(
        const PrintSettings(
          paper: PaperSize.a3,
          colorPreset: ColorPreset.custom,
          customMidtones: 25,
          customVibrance: 70,
        ),
      );
      expect(b, a);
    });

    test('AC-2 - Everything stays 7 mm inside the page, A3 and Tabloid', () {
      for (final paper in [PaperSize.a3, PaperSize.tabloid]) {
        final plan = sheet(PrintSettings(paper: paper));
        final w = plan.grid.pageWidth;
        final h = plan.grid.pageHeight;
        final page = plan.pages.single;
        for (final s in page.slots) {
          expect(s.card.x, greaterThanOrEqualTo(7), reason: paper.label);
          expect(s.card.right, lessThanOrEqualTo(w - 7), reason: paper.label);
          expect(s.card.y, greaterThanOrEqualTo(7), reason: paper.label);
          expect(s.card.bottom, lessThanOrEqualTo(h - 7), reason: paper.label);
        }
        for (final p in page.swatches) {
          expect(p.rect.x, greaterThanOrEqualTo(7), reason: paper.label);
          expect(p.rect.right, lessThanOrEqualTo(w - 7), reason: paper.label);
          expect(p.rect.bottom, lessThanOrEqualTo(h - 7), reason: paper.label);
        }
        for (final t in page.texts) {
          // La ligne de base, moins le corps (pt → mm), reste dans la marge.
          expect(
            t.y - t.size * 0.3528,
            greaterThanOrEqualTo(7),
            reason: t.text,
          );
          expect(t.y, lessThanOrEqualTo(h - 7), reason: t.text);
          expect(t.x, greaterThan(0), reason: t.text);
          final width = t.size * 0.52 * t.text.length * 0.3528;
          final left = t.anchorEnd ? t.x - width : t.x;
          expect(left, greaterThanOrEqualTo(0), reason: t.text);
          expect(left + width, lessThanOrEqualTo(w), reason: t.text);
        }
      }
    });

    test('AC-3 - The strongest available upscale fills every case', () {
      final plan = sheet(
        const PrintSettings(paper: PaperSize.a3),
        sheetRows: const [
          ColorSheetRow('Sans', imagePath: '/i/raw.png'),
          ColorSheetRow('×2', imagePath: '/u/x2.png'),
          ColorSheetRow('×4', missing: 'impossible'),
        ],
      );
      for (final s in plan.pages.single.slots) {
        expect(s.imagePath, '/u/x2.png');
      }
      expect(footer(plan), contains('· upscale ×2 realesrgan-x4plus ·'));
    });

    test('AC-3 - Raw image only says "sans upscale"', () {
      final plan = sheet(
        const PrintSettings(paper: PaperSize.a3),
        sheetRows: const [
          ColorSheetRow('Sans', imagePath: '/i/raw.png'),
          ColorSheetRow('×2', missing: 'désactivé'),
          ColorSheetRow('×4', missing: 'désactivé'),
        ],
      );
      for (final s in plan.pages.single.slots) {
        expect(s.imagePath, '/i/raw.png');
      }
      expect(footer(plan), contains('· sans upscale ·'));
      expect(footer(plan), isNot(contains('realesrgan')));
    });

    test('AC-3 - No image at all: empty cases, the strip is still there', () {
      final plan = sheet(
        const PrintSettings(paper: PaperSize.a3),
        sheetRows: const [ColorSheetRow('Sans', missing: 'impossible')],
      );
      final page = plan.pages.single;
      expect(page.slots, hasLength(16));
      expect(page.slots.where((s) => s.imagePath != null), isEmpty);
      expect(plan.cardCount, 0);
      expect(page.swatches, hasLength(18));
    });

    test('AC-4 - A4 and Letter keep the 3 × 3 sheet, without a strip', () {
      for (final paper in [PaperSize.a4, PaperSize.letter]) {
        final page = sheet(PrintSettings(paper: paper)).pages.single;
        expect(page.slots, hasLength(9), reason: paper.label);
        expect(page.swatches, isEmpty, reason: paper.label);
      }
    });

    test('AC-5 - 18 equal swatches under the grid, in order, labelled', () {
      final plan = sheet(const PrintSettings(paper: PaperSize.tabloid));
      final page = plan.pages.single;
      final swatches = page.swatches;
      expect(swatches, hasLength(18));
      final gridBottom = page.slots
          .map((s) => s.card.bottom)
          .reduce((a, b) => a > b ? a : b);
      final first = swatches.first.rect;
      for (var i = 0; i < swatches.length; i++) {
        final r = swatches[i].rect;
        expect(r.y, greaterThan(gridBottom));
        expect(r.y, first.y);
        expect(r.width, closeTo(first.width, 1e-9));
        expect(r.height, first.height);
        if (i > 0) expect(r.x, greaterThan(swatches[i - 1].rect.right));
      }
      for (var i = 0; i <= 10; i++) {
        expect(swatches[i].space, SwatchSpace.gray);
        expect(swatches[i].values.single, closeTo(1 - i / 10, 1e-9));
      }
      expect(
        [for (final s in swatches.sublist(11, 15)) s.space],
        [for (var i = 0; i < 4; i++) SwatchSpace.cmyk],
      );
      expect(swatches[11].values, [1, 0, 0, 0]);
      expect(swatches[12].values, [0, 1, 0, 0]);
      expect(swatches[13].values, [0, 0, 1, 0]);
      expect(swatches[14].values, [0, 0, 0, 1]);
      expect(swatches[15].space, SwatchSpace.rgb);
      expect(swatches[15].values, [1, 0, 0]);
      expect(swatches[16].values, [0, 1, 0]);
      expect(swatches[17].values, [0, 0, 1]);
      expect(
        texts(plan),
        containsAll(<String>[
          for (var i = 0; i <= 100; i += 10) '$i',
          'C',
          'M',
          'J',
          'N',
          'R',
          'V',
          'B',
        ]),
      );
    });
  });
}
