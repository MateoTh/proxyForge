import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:proxyforge/features/update/data/json_update_store.dart';
import 'package:proxyforge/features/update/domain/update_record.dart';

/// FT-115 AC-7 : version ignorée dans `update.json`.
/// FT-135 : mise à jour en cours (`pending`, `attempts`) dans le même
/// fichier.
void main() {
  late Directory dir;

  setUp(() => dir = Directory.systemTemp.createTempSync('ft135_'));
  tearDown(() => dir.deleteSync(recursive: true));

  JsonUpdateStore store([Directory? at]) =>
      JsonUpdateStore(directory: () async => at ?? dir);

  File file() => File(p.join(dir.path, 'update.json'));

  test('AC-7 - écrit puis relit la version ignorée', () async {
    await store().save(const UpdateRecord(dismissed: '0.1.3'));
    expect(file().readAsStringSync(), contains('"dismissed"'));
    expect(await store().load(), const UpdateRecord(dismissed: '0.1.3'));
  });

  test('AC-7 - la dernière version ignorée remplace la précédente', () async {
    await store().save(const UpdateRecord(dismissed: '0.1.3'));
    await store().save(const UpdateRecord(dismissed: '0.1.4'));
    expect((await store().load()).dismissed, '0.1.4');
  });

  test('fichier absent : rien', () async {
    expect(await store().load(), const UpdateRecord());
  });

  test('contenu invalide : rien', () async {
    for (final bad in ['', 'nope', '[]', '{"dismissed": 3}', '{}']) {
      file().writeAsStringSync(bad);
      expect(await store().load(), const UpdateRecord(), reason: bad);
    }
  });

  test('crée le dossier au besoin', () async {
    final nested = Directory(p.join(dir.path, 'a', 'b'));
    await store(nested).save(const UpdateRecord(dismissed: '0.1.3'));
    expect((await store(nested).load()).dismissed, '0.1.3');
  });

  test('FT-135 - mise à jour en cours écrite et relue', () async {
    const record = UpdateRecord(
      dismissed: '0.1.3',
      pending: '0.1.9',
      attempts: 2,
    );
    await store().save(record);
    expect(jsonDecode(file().readAsStringSync()), {
      'dismissed': '0.1.3',
      'pending': '0.1.9',
      'attempts': 2,
    });
    expect(await store().load(), record);
  });

  test('FT-135 - sans mise à jour en cours : ni pending ni attempts', () async {
    await store().save(const UpdateRecord(dismissed: '0.1.3'));
    expect(jsonDecode(file().readAsStringSync()), {'dismissed': '0.1.3'});
  });

  test('FT-135 - fichier de FT-115 relu tel quel', () async {
    file().writeAsStringSync('{"dismissed":"0.1.3"}');
    expect(await store().load(), const UpdateRecord(dismissed: '0.1.3'));
  });

  test('FT-135 - champs illisibles ignorés un par un', () async {
    file().writeAsStringSync(
      '{"dismissed":"0.1.3","pending":9,"attempts":"x"}',
    );
    expect(await store().load(), const UpdateRecord(dismissed: '0.1.3'));
    file().writeAsStringSync('{"pending":"0.1.9","attempts":-2}');
    expect(await store().load(), const UpdateRecord(pending: '0.1.9'));
  });

  test('FT-135 - pas de .part laissé', () async {
    await store().save(const UpdateRecord(pending: '0.1.9', attempts: 1));
    expect(dir.listSync().map((e) => p.basename(e.path)), ['update.json']);
  });
}
