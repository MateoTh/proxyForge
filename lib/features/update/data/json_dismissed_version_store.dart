import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../domain/ports/dismissed_version_store.dart';

/// `update.json` (`{"dismissed":"0.1.3"}`) dans [directory] (FT-115). Le
/// dossier est résolu à l'usage : rien n'est attendu au démarrage. Écrit
/// comme les réglages (EN-004) : `.part` puis renommage.
class JsonDismissedVersionStore implements DismissedVersionStore {
  const JsonDismissedVersionStore({required this.directory});

  final Future<Directory> Function() directory;

  static const String fileName = 'update.json';

  Future<File> _file() async =>
      File(p.join((await directory()).path, fileName));

  @override
  Future<String?> load() async {
    try {
      final json = jsonDecode(await (await _file()).readAsString());
      if (json is! Map<String, Object?>) return null;
      final dismissed = json['dismissed'];
      return dismissed is String ? dismissed : null;
    } on Object {
      return null;
    }
  }

  @override
  Future<void> save(String version) async {
    final file = await _file();
    await file.parent.create(recursive: true);
    final part = File('${file.path}.part');
    await part.writeAsString(jsonEncode({'dismissed': version}), flush: true);
    await part.rename(file.path);
  }
}
