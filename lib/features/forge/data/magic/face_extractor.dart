import '../../domain/models/card_face.dart';

/// Étape 3 du pipeline : objet carte Scryfall (JSON décodé) → faces
/// imprimables.
///
/// C'est `layout` qui décide, **pas** la présence de `card_faces` : les
/// splits / adventures / flips ont deux `card_faces` mais une seule image
/// physique. Se tromper ici produit des doublons à l'impression.
class FaceExtractor {
  const FaceExtractor();

  /// Layouts dont chaque `card_face` est une image physique distincte.
  static const Set<String> _twoSided = {
    'transform',
    'modal_dfc',
    'double_faced_token',
    'reversible_card',
  };

  /// Chaque `card_face` est-elle une image physique (FT-084 : titres et
  /// verso de la vue grande carte) ?
  static bool isTwoSided(Map<String, Object?> card) =>
      card['card_faces'] is List && _twoSided.contains(card['layout']);

  List<CardFace> extract(Map<String, Object?> card) {
    final faces = card['card_faces'];

    if (faces is List && isTwoSided(card)) {
      final out = <CardFace>[];
      for (var i = 0; i < faces.length; i++) {
        final face = faces[i];
        if (face is! Map) continue;
        final url = _imageUrl(face['image_uris']);
        if (url != null) {
          out.add(
            CardFace(
              side: i == 0 ? FaceSide.front : FaceSide.back,
              imageUrl: url,
            ),
          );
        }
      }
      if (out.isNotEmpty) return out;
    }

    final url = _imageUrl(card['image_uris']);
    if (url == null) return const [];
    return [CardFace(side: FaceSide.front, imageUrl: url)];
  }

  /// `png` prioritaire, repli `large`, sinon rien.
  Uri? _imageUrl(Object? imageUris) {
    if (imageUris is! Map) return null;
    final raw = imageUris['png'] ?? imageUris['large'];
    if (raw is! String) return null;
    return Uri.parse(raw);
  }
}
