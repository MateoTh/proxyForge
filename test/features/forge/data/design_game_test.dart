import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:proxyforge/features/forge/data/file_design_store.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/domain/models/design.dart';
import 'package:proxyforge/features/forge/domain/ports/design_store.dart';

/// EN-006 AC-4 : `oracleId` devient `identity`, les designs enregistrés avant
/// EN-006 se rechargent, et chaque design sait à quel jeu il appartient.
void main() {
  late Directory root;
  late Directory dir;
  var ids = 0;

  FileDesignStore store() => FileDesignStore(
    dir,
    newId: () => 'id${++ids}',
    clock: () => DateTime.utc(2026, 12, 10, 10, ids),
  );

  setUp(() {
    root = Directory.systemTemp.createTempSync('designs-game');
    dir = Directory(p.join(root.path, 'designs'))..createSync(recursive: true);
    ids = 0;
  });

  tearDown(() => root.deleteSync(recursive: true));

  void png(String name) =>
      File(p.join(dir.path, name))
          .writeAsBytesSync(img.encodePng(img.Image(width: 63, height: 88)));

  test(
    'EN-006 AC-4 a design saved before EN-006 loads as a Magic design',
    () async {
      png('old-front.png');
      File(p.join(dir.path, 'index.json')).writeAsStringSync(
        jsonEncode({
          'designs': [
            {
              'id': 'old',
              'name': 'Bolt alter',
              'oracleId': 'OB',
              'cardName': 'Lightning Bolt',
              'createdAt': '2026-11-04T10:00:00.000Z',
              'front': 'old-front.png',
              'width': 63,
              'height': 88,
            },
          ],
        }),
      );
      final [design] = await store().load();
      expect(design.identity, 'OB');
      expect(design.game, GameId.magic);
    },
  );

  test(
    'EN-006 AC-4 a design keeps its game and its JSON key oracleId',
    () async {
      final source = p.join(root.path, 'pika.png');
      File(source)
          .writeAsBytesSync(img.encodePng(img.Image(width: 630, height: 880)));
      final s = store();
      final d = await s.add(
        name: 'Pika alter',
        identity: 'pikachu|60|thunder',
        cardName: 'Pikachu',
        game: GameId.pokemon,
        front: DesignSource(
          path: source,
          rect: const CropRect(left: 0, top: 0, width: 630, height: 880),
        ),
      );
      expect(d.game, GameId.pokemon);
      final index = jsonDecode(
        File(p.join(dir.path, 'index.json')).readAsStringSync(),
      ) as Map<String, Object?>;
      final [saved as Map<String, Object?>] = index['designs']! as List;
      expect(saved['oracleId'], 'pikachu|60|thunder');
      expect(saved['game'], 'pokemon');
      expect(await store().load(), [d]);
    },
  );
}
