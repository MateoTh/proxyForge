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
/// introuvable.
DesignBinding bindDesigns(
  List<DeckEntry> entries,
  Map<CardKey, ResolvedCard> resolved,
  DesignLibrary library,
) {
  final out = <DeckEntry>[];
  final cards = Map.of(resolved);
  final missing = <MissingDesign>[];
  for (final e in entries) {
    final name = e.design;
    final card = resolved[e.key];
    if (name == null || card == null || e.section != DeckSection.main) {
      out.add(e);
      continue;
    }
    final design = library.byName(name);
    if (design == null || design.oracleId != card.oracleId) {
      final m = MissingDesign(
        name: name,
        cardName: card.name,
        code:
            '${(card.set ?? e.setCode ?? '').toUpperCase()} '
                    '${card.number ?? e.number ?? ''}'
                .trim(),
      );
      if (!missing.contains(m)) missing.add(m);
      out.add(e);
      continue;
    }
    final bound = DeckEntry(
      qty: e.qty,
      name: e.name,
      setCode: e.setCode ?? card.set,
      number: e.number ?? card.number,
      section: e.section,
      back: e.back,
      design: design.name,
      designId: design.id,
    );
    out.add(bound);
    cards.putIfAbsent(bound.key, () => designCard(card, design));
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
    oracleId: card.oracleId,
    thumbnailUrl: Uri.file(design.frontPath),
    backThumbnailUrl: back != null ? Uri.file(back) : card.backThumbnailUrl,
    set: card.set,
    number: card.number,
    borderColor: card.borderColor,
    kind: card.kind,
    parts: card.parts,
    details: card.details,
  );
}
