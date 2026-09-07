import 'models/card_face.dart';
import 'models/deck_entry.dart';

/// Nom du fichier cache d'une face : `<clé>[-back].png`, espaces → `_`
/// (règle du script, suffixe de face explicite). Indexé par **clé**, pas par
/// nom : deux impressions homonymes ont deux fichiers.
String cacheFileName(CardKey key, FaceSide side) {
  final base = key.value.replaceAll(' ', '_');
  final suffix = side == FaceSide.back ? '-back' : '';
  return '$base$suffix.png';
}
