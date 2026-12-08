import 'dart:convert';

import '../../domain/ports/text_writer.dart';
import 'virtual_files.dart';

/// Texte UTF-8 dans les fichiers virtuels (EN-005 AC-5).
class WebTextWriter implements TextWriter {
  const WebTextWriter({required this.files});

  final VirtualFiles files;

  @override
  Future<void> write(String path, String text) =>
      files.write(path, utf8.encode(text));
}
