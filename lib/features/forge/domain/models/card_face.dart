import 'package:equatable/equatable.dart';

/// Recto / verso. Le suffixe de nom du verso (` (back)` par défaut) est un
/// réglage, pas une propriété de la face : brief § « Point non résolu ».
enum FaceSide { front, back }

/// Une face imprimable d'une carte, avec l'URL de son image Scryfall.
class CardFace extends Equatable {
  const CardFace({required this.side, required this.imageUrl, this.source});

  /// [source] d'une image Gatherer (FT-082).
  static const String gatherer = 'gatherer';

  final FaceSide side;
  final Uri imageUrl;

  /// Origine de l'image hors Scryfall (FT-082), `null` pour Scryfall. Elle
  /// entre dans la clé des caches (`<clé>@<source>`) : une image d'une autre
  /// source ne reprend ni le brut, ni l'upscale, ni le mélange d'avant.
  final String? source;

  @override
  List<Object?> get props => [side, imageUrl, source];
}
