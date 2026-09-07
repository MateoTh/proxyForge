/// Port : lecture minimale du système de fichiers, juste ce que la détection
/// d'Upscayl a besoin de savoir.
abstract interface class FileProbe {
  /// Vrai pour un fichier **ou** un dossier existant.
  Future<bool> exists(String path);

  /// Noms (sans chemin) des **fichiers** d'un dossier, non récursif ;
  /// `[]` si le dossier n'existe pas.
  Future<List<String>> listFiles(String dir);
}
