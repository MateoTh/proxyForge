import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:proxyforge/features/update/data/json_dismissed_version_store.dart';

/// FT-115 AC-7 : version ignorée dans `update.json`.
void main() {
  late Directory dir;

  setUp(() => dir = Directory.systemTemp.createTempSync('ft115_'));
  tearDown(() => dir.deleteSync(recursive: true));

  JsonDismissedVersionStore store([Directory? at]) =>
      JsonDismissedVersionStore(directory: () async => at ?? dir);

  File file() => File(p.join(dir.path, 'update.json'));

  test('AC-7 - écrit puis relit la version ignorée', () async {
    await store().save('0.1.3');
    expect(file().readAsStringSync(), contains('"dismissed"'));
    expect(await store().load(), '0.1.3');
  });

  test('AC-7 - la dernière version ignorée remplace la précédente', () async {
    await store().save('0.1.3');
    await store().save('0.1.4');
    expect(await store().load(), '0.1.4');
  });

  test('fichier absent : aucune version ignorée', () async {
    expect(await store().load(), isNull);
  });

  test('contenu invalide : aucune version ignorée', () async {
    for (final bad in ['', 'nope', '[]', '{"dismissed": 3}', '{}']) {
      file().writeAsStringSync(bad);
      expect(await store().load(), isNull, reason: bad);
    }
  });

  test('crée le dossier au besoin', () async {
    final nested = Directory(p.join(dir.path, 'a', 'b'));
    await store(nested).save('0.1.3');
    expect(await store(nested).load(), '0.1.3');
  });
}
