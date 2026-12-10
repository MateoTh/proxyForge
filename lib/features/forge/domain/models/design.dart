import 'package:equatable/equatable.dart';

import '../game/game_id.dart';

/// Dimensions d'une image en pixels.
class ImageSize extends Equatable {
  const ImageSize(this.width, this.height);

  final int width;
  final int height;

  @override
  List<Object?> get props => [width, height];

  @override
  String toString() => '$width × $height';
}

/// Rectangle de cadrage dans l'image source, en pixels (FT-077).
class CropRect extends Equatable {
  const CropRect({
    required this.left,
    required this.top,
    required this.width,
    required this.height,
  });

  final int left;
  final int top;
  final int width;
  final int height;

  @override
  List<Object?> get props => [left, top, width, height];
}

/// Un design de « Mes designs » (FT-077) : image perso d'une carte, rattachée
/// à son `oracle_id` (toutes impressions, toutes langues). [name] est le lien
/// avec la decklist (`[perso: <nom>]`) ; [id] nomme les fichiers et change
/// quand l'image est remplacée.
class Design extends Equatable {
  const Design({
    required this.id,
    required this.name,
    required this.identity,
    required this.cardName,
    required this.createdAt,
    required this.frontPath,
    required this.size,
    this.backPath,
    this.game = GameId.magic,
  });

  final String id;
  final String name;

  /// Identité de la carte dans son jeu (EN-006) : toutes impressions et
  /// toutes langues confondues ; pour Magic, l'`oracle_id` Scryfall.
  final String identity;

  /// Jeu de la carte (EN-006) ; Magic pour tout design d'avant EN-006.
  final GameId game;

  /// Nom de la carte, pour l'affichage (bibliothèque, messages).
  final String cardName;
  final DateTime createdAt;

  /// Image cadrée du recto (63:88), chemin absolu.
  final String frontPath;

  /// Verso perso d'une carte double face ; `null` : la 2ᵉ face Scryfall.
  final String? backPath;

  /// Dimensions du recto cadré.
  final ImageSize size;

  Design renamed(String name) => Design(
    id: id,
    name: name,
    identity: identity,
    cardName: cardName,
    createdAt: createdAt,
    frontPath: frontPath,
    backPath: backPath,
    size: size,
    game: game,
  );

  /// Mêmes nom et carte, nouvelles images (« Remplacer l'image »).
  Design withImages({
    required String id,
    required String frontPath,
    required String? backPath,
    required ImageSize size,
  }) => Design(
    id: id,
    name: name,
    identity: identity,
    cardName: cardName,
    createdAt: createdAt,
    frontPath: frontPath,
    backPath: backPath,
    size: size,
    game: game,
  );

  @override
  List<Object?> get props => [
    id,
    name,
    identity,
    cardName,
    createdAt,
    frontPath,
    backPath,
    size,
    game,
  ];
}
