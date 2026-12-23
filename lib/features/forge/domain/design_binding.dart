import 'package:equatable/equatable.dart';

import 'design_library.dart';
import 'models/card_face.dart';
import 'models/deck_entry.dart';
import 'models/design.dart';
import 'models/resolved_card.dart';

/// Une ligne `[perso: <nom>]` sans image : le nom n'est pas (ou plus) dans
/// Mes designs, ou désigne une autre carte (FT-077).
class MissingDesign extends Equatable {
  const MissingDesign({
    required this.name,
    required this.cardName,
    required this.code,
  });

  final String name;
  final String cardName;

  /// Impression Scryfall utilisée à la place (`2X2 117`).
  final String code;

  @override
  List<Object?> get props => [name, cardName, code];
}

class DesignBinding extends Equatable {
  const DesignBinding({
    required this.entries,
    required this.resolved,
    required this.missing,
  });

  /// Les lignes, celles liées à un design re-clées `perso-<id>`.
  final List<DeckEntry> entries;

  /// Les cartes résolues, plus une carte `perso-<id>` par design utilisé.
  final Map<CardKey, ResolvedCard> resolved;
  final List<MissingDesign> missing;

  @override
  List<Object?> get props => [entries, resolved, missing];
}

/// Lie les lignes `[perso: <nom>]` aux designs de [library] (FT-077), après
/// la résolution : la carte `perso-<id>` reprend la carte Scryfall de la
/// ligne avec les images du design (recto, et verso perso s'il existe ;
/// sinon la 2ᵉ face Scryfall reste), sans zone d'illustration (pas de
/// mélange FT-063). Un nom inconnu ou d'une autre carte : la ligne garde
/// Scryfall et l'image est signalée manquante. Une ligne introuvable reste
/// introuvable. FT-113 : les jetons (section Jetons) et le dos d'une paire
/// se lient de la même façon.
DesignBinding bindDesigns(
  List<DeckEntry> entries,
  Map<CardKey, ResolvedCard> resolved,
  DesignLibrary library,
) {
  final out = <DeckEntry>[];
  final cards = Map.of(resolved);
  final missing = <MissingDesign>[];

  /// Le design [name] de la carte [card], ou `null` (image manquante notée).
  Design? lookup(String name, ResolvedCard card, String? set, String? num) {
    final design = library.byName(name);
    if (design != null && design.identity == card.identity) return design;
    final m = MissingDesign(
      name: name,
      cardName: card.name,
      code:
          '${(card.set ?? set ?? '').toUpperCase()} ${card.number ?? num ?? ''}'
              .trim(),
    );
    if (!missing.contains(m)) missing.add(m);
    return null;
  }

  for (final e in entries) {
    var entry = e;
    final name = e.design;
    final card = resolved[e.key];
    if (name != null && card != null) {
      if (lookup(name, card, e.setCode, e.number) case final design?) {
        entry = DeckEntry(
          qty: e.qty,
          name: e.name,
          setCode: e.setCode ?? card.set,
          number: e.number ?? card.number,
          section: e.section,
          back: e.back,
          design: design.name,
          designId: design.id,
          sides: e.sides,
          lang: e.lang,
          // FT-138 : couverts par le design, mais toujours écrits.
          mpc: e.mpc,
          mpcBack: e.mpcBack,
        );
        cards.putIfAbsent(entry.key, () => designCard(card, design));
      }
    }
    // FT-113 : le dos d'une paire porte son propre design.
    final back = entry.back;
    final backName = back?.design;
    final backCard = back == null ? null : resolved[back.key];
    if (back != null && backName != null && backCard != null) {
      if (lookup(backName, backCard, back.setCode, back.number)
          case final design?) {
        final bound = CardRef(
          name: back.name,
          setCode: back.setCode ?? backCard.set,
          number: back.number ?? backCard.number,
          design: design.name,
          designId: design.id,
        );
        entry = entry.withBack(bound);
        cards.putIfAbsent(bound.key, () => designCard(backCard, design));
      }
    }
    out.add(entry);
  }
  return DesignBinding(entries: out, resolved: cards, missing: missing);
}

/// La carte Scryfall [card] habillée du design [design].
ResolvedCard designCard(ResolvedCard card, Design design) {
  final back = design.backPath;
  return ResolvedCard(
    key: CardKey('perso-${design.id}'),
    name: card.name,
    faces: [
      for (final face in card.faces)
        switch (face.side) {
          FaceSide.front => CardFace(
            side: FaceSide.front,
            imageUrl: Uri.file(design.frontPath),
          ),
          FaceSide.back when back != null => CardFace(
            side: FaceSide.back,
            imageUrl: Uri.file(back),
          ),
          FaceSide.back => face,
        },
    ],
    identity: card.identity,
    thumbnailUrl: Uri.file(design.frontPath),
    backThumbnailUrl: back != null ? Uri.file(back) : card.backThumbnailUrl,
    set: card.set,
    number: card.number,
    kind: card.kind,
    parts: card.parts,
    details: card.details,
  );
}
