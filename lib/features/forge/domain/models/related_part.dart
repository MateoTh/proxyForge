import 'package:equatable/equatable.dart';

/// Nature d'une carte résolue (FT-020). Tout ce qui n'est pas `card` vient
/// d'une extension de jetons Scryfall (`set_type: token`) ou d'un `layout`
/// de jeton, et s'imprime **après** les cartes.
enum CardKind {
  card,

  /// Jeton strict : `Token Artifact — Treasure`, `Token Creature — Soldier`…
  token,

  /// Emblème de planeswalker, The Ring (`Emblem // Card`).
  emblem,

  /// Donjon (`layout: normal`, `type_line: Dungeon`).
  dungeon,

  /// Carte d'aide sans texte de jeu (`type_line: Card`, checklists).
  helper;

  bool get isExtra => this != card;
}

/// Une entrée d'`all_parts` : carte liée à celle résolue (jeton créé,
/// emblème, donjon, autre moitié d'une fusion, la carte elle-même…).
class RelatedPart extends Equatable {
  const RelatedPart({
    required this.id,
    required this.name,
    required this.typeLine,
    required this.component,
  });

  /// Identifiant Scryfall de la carte liée (`/cards/:id`).
  final String id;
  final String name;

  /// `type_line` de la carte liée ; `''` si absent.
  final String typeLine;

  /// `token`, `combo_piece`, `meld_part`, `meld_result`.
  final String component;

  @override
  List<Object?> get props => [id, name, typeLine, component];
}
