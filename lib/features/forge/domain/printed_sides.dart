import 'deck_copies.dart';
import 'models/card_face.dart';
import 'models/deck_entry.dart';
import 'models/print_settings.dart';
import 'models/resolved_card.dart';

/// Les faces que le tirage imprime (FT-139, Q7) : les autres ne sont ni
/// téléchargées ni agrandies. Même table que le plan d'impression (FT-132,
/// Q3) : l'exception de la ligne, sinon le réglage [twoSided].
Set<(CardKey, FaceSide)> printedFaces(
  List<DeckEntry> entries,
  Map<CardKey, ResolvedCard> resolved,
  TwoSidedPrint twoSided,
) {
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
    final sides = twoFaces ? spec.sides ?? twoSided : TwoSidedPrint.front;
    if (sides != TwoSidedPrint.back) out.add((spec.front, FaceSide.front));
    if (sides != TwoSidedPrint.front) out.add((spec.front, FaceSide.back));
  }
  return out;
}
