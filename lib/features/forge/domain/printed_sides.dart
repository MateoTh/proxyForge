import 'deck_copies.dart';
import 'models/card_face.dart';
import 'models/deck_entry.dart';
import 'models/print_settings.dart';
import 'models/resolved_card.dart';

/// L'exception de chaque carte au réglage « Cartes à deux côtés » (FT-139),
/// par clé d'impression. Elle vaut pour la carte entière, tous arts
/// confondus : la première ligne qui la porte décide. Les jetons et les
/// paires n'en ont pas. Une clé absente suit le réglage du deck.
Map<CardKey, TwoSidedPrint> sidesExceptions(
  List<DeckEntry> entries,
  Map<CardKey, ResolvedCard> resolved,
) {
  final lines = [
    for (final e in entries)
      if (e.section == DeckSection.main && e.back == null)
        if (resolved[e.key] case final card? when !card.kind.isExtra)
          (e, card.identity ?? e.key.value),
  ];
  final byCard = <String, TwoSidedPrint>{};
  for (final (e, id) in lines) {
    if (e.sides case final sides?) byCard.putIfAbsent(id, () => sides);
  }
  return {for (final (e, id) in lines) e.key: ?byCard[id]};
}

/// Les faces que le tirage imprime (FT-139, Q7) : les autres ne sont ni
/// téléchargées ni agrandies. Même table que le plan d'impression (FT-132,
/// Q3) : l'exception de la carte, sinon le réglage [twoSided].
Set<(CardKey, FaceSide)> printedFaces(
  List<DeckEntry> entries,
  Map<CardKey, ResolvedCard> resolved,
  TwoSidedPrint twoSided,
) {
  final exceptions = sidesExceptions(entries, resolved);
  final out = <(CardKey, FaceSide)>{};
  for (final spec in mergedCopies(entries, resolved)) {
    if (spec.back case final back?) {
      // FT-023 : deux jetons dos à dos, chacun par son recto.
      out
        ..add((spec.front, FaceSide.front))
        ..add((back, FaceSide.front));
      continue;
    }
    final twoFaces = resolved[spec.front]!.faces.any(
      (f) => f.side == FaceSide.back,
    );
    final sides = twoFaces
        ? exceptions[spec.front] ?? twoSided
        : TwoSidedPrint.front;
    if (sides != TwoSidedPrint.back) out.add((spec.front, FaceSide.front));
    if (sides != TwoSidedPrint.front) out.add((spec.front, FaceSide.back));
  }
  return out;
}
