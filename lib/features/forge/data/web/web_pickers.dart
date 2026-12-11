import 'dart:convert';
import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;

import '../../domain/ports/pickers.dart';
import 'virtual_files.dart';

/// Fichier choisi dans le navigateur : son nom et ses octets (EN-005 AC-5) —
/// un navigateur ne donne pas de chemin.
class PickedBytes extends Equatable {
  const PickedBytes({required this.name, required this.bytes});

  final String name;
  final Uint8List bytes;

  @override
  List<Object?> get props => [name, bytes];
}

/// Ouvre le sélecteur de fichiers sur [extensions] ; `null` si annulé.
typedef PickBytes = Future<PickedBytes?> Function(List<String> extensions);

/// `file_picker` du web : un navigateur ne donne pas de chemin, on lit les
/// octets du fichier choisi (`PlatformFile.readAsBytes`).
Future<PickedBytes?> pickWithFilePicker(List<String> extensions) async {
  final files = await FilePicker.pickFiles(
    type: FileType.custom,
    allowedExtensions: extensions,
  );
  final file = files.firstOrNull;
  if (file == null) return null;
  return PickedBytes(name: file.name, bytes: await file.readAsBytes());
}

/// Decklist du web (`.txt`, `.ydk`) : texte UTF-8, BOM retiré.
class WebDecklistPicker implements DecklistPicker {
  const WebDecklistPicker({this._pick = pickWithFilePicker});

  final PickBytes _pick;

  @override
  Future<PickedDecklist?> pick({bool archives = false}) async {
    final picked = await _pick([
      ...decklistExtensions,
      if (archives) deckArchiveExtension,
    ]);
    if (picked == null) return null;
    // FT-121 : un deck `.zip` garde ses octets.
    if (archives && isDeckArchiveName(picked.name)) {
      return PickedDecklist(name: picked.name, text: '', archive: picked.bytes);
    }
    var text = utf8.decode(picked.bytes, allowMalformed: true);
    if (text.startsWith('﻿')) text = text.substring(1);
    return PickedDecklist(name: picked.name, text: text);
  }
}

/// Images du web (dos perso, designs) : écrites dans `/support/picked/`
/// (persisté, purgé au démarrage sauf le dos perso) ; pas de dossier de
/// sortie à choisir.
class WebPathPicker implements PathPicker {
  const WebPathPicker(
    this.files, {
    this.pick = pickWithFilePicker,
    this.clock = DateTime.now,
  });

  static const String directory = '/support/picked';

  final VirtualFiles files;
  final PickBytes pick;
  final DateTime Function() clock;

  @override
  Future<String?> pickDirectory() async => null;

  @override
  Future<String?> pickImage({bool fromFiles = false}) async {
    final picked = await pick(const ['png', 'jpg', 'jpeg']);
    if (picked == null) return null;
    return storePicked(files, picked.name, picked.bytes, clock: clock);
  }
}

/// Range [bytes] sous `/support/picked/<ms>/<nom>` et rend ce chemin
/// (EN-005 : sélecteur et glisser-déposer). Le nom d'origine reste le dernier
/// segment : c'est lui que l'import de design propose comme nom.
Future<String> storePicked(
  VirtualFiles files,
  String name,
  Uint8List bytes, {
  DateTime Function() clock = DateTime.now,
}) async {
  final safe = p.posix.basename(name.replaceAll('\\', '/'));
  final path = p.posix.join(
    WebPathPicker.directory,
    '${clock().millisecondsSinceEpoch}',
    safe,
  );
  await files.write(path, bytes);
  return path;
}
