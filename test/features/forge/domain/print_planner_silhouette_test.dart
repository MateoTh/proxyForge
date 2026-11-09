import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/border_color.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/print_planner.dart';
import 'package:proxyforge/features/forge/domain/silhouette_layout.dart';

/// FT-081 — découpe Silhouette : cotes reprises de Silhouette Card Maker
/// (`page_manager.py`, `assets/layouts.json`, commit `0da09b7`).

CardFace face(FaceSide side) =>
    CardFace(side: side, imageUrl: Uri.parse('https://c/${side.name}.png'));

ResolvedCard card(String key, String name, {bool dfc = false}) => ResolvedCard(
  key: CardKey(key),
  name: name,
  faces: [face(FaceSide.front), if (dfc) face(FaceSide.back)],
  borderColor: BorderColor.black,
);

Map<(CardKey, FaceSide), String> images(Iterable<ResolvedCard> cards) => {
  for (final c in cards)
    for (final f in c.faces)
      (c.key, f.side):
          '/c/${c.key.value}${f.side == FaceSide.back ? '-back' : ''}.png',
};

/// [n] cartes simples `s-0` … ; la carte de rang [dfcAt] est une DFC.
(List<DeckEntry>, Map<CardKey, ResolvedCard>) deck(int n, {int? dfcAt}) {
  final entries = <DeckEntry>[];
  final resolved = <CardKey, ResolvedCard>{};
  for (var i = 0; i < n; i++) {
    final c = i == dfcAt
        ? card('dfc-1', 'Dfc', dfc: true)
        : card('s-$i', 'S$i');
    final dash = c.key.value.indexOf('-');
    entries.add(
      DeckEntry(
        qty: 1,
        name: c.name,
        setCode: c.key.value.substring(0, dash),
        number: c.key.value.substring(dash + 1),
      ),
    );
    resolved[c.key] = c;
  }
  return (entries, resolved);
}

const planner = PrintPlanner();

const a4 = PrintSettings(
  paper: PaperSize.a4,
  duplex: Duplex.off,
  cutLayout: CutLayout.silhouette,
);

PrintPlan run(PrintSettings settings, int n, {int? dfcAt}) {
  final (entries, resolved) = deck(n, dfcAt: dfcAt);
  return planner.plan(
    entries: entries,
    resolved: resolved,
    images: images(resolved.values),
    settings: settings,
  );
}

PrintSlot slotAt(PrintPage page, int column, int row) =>
    page.slots.singleWhere((s) => s.column == column && s.row == row);

const _eps = 1e-6;

Matcher rect(double x, double y, double w, double h) => isA<RectMm>()
    .having((r) => r.x, 'x', closeTo(x, _eps))
    .having((r) => r.y, 'y', closeTo(y, _eps))
    .having((r) => r.width, 'width', closeTo(w, _eps))
    .having((r) => r.height, 'height', closeTo(h, _eps));

Matcher segment(double x1, double y1, double x2, double y2) => isA<CutSegment>()
    .having((s) => s.from.x, 'from.x', closeTo(x1, _eps))
    .having((s) => s.from.y, 'from.y', closeTo(y1, _eps))
    .having((s) => s.to.x, 'to.x', closeTo(x2, _eps))
    .having((s) => s.to.y, 'to.y', closeTo(y2, _eps));

/// Les 5 rectangles du motif à 3 repères d'une (demi-)feuille paysage
/// [w] × [h] décalée de [dy], branche de L de longueur [l] (inset 10,
/// trait 1 mm, extrémités « projecting »).
List<Matcher> marks(double w, double h, double l, {double dy = 0}) => [
  rect(9.5, 9.5 + dy, 6, 6),
  rect(9.5, h - 10.5 + dy, l + 0.5, 1),
  rect(9.5, h - 10 - l + dy, 1, l + 0.5),
  rect(w - 10 - l, 9.5 + dy, l + 0.5, 1),
  rect(w - 10.5, 9.5 + dy, 1, l + 0.5),
];

bool overlaps(RectMm a, RectMm b) =>
    a.x < b.right && b.x < a.right && a.y < b.bottom && b.y < a.bottom;

/// Texte centré à [cx], ligne de base [y], 7 pt.
Matcher text(String value, double cx, double y) => isA<PageText>()
    .having((t) => t.text, 'text', value)
    .having((t) => t.size, 'size', 7)
    .having((t) => t.x + t.widthMm / 2, 'centre', closeTo(cx, _eps))
    .having((t) => t.y, 'y', closeTo(y, _eps));

