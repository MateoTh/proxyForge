/// Port : feuille de partage du système (EN-001, mobile). Les PDF produits et
/// la decklist réécrite passent par là ; sur desktop le port n'est pas câblé
/// (Finder / Explorateur via `FileRevealer`).
abstract interface class Sharer {
  /// Un run peut produire deux fichiers (FT-054) : ils partent ensemble.
  Future<void> shareFiles(List<String> paths);

  Future<void> shareText(String text);
}
