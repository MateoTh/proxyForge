import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import '../domain/ports/deck_transfer.dart';

/// Enregistrement desktop (FT-121) : fenêtre d'enregistrement du système.
/// `file_picker` écrit les octets au chemin choisi ; on les réécrit si le
/// fichier manque ou diffère (plateforme qui ne le ferait pas).
class FilePickerDeckSaver implements DeckFileSaver {
  const FilePickerDeckSaver();

  @override
  Future<String?> save({
    required String name,
    required Uint8List bytes,
    required String mimeType,
  }) async {
    final dot = name.lastIndexOf('.');
    final uri = await FilePicker.saveFile(
      fileName: name,
      bytes: bytes,
      mimeType: mimeType,
      type: dot < 0 ? FileType.any : FileType.custom,
      allowedExtensions: dot < 0 ? null : [name.substring(dot + 1)],
    );
    if (uri == null) return null;
    final file = File(uri.toFilePath());
    if (!await file.exists() || await file.length() != bytes.length) {
      await file.writeAsBytes(bytes, flush: true);
    }
    return file.path;
  }
}
