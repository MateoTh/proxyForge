/// Ouvre un lien dans le navigateur par défaut (FT-115, « Télécharger »).
abstract interface class UrlOpener {
  Future<void> open(String url);
}
