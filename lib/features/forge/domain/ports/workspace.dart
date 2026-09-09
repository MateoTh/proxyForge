/// Dossier de travail d'un run : `raw/` (entrée du moteur) et `upscaled/`
/// (sortie). Toujours `dispose()` à la fin, succès ou non.
abstract interface class Workspace {
  String get rawDir;

  String get upscaledDir;

  /// Copie [sourcePath] dans `raw/` sous [name].
  Future<void> copyIn(String sourcePath, String name);

  /// Chemin attendu du fichier upscalé pour [name].
  String upscaledPath(String name);

  Future<bool> exists(String path);

  Future<void> dispose();
}

abstract interface class WorkspaceFactory {
  Future<Workspace> create();
}
