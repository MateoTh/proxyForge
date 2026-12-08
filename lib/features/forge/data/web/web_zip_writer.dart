import 'package:archive/archive.dart';

import '../../domain/models/zip_entry.dart';
import '../../domain/ports/zip_writer.dart';
import 'virtual_files.dart';

/// ZIP du web (EN-005 AC-5), construit en mémoire : entrées stockées sans
/// compression comme le natif, datées de l'heure du run (les fichiers
/// virtuels n'ont ni date ni droits). Mêmes noms, ordre et octets que
/// `ArchiveZipWriter`, pas la même archive à l'octet.
class WebZipWriter implements ZipWriter {
  const WebZipWriter({required this.files, this.clock = DateTime.now});

  final VirtualFiles files;
  final DateTime Function() clock;

  @override
  Future<ZipResult> write({
    required String zipPath,
    required List<ZipEntry> entries,
  }) async {
    final seconds = clock().millisecondsSinceEpoch ~/ 1000;
    final archive = Archive();
    for (final entry in entries) {
      final bytes = files.read(entry.sourcePath);
      archive.add(
        ArchiveFile.bytes(entry.arcname, bytes)
          ..compression = CompressionType.none
          ..lastModTime = seconds,
      );
    }
    final zip = ZipEncoder().encodeBytes(archive);
    await files.write(zipPath, zip);
    return ZipResult(
      path: zipPath,
      fileCount: entries.length,
      bytes: zip.length,
    );
  }
}
