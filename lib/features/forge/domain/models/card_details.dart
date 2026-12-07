import 'package:equatable/equatable.dart';

import 'card_face.dart';

/// Détails d'une impression montrés par la vue grande carte (FT-084) :
/// noms et artistes de face, édition, année, effets de cadre.
class CardDetails extends Equatable {
  const CardDetails({
    this.faceNames = const [],
    this.faceArtists = const [],
    this.artist,
    this.setName,
    this.releaseYear,
    this.frameEffects = const [],
    this.promo = false,
    this.borderColor,
  });

  /// Un nom par image : `[nom entier]` pour une carte à une image (split,
  /// adventure… gardent « A // B »), `[recto, verso]` pour une double face.
  final List<String> faceNames;

  /// Artiste de chaque face d'une double face (`card_faces[i].artist`).
  final List<String?> faceArtists;

  /// Artiste de la racine.
  final String? artist;

  /// `set_name` Scryfall, `null` s'il manque.
  final String? setName;

  /// Année de `released_at`, `null` si la date manque.
  final int? releaseYear;
  final List<String> frameEffects;
  final bool promo;

  /// `border_color` Scryfall (`borderless` → « Sans bordure »).
  final String? borderColor;

  /// Nom de la face [side], sinon [fallback].
  String titleOf(FaceSide side, {required String fallback}) {
    final i = side == FaceSide.front ? 0 : 1;
    return i < faceNames.length ? faceNames[i] : fallback;
  }

  /// Artiste de la face [side], sinon celui de la racine.
  String? artistOf(FaceSide side) {
    final i = side == FaceSide.front ? 0 : 1;
    return (i < faceArtists.length ? faceArtists[i] : null) ?? artist;
  }

  @override
  List<Object?> get props => [
    faceNames,
    faceArtists,
    artist,
    setName,
    releaseYear,
    frameEffects,
    promo,
    borderColor,
  ];
}
