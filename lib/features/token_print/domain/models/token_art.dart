import 'package:equatable/equatable.dart';

/// Une illustration de jeton candidate à l'impression thermique (une face
/// d'un résultat `/cards/search`).
class TokenArt extends Equatable {
  const TokenArt({
    required this.name,
    required this.typeLine,
    required this.set,
    required this.number,
    required this.artCropUrl,
    this.power,
    this.toughness,
    this.artist,
    this.oracleText,
  });

  final String name;

  /// Ligne de type Scryfall telle quelle (`Token Creature — Goblin`).
  final String typeLine;
  final String set;
  final String number;

  /// Cadrage de l'illustration seule (`image_uris.art_crop`).
  final Uri artCropUrl;
  final String? power;
  final String? toughness;
  final String? artist;

  /// Texte de règles (`oracle_text`), `null` si vide.
  final String? oracleText;

  bool get hasPowerToughness => power != null && toughness != null;

  /// Identité dans une série (FT-071) : impression + face.
  String get key => '$set-$number-$name';

  @override
  List<Object?> get props => [
    name,
    typeLine,
    set,
    number,
    artCropUrl,
    power,
    toughness,
    artist,
    oracleText,
  ];
}
