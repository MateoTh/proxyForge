import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/border_color.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/models/related_part.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/print_planner.dart';
import 'package:proxyforge/features/forge/data/magic/scryfall_card_mapper.dart';

CardFace face(FaceSide side) =>
    CardFace(side: side, imageUrl: Uri.parse('https://c/${side.name}.png'));

ResolvedCard card(
  String key,
  String name, {
  bool dfc = false,
  BorderColor border = BorderColor.black,
}) => ResolvedCard(
  key: CardKey(key),
  name: name,
  faces: [face(FaceSide.front), if (dfc) face(FaceSide.back)],
  borderColor: border,
);

Map<(CardKey, FaceSide), String> images(Iterable<ResolvedCard> cards) => {
  for (final c in cards)
    for (final f in c.faces)
      (c.key, f.side):
          '/c/${c.key.value}${f.side == FaceSide.back ? '-back' : ''}.png',
};

DeckEntry entry(int qty, String key, [String name = 'Card']) {
  final dash = key.indexOf('-');
  return DeckEntry(
    qty: qty,
    name: name,
    setCode: key.substring(0, dash),
    number: key.substring(dash + 1),
  );
}

/// [n] cartes simples distinctes `s-1` … `s-n`, une par ligne ; la carte de
/// rang [dfcAt] (0-based) est une DFC `dfc-1`.
(List<DeckEntry>, Map<CardKey, ResolvedCard>) deck(int n, {int? dfcAt}) {
  final entries = <DeckEntry>[];
  final resolved = <CardKey, ResolvedCard>{};
  for (var i = 0; i < n; i++) {
    final c = i == dfcAt
        ? card('dfc-1', 'Dfc', dfc: true)
        : card('s-$i', 'S$i');
    entries.add(entry(1, c.key.value, c.name));
    resolved[c.key] = c;
  }
  return (entries, resolved);
}

PrintSlot slotAt(PrintPage page, int column, int row) =>
    page.slots.singleWhere((s) => s.column == column && s.row == row);

bool vertical(CutSegment s) => s.from.x == s.to.x;

const planner = PrintPlanner();

const a3Duplex = PrintSettings(
  paper: PaperSize.a3,
  bleed: Bleed.mm1,
  duplex: Duplex.longEdge,
  cutMarks: CutMarks.front,
  backImagePath: '/b.png',
);

/// A4 à 1 mm : 3 × 3 portrait, la grille la plus lisible pour le miroir.
const a4Duplex = PrintSettings(
  paper: PaperSize.a4,
  bleed: Bleed.mm1,
  duplex: Duplex.longEdge,
  cutMarks: CutMarks.front,
  backImagePath: '/b.png',
);

const a4Simplex = PrintSettings(
  paper: PaperSize.a4,
  bleed: Bleed.none,
  duplex: Duplex.off,
  cutMarks: CutMarks.front,
);

