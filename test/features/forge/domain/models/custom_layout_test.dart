import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/game/card_format.dart';
import 'package:proxyforge/features/forge/domain/models/custom_layout.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/print_planner.dart';

/// FT-137 L1 — disposition perso : copie d'une fixe (Q2, Q3, annexe A),
/// bornes et pas de saisie (M5, D1, D2), emplacements vides (D3), noms (D4),
/// orientation verrouillée en Silhouette (D8).
void main() {
  CustomLayout copy(
    CutLayout layout,
    PaperSize paper, {
    Bleed bleed = Bleed.mm1,
    CardFormat format = CardFormat.magic,
  }) => CustomLayout.copyOf(
    layout,
    paper: paper,
    bleed: bleed,
    format: format,
    id: 'id',
    name: 'copie',
  );

  void expectShape(
    CustomLayout l, {
    required PageOrientation orientation,
    required int columns,
    required int rows,
    required double gapX,
    required double gapY,
  }) {
    expect(l.orientation, orientation, reason: 'orientation');
    expect(l.columns, columns, reason: 'colonnes');
    expect(l.rows, rows, reason: 'lignes');
    expect(l.gapX, closeTo(gapX, 1e-9), reason: 'écart colonnes');
    expect(l.gapY, closeTo(gapY, 1e-9), reason: 'écart lignes');
    expect(l.offsetX, 0);
    expect(l.offsetY, 0);
    expect(l.blanks, isEmpty);
  }

  group('AC-1 - Copie d\'une fixe (Q2, A4 et Letter)', () {
    test('Massicot A4, 1 mm : portrait 3 × 3, écarts 2 mm', () {
      final l = copy(CutLayout.guillotine, PaperSize.a4);
      expect(l.kind, CutLayout.guillotine);
      expect(l.paper, PaperSize.a4);
      expectShape(
        l,
        orientation: PageOrientation.portrait,
        columns: 3,
        rows: 3,
        gapX: 2,
        gapY: 2,
      );
    });

    test('Massicot A4, 3 mm : paysage 4 × 2, écarts 6 mm', () {
      expectShape(
        copy(CutLayout.guillotine, PaperSize.a4, bleed: Bleed.mm3),
        orientation: PageOrientation.landscape,
        columns: 4,
        rows: 2,
        gapX: 6,
        gapY: 6,
      );
    });

    test('Presse A4, 1 mm : paysage 4 × 2, 2 mm et 24 mm (E1)', () {
      expectShape(
        copy(CutLayout.press, PaperSize.a4),
        orientation: PageOrientation.landscape,
        columns: 4,
        rows: 2,
        gapX: 2,
        gapY: 24,
      );
    });

    test('Presse Letter, 1 mm : gouttière de 29,9 mm, sans erreur binaire', () {
      expectShape(
        copy(CutLayout.press, PaperSize.letter),
        orientation: PageOrientation.landscape,
        columns: 4,
        rows: 2,
        gapX: 2,
        gapY: 29.9,
      );
    });

    test('Presse A4, 0 mm : écart nul entre colonnes, 26 mm', () {
      expectShape(
        copy(CutLayout.press, PaperSize.a4, bleed: Bleed.none),
        orientation: PageOrientation.landscape,
        columns: 4,
        rows: 2,
        gapX: 0,
        gapY: 26,
      );
    });

    test('Silhouette A4 : paysage 4 × 2, 1,25 mm quel que soit le fond '
        'perdu', () {
      for (final bleed in Bleed.values) {
        expectShape(
          copy(CutLayout.silhouette, PaperSize.a4, bleed: bleed),
          orientation: PageOrientation.landscape,
          columns: 4,
          rows: 2,
          gapX: 1.25,
          gapY: 1.25,
        );
      }
    });
  });

  group('AC-1 - Copie d\'une fixe sur A3 et Tabloid (Q3)', () {
    test('Massicot A3, 1 mm : paysage 6 × 3, écarts 2 mm', () {
      expectShape(
        copy(CutLayout.guillotine, PaperSize.a3),
        orientation: PageOrientation.landscape,
        columns: 6,
        rows: 3,
        gapX: 2,
        gapY: 2,
      );
    });

    test('Presse A3, 1 mm : portrait 4 × 4, 2 mm et 19,3 mm', () {
      expectShape(
        copy(CutLayout.press, PaperSize.a3),
        orientation: PageOrientation.portrait,
        columns: 4,
        rows: 4,
        gapX: 2,
        gapY: 19.3,
      );
    });

    test('Presse Tabloid, 1 mm : 23,25 mm entre les lignes', () {
      expectShape(
        copy(CutLayout.press, PaperSize.tabloid),
        orientation: PageOrientation.portrait,
        columns: 4,
        rows: 4,
        gapX: 2,
        gapY: 23.25,
      );
    });

    test('Silhouette A3 : portrait 4 × 4, 1,25 mm', () {
      expectShape(
        copy(CutLayout.silhouette, PaperSize.a3),
        orientation: PageOrientation.portrait,
        columns: 4,
        rows: 4,
        gapX: 1.25,
        gapY: 1.25,
      );
    });

    test('Massicot Tabloid, 1 mm : paysage 6 × 3', () {
      expectShape(
        copy(CutLayout.guillotine, PaperSize.tabloid),
        orientation: PageOrientation.landscape,
        columns: 6,
        rows: 3,
        gapX: 2,
        gapY: 2,
      );
    });
  });

  group('AC-1 - La copie redonne les traits de coupe de la fixe', () {
    for (final layout in CutLayout.values) {
      for (final paper in [PaperSize.a4, PaperSize.letter]) {
        for (final bleed in Bleed.values) {
          test('${layout.name} ${paper.label} ${bleed.mm} mm', () {
            final fixed = PrintPlanner.grid(paper, bleed, layout: layout);
            final custom = PrintPlanner.customGrid(
              copy(layout, paper, bleed: bleed),
              bleed,
            );
            expect(custom.columns, fixed.columns);
            expect(custom.rows, fixed.rows);
            expect(custom.pageWidth, fixed.pageWidth);
            for (var r = 0; r < fixed.rows; r++) {
              for (var c = 0; c < fixed.columns; c++) {
                final a = fixed.card(c, r);
                final b = custom.card(c, r);
                expect(b.x, closeTo(a.x, 0.05), reason: '($c, $r) x');
                expect(b.y, closeTo(a.y, 0.05), reason: '($c, $r) y');
                expect(b.width, closeTo(a.width, 1e-9));
                expect(b.height, closeTo(a.height, 1e-9));
              }
            }
          });
        }
      }
    }
  });

  group('AC-3 - Saisie au 0,05 mm, pas de 0,5 mm, bornes (M5, D1, D2)', () {
    final base = copy(CutLayout.guillotine, PaperSize.a4);

    test('une valeur tapée s\'arrondit au 0,05 mm le plus proche', () {
      expect(CustomLayout.snap(1.234), 1.25);
      expect(CustomLayout.snap(1.22), 1.2);
      expect(CustomLayout.snap(-0.03), -0.05);
      expect(CustomLayout.snap(0.15000000000000002), 0.15);
      expect(base.withGapX(3.33).gapX, 3.35);
      expect(base.withOffsetY(0.149).offsetY, 0.15);
    });

    test('− et + ajoutent 0,5 mm puis arrondissent au 0,05', () {
      final l = base.withGapX(1.25);
      expect(l.withGapX(l.gapX + CustomLayout.buttonStep).gapX, 1.75);
      expect(CustomLayout.buttonStep, 0.5);
      expect(CustomLayout.keyStep, 0.05);
    });

    test(
      'bornes : colonnes et lignes 1 à 12, écarts 0 à 50, décalages ±50',
      () {
        expect(base.withColumns(13).columns, 12);
        expect(base.withColumns(0).columns, 1);
        expect(base.withRows(40).rows, 12);
        expect(base.withGapX(-1).gapX, 0);
        expect(base.withGapY(60).gapY, 50);
        expect(base.withOffsetX(-60).offsetX, -50);
        expect(base.withOffsetY(51).offsetY, 50);
      },
    );

    test('recentrer remet les deux décalages à zéro', () {
      final l = base.withOffsetX(4).withOffsetY(-1.5).recentred();
      expect(l.offsetX, 0);
      expect(l.offsetY, 0);
    });
  });

  group('D3 - Emplacements vides', () {
    final base = copy(CutLayout.guillotine, PaperSize.a4);

    test('un clic vide l\'emplacement, un second le remplit', () {
      final once = base.toggleBlank((2, 2));
      expect(once.blanks, {(2, 2)});
      expect(once.capacity, 8);
      expect(once.toggleBlank((2, 2)).blanks, isEmpty);
    });

    test('positions utilisables dans l\'ordre de lecture', () {
      final l = base.toggleBlank((1, 0));
      expect(l.positions, [
        (0, 0),
        (2, 0),
        (0, 1),
        (1, 1),
        (2, 1),
        (0, 2),
        (1, 2),
        (2, 2),
      ]);
      expect(l.slotNumber((2, 2)), 9);
    });

    test('changer de colonnes garde un vide qui existe encore', () {
      final l = base.toggleBlank((0, 2)).toggleBlank((2, 2));
      expect(l.withColumns(2).blanks, {(0, 2)});
      expect(l.withColumns(4).blanks, {(0, 2), (2, 2)});
      expect(l.withRows(2).blanks, isEmpty);
    });

    test('tout remplir', () {
      expect(
        base.toggleBlank((0, 0)).toggleBlank((1, 1)).filled().blanks,
        isEmpty,
      );
    });

    test('le dernier emplacement utilisable ne se vide pas', () {
      var l = base.withColumns(1).withRows(2).toggleBlank((0, 0));
      l = l.toggleBlank((0, 1));
      expect(l.capacity, 1);
      expect(l.blanks, {(0, 0)});
    });
  });

  group('D4 - Noms', () {
    test('« <origine> — copie », puis « — copie 2 »', () {
      expect(
        CustomLayout.uniqueName('Massicot — copie', const []),
        'Massicot — copie',
      );
      expect(
        CustomLayout.uniqueName('Massicot — copie', const ['massicot — copie']),
        'Massicot — copie 2',
      );
      expect(
        CustomLayout.uniqueName('Massicot — copie', const [
          'Massicot — copie',
          'Massicot — copie 2',
        ]),
        'Massicot — copie 3',
      );
    });

    test('dupliquer garde les valeurs, change id et nom', () {
      final l = copy(CutLayout.press, PaperSize.a4).toggleBlank((3, 1));
      final d = l.duplicate(id: 'autre', name: 'Presse — copie 2');
      expect(d.id, 'autre');
      expect(d.name, 'Presse — copie 2');
      expect(d.kind, CutLayout.press);
      expect(d.blanks, l.blanks);
      expect(d.gapY, l.gapY);
    });
  });

  test('D8 - Orientation verrouillée pour une copie de Silhouette', () {
    final s = copy(CutLayout.silhouette, PaperSize.a4);
    expect(
      s.withOrientation(PageOrientation.portrait).orientation,
      PageOrientation.landscape,
    );
    final m = copy(CutLayout.guillotine, PaperSize.a4);
    final turned = m.withOrientation(PageOrientation.landscape);
    expect(turned.orientation, PageOrientation.landscape);
    expect(turned.columns, 3);
    expect(turned.rows, 3);
  });

  test('Q7 - Copie en Yu-Gi-Oh! : écarts de la fixe aux cartes du jeu', () {
    final l = copy(
      CutLayout.guillotine,
      PaperSize.a4,
      format: CardFormat.yugioh,
    );
    expect(l.gapX, 2);
    expect(l.gapY, 2);
  });
}
