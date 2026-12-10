/// Dernière version publiée (FT-115). Renvoie le tag tel que publié
/// (`v0.1.3`) ou `null` quand il n'y en a pas de lisible : hors ligne, délai
/// dépassé, limite atteinte, réponse inattendue. Ne lève jamais.
abstract interface class ReleaseSource {
  Future<String?> latestTag();
}
