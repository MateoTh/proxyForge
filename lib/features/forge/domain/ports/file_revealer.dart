/// Port : montrer un fichier dans le Finder / l'Explorateur.
abstract interface class FileRevealer {
  Future<void> reveal(String path);
}
