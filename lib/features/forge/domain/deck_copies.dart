import 'package:equatable/equatable.dart';

import 'models/card_face.dart';
import 'models/deck_entry.dart';
import 'models/print_settings.dart';
import 'models/resolved_card.dart';

/// L'exception de la ligne [entry] au réglage « Cartes à deux côtés »
/// (FT-139, Q8), pour ses seuls exemplaires. `null` : le réglage du deck,
/// toujours pour une carte à une face, un jeton ou une paire.
TwoSidedPrint? sidesOf(DeckEntry entry, ResolvedCard? card) =>
    card != null &&
        entry.section == DeckSection.main &&
        entry.back == null &&
        !card.kind.isExtra &&
        card.faces.any((f) => f.side == FaceSide.back)
    ? entry.sides
    : null;

/// Exemplaires physiques identiques : un recto, un dos optionnel (jeton
/// imprimé au verso, FT-023), des côtés à imprimer (FT-139 ; `null` : le
/// réglage du deck) et une quantité.
class CopySpec extends Equatable {
  const CopySpec({
    required this.front,
    required this.back,
    required this.qty,
    this.sides,
  });

  final CardKey front;
  final CardKey? back;
  final int qty;
  final TwoSidedPrint? sides;

  @override
  List<Object?> get props => [front, back, qty, sides];
}

/// Exemplaires à produire, fusionnés par `(recto, dos, côtés)` dans
/// l'ordre de première apparition (FT-006). Un recto non résolu est
/// ignoré ; un dos non résolu (introuvable) laisse l'exemplaire simple face.
List<CopySpec> mergedCopies(
  List<DeckEntry> entries,
  Map<CardKey, ResolvedCard> resolved,
) {
  final index = <(CardKey, CardKey?, TwoSidedPrint?), int>{};
  final out = <CopySpec>[];
  for (final e in entries) {
    if (!resolved.containsKey(e.key)) continue;
    final backKey = e.backKey;
    final back = backKey != null && resolved.containsKey(backKey)
        ? backKey
        : null;
    final sides = sidesOf(e, resolved[e.key]);
    final group = (e.key, back, sides);
    final i = index[group];
    if (i == null) {
      index[group] = out.length;
      out.add(CopySpec(front: e.key, back: back, qty: e.qty, sides: sides));
    } else {
      out[i] = CopySpec(
        front: e.key,
        back: back,
        qty: out[i].qty + e.qty,
        sides: sides,
      );
    }
  }
  return out;
}
