import 'models/deck_entry.dart';
import 'models/resolved_card.dart';

/// Quantité totale par clé résolue, dans l'ordre de première apparition :
/// deux lignes `Bolt` (3 + 1) donnent 4 exemplaires consécutifs. Règle
/// partagée par le ZIP (FT-006) et la mise en page (FT-010).
Map<CardKey, int> mergedQuantities(
  List<DeckEntry> entries,
  Map<CardKey, ResolvedCard> resolved,
) {
  final quantities = <CardKey, int>{};
  for (final e in entries) {
    if (!resolved.containsKey(e.key)) continue;
    quantities.update(e.key, (q) => q + e.qty, ifAbsent: () => e.qty);
  }
  return quantities;
}
