import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:proxyforge/features/forge/data/design_codec.dart';
import 'package:proxyforge/features/forge/data/file_design_store.dart';
import 'package:proxyforge/features/forge/data/web/virtual_files.dart';
import 'package:proxyforge/features/forge/data/web/web_design_store.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/domain/models/design.dart';

import '../../../support/web_fakes.dart';

Uint8List card(int r) => img.encodePng(
  img.Image(width: 126, height: 176)..clear(img.ColorRgb8(r, 0, 0)),
  level: 1,
);

/// Ouvre un magasin sur le même stockage à chaque appel (relecture de
/// l'index comme au lancement suivant).
typedef Opener = Future<DesignStoreCore> Function();

/// FT-121 : Mes designs reçoit des PNG déjà cadrés (import d'un deck), sur
/// disque comme dans le navigateur.
void main() {
  late Directory root;
  var ids = 0;
  var minutes = 0;

  setUp(() {
    root = Directory.systemTemp.createTempSync('designs-png');
    ids = 0;
    minutes = 0;
  });
  tearDown(() => root.deleteSync(recursive: true));

  String newId() => 'id${++ids}';
  DateTime clock() => DateTime.utc(2026, 12, 11, 10, ++minutes);

  final openers = <String, Opener Function()>{
    'FileDesignStore': () =>
        () async => FileDesignStore(
          Directory(p.join(root.path, 'designs')),
          newId: newId,
          clock: clock,
        ),
    'WebDesignStore': () {
      final blobs = MemoryBlobs();
      return () async => WebDesignStore(
        await VirtualFiles.open(blobs),
        newId: newId,
        clock: clock,
      );
    },
  };

  for (final MapEntry(key: label, value: opener) in openers.entries) {
    group('FT-121 $label', () {
      late Opener open;
      setUp(() => open = opener());

      test('addPng writes the PNGs as given and the index', () async {
        final store = await open();
        final d = await store.addPng(
          name: 'Tolvada nuit',
          identity: 'oracle-tolvada',
          cardName: 'Invasion of Tolvada',
          game: GameId.lorcana,
          front: card(10),
          back: card(20),
          size: const ImageSize(126, 176),
        );
        expect(d.id, 'id1');
        expect(d.name, 'Tolvada nuit');
        expect(d.identity, 'oracle-tolvada');
        expect(d.cardName, 'Invasion of Tolvada');
        expect(d.game, GameId.lorcana);
        expect(d.size, const ImageSize(126, 176));
        expect(p.basename(d.frontPath), 'id1-front.png');
        expect(p.basename(d.backPath!), 'id1-back.png');
        expect(await store.readImage(d.frontPath), card(10));
        expect(await store.readImage(d.backPath!), card(20));
        expect(await (await open()).load(), [d]);
      });

      test(
        'replaceWithPng keeps name and date, swaps card and images',
        () async {
          final store = await open();
          final old = await store.addPng(
            name: 'Cuivre',
            identity: 'oracle-a',
            cardName: 'A',
            game: GameId.magic,
            front: card(1),
            back: card(2),
            size: const ImageSize(126, 176),
          );
          final replaced = await store.replaceWithPng(
            old,
            identity: 'oracle-b',
            cardName: 'B',
            game: GameId.pokemon,
            front: card(3),
            size: const ImageSize(252, 352),
          );
          expect(replaced.name, 'Cuivre');
          expect(replaced.createdAt, old.createdAt);
          expect(replaced.id, isNot(old.id));
          expect(replaced.identity, 'oracle-b');
          expect(replaced.cardName, 'B');
          expect(replaced.game, GameId.pokemon);
          expect(replaced.size, const ImageSize(252, 352));
          expect(replaced.backPath, isNull);
          expect(await store.readImage(replaced.frontPath), card(3));
          expect(await store.exists(old.frontPath), isFalse);
          expect(await store.exists(old.backPath!), isFalse);
          expect(await (await open()).load(), [replaced]);
        },
      );
    });
  }
}
