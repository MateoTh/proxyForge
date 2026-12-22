import '../release_info.dart';

/// Dernière version publiée (FT-115), avec ses fichiers (FT-135). `null`
/// quand il n'y en a pas de lisible : hors ligne, délai dépassé, limite
/// atteinte, réponse inattendue. Ne lève jamais.
abstract interface class ReleaseSource {
  Future<PublishedRelease?> latest();
}
