import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/models/related_part.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/printed_sides.dart';

import 'print_planner_test.dart' show a4Duplex, a4Simplex, face, planner;

/// FT-139 AC-4 / AC-5 : l'exception d'une carte passe avant le réglage du
/// deck (table de Q3 de FT-132). Deck : Valki (`khm-114`), puis Delver
/// (`isd-51`), deux cartes à deux côtés.
ResolvedCard _dfc(String key, String oracle, {CardKind kind = CardKind.card}) =>
    ResolvedCard(
      key: CardKey(key),
      name: oracle,
      faces: [face(FaceSide.front), face(FaceSide.back)],
      identity: oracle,
      kind: kind,
    );

ResolvedCard _single(String key) => ResolvedCard(
  key: CardKey(key),
  name: key,
  faces: [face(FaceSide.front)],
  identity: key,
);

DeckEntry _entry(
  String key, {
  int qty = 1,
  TwoSidedPrint? sides,
  DeckSection section = DeckSection.main,
}) {
  final parts = key.split('-');
  return DeckEntry(
    qty: qty,
    name: key,
    setCode: parts[0],
    number: parts[1],
    sides: sides,
    section: section,
  );
}

const _valki = '/c/khm-114.png';
const _tibalt = '/c/khm-114-back.png';
const _delver = '/c/isd-51.png';
const _insect = '/c/isd-51-back.png';

