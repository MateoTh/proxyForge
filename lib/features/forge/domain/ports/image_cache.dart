import '../models/cached_image.dart';
import '../models/card_face.dart';
import '../models/deck_entry.dart';

/// Port : étape 3 du pipeline — image d'une face, depuis le cache disque
/// permanent ou téléchargée. Lève un `ScryfallError` en cas d'échec.
abstract interface class ImageCache {
  Future<CachedImage> fetch(CardKey key, CardFace face);
}
