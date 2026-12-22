import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/design_binding.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/design.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/models/related_part.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';

import 'print_planner_test.dart'
    show a4Duplex, a4Simplex, card, deck, entry, face, images, planner;

/// FT-132 R4 (AC-17) : « Cartes à deux côtés », table de Q3. Deck : la DFC
/// `dfc-1` puis une carte simple `s-1`.
void main() {
  PrintPlan run(PrintSettings settings) {
    final (entries, resolved) = deck(2, dfcAt: 0);
    return planner.plan(
      entries: entries,
      resolved: resolved,
      images: images(resolved.values),
      settings: settings,
    );
  }

  List<String?> paths(PrintPage page) =>
      page.slots.map((s) => s.imagePath).toList();

  const dfcFront = '/c/dfc-1.png';
  const dfcBack = '/c/dfc-1-back.png';
  const single = '/c/s-1.png';

  group('FT-132 AC-17 — avec recto-verso', () {
    test('« Les deux » : avant au recto, arrière au verso (aujourd’hui)', () {
      final plan = run(a4Duplex);
      expect(plan.cardCount, 2);
      expect(paths(plan.pages[0]), [dfcFront, single]);
      expect(paths(plan.pages[1]), containsAll([dfcBack, '/b.png']));
    });

    test('« Avant » : face avant, le dos choisi au verso', () {
      final plan = run(a4Duplex.copyWith(twoSided: TwoSidedPrint.front));
      expect(plan.cardCount, 2);
      expect(paths(plan.pages[0]), [dfcFront, single]);
      expect(paths(plan.pages[1]), everyElement('/b.png'));
    });

    test('« Arrière » : face arrière au recto, le dos choisi au verso', () {
      final plan = run(a4Duplex.copyWith(twoSided: TwoSidedPrint.back));
      expect(paths(plan.pages[0]), [dfcBack, single]);
      expect(paths(plan.pages[1]), everyElement('/b.png'));
    });

    test('sans dos choisi : rien au verso, planche en simple face', () {
      final plan = run(
        a4Duplex.copyWith(backImagePath: null, twoSided: TwoSidedPrint.front),
      );
      expect(plan.duplexPageCount, 0);
      expect(plan.pages, hasLength(1));
      expect(paths(plan.pages.single), [dfcFront, single]);
    });
  });

  group('FT-132 AC-17 — sans recto-verso', () {
    test('« Les deux » : les deux faces côte à côte (aujourd’hui)', () {
      final plan = run(a4Simplex);
      expect(paths(plan.pages.single), [dfcFront, dfcBack, single]);
      expect(plan.cardCount, 2, reason: 'exemplaires physiques (Q3.3)');
    });

    test('« Avant » : la face avant seule, un emplacement', () {
      final plan = run(a4Simplex.copyWith(twoSided: TwoSidedPrint.front));
      expect(paths(plan.pages.single), [dfcFront, single]);
    });

    test('« Arrière » : la face arrière seule, un emplacement', () {
      final plan = run(a4Simplex.copyWith(twoSided: TwoSidedPrint.back));
      expect(paths(plan.pages.single), [dfcBack, single]);
    });
  });

  test('un design perso à verso suit la même table (Q3.1)', () {
    final dfc = card('dfc-1', 'Dfc', dfc: true);
    final perso = designCard(
      dfc,
      Design(
        id: 'd1',
        name: 'Mon design',
        identity: 'dfc',
        cardName: 'Dfc',
        createdAt: DateTime(2026, 12, 21),
        frontPath: '/designs/d1.png',
        backPath: '/designs/d1-back.png',
        size: const ImageSize(745, 1040),
      ),
    );
    final resolved = {perso.key: perso};
    final entries = [
      DeckEntry(qty: 1, name: 'Dfc', setCode: 'perso', number: 'd1'),
    ];
    List<String?> run(TwoSidedPrint value) => paths(
      planner
          .plan(
            entries: entries,
            resolved: resolved,
            images: images(resolved.values),
            settings: a4Simplex.copyWith(twoSided: value),
          )
          .pages
          .single,
    );
    expect(run(TwoSidedPrint.both), [
      '/c/perso-d1.png',
      '/c/perso-d1-back.png',
    ]);
    expect(run(TwoSidedPrint.front), ['/c/perso-d1.png']);
    expect(run(TwoSidedPrint.back), ['/c/perso-d1-back.png']);
  });

  test('les paires de jetons de « // Jetons » ne changent pas (Q3.1)', () {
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
    );
    final bolt = card('2ed-162', 'Bolt');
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
    for (final value in TwoSidedPrint.values) {
      final simplex = planner.plan(
        entries: entries,
        resolved: resolved,
        images: images(resolved.values),
        settings: a4Simplex.copyWith(twoSided: value),
      );
      expect(paths(simplex.pages.single), [
        '/c/2ed-162.png',
        '/c/tafr-15.png',
        '/c/tmkc-3.png',
      ], reason: '$value');
    }
  });
}