void main() {
  final cards = [_dfc('khm-114', 'OV'), _dfc('isd-51', 'OD')];

  PrintPlan plan(
    PrintSettings settings,
    TwoSidedPrint? valki, {
    List<DeckEntry>? entries,
    List<ResolvedCard>? resolved,
    bool onlyPrinted = false,
  }) {
    final deck = entries ?? [_entry('khm-114', sides: valki), _entry('isd-51')];
    final byKey = {for (final c in resolved ?? cards) c.key: c};
    final printed = printedFaces(deck, byKey, settings.twoSided);
    return planner.plan(
      entries: deck,
      resolved: byKey,
      images: {
        for (final c in byKey.values)
          for (final f in c.faces)
            if (!onlyPrinted || printed.contains((c.key, f.side)))
              (c.key, f.side):
                  '/c/${c.key.value}'
                  '${f.side == FaceSide.back ? '-back' : ''}.png',
      },
      settings: settings,
    );
  }

  List<String?> paths(PrintPage page) =>
      page.slots.map((s) => s.imagePath).toList();

  group('FT-139 AC-4 — avec recto-verso', () {
    test('Scenario: exception « Avant », deck « Les deux »', () {
      final p = plan(a4Duplex, TwoSidedPrint.front);
      expect(paths(p.pages[0]), [_valki, _delver]);
      expect(paths(p.pages[1]), unorderedEquals(['/b.png', _insect]));
    });

    test('« Arrière »: the back face on the front, the chosen back behind', () {
      final p = plan(a4Duplex, TwoSidedPrint.back);
      expect(paths(p.pages[0]), [_tibalt, _delver]);
      expect(paths(p.pages[1]), unorderedEquals(['/b.png', _insect]));
    });

    test('« Les deux », deck « Avant »', () {
      final p = plan(
        a4Duplex.copyWith(twoSided: TwoSidedPrint.front),
        TwoSidedPrint.both,
      );
      expect(paths(p.pages[0]), [_valki, _delver]);
      expect(paths(p.pages[1]), unorderedEquals([_tibalt, '/b.png']));
    });
  });

  group('FT-139 AC-4 — sans recto-verso', () {
    test('« Avant » or « Arrière »: one slot', () {
      expect(paths(plan(a4Simplex, TwoSidedPrint.front).pages.single), [
        _valki,
        _delver,
        _insect,
      ]);
      expect(paths(plan(a4Simplex, TwoSidedPrint.back).pages.single), [
        _tibalt,
        _delver,
        _insect,
      ]);
    });

    test('Scenario: exception « Les deux », deck « Avant »', () {
      final p = plan(
        a4Simplex.copyWith(twoSided: TwoSidedPrint.front),
        TwoSidedPrint.both,
      );
      expect(paths(p.pages.single), [_valki, _tibalt, _delver]);
    });
  });

  test('FT-139 AC-4 — without an exception, the plan of the setting', () {
    for (final settings in [a4Duplex, a4Simplex]) {
      for (final v in TwoSidedPrint.values) {
        final s = settings.copyWith(twoSided: v);
        expect(
          plan(s, null).pages.map(paths),
          plan(
            s,
            null,
            entries: [
              _entry('khm-114', sides: v),
              _entry('isd-51', sides: v),
            ],
          ).pages.map(paths),
        );
      }
    }
  });

  test('FT-139 — each line for its own copies (Q8)', () {
    final p = plan(
      a4Simplex,
      null,
      entries: [
        _entry('khm-114'),
        _entry('khm-286', sides: TwoSidedPrint.back),
        _entry('khm-114', sides: TwoSidedPrint.front),
      ],
      resolved: [_dfc('khm-114', 'OV'), _dfc('khm-286', 'OV')],
    );
    expect(paths(p.pages.single), [
      _valki,
      _tibalt,
      '/c/khm-286-back.png',
      _valki,
    ]);
  });

  test('FT-139 — a two-sided token follows the setting', () {
    final p = plan(
      a4Simplex,
      null,
      entries: [_entry('tmom-14', sides: TwoSidedPrint.front)],
      resolved: [_dfc('tmom-14', 'OT', kind: CardKind.token)],
    );
    expect(p.pages.single.slots, hasLength(2));
  });

  test('FT-139 AC-5 — the table of Q6', () {
    final deck = [for (var i = 0; i < 15; i++) _single('s-$i'), ...cards];
    SheetFill fill(PrintSettings s, TwoSidedPrint? valki) => plan(
      s,
      null,
      entries: [
        _entry('khm-114', qty: 2, sides: valki),
        _entry('isd-51'),
        for (var i = 0; i < 15; i++) _entry('s-$i'),
      ],
      resolved: deck,
    ).fill;
    void check(
      PrintSettings s,
      TwoSidedPrint? v, {
      required int sheets,
      required int free,
    }) {
      final f = fill(s, v);
      expect((f.cards, f.sheets, f.free), (18, sheets, free), reason: '$v');
    }

    final duplex = a4Duplex.copyWith(backImagePath: null);
    check(duplex, null, sheets: 2, free: 0);
    check(duplex, TwoSidedPrint.front, sheets: 2, free: 0);
    check(a4Simplex, null, sheets: 3, free: 6);
    check(a4Simplex, TwoSidedPrint.front, sheets: 3, free: 8);
    check(a4Simplex, TwoSidedPrint.back, sheets: 3, free: 8);
    final front = a4Simplex.copyWith(twoSided: TwoSidedPrint.front);
    check(front, null, sheets: 2, free: 0);
    check(front, TwoSidedPrint.both, sheets: 3, free: 7);
  });

  group('FT-139 AC-7 — les faces imprimées', () {
    test('printedFaces follows the exception, then the setting', () {
      Set<(CardKey, FaceSide)> of(TwoSidedPrint deck, TwoSidedPrint? valki) =>
          printedFaces(
            [_entry('khm-114', sides: valki), _entry('isd-51')],
            {for (final c in cards) c.key: c},
            deck,
          );
      const v = CardKey('khm-114');
      const d = CardKey('isd-51');
      expect(of(TwoSidedPrint.both, TwoSidedPrint.back), {
        (v, FaceSide.back),
        (d, FaceSide.front),
        (d, FaceSide.back),
      });
      expect(of(TwoSidedPrint.front, TwoSidedPrint.both), {
        (v, FaceSide.front),
        (v, FaceSide.back),
        (d, FaceSide.front),
      });
    });

    test('the plan does not need the other face', () {
      for (final settings in [a4Duplex, a4Simplex]) {
        for (final deck in TwoSidedPrint.values) {
          for (final valki in [null, ...TwoSidedPrint.values]) {
            final s = settings.copyWith(twoSided: deck);
            expect(
              plan(s, valki, onlyPrinted: true).pages.map(paths),
              plan(s, valki).pages.map(paths),
              reason: '$deck, $valki',
            );
          }
        }
      }
    });
  });
}
