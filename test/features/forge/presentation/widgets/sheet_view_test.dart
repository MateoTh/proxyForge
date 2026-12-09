import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/print_planner.dart';
import 'package:proxyforge/features/forge/domain/silhouette_layout.dart';
import 'package:proxyforge/features/forge/presentation/forge_keys.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_colors.dart';
import 'package:proxyforge/features/forge/presentation/theme/forge_theme.dart';
import 'package:proxyforge/features/forge/presentation/widgets/sheet_view.dart';

import '../../../../support/web_home_support.dart';

/// FT-092 AC-6 / AC-7 : la planche (`refs/maquette/forge-1-charte.dc.html`,
/// F ; `forge-2-desktop-flux.dc.html`, R1 et R2).
void main() {
  setUpAll(loadBundledFonts);

  const a4 = PrintSettings(paper: PaperSize.a4, bleed: Bleed.none);

  SheetDrawing drawing(PrintSettings print) => SheetDrawing.of(
    PrintPlanner.grid(print.paper, print.bleed, layout: print.cutLayout),
    print.cutLayout,
  );

  group('FT-092 AC-6 — boîte et cellule centrale', () {
    test('AC-6 - A4 portrait tient en 318 × 450', () {
      final size = sheetBoxSize(210, 297);
      expect(size.width, closeTo(318, .5));
      expect(size.height, closeTo(450, .5));
    });

    test('AC-6 - A4 paysage tient en 416 × 294', () {
      final size = sheetBoxSize(297, 210);
      expect(size.width, closeTo(416, .5));
      expect(size.height, closeTo(294, .5));
    });

    test('AC-6 - cellule centrale : (colonnes − 1) ÷ 2, (rangées − 1) ÷ 2', () {
      final g3 = PrintPlanner.grid(PaperSize.a4, Bleed.none);
      expect((g3.columns, g3.rows), (3, 3));
      expect(litCell(g3), (column: 1, row: 1));

      final press = PrintPlanner.grid(
        PaperSize.a4,
        Bleed.none,
        layout: CutLayout.press,
      );
      expect((press.columns, press.rows), (4, 2));
      expect(litCell(press), (column: 1, row: 0));
    });
  });

  group('FT-092 AC-7 — dessin par découpe', () {
    test('AC-7 - Massicot A4 : un cadre, 16 traits, deux mires', () {
      final d = drawing(a4);
      expect(d.cells, hasLength(9));
      expect(d.frames, hasLength(1));
      expect(d.cutMarks, hasLength(16));
      expect(d.targets, hasLength(2));
      expect(d.registration, isEmpty);
      expect(d.cmyk, hasLength(12));
    });

    test('AC-7 - Massicot A4 : le cadre est à 1 mm des tuiles', () {
      final d = drawing(a4);
      final left = d.cells.map((c) => c.x).reduce((a, b) => a < b ? a : b);
      final top = d.cells.map((c) => c.y).reduce((a, b) => a < b ? a : b);
      expect(d.frames.single.x, closeTo(left - 1, 1e-9));
      expect(d.frames.single.y, closeTo(top - 1, 1e-9));
    });

    test('AC-7 - Massicot A3 : un cadre par demi-feuille', () {
      final d = drawing(const PrintSettings());
      expect(d.cells, hasLength(18));
      expect(d.frames, hasLength(2));
    });

    test('AC-7 - Presse A4, fond perdu 1 mm : pas de cadre, 24 traits', () {
      // Comme la maquette (page 1, F) : chaque carte a son fond perdu, donc
      // ses deux bords ; sans fond perdu, les bords voisins se confondent.
      final d = drawing(
        a4.copyWith(cutLayout: CutLayout.press, bleed: Bleed.mm1),
      );
      expect(d.cells, hasLength(8));
      expect(d.frames, isEmpty);
      expect(d.cutMarks, hasLength(24));
      expect(d.targets, hasLength(2));
      expect(d.registration, isEmpty);
      expect(d.cmyk, hasLength(12));
    });

    test('AC-7 - Presse : la barre CMJN ne recouvre aucune carte', () {
      // Marge basse de 4 mm : la barre passe entre les deux bandes.
      for (final bleed in Bleed.values) {
        final d = drawing(
          a4.copyWith(cutLayout: CutLayout.press, bleed: bleed),
        );
        expect(d.cmyk, hasLength(12), reason: '$bleed');
        for (final sq in d.cmyk) {
          for (final cell in d.cells) {
            final apart =
                sq.right <= cell.x ||
                sq.x >= cell.right ||
                sq.bottom <= cell.y ||
                sq.y >= cell.bottom;
            expect(apart, isTrue, reason: '$bleed : $sq sur $cell');
          }
        }
        expect(d.cmyk.first.y + 2, closeTo(105, 1e-9), reason: '$bleed');
      }
    });

    test('AC-7 - Silhouette A4 : ni cadre ni trait, les repères machine', () {
      final d = drawing(a4.copyWith(cutLayout: CutLayout.silhouette));
      expect(d.cells, hasLength(8));
      expect(d.frames, isEmpty);
      expect(d.cutMarks, isEmpty);
      expect(d.targets, isEmpty);
      // Les vrais repères de FT-081 : carré en haut à gauche, L en bas à
      // gauche et en haut à droite (cinq rectangles pleins).
      expect(
        d.registration,
        SilhouetteLayout.registrationFills(
          PaperSize.a4,
          width: 297,
          height: 210,
        ),
      );
      expect(d.registration, hasLength(5));
      expect(d.cmyk, hasLength(12));
    });

    test('AC-7 - traits de 5 mm, à 1,5 mm de la grille ; CMJN de 4 mm', () {
      final d = drawing(a4);
      for (final m in d.cutMarks) {
        expect(m.length, closeTo(5, 1e-9));
      }
      final top = d.cells.map((c) => c.y).reduce((a, b) => a < b ? a : b);
      final above = d.cutMarks.where((m) => m.vertical && m.y < top);
      expect(above, hasLength(4));
      for (final m in above) {
        expect(m.y + m.length, closeTo(top - 1.5, 1e-9));
      }
      for (final sq in d.cmyk) {
        expect(sq.width, closeTo(4, 1e-9));
        expect(sq.y + sq.height, closeTo(297 - 4, 1e-9));
      }
      expect(sheetCmykColors, const [
        Color(0xFF00A0DC),
        Color(0xFFE2007A),
        Color(0xFFFFE600),
        Color(0xFF111111),
        Color(0xFF7FCFEE),
        Color(0xFFF07FBC),
        Color(0xFFFFF27F),
        Color(0xFF888888),
        Color(0xFF2B3990),
        Color(0xFFED1C24),
        Color(0xFF00A651),
        Color(0xFFBBBBBB),
      ]);
    });
  });

  group('FT-092 AC-6 — SheetView', () {
    Future<void> pump(
      WidgetTester tester, {
      PrintSettings print = a4,
      bool lit = false,
      String? label,
      Brightness brightness = Brightness.dark,
    }) => tester.pumpWidget(
      MaterialApp(
        theme: forgeTheme(brightness),
        home: Scaffold(
          body: Center(
            child: SheetView(print: print, lit: lit, label: label),
          ),
        ),
      ),
    );

    SheetPainter painter(WidgetTester tester) =>
        tester.widget<CustomPaint>(find.byKey(ForgeKeys.sheet)).painter!
            as SheetPainter;

    testWidgets('AC-6 - A4 portrait : 318 × 450, papier dans les deux thèmes', (
      tester,
    ) async {
      for (final b in Brightness.values) {
        await pump(tester, brightness: b);
        final size = tester.getSize(find.byKey(ForgeKeys.sheet));
        expect(size.width, closeTo(318, .5));
        expect(size.height, closeTo(450, .5));
        expect(painter(tester).paper, const Color(0xFFF2EDE4), reason: '$b');
        expect(painter(tester).ink, const Color(0xFF14110D), reason: '$b');
      }
    });

    testWidgets(
      'AC-6 - allumée : la cellule centrale en pr, pas d\'étiquette',
      (tester) async {
        await pump(tester, lit: true);
        final p = painter(tester);
        expect(p.lit, (column: 1, row: 1));
        expect(
          p.accent,
          ForgeColors.of(tester.element(find.byKey(ForgeKeys.sheet))).pr,
        );
        expect(find.byKey(ForgeKeys.sheetLabel), findsNothing);
      },
    );

    testWidgets('AC-6 - étiquetée : Big Shoulders 20, encre sur papier', (
      tester,
    ) async {
      await pump(tester, label: '23 cartes reconnues');
      expect(painter(tester).lit, isNull);
      final text = tester.widget<Text>(find.text('23 cartes reconnues'));
      expect(text.style!.fontFamily, forgeDisplayFamily);
      expect(text.style!.fontSize, 20);
      expect(text.style!.color, const Color(0xFF14110D));
      final box = tester.getRect(find.byKey(ForgeKeys.sheetLabel));
      final sheet = tester.getRect(find.byKey(ForgeKeys.sheet));
      expect(box.center.dx, closeTo(sheet.center.dx, 1));
      expect(box.center.dy, closeTo(sheet.center.dy, 1));
    });

    testWidgets('AC-6 - une étiquette l\'emporte sur la cellule allumée', (
      tester,
    ) async {
      await pump(tester, lit: true, label: '1 carte reconnue');
      expect(painter(tester).lit, isNull);
    });

    testWidgets('AC-6 - Presse A4 : la feuille est en paysage', (tester) async {
      await pump(tester, print: a4.copyWith(cutLayout: CutLayout.press));
      final size = tester.getSize(find.byKey(ForgeKeys.sheet));
      expect(size.width, closeTo(416, .5));
      expect(size.height, closeTo(294, .5));
      expect(tester.takeException(), isNull);
    });
  });
}
