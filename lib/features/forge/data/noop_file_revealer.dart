import '../domain/ports/file_revealer.dart';

/// Mobile (EN-001) : pas de Finder ni d'Explorateur — les fichiers se
/// partagent (`Sharer`) ou se retrouvent dans l'app Fichiers.
class NoopFileRevealer implements FileRevealer {
  const NoopFileRevealer();

  @override
  Future<void> reveal(String path) async {}

  @override
  Future<void> open(String path) async {}
}
