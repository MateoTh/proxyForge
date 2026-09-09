import 'package:equatable/equatable.dart';

import 'models/deck_entry.dart';
import 'models/resolved_card.dart';

/// Exemplaires physiques identiques : un recto, un dos optionnel (jeton
/// imprimé au verso, FT-023) et une quantité.
class CopySpec extends Equatable {
  const CopySpec({required this.front, required this.back, required this.qty});

  final CardKey front;
  final CardKey? back;
  final int qty;

  @override
  List<Object?> get props => [front, back, qty];
}

/// Exemplaires à produire, fusionnés par `(recto, dos)` dans l'ordre de
/// première apparition (règle du ZIP, FT-006). Un recto non résolu est
/// ignoré ; un dos non résolu (introuvable) laisse l'exemplaire simple face.
List<CopySpec> mergedCopies(
  List<DeckEntry> entries,
  Map<CardKey, ResolvedCard> resolved,
) {
  final index = <(CardKey, CardKey?), int>{};
  final out = <CopySpec>[];
  for (final e in entries) {
    if (!resolved.containsKey(e.key)) continue;
    final backKey = e.backKey;
    final back = backKey != null && resolved.containsKey(backKey)
        ? backKey
        : null;
    final group = (e.key, back);
    final i = index[group];
    if (i == null) {
      index[group] = out.length;
      out.add(CopySpec(front: e.key, back: back, qty: e.qty));
    } else {
      out[i] = CopySpec(front: e.key, back: back, qty: out[i].qty + e.qty);
    }
  }
  return out;
}
