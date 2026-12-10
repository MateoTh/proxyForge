import 'dart:io';

import '../domain/ports/dismissed_version_store.dart';

/// `update.json` (`{"dismissed":"0.1.3"}`) dans [directory] (FT-115). Le
/// dossier est résolu à l'usage : rien n'est attendu au démarrage.
class JsonDismissedVersionStore implements DismissedVersionStore {
  const JsonDismissedVersionStore({required this.directory});

  final Future<Directory> Function() directory;

  static const String fileName = 'update.json';

  @override
  Future<String?> load() => throw UnimplementedError();

  @override
  Future<void> save(String version) => throw UnimplementedError();
}
