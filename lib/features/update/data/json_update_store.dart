import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../domain/ports/update_store.dart';
import '../domain/update_record.dart';

/// `update.json` dans [directory] (FT-115 : `{"dismissed":"0.1.3"}` ;
/// FT-135 : `pending` et `attempts` en plus). Le dossier est résolu à
/// l'usage : rien n'est attendu au démarrage. Écrit comme les réglages
/// (EN-004) : `.part` puis renommage.
class JsonUpdateStore implements UpdateStore {
  const JsonUpdateStore({required this.directory});

  final Future<Directory> Function() directory;

  static const String fileName = 'update.json';

  Future<File> _file() async =>
      File(p.join((await directory()).path, fileName));

  @override
  Future<UpdateRecord> load() async {
    try {
      final json = jsonDecode(await (await _file()).readAsString());
      if (json is! Map<String, Object?>) return const UpdateRecord();
      final dismissed = json['dismissed'];
      final pending = json['pending'];
      final attempts = json['attempts'];
      return UpdateRecord(
        dismissed: dismissed is String ? dismissed : null,
        pending: pending is String ? pending : null,
        attempts: attempts is int && attempts > 0 ? attempts : 0,
      );
    } on Object {
      return const UpdateRecord();
    }
  }

  @override
  Future<void> save(UpdateRecord record) async {
    final file = await _file();
    await file.parent.create(recursive: true);
    final part = File('${file.path}.part');
    await part.writeAsString(
      jsonEncode({
        'dismissed': ?record.dismissed,
        if (record.pending case final pending?) ...{
          'pending': pending,
          'attempts': record.attempts,
        },
      }),
      flush: true,
    );
    await part.rename(file.path);
  }
}
