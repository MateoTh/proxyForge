import 'dart:io';

import 'package:file_picker/file_picker.dart';

import '../domain/ports/pickers.dart';

/// Adaptateur `file_picker` pour la decklist (`.txt`, `.ydk`).
class FilePickerDecklistPicker implements DecklistPicker {
  const FilePickerDecklistPicker();

  @override
  Future<PickedDecklist?> pick({bool archives = false}) async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: [
        ...decklistExtensions,
        if (archives) deckArchiveExtension,
      ],
    );
    final path = files.singleOrNull?.path;
    if (path == null) return null;
    final file = File(path);
    final name = file.uri.pathSegments.last;
    // FT-121 : un deck `.zip` se lit en octets.
    if (archives && isDeckArchiveName(name)) {
      return PickedDecklist(
        name: name,
        text: '',
        archive: await file.readAsBytes(),
      );
    }
    return PickedDecklist(name: name, text: await file.readAsString());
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
