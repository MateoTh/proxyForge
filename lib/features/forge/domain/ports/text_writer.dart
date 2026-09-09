/// Port : écrit un fichier texte (crée le dossier, écrase). Lève une
/// `FileSystemException` en cas d'échec.
abstract interface class TextWriter {
  Future<void> write(String path, String text);
}
