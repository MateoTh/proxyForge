// FT-131 : les huit cartes d'essai de Matéo (2026-12-21) et la planche A4 à
// 3 mm qui les porte, partagées par les bancs (sans dart:io ni Flutter).
import 'package:proxyforge/features/forge/domain/models/print_plan.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/print_planner.dart';

/// Fichier (sans extension) et libellé, `border_color` Scryfall compris.
const List<(String, String)> cards = [
  ('sld-2665', 'Dark Ritual (SLD) 2665 — borderless'),
  ('sld-820', 'Arcane Signet (SLD) 820 — borderless'),
  ('slz-42', 'Go for the Throat (SLZ) 42 — black'),
  ('afr-353~fr@gatherer', 'Evolving Wilds (AFR) 353 — black'),
  ('fdn-439', 'Llanowar Elves (FDN) 439 — white'),
  ('ecl-400', 'Bloom Tender (ECL) 400 — white'),
  ('unh-3', 'Bosom Buddy (UNH) 3 — silver'),
  ('sum-274', 'Sol Ring (SUM) 274 — white (témoin)'),
];

/// Une page A4 à 3 mm (4 × 2 paysage) remplie avec [paths], dans l'ordre.
PrintPlan sheet(List<String> paths) {
  final g = PrintPlanner.grid(PaperSize.a4, Bleed.mm3);
  final slots = <PrintSlot>[];
  var i = 0;
  for (var r = 0; r < g.rows; r++) {
    for (var c = 0; c < g.columns; c++) {
      slots.add(
        PrintSlot(
          column: c,
          row: r,
          tile: g.tile(c, r),
          card: g.card(c, r),
          imagePath: paths[i++ % paths.length],
        ),
      );
    }
  }
  return PrintPlan(
    grid: g,
    pages: [PrintPage(side: PageSide.front, slots: slots, cutMarks: const [])],
    cardCount: slots.length,
  );
}
