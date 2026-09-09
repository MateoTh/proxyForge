import 'dart:io';

import '../domain/ports/text_writer.dart';

/// `dart:io`, UTF-8, dossier créé, fichier écrasé (FT-019).
class IoTextWriter implements TextWriter {
  const IoTextWriter();

  @override
  Future<void> write(String path, String text) async {
    final file = File(path);
    await file.parent.create(recursive: true);
    await file.writeAsString(text, flush: true);
  }
}
