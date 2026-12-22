import 'dart:io';

import 'package:path/path.dart' as p;

import '../domain/app_version.dart';
import '../domain/ports/update_files.dart';
import '../domain/release_info.dart';

/// `<support>/updates/` (FT-135) : installeur téléchargé et journal
/// d'installation.
class DirUpdateFiles implements UpdateFiles {
  const DirUpdateFiles({required this.directory});

  final Future<Directory> Function() directory;

  Future<Directory> _updates() async =>
      Directory(p.join((await directory()).path, 'updates'));

  @override
  Future<File> installerFor(AppVersion version) async {
    final dir = await _updates();
    await dir.create(recursive: true);
    return File(p.join(dir.path, installerNameFor(version)));
  }

  @override
  Future<String> logPathFor(AppVersion version) async =>
      p.join((await _updates()).path, 'install-$version.log');

  @override
  Future<void> clear() async {
    try {
      final dir = await _updates();
      if (await dir.exists()) await dir.delete(recursive: true);
    } on Object {
      // Ménage impossible (fichier tenu) : réessayé au lancement suivant.
    }
  }
}