void main() {
  group('SilhouetteLayout (valeurs SCM figées)', () {
    test('Gabarit et longueur de L par papier', () {
      expect(
        SilhouetteLayout.templateName(PaperSize.a4),
        'a4-standard-v5.studio3',
      );
      expect(
        SilhouetteLayout.templateName(PaperSize.letter),
        'letter-standard-v6.studio3',
      );
      expect(
        SilhouetteLayout.templateName(PaperSize.a3),
        'a4-standard-v5.studio3',
        reason: 'gabarit de la demi-feuille',
      );
      expect(
        SilhouetteLayout.templateName(PaperSize.tabloid),
        'letter-standard-v6.studio3',
      );
      expect(SilhouetteLayout.markLength(PaperSize.a4), 9.4);
      expect(SilhouetteLayout.markLength(PaperSize.letter), 8.04);
      expect(SilhouetteLayout.markLength(PaperSize.a3), 9.4);
      expect(SilhouetteLayout.markLength(PaperSize.tabloid), 8.04);
    });

    test('Constantes SCM', () {
      expect(SilhouetteLayout.cardGap, 1.25);
      expect(SilhouetteLayout.bleed, 0.625);
      expect(SilhouetteLayout.inset, 10);
      expect(SilhouetteLayout.thickness, 1);
      expect(SilhouetteLayout.squareSize, 5);
      expect(SilhouetteLayout.tickLength, 5);
    });
  });

  group('AC-1 - Grille Silhouette', () {
    test('A4 : 4 × 2 paysage, quel que soit le fond perdu', () {
      for (final bleed in Bleed.values) {
        final g = PrintPlanner.grid(
          PaperSize.a4,
          bleed,
          layout: CutLayout.silhouette,
        );
        final reason = '$bleed';
        expect(g.orientation, PageOrientation.landscape, reason: reason);
        expect((g.pageWidth, g.pageHeight), (297.0, 210.0), reason: reason);
        expect((g.columns, g.rows), (4, 2), reason: reason);
        expect(g.split, SheetSplit.none, reason: reason);
        expect(g.bleed, 0.625, reason: reason);
        expect((g.tileWidth, g.tileHeight), (64.25, 89.25), reason: reason);
        expect(g.rowGap, 0, reason: reason);
        expect(g.originX, closeTo(20, _eps), reason: reason);
        expect(g.originY, closeTo(15.75, _eps), reason: reason);
        expect(g.card(0, 0), rect(20.625, 16.375, 63, 88), reason: reason);
        expect(
          g.card(1, 0).x - g.card(0, 0).right,
          closeTo(1.25, _eps),
          reason: 'écart SCM entre cartes',
        );
        expect(g.card(0, 1).y - g.card(0, 0).bottom, closeTo(1.25, _eps));
      }
    });

    test('Letter : 4 × 2 paysage centré', () {
      final g = PrintPlanner.grid(
        PaperSize.letter,
        Bleed.mm1,
        layout: CutLayout.silhouette,
      );
      expect((g.pageWidth, g.pageHeight), (279.4, 215.9));
      expect((g.columns, g.rows), (4, 2));
      expect(g.originX, closeTo(11.2, _eps));
      expect(g.originY, closeTo(18.7, _eps));
      expect(g.card(0, 0), rect(11.825, 19.325, 63, 88));
    });

    test('A3 : deux A4 paysage empilées', () {
      final g = PrintPlanner.grid(
        PaperSize.a3,
        Bleed.mm3,
        layout: CutLayout.silhouette,
      );
      expect(g.orientation, PageOrientation.portrait);
      expect((g.pageWidth, g.pageHeight), (297.0, 420.0));
      expect(g.split, SheetSplit.horizontal);
      expect((g.columns, g.rows), (4, 4));
      expect((g.blockColumns, g.blockRows), (4, 2));
      expect(g.perPage, 16);
      expect(g.bleed, 0.625);
      expect(g.card(0, 0), rect(20.625, 16.375, 63, 88));
      expect(g.card(0, 2), rect(20.625, 226.375, 63, 88));
    });

    test('Tabloid : deux Letter paysage empilées', () {
      final g = PrintPlanner.grid(
        PaperSize.tabloid,
        Bleed.none,
        layout: CutLayout.silhouette,
      );
      expect((g.pageWidth, g.pageHeight), (279.4, 431.8));
      expect(g.split, SheetSplit.horizontal);
      expect(g.perPage, 16);
      expect(g.card(0, 0), rect(11.825, 19.325, 63, 88));
      expect(g.card(0, 2), rect(11.825, 235.225, 63, 88));
    });
  });

  group('AC-2 - Repères au recto, aucun trait', () {
    test(
      'A4 et Letter : 5 rectangles, quels que soient les réglages de traits',
      () {
        for (final (paper, w, h, l) in [
          (PaperSize.a4, 297.0, 210.0, 9.4),
          (PaperSize.letter, 279.4, 215.9, 8.04),
        ]) {
          for (final cutMarks in CutMarks.values) {
            for (final cardMarks in CardMarks.values) {
              final plan = run(
                a4.copyWith(
                  paper: paper,
                  cutMarks: cutMarks,
                  cardMarks: cardMarks,
                  bleed: Bleed.mm2,
                ),
                10,
              );
              final reason = '$paper · $cutMarks · $cardMarks';
              expect(plan.pages, hasLength(2), reason: reason);
              for (final page in plan.pages) {
                expect(
                  page.registrationFills,
                  unorderedMatches(marks(w, h, l)),
                  reason: reason,
                );
                expect(page.cutMarks, isEmpty, reason: 'ni marge ni FT-057');
                expect(page.cornerMarks, isEmpty, reason: reason);
                expect(page.cornerArcs, isEmpty, reason: reason);
              }
            }
          }
        }
      },
    );

    test('Aucun repère ne recouvre une tuile', () {
      for (final paper in PaperSize.values) {
        final plan = run(a4.copyWith(paper: paper), 16);
        final page = plan.pages.first;
        for (final fill in page.registrationFills) {
          for (final slot in page.slots) {
            expect(
              overlaps(fill, slot.tile),
              isFalse,
              reason: '$paper · $fill · ${slot.column},${slot.row}',
            );
          }
        }
      }
    });

    test('A3 : 10 rectangles et deux amorces de 5 mm au milieu', () {
      final page = run(a4.copyWith(paper: PaperSize.a3), 16).pages.single;
      expect(
        page.registrationFills,
        unorderedMatches([
          ...marks(297, 210, 9.4),
          ...marks(297, 210, 9.4, dy: 210),
        ]),
      );
      expect(
        page.cutMarks,
        unorderedMatches([
          segment(0, 210, 5, 210),
          segment(292, 210, 297, 210),
        ]),
      );
    });

    test('Tabloid : amorces à mi-hauteur', () {
      final page = run(a4.copyWith(paper: PaperSize.tabloid), 16).pages.single;
      expect(page.registrationFills, hasLength(10));
      expect(
        page.cutMarks,
        unorderedMatches([
          segment(0, 215.9, 5, 215.9),
          segment(274.4, 215.9, 279.4, 215.9),
        ]),
      );
    });
  });

  group('AC-3 - Nom du gabarit sur les rectos', () {
    test('A4 : une ligne par feuille, numérotée', () {
      final plan = run(a4, 10);
      expect(plan.pages[0].texts, [
        text(
          'Gabarit Silhouette a4-standard-v5.studio3 · feuille 1',
          148.5,
          203,
        ),
      ]);
      expect(plan.pages[1].texts, [
        text(
          'Gabarit Silhouette a4-standard-v5.studio3 · feuille 2',
          148.5,
          203,
        ),
      ]);
    });

    test('Letter : gabarit Letter', () {
      final page = run(a4.copyWith(paper: PaperSize.letter), 1).pages.single;
      expect(page.texts, [
        text(
          'Gabarit Silhouette letter-standard-v6.studio3 · feuille 1',
          139.7,
          208.9,
        ),
      ]);
    });

    test('A3 : une ligne par demi-feuille', () {
      final page = run(a4.copyWith(paper: PaperSize.a3), 16).pages.single;
      expect(
        page.texts,
        unorderedMatches([
          text(
            'Gabarit Silhouette a4-standard-v5.studio3 · feuille 1 haut',
            148.5,
            203,
          ),
          text(
            'Gabarit Silhouette a4-standard-v5.studio3 · feuille 1 bas',
            148.5,
            413,
          ),
        ]),
      );
    });
  });

  group('AC-4 - Recto-verso', () {
    test('A4 bord long : lignes miroir, dos tournés, verso vierge', () {
      final plan = run(
        a4.copyWith(duplex: Duplex.longEdge, backImagePath: '/b.png'),
        8,
      );
      expect(plan.pages.map((p) => p.side), [PageSide.front, PageSide.back]);
      final front = plan.pages[0];
      final back = plan.pages[1];
      expect(front.registrationFills, hasLength(5));
      expect(front.texts, hasLength(1));
      expect(back.label, 'Verso');
      expect(back.registrationFills, isEmpty);
      expect(back.texts, isEmpty);
      expect(back.cutMarks, isEmpty);
      expect(back.cornerMarks, isEmpty);
      for (final s in front.slots) {
        final mirrored = slotAt(back, s.column, 1 - s.row);
        expect(mirrored.imagePath, '/b.png');
        expect(mirrored.upsideDown, isTrue);
      }
    });

    test('A4 bord court : colonnes miroir, dos à l’endroit', () {
      final plan = run(
        a4.copyWith(duplex: Duplex.shortEdge, backImagePath: '/b.png'),
        1,
      );
      final back = slotAt(plan.pages[1], 3, 0);
      expect(back.imagePath, '/b.png');
      expect(back.upsideDown, isFalse);
    });

    test('Sans image de dos : planche simple face de fin = recto marqué', () {
      final plan = run(a4.copyWith(duplex: Duplex.longEdge), 10, dfcAt: 0);
      expect(plan.pages.map((p) => p.side), [
        PageSide.front,
        PageSide.back,
        PageSide.front,
      ]);
      expect(plan.duplexPageCount, 2);
      expect(plan.pages[1].registrationFills, isEmpty);
      expect(plan.pages[2].registrationFills, hasLength(5));
      expect(plan.pages[2].texts.single.text, endsWith('· feuille 2'));
    });
  });

  group('AC-7 - A3 recto-verso', () {
    test('Bord long : chaque dos reste dans la demi-feuille de son recto', () {
      final plan = run(
        a4.copyWith(
          paper: PaperSize.a3,
          duplex: Duplex.longEdge,
          backImagePath: '/b.png',
        ),
        16,
      );
      final front = plan.pages[0];
      final back = plan.pages[1];
      expect(back.registrationFills, isEmpty);
      expect(back.cutMarks, isEmpty, reason: 'pas même les amorces');
      expect(back.texts, isEmpty);
      for (final s in front.slots) {
        final mirrored = slotAt(back, 3 - s.column, s.row);
        expect(mirrored.upsideDown, isFalse);
        expect(mirrored.row ~/ 2, s.row ~/ 2, reason: 'même demi-feuille');
      }
    });
  });

  group('AC-6 - Planche de calibrage Silhouette', () {
    test('A4 : repères et contours au recto, contours au verso', () {
      for (final duplex in Duplex.values) {
        final plan = planner.calibrationPlan(a4.copyWith(duplex: duplex));
        expect(plan.pages, hasLength(2), reason: '$duplex');
        final front = plan.pages[0];
        final back = plan.pages[1];

        expect(front.registrationFills, unorderedMatches(marks(297, 210, 9.4)));
        expect(front.texts, [
          text(
            'Gabarit Silhouette a4-standard-v5.studio3 · calibrage',
            148.5,
            203,
          ),
        ]);
        expect(front.cutMarks, hasLength(32), reason: '4 bords × 8 cartes');
        expect(
          front.cutMarks,
          contains(segment(20.625, 16.375, 83.625, 16.375)),
        );
        expect(
          front.cutMarks,
          contains(segment(20.625, 16.375, 20.625, 104.375)),
        );

        expect(back.label, 'Verso');
        expect(back.registrationFills, isEmpty);
        expect(back.texts, isEmpty);
        expect(back.cutMarks, hasLength(32));
        expect(
          back.cutMarks,
          contains(segment(20.625, 16.375, 83.625, 16.375)),
        );
        expect(front.cornerMarks, isEmpty);
        expect(back.cornerMarks, isEmpty);
      }
    });

    test('A3 : deux moitiés, amorces au recto seulement', () {
      final plan = planner.calibrationPlan(a4.copyWith(paper: PaperSize.a3));
      final front = plan.pages[0];
      final back = plan.pages[1];
      expect(front.registrationFills, hasLength(10));
      expect(
        front.texts.map((t) => t.text),
        unorderedEquals([
          'Gabarit Silhouette a4-standard-v5.studio3 · calibrage haut',
          'Gabarit Silhouette a4-standard-v5.studio3 · calibrage bas',
        ]),
      );
      expect(front.cutMarks, hasLength(66), reason: '64 contours + 2 amorces');
      expect(back.cutMarks, hasLength(64));
    });
  });

  group('AC-11 - Aucun trait au verso, toutes découpes', () {
    for (final layout in CutLayout.values) {
      test('$layout : versos vierges, rectos marqués', () {
        final plan = run(
          PrintSettings(
            paper: PaperSize.a3,
            bleed: Bleed.mm1,
            duplex: Duplex.longEdge,
            cutMarks: CutMarks.front,
            cardMarks: CardMarks.straight,
            cutLayout: layout,
            backImagePath: '/b.png',
          ),
          12,
        );
        for (final page in plan.pages) {
          if (page.side == PageSide.back) {
            expect(page.cutMarks, isEmpty);
            expect(page.cornerMarks, isEmpty);
            expect(page.cornerArcs, isEmpty);
            expect(page.registrationFills, isEmpty);
          } else if (layout == CutLayout.silhouette) {
            expect(page.registrationFills, isNotEmpty);
          } else {
            expect(page.cutMarks, isNotEmpty);
            expect(page.cornerMarks, isNotEmpty);
            expect(
              page.registrationFills,
              isEmpty,
              reason: 'pas de Silhouette',
            );
          }
        }
      });
    }
  });
}