void main() {
  group('PrintPlanner.grid', () {
    test('AC-1 - A3 is two A4 portrait side by side (FT-016)', () {
      final g = PrintPlanner.grid(PaperSize.a3, Bleed.mm1);

      expect(g.orientation, PageOrientation.landscape);
      expect((g.pageWidth, g.pageHeight), (420.0, 297.0));
      expect(g.split, SheetSplit.vertical);
      expect((g.blockColumns, g.blockRows), (3, 3));
      expect((g.columns, g.rows), (6, 3));
      expect(g.perPage, 18);
      expect((g.tileWidth, g.tileHeight), (65.0, 90.0));
      // Origine relative à la moitié : celle d'un A4 portrait à 1 mm.
      expect((g.originX, g.originY), (7.5, 13.5));
      expect(
        [for (var c = 0; c < 6; c++) g.tile(c, 0).x],
        [7.5, 72.5, 137.5, 217.5, 282.5, 347.5],
      );
    });

    test('AC-1 - Orientation picks the larger grid, portrait on ties', () {
      (int, int, PageOrientation, SheetSplit) shape(PaperSize p, Bleed b) {
        final g = PrintPlanner.grid(p, b);
        return (g.columns, g.rows, g.orientation, g.split);
      }

      const portrait = PageOrientation.portrait;
      const landscape = PageOrientation.landscape;
      const none = SheetSplit.none;
      const v = SheetSplit.vertical;
      const h = SheetSplit.horizontal;
      expect(shape(PaperSize.a4, Bleed.none), (3, 3, portrait, none));
      expect(shape(PaperSize.a4, Bleed.mm3), (4, 2, landscape, none));
      expect(shape(PaperSize.a3, Bleed.none), (6, 3, landscape, v));
      expect(shape(PaperSize.a3, Bleed.mm2), (6, 3, landscape, v));
      expect(shape(PaperSize.a3, Bleed.mm3), (4, 4, portrait, h));
      expect(shape(PaperSize.letter, Bleed.mm1), (3, 3, portrait, none));
      expect(shape(PaperSize.letter, Bleed.mm2), (4, 2, landscape, none));
      expect(shape(PaperSize.letter, Bleed.mm3), (3, 2, portrait, none));
      expect(shape(PaperSize.tabloid, Bleed.none), (6, 3, landscape, v));
      expect(shape(PaperSize.tabloid, Bleed.mm1), (6, 3, landscape, v));
      expect(shape(PaperSize.tabloid, Bleed.mm2), (4, 4, portrait, h));
      expect(shape(PaperSize.tabloid, Bleed.mm3), (6, 2, landscape, v));

      final a4 = PrintPlanner.grid(PaperSize.a4, Bleed.none);
      expect((a4.originX, a4.originY), (10.5, 16.5));
      final wide = PrintPlanner.grid(PaperSize.a4, Bleed.mm3);
      expect((wide.pageWidth, wide.pageHeight), (297.0, 210.0));
      expect(wide.perPage, 8);
      final tall = PrintPlanner.grid(PaperSize.a3, Bleed.mm3);
      expect(tall.perPage, 16);
      expect((tall.blockColumns, tall.blockRows), (4, 2));
      expect((tall.pageWidth, tall.pageHeight), (297.0, 420.0));
    });

    test(
      'AC-2 - Tiles are offset by their half; the card is the tile inset',
      () {
        final g = PrintPlanner.grid(PaperSize.a3, Bleed.mm1);
        expect(g.tile(0, 0), const RectMm(7.5, 13.5, 65, 90));
        expect(g.tile(3, 0), const RectMm(217.5, 13.5, 65, 90));
        expect(g.card(3, 0).x, 218.5);
        expect(g.card(1, 0), const RectMm(73.5, 14.5, 63, 88));

        final tall = PrintPlanner.grid(PaperSize.a3, Bleed.mm3);
        expect(tall.tile(0, 0).y, 11.0);
        expect(tall.tile(0, 2).y, 221.0);

        final flat = PrintPlanner.grid(PaperSize.a4, Bleed.none);
        expect(flat.tile(0, 0), flat.card(0, 0));
      },
    );
  });

  group('PrintPlanner.plan — simplex', () {
    test('AC-3 - Faces fill the page in decklist order', () {
      final bolt = card('2ed-162', 'Lightning Bolt');
      final dfc = card('neo-123', 'Dfc', dfc: true);
      final ring = card('c21-263', 'Sol Ring');
      final resolved = {
        for (final c in [bolt, dfc, ring]) c.key: c,
      };

      final plan = planner.plan(
        entries: [
          entry(4, '2ed-162', 'Lightning Bolt'),
          entry(1, 'neo-123', 'Dfc'),
          entry(1, 'c21-263', 'Sol Ring'),
        ],
        resolved: resolved,
        images: images(resolved.values),
        settings: a4Simplex,
      );

      expect(plan.pages, hasLength(1));
      final page = plan.pages.single;
      expect(page.side, PageSide.front);
      expect(page.label, isNull);
      expect(page.slots.map((s) => s.imagePath), [
        '/c/2ed-162.png',
        '/c/2ed-162.png',
        '/c/2ed-162.png',
        '/c/2ed-162.png',
        '/c/neo-123.png',
        '/c/neo-123-back.png',
        '/c/c21-263.png',
      ]);
      expect(page.slots.map((s) => (s.column, s.row)), [
        (0, 0),
        (1, 0),
        (2, 0),
        (0, 1),
        (1, 1),
        (2, 1),
        (0, 2),
      ]);
      expect(plan.cardCount, 6);
    });

    test('AC-3 - Pages are filled without empty pages', () {
      final (entries, resolved) = deck(13);

      final plan = planner.plan(
        entries: entries,
        resolved: resolved,
        images: images(resolved.values),
        settings: a4Simplex,
      );

      expect(plan.pages.map((p) => p.slots.length), [9, 4]);
      expect(plan.pages.map((p) => p.side), everyElement(PageSide.front));
      expect(plan.pageCount, 2);
      expect(plan.cardCount, 13);
    });

    test(
      'AC-3 - Quantities merge per key; a card without image is skipped',
      () {
        final bolt = card('2ed-162', 'Lightning Bolt');
        final ring = card('c21-263', 'Sol Ring');
        final ghost = card('x-1', 'Ghost');
        final resolved = {
          for (final c in [bolt, ring, ghost]) c.key: c,
        };

        final plan = planner.plan(
          entries: [
            entry(3, '2ed-162', 'Lightning Bolt'),
            entry(1, 'c21-263', 'Sol Ring'),
            entry(1, '2ed-162', 'Lightning Bolt'),
            entry(1, 'x-1', 'Ghost'),
          ],
          resolved: resolved,
          images: images([bolt, ring]),
          settings: a4Simplex,
        );

        expect(plan.pages.single.slots.map((s) => s.imagePath), [
          '/c/2ed-162.png',
          '/c/2ed-162.png',
          '/c/2ed-162.png',
          '/c/2ed-162.png',
          '/c/c21-263.png',
        ]);
        expect(plan.cardCount, 5);
      },
    );
  });

  group('PrintPlanner.hinge (FT-055)', () {
    test('AC-2 - The hinge follows the sheet edge, not the label', () {
      expect(
        PrintPlanner.hinge(PageOrientation.portrait, Duplex.longEdge),
        FlipHinge.vertical,
      );
      expect(
        PrintPlanner.hinge(PageOrientation.portrait, Duplex.shortEdge),
        FlipHinge.horizontal,
      );
      expect(
        PrintPlanner.hinge(PageOrientation.landscape, Duplex.longEdge),
        FlipHinge.horizontal,
      );
      expect(
        PrintPlanner.hinge(PageOrientation.landscape, Duplex.shortEdge),
        FlipHinge.vertical,
      );
      for (final o in PageOrientation.values) {
        expect(PrintPlanner.hinge(o, Duplex.off), isNull);
      }
    });

    test('AC-2 - Only a vertical hinge mirrors the columns', () {
      expect(FlipHinge.vertical.mirrorsColumns, isTrue);
      expect(FlipHinge.horizontal.mirrorsColumns, isFalse);
    });
  });

  group('PrintPlanner.plan — duplex', () {
    test(
      'AC-4 - Long-edge back page mirrors columns and carries the default back',
      () {
        final (entries, resolved) = deck(10, dfcAt: 0);

        final plan = planner.plan(
          entries: entries,
          resolved: resolved,
          images: images(resolved.values),
          settings: a4Duplex,
        );

        expect(plan.grid.orientation, PageOrientation.portrait);
        expect((plan.grid.columns, plan.grid.rows), (3, 3));
        expect(plan.pages.map((p) => p.side), [
          PageSide.front,
          PageSide.back,
          PageSide.front,
          PageSide.back,
        ]);
        expect(plan.pages.map((p) => p.label), [null, 'Verso', null, 'Verso']);

        final front = plan.pages[0];
        expect(slotAt(front, 0, 0).imagePath, '/c/dfc-1.png');
        final back = plan.pages[1];
        expect(back.slots, hasLength(9));
        expect(slotAt(back, 2, 0).imagePath, '/c/dfc-1-back.png');
        expect(back.slots.where((s) => s.imagePath == '/b.png'), hasLength(8));

        final lastBack = plan.pages[3];
        expect(lastBack.slots, hasLength(1));
        expect(lastBack.slots.single.imagePath, '/b.png');
        expect(
          (lastBack.slots.single.column, lastBack.slots.single.row),
          (2, 0),
        );
        expect(plan.cardCount, 10);
      },
    );

    test('AC-4 - Without a back image, only sheets with a back get a back page (FT-015)', () {
      final (entries, resolved) = deck(10, dfcAt: 0);

      final plan = planner.plan(
        entries: entries,
        resolved: resolved,
        images: images(resolved.values),
        settings: a4Duplex.copyWith(backImagePath: null),
      );

      // La DFC est en tête ; la 10e carte n'a pas de verso : pas de page.
      expect(plan.pages.map((p) => p.side), [
        PageSide.front,
        PageSide.back,
        PageSide.front,
      ]);
      final back = plan.pages[1];
      expect(back.slots, hasLength(9), reason: 'emplacements de la planche');
      expect(back.slots.where((s) => s.imagePath == null), hasLength(8));
      expect(slotAt(back, 2, 0).imagePath, '/c/dfc-1-back.png');
      expect(plan.pages[2].slots, hasLength(1));
      expect(plan.duplexPageCount, 2);
    });

    test('FT-055 AC-1 - Portrait sheet: long edge mirrors columns, short edge rows', () {
      final (entries, resolved) = deck(10, dfcAt: 0);

      final long = planner.plan(
        entries: entries,
        resolved: resolved,
        images: images(resolved.values),
        settings: a4Duplex,
      );
      expect(long.grid.orientation, PageOrientation.portrait);
      expect((long.grid.columns, long.grid.rows), (3, 3));
      expect(slotAt(long.pages[1], 2, 0).imagePath, '/c/dfc-1-back.png');

      final short = planner.plan(
        entries: entries,
        resolved: resolved,
        images: images(resolved.values),
        settings: a4Duplex.copyWith(duplex: Duplex.shortEdge),
      );
      expect(slotAt(short.pages[1], 0, 2).imagePath, '/c/dfc-1-back.png');
    });

    test('FT-055 AC-1 - Landscape sheet: long edge mirrors rows, short edge columns', () {
      final (entries, resolved) = deck(10, dfcAt: 0);

      // A4 3 mm : paysage 4 × 2. Le bord long de la feuille y est le bord
      // haut/bas, donc la charnière est horizontale (miroir des lignes) —
      // l'inverse du portrait, et l'inverse de FT-040.
      final long = planner.plan(
        entries: entries,
        resolved: resolved,
        images: images(resolved.values),
        settings: a4Duplex.copyWith(bleed: Bleed.mm3),
      );
      expect(long.grid.orientation, PageOrientation.landscape);
      expect((long.grid.columns, long.grid.rows), (4, 2));
      expect(slotAt(long.pages[1], 0, 1).imagePath, '/c/dfc-1-back.png');

      final short = planner.plan(
        entries: entries,
        resolved: resolved,
        images: images(resolved.values),
        settings: a4Duplex.copyWith(bleed: Bleed.mm3, duplex: Duplex.shortEdge),
      );
      expect(slotAt(short.pages[1], 3, 0).imagePath, '/c/dfc-1-back.png');
    });

    test('FT-055 AC-1 - The front pages never change with the flip axis', () {
      final (entries, resolved) = deck(10, dfcAt: 0);
      List<(int, int, String?)> fronts(Duplex duplex) {
        final plan = planner.plan(
          entries: entries,
          resolved: resolved,
          images: images(resolved.values),
          settings: a4Duplex.copyWith(bleed: Bleed.mm3, duplex: duplex),
        );
        return [
          for (final page in plan.pages.where((p) => p.side == PageSide.front))
            for (final s in page.slots) (s.column, s.row, s.imagePath),
        ];
      }

      expect(fronts(Duplex.shortEdge), fronts(Duplex.longEdge));
    });
  });

  group('Sens des images de dos (FT-056)', () {
    Iterable<PrintSlot> slotsOf(PrintPlan plan, PageSide side) => [
      for (final p in plan.pages.where((p) => p.side == side)) ...p.slots,
    ];

    test(
      'AC-2 - Landscape long edge: every back is upside down, same cells',
      () {
        // A3 1 mm paysage 6 × 3, Bolt puis DFC, dos par défaut : charnière
        // horizontale → miroir des lignes (FT-055) **et** image tournée.
        final (entries, resolved) = deck(2, dfcAt: 1);
        final plan = planner.plan(
          entries: entries,
          resolved: resolved,
          images: images(resolved.values),
          settings: a3Duplex,
        );
        expect(plan.grid.orientation, PageOrientation.landscape);
        expect((plan.grid.columns, plan.grid.rows), (6, 3));

        final back = plan.pages[1];
        expect(back.side, PageSide.back);
        expect(back.slots, hasLength(2));
        expect(back.slots.every((s) => s.upsideDown), isTrue);
        // Le placement FT-055 ne bouge pas.
        expect(slotAt(back, 0, 2).imagePath, '/b.png');
        expect(slotAt(back, 1, 2).imagePath, '/c/dfc-1-back.png');
        expect(
          slotsOf(plan, PageSide.front).any((s) => s.upsideDown),
          isFalse,
          reason: 'la page des rectos ne change jamais',
        );
      },
    );

    test('AC-2 - Landscape short edge: backs stay upright', () {
      final (entries, resolved) = deck(2, dfcAt: 1);
      final plan = planner.plan(
        entries: entries,
        resolved: resolved,
        images: images(resolved.values),
        settings: a3Duplex.copyWith(duplex: Duplex.shortEdge),
      );
      final back = plan.pages[1];
      expect(slotAt(back, 5, 0).imagePath, '/b.png');
      expect(slotAt(back, 4, 0).imagePath, '/c/dfc-1-back.png');
      expect(back.slots.any((s) => s.upsideDown), isFalse);
    });

    test(
      'AC-2 - Portrait sheet: the short edge is the one that turns the backs',
      () {
        final (entries, resolved) = deck(10, dfcAt: 0);
        PrintPlan planWith(Duplex duplex) => planner.plan(
          entries: entries,
          resolved: resolved,
          images: images(resolved.values),
          settings: a4Duplex.copyWith(duplex: duplex),
        );

        final long = planWith(Duplex.longEdge);
        expect(long.grid.orientation, PageOrientation.portrait);
        expect(slotsOf(long, PageSide.back), isNotEmpty);
        expect(slotsOf(long, PageSide.back).any((s) => s.upsideDown), isFalse);

        final short = planWith(Duplex.shortEdge);
        expect(
          slotsOf(short, PageSide.back).every((s) => s.upsideDown),
          isTrue,
        );
        expect(
          slotsOf(short, PageSide.front).any((s) => s.upsideDown),
          isFalse,
        );
      },
    );

    test(
      'AC-2 - A token pair follows the rule on a horizontal hinge (FT-023)',
      () {
        final bolt = card('2ed-162', 'Bolt');
        final treasure = ResolvedCard(
          key: const CardKey('tafr-15'),
          name: 'Treasure',
          faces: [face(FaceSide.front)],
          kind: CardKind.token,
        );
        final soldier = ResolvedCard(
          key: const CardKey('tmkc-3'),
          name: 'Soldier',
          faces: [face(FaceSide.front)],
          kind: CardKind.token,
          borderColor: BorderColor.white,
        );
        final resolved = {
          bolt.key: bolt,
          treasure.key: treasure,
          soldier.key: soldier,
        };
        final entries = [
          entry(1, '2ed-162', 'Bolt'),
          const DeckEntry(
            qty: 1,
            name: 'Treasure',
            setCode: 'tafr',
            number: '15',
            back: CardRef(name: 'Soldier', setCode: 'tmkc', number: '3'),
          ),
        ];

        // A4 1 mm portrait + bord court = charnière horizontale.
        final plan = planner.plan(
          entries: entries,
          resolved: resolved,
          images: images(resolved.values),
          settings: a4Duplex.copyWith(
            backImagePath: null,
            duplex: Duplex.shortEdge,
          ),
        );
        final mirrored = slotAt(plan.pages[1], 0, 2);
        expect(mirrored.imagePath, '/c/tmkc-3.png');
        expect(mirrored.upsideDown, isTrue);
      },
    );

    test(
      'AC-2 - Without duplex nothing is turned; upsideDown is part of equality',
      () {
        final (entries, resolved) = deck(2, dfcAt: 0);
        final plan = planner.plan(
          entries: entries,
          resolved: resolved,
          images: images(resolved.values),
          settings: a4Simplex,
        );
        final slots = slotsOf(plan, PageSide.front).toList();
        expect(slots, hasLength(3), reason: 'recto, verso DFC, S1');
        expect(slots.any((s) => s.upsideDown), isFalse);

        final upright = slots.first;
        final turned = PrintSlot(
          column: upright.column,
          row: upright.row,
          tile: upright.tile,
          card: upright.card,
          imagePath: upright.imagePath,
          bleedColor: upright.bleedColor,
          upsideDown: true,
        );
        expect(turned, isNot(equals(upright)));
      },
    );
  });

  group('Cut marks', () {
    test('AC-5 - Front marks in the margins at the card edges, none on the back', () {
      final (entries, resolved) = deck(19, dfcAt: 5);

      final plan = planner.plan(
        entries: entries,
        resolved: resolved,
        images: images(resolved.values),
        settings: a3Duplex,
      );

      // A3 à 1 mm : deux A4 portrait côte à côte (FT-016), origine (7.5, 13.5)
      // dans chaque moitié, trait central à x = 210.
      // FT-081 : jamais de trait au verso d'une feuille de cartes.
      expect(plan.pages[1].cutMarks, isEmpty);
      final marks = plan.pages[0].cutMarks;
      expect(marks, hasLength(49));

      final verticals = marks.where(vertical).toList();
      expect(verticals, hasLength(25));
      expect(
        verticals,
        contains(const CutSegment(PointMm(210, 0), PointMm(210, 297))),
        reason: 'trait de coupe A3 → 2 A4 pour l\'imprimeur',
      );
      final cardVerticals = verticals.where((s) => s.from.x != 210).toList();
      expect(cardVerticals.map((s) => s.from.x).toSet(), {
        8.5,
        71.5,
        73.5,
        136.5,
        138.5,
        201.5,
        218.5,
        281.5,
        283.5,
        346.5,
        348.5,
        411.5,
      });
      for (final s in cardVerticals) {
        expect(
          (s.from.y, s.to.y),
          anyOf((0.0, 14.5), (282.5, 297.0)),
          reason: 'vertical marks stay in the top and bottom margins',
        );
      }

      final horizontals = marks.where((s) => !vertical(s)).toList();
      expect(horizontals, hasLength(24));
      expect(horizontals.map((s) => s.from.y).toSet(), {
        14.5,
        102.5,
        104.5,
        192.5,
        194.5,
        282.5,
      });
      for (final s in horizontals) {
        expect(
          (s.from.x, s.to.x),
          anyOf((0.0, 8.5), (201.5, 210.0), (210.0, 218.5), (411.5, 420.0)),
          reason: 'horizontal marks stay in the margins of their half',
        );
      }
    });

    test('AC-5 - Zero bleed shares one line per boundary, simplex marks the only face', () {
      final (entries, resolved) = deck(3);

      final plan = planner.plan(
        entries: entries,
        resolved: resolved,
        images: images(resolved.values),
        settings: a4Simplex,
      );

      final marks = plan.pages.single.cutMarks;
      final xs = marks.where(vertical).map((s) => s.from.x).toSet().toList()
        ..sort();
      expect(xs, [10.5, 73.5, 136.5, 199.5]);
      final ys =
          marks.where((s) => !vertical(s)).map((s) => s.from.y).toSet().toList()
            ..sort();
      expect(ys, [16.5, 104.5, 192.5, 280.5]);
      expect(marks, hasLength(16));
    });

    test('AC-5 - Front marks the front only, none leaves the corner marks', () {
      final (entries, resolved) = deck(17, dfcAt: 5);
      // 17 cartes tiennent sur une feuille A3 paysage (18) : 2 pages.
      PrintPlan run(CutMarks cutMarks) => planner.plan(
        entries: entries,
        resolved: resolved,
        images: images(resolved.values),
        settings: a3Duplex.copyWith(cutMarks: cutMarks),
      );

      // FT-081 : le verso d'une feuille de cartes ne porte aucun trait, pas
      // même les repères d'angle (FT-057), qui restent au recto.
      final front = run(CutMarks.front);
      expect(front.pages[0].cutMarks, hasLength(49));
      expect(front.pages[1].cutMarks, isEmpty);
      expect(front.pages[0].cornerMarks, isNotEmpty);
      expect(front.pages[1].cornerMarks, isEmpty);
      expect(run(CutMarks.none).pages.map((p) => p.cutMarks.length), [8, 0]);
    });
  });

  group("Repères d'angle et planche de calibrage (FT-057)", () {
    test('AC-1 - Eight marks at the four sheet corners', () {
      final g = PrintPlanner.grid(PaperSize.a3, Bleed.mm1);
      final marks = PrintPlanner.registrationMarks(g);

      expect(marks, hasLength(8));
      final verticals = marks.where(vertical).toList();
      expect(verticals, hasLength(4));
      expect(verticals.map((s) => s.from.x).toSet(), {8.5, 411.5});
      for (final s in verticals) {
        expect(
          (s.from.y, s.to.y),
          anyOf((0.0, 14.5), (282.5, 297.0)),
          reason: 'du bord haut ou bas de la feuille au coin de la carte',
        );
      }
      final horizontals = marks.where((s) => !vertical(s)).toList();
      expect(horizontals, hasLength(4));
      expect(horizontals.map((s) => s.from.y).toSet(), {14.5, 282.5});
      for (final s in horizontals) {
        expect(
          (s.from.x, s.to.x),
          anyOf((0.0, 8.5), (411.5, 420.0)),
          reason: 'du bord gauche ou droit de la feuille au même coin',
        );
      }
    });

    test('AC-1 - Each corner mark already belongs to the full set', () {
      final (entries, resolved) = deck(18);
      final full = planner
          .plan(
            entries: entries,
            resolved: resolved,
            images: images(resolved.values),
            settings: a3Duplex.copyWith(cutMarks: CutMarks.front),
          )
          .pages
          .first
          .cutMarks;

      for (final mark in PrintPlanner.registrationMarks(
        PrintPlanner.grid(PaperSize.a3, Bleed.mm1),
      )) {
        expect(full, contains(mark), reason: 'aucune géométrie nouvelle');
      }
    });

    test('AC-1 - The four corner marks survive either flip of the sheet', () {
      // C'est la propriété dont vit le geste de l'imprimeur : il découpe un
      // angle et, la machine calée, les deux faces tombent sur le même trait.
      // La grille étant centrée, le jeu des repères est invariant par le
      // miroir haut/bas comme par le miroir gauche/droite — les deux
      // charnières de FT-055. Comparaison au micron : les deux chemins de
      // calcul ne donnent pas le même dernier bit.
      String key(double a, double b, double c, double d) =>
          [a, b, c, d].map((v) => v.toStringAsFixed(6)).join('|');

      Set<String> canonical(Iterable<CutSegment> marks) => {
        for (final s in marks)
          if (s.from.y < s.to.y || (s.from.y == s.to.y && s.from.x <= s.to.x))
            key(s.from.x, s.from.y, s.to.x, s.to.y)
          else
            key(s.to.x, s.to.y, s.from.x, s.from.y),
      };

      for (final paper in PaperSize.values) {
        for (final bleed in Bleed.values) {
          final g = PrintPlanner.grid(paper, bleed);
          final marks = PrintPlanner.registrationMarks(g);
          final reason = '$paper · $bleed';

          expect(
            canonical(
              marks.map(
                (s) => CutSegment(
                  PointMm(s.from.x, g.pageHeight - s.from.y),
                  PointMm(s.to.x, g.pageHeight - s.to.y),
                ),
              ),
            ),
            canonical(marks),
            reason: 'charnière haut/bas · $reason',
          );
          expect(
            canonical(
              marks.map(
                (s) => CutSegment(
                  PointMm(g.pageWidth - s.from.x, s.from.y),
                  PointMm(g.pageWidth - s.to.x, s.to.y),
                ),
              ),
            ),
            canonical(marks),
            reason: 'charnière gauche/droite · $reason',
          );
        }
      }
    });

    test(
      'AC-2 - Every front keeps the corner marks, no back carries any (FT-081)',
      () {
        final (entries, resolved) = deck(17, dfcAt: 5);
        List<int> counts(CutMarks cutMarks) => planner
            .plan(
              entries: entries,
              resolved: resolved,
              images: images(resolved.values),
              settings: a3Duplex.copyWith(cutMarks: cutMarks),
            )
            .pages
            .map((p) => p.cutMarks.length)
            .toList();

        expect(counts(CutMarks.front), [49, 0], reason: 'aucun doublon');
        expect(counts(CutMarks.none), [8, 0]);
      },
    );

    test('AC-2 - A simplex page carries them too', () {
      final (entries, resolved) = deck(3);
      int marksOf(CutMarks cutMarks) => planner
          .plan(
            entries: entries,
            resolved: resolved,
            images: images(resolved.values),
            settings: a4Simplex.copyWith(cutMarks: cutMarks),
          )
          .pages
          .single
          .cutMarks
          .length;

      expect(marksOf(CutMarks.front), 16);
      expect(marksOf(CutMarks.none), 8);
    });

    test('AC-3 - The calibration sheet is one empty duplex sheet', () {
      final plan = planner.calibrationPlan(a3Duplex);

      expect(plan.grid, PrintPlanner.grid(PaperSize.a3, Bleed.mm1));
      expect(plan.pages, hasLength(2));
      expect(plan.duplexPageCount, 2);
      expect(plan.cardCount, 0);
      expect(plan.uniqueImageCount, 0, reason: 'aucune encre d’image');
      expect(plan.documents, hasLength(1), reason: 'une seule section');

      final front = plan.pages[0];
      final back = plan.pages[1];
      expect((front.side, front.label), (PageSide.front, null));
      expect((back.side, back.label), (PageSide.back, 'Verso'));
      for (final page in [front, back]) {
        expect(page.slots, hasLength(plan.grid.perPage));
        expect(page.slots.map((s) => s.imagePath), everyElement(isNull));
        expect(
          page.slots.map((s) => (s.column, s.row)).toSet(),
          hasLength(plan.grid.perPage),
          reason: 'une case de la grille par emplacement',
        );
      }

      // Recto : mêmes traits qu'un tirage réel ; verso : FT-081, seuls les
      // quatre repères d'angle, qui servent à mesurer le décalage.
      expect(front.cutMarks, hasLength(49));
      expect(back.cutMarks, hasLength(8));
      expect(back.cutMarks, PrintPlanner.registrationMarks(plan.grid));
      expect(front.cornerMarks, isNotEmpty);
      expect(back.cornerMarks, isEmpty);
    });

    test('AC-3 - It stays a duplex sheet even without duplex', () {
      final plan = planner.calibrationPlan(
        a4Simplex.copyWith(cutMarks: CutMarks.none),
      );

      expect(plan.pages.map((p) => p.side), [PageSide.front, PageSide.back]);
      expect(plan.pages.map((p) => p.cutMarks.length), [8, 8]);
      expect(PrintPlanner.calibrationFileName, 'proxyforge-calibrage.pdf');
    });
  });

  group('Bleed colour', () {
    test('AC-6 - Border colour comes from Scryfall, defaults to black', () {
      expect(ScryfallCardMapper.borderColorOf('white'), BorderColor.white);
      expect(ScryfallCardMapper.borderColorOf('black'), BorderColor.black);
      expect(ScryfallCardMapper.borderColorOf('silver'), BorderColor.silver);
      expect(ScryfallCardMapper.borderColorOf('gold'), BorderColor.gold);
      expect(ScryfallCardMapper.borderColorOf('borderless'), BorderColor.black);
      expect(ScryfallCardMapper.borderColorOf(null), BorderColor.black);
      expect(BorderColor.white.rgb, 0xFFFFFF);
    });

    test('AC-6 - Slots carry their card colour, the default back is black', () {
      final bolt = card('2ed-162', 'Bolt', border: BorderColor.white);
      final dfc = card('dfc-1', 'Dfc', dfc: true);
      final resolved = {bolt.key: bolt, dfc.key: dfc};

      final plan = planner.plan(
        entries: [entry(1, '2ed-162', 'Bolt'), entry(1, 'dfc-1', 'Dfc')],
        resolved: resolved,
        images: images(resolved.values),
        settings: a3Duplex,
      );

      final front = plan.pages[0];
      expect(slotAt(front, 0, 0).bleedColor, BorderColor.white);
      expect(slotAt(front, 1, 0).bleedColor, BorderColor.black);
      // A3 paysage 6 × 3, bord long : la charnière est le bord haut/bas,
      // miroir en lignes (FT-055). La feuille entière est retournée, pas
      // chacune de ses deux moitiés (FT-016).
      final back = plan.pages[1];
      expect(slotAt(back, 0, 2).imagePath, '/b.png');
      expect(slotAt(back, 0, 2).bleedColor, BorderColor.black);
      expect(slotAt(back, 1, 2).imagePath, '/c/dfc-1-back.png');
      expect(slotAt(back, 1, 2).bleedColor, BorderColor.black);
    });
  });

  group('Corner marks (FT-013)', () {
    const a4Simplex1 = PrintSettings(
      paper: PaperSize.a4,
      bleed: Bleed.mm1,
      duplex: Duplex.off,
      cutMarks: CutMarks.front,
    );

    test('AC-1 - Two short marks per card corner, along its edges, 2.5 mm', () {
      final (entries, resolved) = deck(4);

      final plan = planner.plan(
        entries: entries,
        resolved: resolved,
        images: images(resolved.values),
        settings: a4Simplex1,
      );

      // A4 1 mm : origine (7.5, 13.5) ; carte (0,0) = (8.5, 14.5)-(71.5, 102.5).
      final marks = plan.pages.single.cornerMarks;
      expect(marks, hasLength(32), reason: '4 × 8, rien de partagé à 1 mm');
      expect(
        marks,
        containsAll(const [
          // FT-052 : mêmes extrémités, plus la normale extérieure du bord.
          CutSegment(
            PointMm(8.5, 14.5),
            PointMm(11, 14.5),
            outward: PointMm(0, -1),
          ),
          CutSegment(
            PointMm(8.5, 14.5),
            PointMm(8.5, 17),
            outward: PointMm(-1, 0),
          ),
          CutSegment(
            PointMm(69, 14.5),
            PointMm(71.5, 14.5),
            outward: PointMm(0, -1),
          ),
          CutSegment(
            PointMm(71.5, 14.5),
            PointMm(71.5, 17),
            outward: PointMm(1, 0),
          ),
          CutSegment(
            PointMm(8.5, 100),
            PointMm(8.5, 102.5),
            outward: PointMm(-1, 0),
          ),
        ]),
      );
      expect(marks.toSet(), hasLength(32), reason: 'aucun doublon');

      // À 0 mm, les cartes contiguës partagent le trait de leur bord commun.
      final (entries3, resolved3) = deck(3);
      final flat = planner.plan(
        entries: entries3,
        resolved: resolved3,
        images: images(resolved3.values),
        settings: a4Simplex1.copyWith(bleed: Bleed.none),
      );
      expect(flat.pages.single.cornerMarks, hasLength(20));
    });

    test('AC-3 (FT-052) - Each corner mark carries its outward normal', () {
      final (entries, resolved) = deck(4);

      final plan = planner.plan(
        entries: entries,
        resolved: resolved,
        images: images(resolved.values),
        settings: a4Simplex1,
      );

      // Carte (0,0) = (8.5, 14.5)-(71.5, 102.5) : la normale sort de la carte.
      final marks = plan.pages.single.cornerMarks;
      expect(marks, hasLength(32), reason: 'géométrie inchangée');
      expect(
        marks,
        containsAll(const [
          // Bord haut → vers le haut ; bord bas → vers le bas.
          CutSegment(
            PointMm(8.5, 14.5),
            PointMm(11, 14.5),
            outward: PointMm(0, -1),
          ),
          CutSegment(
            PointMm(8.5, 102.5),
            PointMm(11, 102.5),
            outward: PointMm(0, 1),
          ),
          // Bord gauche → vers la gauche ; bord droit → vers la droite.
          CutSegment(
            PointMm(8.5, 14.5),
            PointMm(8.5, 17),
            outward: PointMm(-1, 0),
          ),
          CutSegment(
            PointMm(71.5, 14.5),
            PointMm(71.5, 17),
            outward: PointMm(1, 0),
          ),
        ]),
      );
      expect(
        marks.every((m) => m.outward != null),
        isTrue,
        reason: 'un trait de coin longe toujours un bord de carte',
      );
      expect(
        plan.pages.single.cutMarks.every((m) => m.outward == null),
        isTrue,
        reason: 'les traits de marge restent centrés sur leur ligne',
      );
    });

    test(
      'AC-2 - Corner marks follow the cut-marks setting, never on the back',
      () {
        final (entries, resolved) = deck(4);
        PrintPlan run(CutMarks cutMarks) => planner.plan(
          entries: entries,
          resolved: resolved,
          images: images(resolved.values),
          settings: a4Duplex.copyWith(cutMarks: cutMarks),
        );

        expect(run(CutMarks.front).pages.map((p) => p.cornerMarks.length), [
          32,
          0,
        ]);
        expect(
          run(CutMarks.none).pages.map((p) => p.cornerMarks),
          everyElement(isEmpty),
        );
      },
    );
  });

  group('Planches recto-verso minimales (FT-015)', () {
    final noBack = a4Duplex.copyWith(backImagePath: null);

    test('AC-1 - Back pages only where needed; counts', () {
      final (entries, resolved) = deck(10, dfcAt: 5);
      final plan = planner.plan(
        entries: entries,
        resolved: resolved,
        images: images(resolved.values),
        settings: noBack,
      );
      expect(plan.pages.map((p) => p.side), [
        PageSide.front,
        PageSide.back,
        PageSide.front,
      ]);
      expect(slotAt(plan.pages[0], 0, 0).imagePath, '/c/dfc-1.png');
      expect(
        plan.pages[1].slots.where((s) => s.imagePath != null),
        hasLength(1),
      );
      expect(slotAt(plan.pages[1], 2, 0).imagePath, '/c/dfc-1-back.png');
      expect(plan.pages[2].slots, hasLength(1));
      expect(plan.duplexPageCount, 2);
      expect(plan.cardCount, 10);

      final withBack = planner.plan(
        entries: entries,
        resolved: resolved,
        images: images(resolved.values),
        settings: a4Duplex,
      );
      expect(withBack.pages, hasLength(4));
      expect(withBack.duplexPageCount, 4);

      final (single, resolvedSingle) = deck(10);
      final none = planner.plan(
        entries: single,
        resolved: resolvedSingle,
        images: images(resolvedSingle.values),
        settings: noBack,
      );
      expect(none.pages.map((p) => p.side), everyElement(PageSide.front));
      expect(none.pages, hasLength(2));
      expect(none.duplexPageCount, 0);

      final off = planner.plan(
        entries: entries,
        resolved: resolved,
        images: images(resolved.values),
        settings: noBack.copyWith(duplex: Duplex.off),
      );
      expect(off.duplexPageCount, 0);
    });

    test(
      'AC-2 - Cards with a back are grouped first, others keep their order',
      () {
        final entries = <DeckEntry>[];
        final resolved = <CardKey, ResolvedCard>{};
        for (var i = 0; i < 20; i++) {
          final dfc = i == 3 || i == 12 || i == 19;
          final c = dfc
              ? card('dfc-$i', 'Dfc$i', dfc: true)
              : card('s-$i', 'S$i');
          entries.add(entry(1, c.key.value, c.name));
          resolved[c.key] = c;
        }
        final plan = planner.plan(
          entries: entries,
          resolved: resolved,
          images: images(resolved.values),
          settings: noBack,
        );

        expect(plan.pages.map((p) => p.side), [
          PageSide.front,
          PageSide.back,
          PageSide.front,
          PageSide.front,
        ]);
        final first = plan.pages[0].slots.map((s) => s.imagePath).toList();
        expect(first.sublist(0, 3), [
          '/c/dfc-3.png',
          '/c/dfc-12.png',
          '/c/dfc-19.png',
        ]);
        expect(first.sublist(3), [
          for (final i in [0, 1, 2, 4, 5, 6]) '/c/s-$i.png',
        ]);
        expect(
          plan.pages[1].slots.where((s) => s.imagePath != null),
          hasLength(3),
        );
        expect(plan.pages[2].slots, hasLength(9));
        expect(plan.pages[3].slots, hasLength(2));
        expect(plan.cardCount, 20);
        expect(plan.duplexPageCount, 2);
      },
    );

    test('AC-3 - Single-sided sheets carry the marks on their front', () {
      final (entries, resolved) = deck(10, dfcAt: 0);
      PrintPlan run(CutMarks m) => planner.plan(
        entries: entries,
        resolved: resolved,
        images: images(resolved.values),
        settings: noBack.copyWith(cutMarks: m),
      );

      // FT-081 : recto marqué, verso vierge, planche simple face marquée.
      final front = run(CutMarks.front);
      expect(front.pages[0].cutMarks.length, greaterThan(8));
      expect(front.pages[1].cutMarks, isEmpty, reason: 'verso');
      expect(front.pages[1].cornerMarks, isEmpty);
      expect(
        front.pages[2].cutMarks.length,
        greaterThan(8),
        reason: 'simple face',
      );
      expect(front.pages[2].cornerMarks, hasLength(8));

      final none = run(CutMarks.none);
      expect(none.pages.map((p) => p.cutMarks.length), [8, 0, 8]);
      expect(none.pages.map((p) => p.cornerMarks), everyElement(isEmpty));
    });
  });

  group('Jetons après les cartes (FT-021)', () {
    ResolvedCard extra(String key, String name, {bool dfc = false}) =>
        ResolvedCard(
          key: CardKey(key),
          name: name,
          faces: [face(FaceSide.front), if (dfc) face(FaceSide.back)],
          kind: CardKind.token,
        );

    test('AC-3 - Simplex: cards first, then extras, decklist order within', () {
      final treasure = extra('tafr-15', 'Treasure');
      final bolt = card('2ed-162', 'Bolt');
      final resolved = {treasure.key: treasure, bolt.key: bolt};
      final entries = [
        entry(1, 'tafr-15', 'Treasure'),
        entry(2, '2ed-162', 'Bolt'),
      ];

      final plan = planner.plan(
        entries: entries,
        resolved: resolved,
        images: images(resolved.values),
        settings: a4Simplex,
      );

      expect(plan.pages.single.slots.map((s) => s.imagePath), [
        '/c/2ed-162.png',
        '/c/2ed-162.png',
        '/c/tafr-15.png',
      ]);
      expect(plan.cardCount, 3);
    });

    test(
      'AC-3 - Duplex without back image: DFC cards, DFC extras, cards, extras',
      () {
        final ring = extra('tltr-H13', 'The Ring', dfc: true);
        final delver = card('isd-51', 'Delver', dfc: true);
        final bolt = card('2ed-162', 'Bolt');
        final treasure = extra('tafr-15', 'Treasure');
        final resolved = {
          ring.key: ring,
          delver.key: delver,
          bolt.key: bolt,
          treasure.key: treasure,
        };
        final entries = [
          entry(1, 'tltr-H13', 'The Ring'),
          entry(1, 'isd-51', 'Delver'),
          entry(1, '2ed-162', 'Bolt'),
          entry(1, 'tafr-15', 'Treasure'),
        ];

        final plan = planner.plan(
          entries: entries,
          resolved: resolved,
          images: images(resolved.values),
          settings: a4Duplex.copyWith(backImagePath: null),
        );

        final front = plan.pages.first;
        expect(front.side, PageSide.front);
        expect(front.slots.map((s) => s.imagePath), [
          '/c/isd-51.png',
          '/c/tltr-H13.png',
          '/c/2ed-162.png',
          '/c/tafr-15.png',
        ]);
        expect(plan.duplexPageCount, 2);
      },
    );
  });

  group('Jetons recto-verso (FT-023)', () {
    test('AC-5 - A pair prints the back token on the mirrored back slot', () {
      final bolt = card('2ed-162', 'Bolt');
      final treasure = ResolvedCard(
        key: const CardKey('tafr-15'),
        name: 'Treasure',
        faces: [face(FaceSide.front)],
        kind: CardKind.token,
      );
      final soldier = ResolvedCard(
        key: const CardKey('tmkc-3'),
        name: 'Soldier',
        faces: [face(FaceSide.front)],
        kind: CardKind.token,
        borderColor: BorderColor.white,
      );
      final resolved = {
        bolt.key: bolt,
        treasure.key: treasure,
        soldier.key: soldier,
      };
      final entries = [
        entry(1, '2ed-162', 'Bolt'),
        const DeckEntry(
          qty: 1,
          name: 'Treasure',
          setCode: 'tafr',
          number: '15',
          back: CardRef(name: 'Soldier', setCode: 'tmkc', number: '3'),
        ),
      ];

      final plan = planner.plan(
        entries: entries,
        resolved: resolved,
        images: images(resolved.values),
        settings: a4Duplex.copyWith(backImagePath: null),
      );

      expect(plan.cardCount, 2);
      expect(plan.duplexPageCount, 2);
      final front = plan.pages[0];
      final back = plan.pages[1];
      // FT-015 : l'exemplaire à dos passe en tête de planche.
      expect(front.slots.map((s) => s.imagePath), [
        '/c/tafr-15.png',
        '/c/2ed-162.png',
      ]);
      final mirrored = slotAt(back, 2, 0);
      expect(mirrored.imagePath, '/c/tmkc-3.png');
      expect(mirrored.bleedColor, BorderColor.white);
      expect(slotAt(back, 1, 0).imagePath, isNull, reason: 'Bolt has no back');
    });
  });

  group('Remplissage de la dernière feuille (FT-017)', () {
    test('AC-1 - PrintPlan.fill counts free slots on the last sheet', () {
      final noBack = a4Duplex.copyWith(backImagePath: null);
      final (entries, resolved) = deck(10, dfcAt: 0);
      final plan = planner.plan(
        entries: entries,
        resolved: resolved,
        images: images(resolved.values),
        settings: noBack,
      );
      expect(
        plan.fill,
        const SheetFill(
          cards: 10,
          perSheet: 9,
          sheets: 2,
          free: 8,
          paper: 'A4',
        ),
      );

      final (nine, resolvedNine) = deck(9);
      final full = planner.plan(
        entries: nine,
        resolved: resolvedNine,
        images: images(resolvedNine.values),
        settings: noBack,
      );
      expect(full.fill.free, 0);
      expect(full.fill.sheets, 1);
      expect(full.fill.complete, isTrue);

      final empty = planner.plan(
        entries: const [],
        resolved: const {},
        images: const {},
        settings: noBack,
      );
      expect(
        empty.fill,
        const SheetFill(cards: 0, perSheet: 9, sheets: 0, free: 0, paper: 'A4'),
      );
    });
  });

  group('FT-058 — disposition Presse', () {
    const pressA4 = PrintSettings(
      paper: PaperSize.a4,
      bleed: Bleed.mm1,
      duplex: Duplex.off,
      cutMarks: CutMarks.front,
      cutLayout: CutLayout.press,
    );

    test('AC-1 - Guillotine A4 1 mm stays 3 × 3 portrait', () {
      final g = PrintPlanner.grid(PaperSize.a4, Bleed.mm1);
      expect((g.columns, g.rows), (3, 3));
      expect(g.orientation, PageOrientation.portrait);
      expect(g.perPage, 9);
      expect(g.rowGap, 0);
    });

    test('AC-2 - Press A4 1 mm is 4 × 2 landscape with gutter', () {
      final g = PrintPlanner.grid(
        PaperSize.a4,
        Bleed.mm1,
        layout: CutLayout.press,
      );
      expect((g.pageWidth, g.pageHeight), (297.0, 210.0));
      expect(g.orientation, PageOrientation.landscape);
      expect((g.columns, g.rows), (4, 2));
      expect((g.originX, g.originY), (18.5, 4.0));
      expect(g.rowGap, 22);
      expect(g.tile(0, 0), const RectMm(18.5, 4, 65, 90));
      expect(g.card(0, 0), const RectMm(19.5, 5, 63, 88));
      expect(g.tile(0, 1), const RectMm(18.5, 116, 65, 90));
      expect(g.card(0, 1), const RectMm(19.5, 117, 63, 88));
    });

    test('AC-2 - Press grids for the other papers and bleeds', () {
      (double, double, double) box(PaperSize p, Bleed b) {
        final g = PrintPlanner.grid(p, b, layout: CutLayout.press);
        return (g.originX, g.originY, g.rowGap);
      }

      expect(box(PaperSize.a4, Bleed.none), (22.5, 4.0, 26.0));
      expect(box(PaperSize.a4, Bleed.mm2), (14.5, 4.0, 18.0));
      expect(box(PaperSize.a4, Bleed.mm3), (10.5, 4.0, 14.0));

      final a3 = PrintPlanner.grid(
        PaperSize.a3,
        Bleed.mm1,
        layout: CutLayout.press,
      );
      expect((a3.pageWidth, a3.pageHeight), (297.0, 420.0));
      expect(a3.orientation, PageOrientation.portrait);
      expect((a3.columns, a3.rows), (4, 4));
      expect(a3.split, SheetSplit.horizontal);
      expect((a3.blockColumns, a3.blockRows), (4, 2));
      expect(a3.perPage, 16);
      expect((a3.originX, a3.originY), (18.5, 4.0));
      expect(a3.rowGap, 22);
      expect(a3.tile(0, 2).y, 214);

      final letter = PrintPlanner.grid(
        PaperSize.letter,
        Bleed.mm1,
        layout: CutLayout.press,
      );
      expect((letter.pageWidth, letter.pageHeight), (279.4, 215.9));
      expect(letter.originX, closeTo(9.7, 1e-9));
      expect(letter.rowGap, closeTo(27.9, 1e-9));

      final letter3 = PrintPlanner.grid(
        PaperSize.letter,
        Bleed.mm3,
        layout: CutLayout.press,
      );
      expect(letter3.originX, closeTo(1.7, 1e-9));
      expect(letter3.rowGap, closeTo(19.9, 1e-9));

      final tabloid = PrintPlanner.grid(
        PaperSize.tabloid,
        Bleed.mm1,
        layout: CutLayout.press,
      );
      expect((tabloid.pageWidth, tabloid.pageHeight), (279.4, 431.8));
      expect(tabloid.split, SheetSplit.horizontal);
      expect(tabloid.perPage, 16);
    });

    // FT-059 : les traits aux cartes ne sont plus imposés en Presse, ils
    // suivent `cardMarks` ; `none` reproduit la feuille FT-058 d'origine.
    test('AC-3 - Press A4 1 mm has strip guides and no card corners', () {
      final (entries, resolved) = deck(1);
      final plan = planner.plan(
        entries: entries,
        resolved: resolved,
        images: images(resolved.values),
        settings: pressA4.copyWith(cardMarks: CardMarks.none),
      );
      expect(plan.pages.single.cornerMarks, isEmpty);
      final ys = [
        for (final m in plan.pages.single.cutMarks)
          if (m.from.y == m.to.y && m.from.x == 0 && m.to.x == 297) m.from.y,
      ]..sort();
      expect(ys, [103.0, 107.0]);
      expect(plan.pages.single.cutMarks.where((m) => m.dashed), isEmpty);
    });

    test('AC-3 - Press A4 3 mm collapses both guides', () {
      final (entries, resolved) = deck(1);
      final plan = planner.plan(
        entries: entries,
        resolved: resolved,
        images: images(resolved.values),
        settings: pressA4.copyWith(bleed: Bleed.mm3),
      );
      final ys = [
        for (final m in plan.pages.single.cutMarks)
          if (m.from.y == m.to.y && m.from.x == 0 && m.to.x == 297) m.from.y,
      ];
      expect(ys, [105.0]);
    });

    test('AC-3 - Press A3 midline is dashed', () {
      final marks = planner
          .calibrationPlan(
            const PrintSettings(
              paper: PaperSize.a3,
              bleed: Bleed.mm1,
              cutLayout: CutLayout.press,
            ),
          )
          .pages
          .first
          .cutMarks;
      final mid = marks.singleWhere(
        (m) =>
            m.from == const PointMm(0, 210) && m.to == const PointMm(297, 210),
      );
      expect(mid.dashed, isTrue);
      final guides = [
        for (final m in marks)
          if (m.from.y == m.to.y && m.from.x == 0 && m.to.x == 297 && !m.dashed)
            m.from.y,
      ]..sort();
      expect(guides, [103.0, 107.0, 313.0, 317.0]);
    });

    test('AC-3 - CutMarks.none keeps only registration marks', () {
      final (entries, resolved) = deck(1);
      final plan = planner.plan(
        entries: entries,
        resolved: resolved,
        images: images(resolved.values),
        settings: pressA4.copyWith(cutMarks: CutMarks.none),
      );
      expect(plan.pages.single.cutMarks, hasLength(8));
      expect(plan.pages.single.cornerMarks, isEmpty);
    });

    test('AC-3 - Calibration sheet follows the press grid', () {
      final plan = planner.calibrationPlan(pressA4);
      expect(
        plan.grid,
        PrintPlanner.grid(PaperSize.a4, Bleed.mm1, layout: CutLayout.press),
      );
      final ys = [
        for (final m in plan.pages.first.cutMarks)
          if (m.from.y == m.to.y && m.from.x == 0 && m.to.x == 297) m.from.y,
      ]..sort();
      expect(ys, [103.0, 107.0]);
    });

    test('AC-5 - Press A4 long edge mirrors to the other strip', () {
      final (entries, resolved) = deck(1, dfcAt: 0);
      final plan = planner.plan(
        entries: entries,
        resolved: resolved,
        images: images(resolved.values),
        settings: pressA4.copyWith(duplex: Duplex.longEdge),
      );
      expect(plan.grid.orientation, PageOrientation.landscape);
      final back = slotAt(plan.pages[1], 0, 1);
      expect(back.imagePath, '/c/dfc-1-back.png');
      expect(back.upsideDown, isTrue);
    });

    test('AC-5 - Press A4 short edge mirrors in the same strip', () {
      final (entries, resolved) = deck(1, dfcAt: 0);
      final plan = planner.plan(
        entries: entries,
        resolved: resolved,
        images: images(resolved.values),
        settings: pressA4.copyWith(duplex: Duplex.shortEdge),
      );
      final back = slotAt(plan.pages[1], 3, 0);
      expect(back.imagePath, '/c/dfc-1-back.png');
      expect(back.upsideDown, isFalse);
    });

    test('AC-5 - Press A3 long edge mirrors columns', () {
      final (entries, resolved) = deck(1, dfcAt: 0);
      final plan = planner.plan(
        entries: entries,
        resolved: resolved,
        images: images(resolved.values),
        settings: pressA4.copyWith(
          paper: PaperSize.a3,
          duplex: Duplex.longEdge,
        ),
      );
      expect(plan.grid.orientation, PageOrientation.portrait);
      expect(slotAt(plan.pages[1], 3, 0).imagePath, '/c/dfc-1-back.png');
    });

    test('AC-5 - Press A3 short edge mirrors to the far strip', () {
      final (entries, resolved) = deck(1, dfcAt: 0);
      final plan = planner.plan(
        entries: entries,
        resolved: resolved,
        images: images(resolved.values),
        settings: pressA4.copyWith(
          paper: PaperSize.a3,
          duplex: Duplex.shortEdge,
        ),
      );
      expect(slotAt(plan.pages[1], 0, 3).imagePath, '/c/dfc-1-back.png');
      expect(slotAt(plan.pages[1], 0, 3).upsideDown, isTrue);
    });
  });

  group('FT-059 — traits aux cartes arrondis', () {
    const a4Rounded = PrintSettings(
      paper: PaperSize.a4,
      bleed: Bleed.mm1,
      duplex: Duplex.off,
      cutMarks: CutMarks.front,
      cardMarks: CardMarks.rounded,
    );

    Matcher arc(double cx, double cy, CardCorner corner) => isA<CornerArc>()
        .having((a) => a.center.x, 'center.x', closeTo(cx, 1e-9))
        .having((a) => a.center.y, 'center.y', closeTo(cy, 1e-9))
        .having((a) => a.radius, 'radius', 2.7)
        .having((a) => a.corner, 'corner', corner);

    Matcher tail(double x1, double y1, double x2, double y2, PointMm outward) =>
        isA<CutSegment>()
            .having((m) => m.from.x, 'from.x', closeTo(x1, 1e-9))
            .having((m) => m.from.y, 'from.y', closeTo(y1, 1e-9))
            .having((m) => m.to.x, 'to.x', closeTo(x2, 1e-9))
            .having((m) => m.to.y, 'to.y', closeTo(y2, 1e-9))
            .having((m) => m.outward, 'outward', outward);

    PrintPlan run(PrintSettings settings, {int cards = 1}) {
      final (entries, resolved) = deck(cards);
      return planner.plan(
        entries: entries,
        resolved: resolved,
        images: images(resolved.values),
        settings: settings,
      );
    }

    test('AC-1 - Straight by default, no arcs', () {
      expect(const PrintSettings().cardMarks, CardMarks.straight);
      final page = run(a4Rounded.copyWith(cardMarks: CardMarks.straight))
          .pages
          .single;
      expect(page.cornerMarks, hasLength(8));
      expect(page.cornerArcs, isEmpty);
    });

    test('AC-2 - Rounded marks follow the card corner, with tails', () {
      // Carte (0, 0) = (8.5, 14.5)-(71.5, 102.5).
      final page = run(a4Rounded).pages.single;
      expect(page.cornerArcs, hasLength(4));
      expect(
        page.cornerArcs,
        containsAll([
          arc(11.2, 17.2, CardCorner.topLeft),
          arc(68.8, 17.2, CardCorner.topRight),
          arc(68.8, 99.8, CardCorner.bottomRight),
          arc(11.2, 99.8, CardCorner.bottomLeft),
        ]),
      );
      expect(page.cornerMarks, hasLength(8));
      expect(
        page.cornerMarks,
        containsAll([
          tail(8.5, 17.2, 8.5, 18.7, const PointMm(-1, 0)),
          tail(11.2, 14.5, 12.7, 14.5, const PointMm(0, -1)),
          tail(71.5, 99.8, 71.5, 98.3, const PointMm(1, 0)),
          tail(68.8, 102.5, 67.3, 102.5, const PointMm(0, 1)),
        ]),
      );
      expect(
        page.cornerMarks.where(
          (m) => (m.from.x - m.to.x).abs() + (m.from.y - m.to.y).abs() > 1.6,
        ),
        isEmpty,
        reason: 'aucun trait droit FT-013 de 2,5 mm',
      );
    });

    test('AC-2 - Contiguous cards at 0 mm: distinct arcs, shared tails', () {
      final page = run(
        a4Rounded.copyWith(bleed: Bleed.none),
        cards: 3,
      ).pages.single;
      expect(page.cornerArcs, hasLength(12));
      expect(page.cornerMarks, hasLength(20), reason: '24 − 4 partagées');
    });

    test('AC-4 - Press follows the card marks setting', () {
      const press = PrintSettings(
        paper: PaperSize.a4,
        bleed: Bleed.mm1,
        duplex: Duplex.off,
        cutMarks: CutMarks.front,
        cutLayout: CutLayout.press,
      );
      List<double> guides(PrintPage p) => [
        for (final m in p.cutMarks)
          if (m.from.y == m.to.y && m.from.x == 0 && m.to.x == 297) m.from.y,
      ]..sort();

      final straight = run(press).pages.single;
      expect(straight.cornerMarks, hasLength(8));
      expect(straight.cornerArcs, isEmpty);
      expect(guides(straight), [103.0, 107.0]);

      final rounded = run(press.copyWith(cardMarks: CardMarks.rounded))
          .pages
          .single;
      expect(rounded.cornerArcs, hasLength(4));
      expect(guides(rounded), [103.0, 107.0]);

      final none = run(press.copyWith(cardMarks: CardMarks.none)).pages.single;
      expect(none.cornerMarks, isEmpty);
      expect(none.cornerArcs, isEmpty);
    });

    test('AC-4 - CutMarks decides the faces, none wins', () {
      final none = run(a4Rounded.copyWith(cutMarks: CutMarks.none));
      expect(none.pages.single.cornerArcs, isEmpty);
      expect(none.pages.single.cornerMarks, isEmpty);

      final duplex = run(
        a4Rounded.copyWith(duplex: Duplex.longEdge, backImagePath: '/b.png'),
      );
      // FT-081 : les arcs vont au recto, jamais au verso.
      expect(duplex.pages[0].cornerArcs, hasLength(4));
      expect(duplex.pages[1].cornerArcs, isEmpty);
    });

    test('AC-4 - Calibration sheet follows cardMarks', () {
      // FT-081 : au verso de la planche, seuls les repères d'angle.
      final plan = planner.calibrationPlan(a4Rounded);
      expect(plan.pages.map((p) => p.cornerArcs.length), [36, 0]);
      final none = planner.calibrationPlan(
        a4Rounded.copyWith(cardMarks: CardMarks.none),
      );
      expect(none.pages.map((p) => p.cornerMarks), everyElement(isEmpty));
    });
  });
}
