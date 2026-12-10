import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:proxyforge/features/forge/data/file_design_store.dart';
import 'package:proxyforge/features/forge/domain/models/design.dart';
import 'package:proxyforge/features/forge/domain/ports/design_store.dart';

/// FT-077 : Mes designs dans `<support>/designs/` — index JSON écrit en
/// `.part` puis renommé, images cadrées en PNG.
void main() {
  late Directory root;
  late Directory dir;
  late String landscape;
  var ids = 0;

  FileDesignStore store() => FileDesignStore(
    dir,
    newId: () => 'id${++ids}',
    clock: () => DateTime.utc(2026, 11, 4, 10, ids),
  );

  setUp(() {
    root = Directory.systemTemp.createTempSync('designs');
    dir = Directory(p.join(root.path, 'designs'));
    landscape = p.join(root.path, 'bolt-alter.png');
    File(landscape)
        .writeAsBytesSync(img.encodePng(img.Image(width: 1200, height: 900)));
    ids = 0;
  });

  tearDown(() => root.deleteSync(recursive: true));

  const rect = CropRect(left: 278, top: 0, width: 644, height: 900);

  group('FT-077 AC-4 FileDesignStore', () {
    test('no index yet: an empty library', () async {
      expect(await store().load(), isEmpty);
    });

    test('add crops the image, writes it and the index', () async {
      final s = store();
      final d = await s.add(
        name: 'Bolt alter',
        identity: 'OB',
        cardName: 'Lightning Bolt',
        front: DesignSource(path: landscape, rect: rect),
      );
      expect(d.id, 'id1');
      expect(d.size, const ImageSize(644, 900));
      expect(d.frontPath, p.join(dir.path, 'id1-front.png'));
      final written = img.decodePng(File(d.frontPath).readAsBytesSync())!;
      expect((written.width, written.height), (644, 900));
      expect(File(p.join(dir.path, 'index.json')).existsSync(), isTrue);
      expect(File(p.join(dir.path, 'index.json.part')).existsSync(), isFalse);
      // Un nouveau magasin relit l'index.
      expect(await store().load(), [d]);
    });

    test('measure reads PNG and JPEG sizes; anything else is null', () async {
      final jpeg = p.join(root.path, 'fan.jpg');
      File(jpeg)
          .writeAsBytesSync(img.encodeJpg(img.Image(width: 500, height: 700)));
      final text = p.join(root.path, 'deck.txt');
      File(text).writeAsStringSync('4 Lightning Bolt');
      final s = store();
      expect(await s.measure(landscape), const ImageSize(1200, 900));
      expect(await s.measure(jpeg), const ImageSize(500, 700));
      expect(await s.measure(text), isNull);
      expect(await s.measure(p.join(root.path, 'absent.png')), isNull);
    });

    test('an unreadable index gives an empty library', () async {
      dir.createSync(recursive: true);
      File(p.join(dir.path, 'index.json')).writeAsStringSync('{oups');
      expect(await store().load(), isEmpty);
    });

    test('an entry whose image is gone is ignored', () async {
      final s = store();
      final d = await s.add(
        name: 'Bolt alter',
        identity: 'OB',
        cardName: 'Lightning Bolt',
        front: DesignSource(path: landscape, rect: rect),
      );
      File(d.frontPath).deleteSync();
      expect(await store().load(), isEmpty);
    });

    test('rename, replace and remove keep the index in sync', () async {
      final s = store();
      final d = await s.add(
        name: 'Bolt alter',
        identity: 'OB',
        cardName: 'Lightning Bolt',
        front: DesignSource(path: landscape, rect: rect),
      );
      final renamed = await s.rename(d, 'Bolt alter v2');
      expect((await store().load()).single.name, 'Bolt alter v2');

      final replaced = await s.replaceImage(
        renamed,
        front: DesignSource(
          path: landscape,
          rect: const CropRect(left: 0, top: 0, width: 322, height: 450),
        ),
      );
      expect(replaced.name, 'Bolt alter v2');
      expect(replaced.id, isNot(d.id));
      expect(File(d.frontPath).existsSync(), isFalse);
      expect((await store().load()).single.size, const ImageSize(322, 450));

      await s.remove(replaced);
      expect(File(replaced.frontPath).existsSync(), isFalse);
      expect(await store().load(), isEmpty);
    });
  });
}
