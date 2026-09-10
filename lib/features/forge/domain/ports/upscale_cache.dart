import '../models/card_face.dart';
import '../models/deck_entry.dart';
import '../models/forge_settings.dart';

/// Port : cache persistant des images upscalées (FT-018), indexé par version
/// de moteur (FT-035), carte, face, modèle et facteur — un autre moteur,
/// modèle ou facteur est une autre image.
abstract interface class UpscaleCache {
  /// Chemin de l'image en cache, ou `null` si absente (autre version de moteur
  /// incluse).
  Future<String?> lookup(
    CardKey key,
    FaceSide side, {
    required String engine,
    required String model,
    required Scale scale,
  });

  /// Dépose la sortie d'`upscayl-bin` [sourcePath] dans le cache ; rend le
  /// chemin du fichier en cache.
  Future<String> store(
    CardKey key,
    FaceSide side, {
    required String engine,
    required String model,
    required Scale scale,
    required String sourcePath,
  });
}
