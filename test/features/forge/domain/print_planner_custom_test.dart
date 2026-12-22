import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/game/card_format.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/custom_layout.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/layout_check.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/print_planner.dart';
import 'package:proxyforge/features/forge/domain/silhouette_layout.dart';

/// FT-137 L1 — grille d'une disposition perso (AC-2), contrôles (AC-3), plan
/// d'impression (AC-4), recto-verso en miroir (AC-5), résolution (AC-8),
/// capacité (AC-9), non-régression des fixes (AC-10).

CardFace face(FaceSide side) =>
    CardFace(side: side, imageUrl: Uri.parse('https://c/${side.name}.png'));

/// [n] cartes simples ; les [dfc] premières ont un verso.
(List<DeckEntry>, Map<CardKey, ResolvedCard>, Map<(CardKey, FaceSide), String>)
deck(int n, {int dfc = 0}) {
  final entries = <DeckEntry>[];
  final resolved = <CardKey, ResolvedCard>{};
  final images = <(CardKey, FaceSide), String>{};
  for (var i = 0; i < n; i++) {
    final key = CardKey('s-$i');
    final two = i < dfc;
    resolved[key] = ResolvedCard(
      key: key,
      name: 'S$i',
      faces: [face(FaceSide.front), if (two) face(FaceSide.back)],
    );
    images[(key, FaceSide.front)] = '/c/$i.png';
    if (two) images[(key, FaceSide.back)] = '/c/$i-back.png';
    entries.add(DeckEntry(qty: 1, name: 'S$i', setCode: 's', number: '$i'));
  }
  return (entries, resolved, images);
}

CustomLayout copyOf(
  CutLayout layout, {
  PaperSize paper = PaperSize.a4,
  Bleed bleed = Bleed.mm1,
  String id = 'perso',
  String name = 'Perso',
}) =>
    CustomLayout.copyOf(layout, paper: paper, bleed: bleed, id: id, name: name);

PrintSettings withLayout(
  CustomLayout layout, {
  Duplex duplex = Duplex.off,
  Bleed bleed = Bleed.mm1,
  CutMarks cutMarks = CutMarks.front,
  CardMarks cardMarks = CardMarks.straight,
}) => PrintSettings(
  paper: layout.paper,
  bleed: bleed,
  duplex: duplex,
  cutMarks: cutMarks,
  cardMarks: cardMarks,
).saveLayout(layout).withLayout(layout.id);

PrintPlan run(PrintSettings settings, int n, {int dfc = 0}) {
  final (entries, resolved, images) = deck(n, dfc: dfc);
  return const PrintPlanner().plan(
    entries: entries,
    resolved: resolved,
    images: images,
    settings: settings,
  );
}

