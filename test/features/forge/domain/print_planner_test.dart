import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/border_color.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/print_planner.dart';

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
    final c = i == dfcAt ? card('dfc-1', 'Dfc', dfc: true) : card('s-$i', 'S$i');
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
  cutMarks: CutMarks.back,
  backImagePath: '/b.png',
);

const a4Simplex = PrintSettings(
  paper: PaperSize.a4,
  bleed: Bleed.none,
  duplex: Duplex.off,
  cutMarks: CutMarks.back,
);

void main() {
  group('PrintPlanner.grid', () {
    test('AC-1 - A3 with 1 mm bleed matches the Proxxied sheet', () {
      final g = PrintPlanner.grid(PaperSize.a3, Bleed.mm1);

      expect(g.orientation, PageOrientation.portrait);
      expect((g.pageWidth, g.pageHeight), (297.0, 420.0));
      expect((g.columns, g.rows), (4, 4));
      expect(g.perPage, 16);
      expect((g.tileWidth, g.tileHeight), (65.0, 90.0));
      expect((g.originX, g.originY), (18.5, 30.0));
      expect([for (var c = 0; c < 4; c++) g.tile(c, 0).x], [
        18.5,
        83.5,
        148.5,
        213.5,
      ]);
    });

    test('AC-1 - Orientation picks the larger grid, portrait on ties', () {
      (int, int, PageOrientation) shape(PaperSize p, Bleed b) {
        final g = PrintPlanner.grid(p, b);
        return (g.columns, g.rows, g.orientation);
      }

      const portrait = PageOrientation.portrait;
      const landscape = PageOrientation.landscape;
      expect(shape(PaperSize.a4, Bleed.none), (3, 3, portrait));
      expect(shape(PaperSize.a4, Bleed.mm3), (4, 2, landscape));
      expect(shape(PaperSize.a3, Bleed.mm3), (4, 4, portrait));
      expect(shape(PaperSize.letter, Bleed.mm1), (3, 3, portrait));
      expect(shape(PaperSize.letter, Bleed.mm2), (4, 2, landscape));
      expect(shape(PaperSize.letter, Bleed.mm3), (3, 2, portrait));
      expect(shape(PaperSize.tabloid, Bleed.none), (4, 4, portrait));
      expect(shape(PaperSize.tabloid, Bleed.mm3), (3, 4, portrait));

      final a4 = PrintPlanner.grid(PaperSize.a4, Bleed.none);
      expect((a4.originX, a4.originY), (10.5, 16.5));
      final wide = PrintPlanner.grid(PaperSize.a4, Bleed.mm3);
      expect((wide.pageWidth, wide.pageHeight), (297.0, 210.0));
      expect(wide.perPage, 8);
    });

    test('AC-2 - The card is the tile inset by the bleed', () {
      final g = PrintPlanner.grid(PaperSize.a3, Bleed.mm1);
      expect(g.tile(1, 0), const RectMm(83.5, 30, 65, 90));
      expect(g.card(1, 0), const RectMm(84.5, 31, 63, 88));

      final flat = PrintPlanner.grid(PaperSize.a4, Bleed.none);
      expect(flat.tile(0, 0), flat.card(0, 0));
    });
  });

  group('PrintPlanner.plan — simplex', () {
    test('AC-3 - Faces fill the page in decklist order', () {
      final bolt = card('2ed-162', 'Lightning Bolt');
      final dfc = card('neo-123', 'Dfc', dfc: true);
      final ring = card('c21-263', 'Sol Ring');
      final resolved = {for (final c in [bolt, dfc, ring]) c.key: c};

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

    test('AC-3 - Quantities merge per key; a card without image is skipped', () {
      final bolt = card('2ed-162', 'Lightning Bolt');
      final ring = card('c21-263', 'Sol Ring');
      final ghost = card('x-1', 'Ghost');
      final resolved = {for (final c in [bolt, ring, ghost]) c.key: c};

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
    });
  });

  group('PrintPlanner.plan — duplex', () {
    test(
      'AC-4 - Long-edge back page mirrors columns and carries the default back',
      () {
        final (entries, resolved) = deck(17, dfcAt: 5);

        final plan = planner.plan(
          entries: entries,
          resolved: resolved,
          images: images(resolved.values),
          settings: a3Duplex,
        );

        expect(plan.pages.map((p) => p.side), [
          PageSide.front,
          PageSide.back,
          PageSide.front,
          PageSide.back,
        ]);
        expect(plan.pages.map((p) => p.label), [null, 'Verso', null, 'Verso']);

        final front = plan.pages[0];
        expect(slotAt(front, 1, 1).imagePath, '/c/dfc-1.png');
        final back = plan.pages[1];
        expect(back.slots, hasLength(16));
        expect(slotAt(back, 2, 1).imagePath, '/c/dfc-1-back.png');
        expect(
          back.slots.where((s) => s.imagePath == '/b.png'),
          hasLength(15),
        );

        final lastBack = plan.pages[3];
        expect(lastBack.slots, hasLength(1));
        expect(lastBack.slots.single.imagePath, '/b.png');
        expect((lastBack.slots.single.column, lastBack.slots.single.row), (
          3,
          0,
        ));
        expect(plan.cardCount, 17);
      },
    );

    test('AC-4 - Without a back image the back slots are empty but the page exists', () {
      final (entries, resolved) = deck(17, dfcAt: 5);

      final plan = planner.plan(
        entries: entries,
        resolved: resolved,
        images: images(resolved.values),
        settings: a3Duplex.copyWith(backImagePath: null),
      );

      final back = plan.pages[1];
      expect(back.slots, hasLength(16));
      expect(back.slots.where((s) => s.imagePath == null), hasLength(15));
      expect(slotAt(back, 2, 1).imagePath, '/c/dfc-1-back.png');
      expect(plan.pages[3].slots.single.imagePath, isNull);
    });

    test('AC-4 - Short edge mirrors rows; landscape long edge mirrors rows', () {
      final (entries, resolved) = deck(17, dfcAt: 5);

      final short = planner.plan(
        entries: entries,
        resolved: resolved,
        images: images(resolved.values),
        settings: a3Duplex.copyWith(duplex: Duplex.shortEdge),
      );
      expect(slotAt(short.pages[1], 1, 2).imagePath, '/c/dfc-1-back.png');

      final (entries2, resolved2) = deck(3, dfcAt: 0);
      final landscape = planner.plan(
        entries: entries2,
        resolved: resolved2,
        images: images(resolved2.values),
        settings: a3Duplex.copyWith(paper: PaperSize.a4, bleed: Bleed.mm3),
      );
      expect(landscape.grid.orientation, PageOrientation.landscape);
      expect(slotAt(landscape.pages[0], 0, 0).imagePath, '/c/dfc-1.png');
      expect(slotAt(landscape.pages[1], 0, 1).imagePath, '/c/dfc-1-back.png');
    });
  });

  group('Cut marks', () {
    test('AC-5 - Back-only marks in the margins at the card edges', () {
      final (entries, resolved) = deck(17, dfcAt: 5);

      final plan = planner.plan(
        entries: entries,
        resolved: resolved,
        images: images(resolved.values),
        settings: a3Duplex,
      );

      expect(plan.pages[0].cutMarks, isEmpty);
      final marks = plan.pages[1].cutMarks;
      expect(marks, hasLength(32));

      final verticals = marks.where(vertical).toList();
      expect(verticals, hasLength(16));
      expect(verticals.map((s) => s.from.x).toSet(), {
        19.5,
        82.5,
        84.5,
        147.5,
        149.5,
        212.5,
        214.5,
        277.5,
      });
      for (final s in verticals) {
        expect(
          (s.from.y, s.to.y),
          anyOf((0.0, 31.0), (389.0, 420.0)),
          reason: 'vertical marks stay in the top and bottom margins',
        );
      }

      final horizontals = marks.where((s) => !vertical(s)).toList();
      expect(horizontals, hasLength(16));
      expect(horizontals.map((s) => s.from.y).toSet(), {
        31.0,
        119.0,
        121.0,
        209.0,
        211.0,
        299.0,
        301.0,
        389.0,
      });
      for (final s in horizontals) {
        expect(
          (s.from.x, s.to.x),
          anyOf((0.0, 19.5), (277.5, 297.0)),
          reason: 'horizontal marks stay in the left and right margins',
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
      final ys = marks.where((s) => !vertical(s)).map((s) => s.from.y).toSet().toList()
        ..sort();
      expect(ys, [16.5, 104.5, 192.5, 280.5]);
      expect(marks, hasLength(16));
    });

    test('AC-5 - both marks every page, none marks nothing', () {
      final (entries, resolved) = deck(17, dfcAt: 5);
      PrintPlan run(CutMarks cutMarks) => planner.plan(
        entries: entries,
        resolved: resolved,
        images: images(resolved.values),
        settings: a3Duplex.copyWith(cutMarks: cutMarks),
      );

      expect(run(CutMarks.both).pages.map((p) => p.cutMarks.length), [
        32,
        32,
        32,
        32,
      ]);
      expect(
        run(CutMarks.none).pages.map((p) => p.cutMarks),
        everyElement(isEmpty),
      );
    });
  });

  group('Bleed colour', () {
    test('AC-6 - Border colour comes from Scryfall, defaults to black', () {
      expect(BorderColor.fromScryfall('white'), BorderColor.white);
      expect(BorderColor.fromScryfall('black'), BorderColor.black);
      expect(BorderColor.fromScryfall('silver'), BorderColor.silver);
      expect(BorderColor.fromScryfall('gold'), BorderColor.gold);
      expect(BorderColor.fromScryfall('borderless'), BorderColor.black);
      expect(BorderColor.fromScryfall(null), BorderColor.black);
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
      final back = plan.pages[1];
      expect(slotAt(back, 3, 0).imagePath, '/b.png');
      expect(slotAt(back, 3, 0).bleedColor, BorderColor.black);
      expect(slotAt(back, 2, 0).imagePath, '/c/dfc-1-back.png');
    });
  });
}
