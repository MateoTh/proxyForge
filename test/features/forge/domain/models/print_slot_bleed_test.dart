import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/domain/game/card_format.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/models/resolved_card.dart';
import 'package:proxyforge/features/forge/domain/print_planner.dart';
import 'package:proxyforge/features/forge/domain/silhouette_layout.dart';

/// FT-131 AC-4 et AC-7 : la part de fond perdu d'un emplacement (fond perdu
/// / largeur de la carte) vient de sa géométrie, pour toutes les
/// dispositions et tous les formats ; plus aucune couleur sur l'emplacement.
void main() {
  CardFace face(FaceSide side) =>
      CardFace(side: side, imageUrl: Uri.parse('https://c/${side.name}.png'));

  PrintPlan planOf(PrintSettings settings, {CardFormat? format}) {
    final cards = [
      for (var i = 0; i < 10; i++)
        ResolvedCard(
          key: CardKey('s-$i'),
          name: 'S$i',
          faces: [face(FaceSide.front), if (i == 0) face(FaceSide.back)],
        ),
    ];
    return PrintPlanner(format: format ?? CardFormat.magic).plan(
      entries: [
        for (final c in cards)
          DeckEntry(
            qty: 1,
            name: c.name,
            setCode: 's',
            number: c.key.value.substring(2),
          ),
      ],
      resolved: {for (final c in cards) c.key: c},
      images: {
        for (final c in cards)
          for (final f in c.faces) (c.key, f.side): '/c/${c.key.value}.png',
      },
      settings: settings,
    );
  }

  Iterable<PrintSlot> slots(PrintPlan plan) =>
      plan.pages.expand((p) => p.slots);

  test('Massicot à 3 mm : 3 / 63 sur chaque emplacement', () {
    final plan = planOf(
      const PrintSettings(
        paper: PaperSize.a4,
        bleed: Bleed.mm3,
        duplex: Duplex.longEdge,
        backImagePath: '/b.png',
      ),
    );
    expect(slots(plan), isNotEmpty);
    for (final s in slots(plan)) {
      expect(s.bleed, closeTo(3 / 63, 1e-9));
    }
    // Une seule valeur pour tout le plan : une image PDF par fichier.
    expect(slots(plan).map((s) => s.bleed).toSet(), hasLength(1));
  });

  test('Sans fond perdu : 0', () {
    final plan = planOf(
      const PrintSettings(paper: PaperSize.a4, bleed: Bleed.none),
    );
    for (final s in slots(plan)) {
      expect(s.bleed, 0);
      expect(s.tile, s.card);
    }
  });

  test('Presse à 2 mm : 2 / 63', () {
    final plan = planOf(
      const PrintSettings(
        paper: PaperSize.a4,
        bleed: Bleed.mm2,
        cutLayout: CutLayout.press,
      ),
    );
    for (final s in slots(plan)) {
      expect(s.bleed, closeTo(2 / 63, 1e-9));
    }
  });

  test('Silhouette : 0,625 mm quel que soit le réglage', () {
    final plan = planOf(
      const PrintSettings(
        paper: PaperSize.a4,
        bleed: Bleed.mm3,
        cutLayout: CutLayout.silhouette,
      ),
    );
    for (final s in slots(plan)) {
      expect(s.bleed, closeTo(SilhouetteLayout.bleed / 63, 1e-9));
    }
  });

  test('Yu-Gi-Oh! (59 mm) à 3 mm : 3 / 59', () {
    final plan = planOf(
      const PrintSettings(paper: PaperSize.a4, bleed: Bleed.mm3),
      format: CardFormat.yugioh,
    );
    for (final s in slots(plan)) {
      expect(s.bleed, closeTo(3 / 59, 1e-9));
    }
  });
}
