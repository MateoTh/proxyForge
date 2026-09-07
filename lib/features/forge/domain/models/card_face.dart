import 'package:equatable/equatable.dart';

/// Recto / verso. Le suffixe de nom du verso (` (back)` par défaut) est un
/// réglage, pas une propriété de la face : brief § « Point non résolu ».
enum FaceSide { front, back }

/// Une face imprimable d'une carte, avec l'URL de son image Scryfall.
class CardFace extends Equatable {
  const CardFace({required this.side, required this.imageUrl});

  final FaceSide side;
  final Uri imageUrl;

  @override
  List<Object?> get props => [side, imageUrl];
}
