import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:path/path.dart' as p;

import '../domain/models/zip_entry.dart';
import '../domain/ports/zip_writer.dart';

/// Écriture en flux via `package:archive`, une entrée à la fois, en mode
/// `store` : les PNG sont déjà compressés (le script utilisait le niveau 1).
class ArchiveZipWriter implements ZipWriter {
  const ArchiveZipWriter();

  @override
  Future<ZipResult> write({
    required String zipPath,
    required List<ZipEntry> entries,
  }) async {
    await Directory(p.dirname(zipPath)).create(recursive: true);
    final encoder = ZipFileEncoder()
      ..create(zipPath, level: ZipFileEncoder.store);
    try {
      for (final entry in entries) {
        await encoder.addFile(
          File(entry.sourcePath),
          entry.arcname,
          ZipFileEncoder.store,
        );
      }
    } finally {
      await encoder.close();
    }
    return ZipResult(
      path: zipPath,
      fileCount: entries.length,
      bytes: await File(zipPath).length(),
    );
  }
}
