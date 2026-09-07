import '../models/zip_entry.dart';

/// Port : étape 5 — écrit l'archive (écrase un fichier existant, crée le
/// dossier). Lève une `FileSystemException` en cas d'échec d'écriture.
abstract interface class ZipWriter {
  Future<ZipResult> write({
    required String zipPath,
    required List<ZipEntry> entries,
  });
}
