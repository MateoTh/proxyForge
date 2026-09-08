/// Port : montrer un fichier dans le Finder / l'Explorateur, ou l'ouvrir
/// avec l'application par défaut (FT-012).
abstract interface class FileRevealer {
  Future<void> reveal(String path);

  Future<void> open(String path);
}
