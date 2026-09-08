import 'dart:io';

import 'package:file_picker/file_picker.dart';

import '../domain/ports/pickers.dart';

/// Adaptateur `file_picker` pour la decklist `.txt`.
class FilePickerDecklistPicker implements DecklistPicker {
  const FilePickerDecklistPicker();

  @override
  Future<PickedDecklist?> pick() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['txt'],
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

/// Adaptateur `file_picker` pour dossier de sortie / binaire Upscayl.
class FilePickerPathPicker implements PathPicker {
  const FilePickerPathPicker();

  @override
  Future<String?> pickDirectory() => FilePicker.getDirectoryPath();

  @override
  Future<String?> pickFile() async {
    final files = await FilePicker.pickFiles();
    return files.singleOrNull?.path;
  }

  @override
  Future<String?> pickImage() async {
    final files = await FilePicker.pickFiles(type: FileType.image);
    return files.singleOrNull?.path;
  }
}
