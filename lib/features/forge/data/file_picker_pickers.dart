import 'dart:io';

import 'package:file_picker/file_picker.dart';

import '../domain/ports/pickers.dart';

/// Adaptateur `file_picker` pour la decklist (`.txt`, `.ydk`).
class FilePickerDecklistPicker implements DecklistPicker {
  const FilePickerDecklistPicker();

  @override
  Future<PickedDecklist?> pick() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: decklistExtensions,
    );
    final path = files.singleOrNull?.path;
    if (path == null) return null;
    final file = File(path);
    return PickedDecklist(
      name: file.uri.pathSegments.last,
      text: await file.readAsString(),
    );
  }
}

/// Adaptateur `file_picker` pour dossier de sortie / image de dos.
class FilePickerPathPicker implements PathPicker {
  const FilePickerPathPicker();

  @override
  Future<String?> pickDirectory() => FilePicker.getDirectoryPath();

  @override
  Future<String?> pickImage({bool fromFiles = false}) async {
    // FT-077 : sur iOS, `FileType.image` ouvre la photothèque ; les fichiers
    // passent par une liste d'extensions.
    final files = fromFiles
        ? await FilePicker.pickFiles(
            type: FileType.custom,
            allowedExtensions: const ['png', 'jpg', 'jpeg'],
          )
        : await FilePicker.pickFiles(type: FileType.image);
    return files.singleOrNull?.path;
  }
}