void main() {
  group('AC-2 - Géométrie d\'une perso', () {
    test(
      'taille de la grille, fond perdu compris (ED3, ED3b, ED7, Presse)',
      () {
        void size(CustomLayout l, double w, double h) {
          final check = PrintPlanner.check(l, Bleed.mm1);
          expect(check.gridWidth, closeTo(w, 1e-9), reason: l.name);
          expect(check.gridHeight, closeTo(h, 1e-9), reason: l.name);
        }

        size(copyOf(CutLayout.guillotine), 195, 270);
        size(
          copyOf(CutLayout.guillotine).withColumns(2).withGapX(4).withGapY(4),
          132,
          274,
        );
        size(copyOf(CutLayout.silhouette), 257.75, 179.25);
        size(copyOf(CutLayout.press), 260, 202);
      },
    );

    test('grille centrée sur ses traits de coupe, plus le décalage', () {
      final l = copyOf(CutLayout.guillotine).withOffsetX(4).withOffsetY(-1.5);
      final g = PrintPlanner.customGrid(l, Bleed.mm1);
      expect(g.card(0, 0).x, closeTo((210 - 193) / 2 + 4, 1e-9));
      expect(g.card(0, 0).y, closeTo((297 - 268) / 2 - 1.5, 1e-9));
      expect(g.card(1, 0).x - g.card(0, 0).right, closeTo(2, 1e-9));
      expect(g.card(0, 1).y - g.card(0, 0).bottom, closeTo(2, 1e-9));
    });

    test('écart ≥ 2 × fond perdu : fond perdu entier, aucune découpe', () {
      final g = PrintPlanner.customGrid(
        copyOf(CutLayout.guillotine).withGapX(5),
        Bleed.mm1,
      );
      for (var c = 0; c < 3; c++) {
        expect(g.clip(c, 0), isNull);
        expect(g.tile(c, 0).width, 65);
      }
    });

    test('écart de 1,25 mm : le fond perdu s\'arrête au milieu, pourtour '
        'entier', () {
      final g = PrintPlanner.customGrid(
        copyOf(CutLayout.silhouette),
        Bleed.mm1,
      );
      final left = g.card(0, 0);
      final right = g.card(1, 0);
      final mid = (left.right + right.x) / 2;
      expect(right.x - left.right, closeTo(1.25, 1e-9));
      final clipLeft = g.clip(0, 0)!;
      expect(clipLeft.x, closeTo(g.tile(0, 0).x, 1e-9));
      expect(clipLeft.right, closeTo(mid, 1e-9));
      expect(clipLeft.y, closeTo(g.tile(0, 0).y, 1e-9));
      expect(
        clipLeft.bottom,
        closeTo((left.bottom + g.card(0, 1).y) / 2, 1e-9),
      );
      final clipRight = g.clip(1, 0)!;
      expect(clipRight.x, closeTo(mid, 1e-9));
      expect(clipRight.x - right.x, closeTo(-0.625, 1e-9));
      // La tuile garde son fond perdu entier (FT-131) : seule la découpe
      // change.
      expect(g.tile(1, 0).width, closeTo(65, 1e-9));
      final last = g.clip(3, 1)!;
      expect(last.right, closeTo(g.tile(3, 1).right, 1e-9));
      expect(last.bottom, closeTo(g.tile(3, 1).bottom, 1e-9));
    });

    test('écart nul : cartes bord à bord', () {
      final g = PrintPlanner.customGrid(
        copyOf(CutLayout.guillotine).withGapX(0),
        Bleed.mm1,
      );
      expect(g.card(1, 0).x, closeTo(g.card(0, 0).right, 1e-9));
      expect(g.clip(0, 0)!.right, closeTo(g.card(0, 0).right, 1e-9));
    });

    test('une perso n\'a jamais de demi-feuilles, même en A3', () {
      final g = PrintPlanner.customGrid(
        copyOf(CutLayout.guillotine, paper: PaperSize.a3),
        Bleed.mm1,
      );
      expect(g.split, SheetSplit.none);
      expect(g.pageWidth, 420);
      expect(g.pageHeight, 297);
      expect(g.columns * g.rows, 18);
    });
  });

  group('AC-3 - Dépassements', () {
    test(
      'ED5 - quatre colonnes en A4 portrait : 25 mm à gauche et à droite',
      () {
        final c = PrintPlanner.check(
          copyOf(CutLayout.guillotine).withColumns(4),
          Bleed.mm1,
        );
        expect(c.sheet, const Overflow(left: 25, right: 25));
        expect(c.isError, isTrue);
      },
    );

    test('ED5b - décalage de +4 mm : 0,5 mm à droite de la zone de 4 mm '
        '(Q12), avertissement', () {
      final c = PrintPlanner.check(
        copyOf(CutLayout.guillotine).withOffsetX(4),
        Bleed.mm1,
      );
      expect(c.sheet.any, isFalse);
      expect(c.printable, const Overflow(right: 0.5));
      expect(c.isError, isFalse);
      expect(c.isWarning, isTrue);
      expect(PrintPlanner.printableMargin, 4);
    });

    test('copie de Presse en A4 : aucun avertissement (Q12)', () {
      final c = PrintPlanner.check(copyOf(CutLayout.press), Bleed.mm1);
      expect(c.isError, isFalse);
      expect(c.isWarning, isFalse);
    });

    test('ED7b - Silhouette à 9 mm entre colonnes : 2 mm hors de la zone '
        'des repères', () {
      final c = PrintPlanner.check(
        copyOf(CutLayout.silhouette).withGapX(9),
        Bleed.mm1,
      );
      expect(c.gridWidth, closeTo(281, 1e-9));
      expect(c.marks, const Overflow(left: 2, right: 2));
      expect(c.isError, isTrue);
    });

    test('D5 - une carte sur le carré des repères est une erreur', () {
      final c = PrintPlanner.check(
        copyOf(CutLayout.silhouette).withGapX(6).withGapY(8),
        Bleed.mm1,
      );
      // Grille 272 × 186 : bord gauche à 12,5 mm, haut à 12 mm ; le carré
      // (contour compris) va jusqu'à 15,5 mm.
      expect(c.marks.left, 3);
      expect(c.isError, isTrue);
    });

    test('la zone des repères ne concerne que Silhouette', () {
      final c = PrintPlanner.check(
        copyOf(CutLayout.guillotine).withGapX(5),
        Bleed.mm1,
      );
      expect(c.marks.any, isFalse);
    });
  });

  group('AC-4 - Plan d\'impression', () {
    final sansCoin = copyOf(
      CutLayout.guillotine,
      name: 'Massicot sans le coin',
    ).toggleBlank((2, 2));

    test('l\'imprimante qui bave : 22 cartes = 8, 8 et 6', () {
      final plan = run(withLayout(sansCoin), 22);
      expect(plan.pages, hasLength(3));
      expect([for (final p in plan.pages) p.slots.length], [8, 8, 6]);
      expect(plan.grid.perPage, 8);
      for (final page in plan.pages) {
        expect(page.slots.where((s) => s.column == 2 && s.row == 2), isEmpty);
      }
      // Ordre de lecture, l'emplacement 9 sauté.
      expect([
        for (final s in plan.pages[0].slots) (s.column, s.row),
      ], sansCoin.positions);
    });

    test('pas de trait aux cartes sur l\'emplacement vide', () {
      final full = run(
        withLayout(copyOf(CutLayout.guillotine, name: 'Massicot')),
        9,
      ).pages.first.cornerMarks;
      final plan = run(withLayout(sansCoin), 9);
      final marks = plan.pages.first.cornerMarks;
      // Écart de 2 mm : aucun trait partagé, huit par carte.
      expect(full, hasLength(9 * 8));
      expect(marks, hasLength(8 * 8));
      final blank = plan.grid.card(2, 2);
      final corners = [
        PointMm(blank.x, blank.y),
        PointMm(blank.right, blank.y),
        PointMm(blank.x, blank.bottom),
        PointMm(blank.right, blank.bottom),
      ];
      bool at(PointMm p) => corners.any(
        (c) => (c.x - p.x).abs() < 1e-9 && (c.y - p.y).abs() < 1e-9,
      );
      for (final m in marks) {
        expect(at(m.from) || at(m.to), isFalse);
      }
    });

    test('Massicot perso : un trait de marge par trait de coupe', () {
      final l = copyOf(CutLayout.guillotine).withGapX(5).withOffsetX(3);
      final plan = run(withLayout(l), 9);
      final g = plan.grid;
      final xs = {
        for (final m in plan.pages.first.cutMarks)
          if (m.from.x == m.to.x && m.from.y == 0) m.from.x,
      };
      for (var c = 0; c < 3; c++) {
        expect(xs.any((x) => (x - g.card(c, 0).x).abs() < 1e-9), isTrue);
        expect(xs.any((x) => (x - g.card(c, 0).right).abs() < 1e-9), isTrue);
      }
      final top = plan.pages.first.cutMarks.firstWhere(
        (m) => m.from.x == m.to.x && m.from.y == 0,
      );
      expect(top.to.y, closeTo(g.card(0, 0).y, 1e-9));
      final bottom = plan.pages.first.cutMarks.firstWhere(
        (m) => m.from.x == m.to.x && m.to.y == g.pageHeight,
      );
      expect(bottom.from.y, closeTo(g.card(0, 2).bottom, 1e-9));
    });

    test('Massicot perso sans traits de coupe : aucun', () {
      final plan = run(withLayout(sansCoin, cutMarks: CutMarks.none), 3);
      expect(
        plan.pages.first.cutMarks.where((m) => !_isRegistration(plan, m)),
        isEmpty,
      );
    });

    test('Presse perso A4 : guides à 10 mm dans la gouttière de 24 mm', () {
      final plan = run(withLayout(copyOf(CutLayout.press)), 8);
      final g = plan.grid;
      final ys = {
        for (final m in plan.pages.first.cutMarks)
          if (m.from.y == m.to.y && m.from.x == 0 && m.to.x == g.pageWidth)
            m.from.y,
      };
      expect(ys, hasLength(2));
      expect(
        ys.any((y) => (y - (g.card(0, 0).bottom + 10)).abs() < 1e-9),
        isTrue,
      );
      expect(ys.any((y) => (y - (g.card(0, 1).y - 10)).abs() < 1e-9), isTrue);
    });

    test('Presse perso A3 : gouttière de 19,3 mm, pas de guide (Q5)', () {
      final plan = run(
        withLayout(copyOf(CutLayout.press, paper: PaperSize.a3)),
        16,
      );
      final g = plan.grid;
      expect(
        plan.pages.first.cutMarks.where(
          (m) => m.from.y == m.to.y && m.from.x == 0 && m.to.x == g.pageWidth,
        ),
        isEmpty,
      );
    });

    test('Silhouette perso : repères de la feuille, ni traits ni amorces, '
        'nom de la disposition imprimé (P1)', () {
      final l = copyOf(
        CutLayout.silhouette,
        paper: PaperSize.a3,
        name: 'Silhouette A3',
      );
      final plan = run(withLayout(l), 16);
      final page = plan.pages.first;
      expect(page.cornerMarks, isEmpty);
      expect(page.cutMarks, isEmpty);
      expect(
        page.registrationFills,
        SilhouetteLayout.registrationFills(
          PaperSize.a3,
          width: 297,
          height: 420,
        ),
      );
      expect(page.texts, hasLength(1));
      expect(page.texts.single.text, contains('Silhouette A3'));
      expect(page.texts.single.text, isNot(contains('a4-standard')));
    });

    test('Silhouette perso : fond perdu réglé au pourtour (Q2 a)', () {
      final plan = run(withLayout(copyOf(CutLayout.silhouette)), 8);
      final s = plan.pages.first.slots.first;
      expect(s.card.x - s.tile.x, closeTo(1, 1e-9));
      expect(s.clip, isNotNull);
    });

    test('D6 - planche de calibrage : emplacements vides laissés vides', () {
      final plan = const PrintPlanner().calibrationPlan(withLayout(sansCoin));
      expect(plan.pages.first.slots, hasLength(8));
      expect(
        plan.pages.first.slots.where((s) => s.column == 2 && s.row == 2),
        isEmpty,
      );
    });
  });

  group('AC-5 - Verso en miroir (Q4)', () {
    void mirrored(PrintPlan plan, {required bool columns}) {
      final g = plan.grid;
      final front = plan.pages[0];
      final back = plan.pages[1];
      expect(back.side, PageSide.back);
      expect(back.slots, hasLength(front.slots.length));
      for (var i = 0; i < front.slots.length; i++) {
        final f = front.slots[i].card;
        final b = back.slots[i].card;
        if (columns) {
          expect(b.x, closeTo(g.pageWidth - f.right, 1e-9), reason: 'x $i');
          expect(b.y, closeTo(f.y, 1e-9), reason: 'y $i');
        } else {
          expect(b.y, closeTo(g.pageHeight - f.bottom, 1e-9), reason: 'y $i');
          expect(b.x, closeTo(f.x, 1e-9), reason: 'x $i');
        }
      }
    }

    test(
      'bord long en portrait (par le côté) : décalage et vide en miroir',
      () {
        final l = copyOf(CutLayout.guillotine)
            .withOffsetX(4)
            .withOffsetY(2)
            .toggleBlank((2, 0));
        final plan = run(withLayout(l, duplex: Duplex.longEdge), 8, dfc: 8);
        mirrored(plan, columns: true);
        // Le recto (0, 0) a son dos en colonne 2 ; l'emplacement 3 (2, 0), vide
        // au recto, n'a donc pas de dos en (0, 0) au verso.
        expect(
          plan.pages[1].slots.where((s) => s.column == 0 && s.row == 0),
          isEmpty,
        );
      },
    );

    test('bord long en paysage (par le haut) : lignes en miroir', () {
      final l = copyOf(CutLayout.press)
          .withOffsetY(3)
          .withOffsetX(-2)
          .toggleBlank((0, 1));
      final plan = run(withLayout(l, duplex: Duplex.longEdge), 7, dfc: 7);
      mirrored(plan, columns: false);
    });
  });

  group('AC-8 - Résolution de la disposition choisie', () {
    final a4 = copyOf(CutLayout.silhouette, id: 'serree', name: 'Serrée');

    test('choisir une perso range son type dans cutLayout (Q8)', () {
      final p = const PrintSettings(paper: PaperSize.a4)
          .saveLayout(a4)
          .withLayout('serree');
      expect(p.layoutId, 'serree');
      expect(p.cutLayout, CutLayout.silhouette);
      expect(p.activeLayout, a4);
    });

    test('changer de papier : fixe du même type, pas de retour (Q13)', () {
      final p = const PrintSettings(paper: PaperSize.a4)
          .saveLayout(a4)
          .withLayout('serree')
          .withPaper(PaperSize.letter);
      expect(p.layoutId, isNull);
      expect(p.activeLayout, isNull);
      expect(p.cutLayout, CutLayout.silhouette);
      expect(p.withPaper(PaperSize.a4).activeLayout, isNull);
      expect(p.layouts, [a4]);
    });

    test('perso d\'un autre papier ou introuvable : grille de la fixe', () {
      const base = PrintSettings(
        paper: PaperSize.letter,
        cutLayout: CutLayout.silhouette,
      );
      final other = base.saveLayout(a4).copyWith(layoutId: 'serree');
      expect(other.activeLayout, isNull);
      expect(
        PrintPlanner.gridFor(other),
        PrintPlanner.grid(
          PaperSize.letter,
          Bleed.mm1,
          layout: CutLayout.silhouette,
        ),
      );
      final missing = base.copyWith(layoutId: 'absente');
      expect(missing.activeLayout, isNull);
    });

    test('choisir une fixe oublie la perso', () {
      final p = const PrintSettings(paper: PaperSize.a4)
          .saveLayout(a4)
          .withLayout('serree')
          .withCutLayout(CutLayout.press);
      expect(p.layoutId, isNull);
      expect(p.cutLayout, CutLayout.press);
    });

    test('supprimer la perso en cours : retour à Massicot (ED6b)', () {
      final p = const PrintSettings(paper: PaperSize.a4)
          .saveLayout(a4)
          .withLayout('serree')
          .removeLayout('serree');
      expect(p.layouts, isEmpty);
      expect(p.layoutId, isNull);
      expect(p.cutLayout, CutLayout.guillotine);
    });

    test('enregistrer remplace par id, garde l\'ordre', () {
      final other = copyOf(CutLayout.press, id: 'p', name: 'P');
      final p = const PrintSettings()
          .saveLayout(a4)
          .saveLayout(other)
          .saveLayout(a4.withName('Serrée 2'));
      expect([for (final l in p.layouts) l.name], ['Serrée 2', 'P']);
    });

    test('Yu-Gi-Oh! : la perso garde ses écarts et se recentre (Q7)', () {
      final l = copyOf(CutLayout.guillotine).withOffsetX(1);
      final g = PrintPlanner.gridFor(withLayout(l), format: CardFormat.yugioh);
      expect(g.card(0, 0).width, 59);
      expect(g.card(1, 0).x - g.card(0, 0).right, closeTo(2, 1e-9));
      expect(g.card(0, 0).x, closeTo((210 - (3 * 59 + 2 * 2)) / 2 + 1, 1e-9));
    });
  });

  group('AC-9 - Capacité (Q6)', () {
    test('un emplacement vide n\'est pas une place libre', () {
      final l = copyOf(CutLayout.guillotine).toggleBlank((2, 2));
      final fill = run(withLayout(l), 22).fill;
      expect(fill.perSheet, 8);
      expect(fill.sheets, 3);
      expect(fill.free, 2);
    });
  });

  group('AC-10 - Non-régression des fixes', () {
    for (final layout in CutLayout.values) {
      for (final paper in PaperSize.values) {
        for (final bleed in Bleed.values) {
          test('${layout.name} ${paper.label} ${bleed.mm} mm', () {
            final print = PrintSettings(
              paper: paper,
              bleed: bleed,
              cutLayout: layout,
            );
            final g = PrintPlanner.gridFor(print);
            expect(g, PrintPlanner.grid(paper, bleed, layout: layout));
            expect(g.custom, isFalse);
            expect(g.perPage, g.columns * g.rows);
            for (var r = 0; r < g.rows; r++) {
              for (var c = 0; c < g.columns; c++) {
                expect(g.clip(c, r), isNull);
              }
            }
            final flip = PrintPlanner.hinge(g.orientation, Duplex.longEdge)!;
            expect(g.mirrored(flip), g);
          });
        }
      }
    }
  });
}

/// Les huit repères d'angle de FT-057, toujours au recto hors Silhouette.
bool _isRegistration(PrintPlan plan, CutSegment m) =>
    PrintPlanner.registrationMarks(plan.grid).contains(m);
