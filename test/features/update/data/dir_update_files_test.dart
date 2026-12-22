import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:proxyforge/features/update/data/dir_update_files.dart';
import 'package:proxyforge/features/update/domain/app_version.dart';

/// FT-135 : fichiers de mise à jour dans `<support>/updates/`, jamais dans
/// le dossier du programme.
void main() {
  late Directory dir;

  setUp(() => dir = Directory.systemTemp.createTempSync('ft135_files_'));
  tearDown(() {
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  DirUpdateFiles files() => DirUpdateFiles(directory: () async => dir);
  const v = AppVersion(0, 1, 9);

  test('installeur et journal nommés par version dans updates/', () async {
    expect(
      (await files().installerFor(v)).path,
      p.join(dir.path, 'updates', 'proxyforge-0.1.9-windows-setup.exe'),
    );
    expect(
      await files().logPathFor(v),
      p.join(dir.path, 'updates', 'install-0.1.9.log'),
    );
  });

  test('le dossier updates/ est créé au besoin', () async {
    final installer = await files().installerFor(v);
    expect(installer.parent.existsSync(), isTrue);
  });

  test('ménage : updates/ effacé, le reste du dossier gardé', () async {
    File(p.join(dir.path, 'settings.json')).writeAsStringSync('{}');
    (await files().installerFor(v)).writeAsStringSync('exe');
    File(await files().logPathFor(v)).writeAsStringSync('log');
    await files().clear();
    expect(Directory(p.join(dir.path, 'updates')).existsSync(), isFalse);
    expect(File(p.join(dir.path, 'settings.json')).existsSync(), isTrue);
  });

  test('ménage sans dossier : rien ne sort', () async {
    await files().clear();
    await files().clear();
  });
}
