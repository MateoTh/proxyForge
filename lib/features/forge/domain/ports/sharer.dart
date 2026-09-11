/// Port : feuille de partage du système (EN-001, mobile). Le PDF produit et
/// la decklist réécrite passent par là ; sur desktop le port n'est pas
/// câblé (Finder / Explorateur via `FileRevealer`).
abstract interface class Sharer {
  Future<void> shareFile(String path);

  Future<void> shareText(String text);
}
