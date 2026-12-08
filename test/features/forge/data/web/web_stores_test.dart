import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:proxyforge/features/forge/data/web/virtual_files.dart';
import 'package:proxyforge/features/forge/data/web/web_design_store.dart';
import 'package:proxyforge/features/forge/data/web/web_settings_store.dart';
import 'package:proxyforge/features/forge/domain/models/design.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/ports/design_store.dart';

import '../../../../support/web_fakes.dart';

const initial = ForgeSettings(outputDir: '/out');

/// EN-005 AC-5 : réglages et Mes designs persistés sous `/support/`.
void main() {
  late MemoryBlobs blobs;
  late VirtualFiles files;

  setUp(() async {
    blobs = MemoryBlobs();
    files = await VirtualFiles.open(blobs);
  });

  group('EN-005 AC-5 — WebSettingsStore', () {
    test('AC-5 - Settings round-trip through /support/settings.json', () async {
      const s = ForgeSettings(
        outputDir: '/out',
        output: OutputKind.zip,
        print: PrintSettings(paper: PaperSize.letter),
      );
      await WebSettingsStore(files).save(s);
      expect(blobs.entries.keys, contains('/support/settings.json'));

      final again = await VirtualFiles.open(blobs);
      expect(await WebSettingsStore(again).load(initial: initial), s);
    });

    test('AC-5 - An absent or unreadable file gives null', () async {
      expect(await WebSettingsStore(files).load(initial: initial), isNull);
      await files.write('/support/settings.json', utf8.encode('{pas du json'));
      expect(await WebSettingsStore(files).load(initial: initial), isNull);
    });

    test('AC-5 - A custom back whose image is gone is dropped', () async {
      await files.write('/support/picked/1-dos.jpg', [1, 2]);
      const s = ForgeSettings(
        outputDir: '/out',
        print: PrintSettings(backImagePath: '/support/picked/1-dos.jpg'),
      );
      final store = WebSettingsStore(files);
      await store.save(s);
      expect(
        (await store.load(initial: initial))!.print.backImagePath,
        '/support/picked/1-dos.jpg',
      );

      await files.delete('/support/picked/1-dos.jpg');
      expect((await store.load(initial: initial))!.print.backImagePath, isNull);
    });

    test('AC-5 - A built-in back keeps its preset', () async {
      const s = ForgeSettings(
        outputDir: '/out',
        print: PrintSettings(
          backPreset: BackPreset.proxy,
          backImagePath: '/cache/backs/proxy.jpg',
        ),
      );
      final store = WebSettingsStore(files);
      await store.save(s);
      final loaded = (await store.load(initial: initial))!;
      expect(loaded.print.backPreset, BackPreset.proxy);
    });
  });

  group('EN-005 AC-5 — WebDesignStore', () {
    var ids = 0;
    WebDesignStore store(VirtualFiles f) => WebDesignStore(
      f,
      newId: () => 'id${++ids}',
      clock: () => DateTime.utc(2026, 12, 8, 10, ids),
    );
    const rect = CropRect(left: 278, top: 0, width: 644, height: 900);
    const picked = '/support/picked/1-bolt-alter.png';

    setUp(() async {
      ids = 0;
      await files.write(
        picked,
        img.encodePng(img.Image(width: 1200, height: 900)),
      );
    });

    test('AC-5 - A design is kept across visits', () async {
      final d = await store(files).add(
        name: 'Bolt alter',
        oracleId: 'OB',
        cardName: 'Lightning Bolt',
        front: const DesignSource(path: picked, rect: rect),
      );
      expect(d.frontPath, '/support/designs/id1-front.png');
      expect(d.size, const ImageSize(644, 900));
      final written = img.decodePng(files.read(d.frontPath))!;
      expect((written.width, written.height), (644, 900));
      expect(files.exists('/support/designs/index.json'), isTrue);

      final again = await VirtualFiles.open(blobs);
      expect(await store(again).load(), [d]);
    });

    test(
      'AC-5 - measure reads sizes from bytes; anything else is null',
      () async {
        await files.write(
          '/support/picked/fan.jpg',
          img.encodeJpg(img.Image(width: 500, height: 700)),
        );
        await files.write('/support/picked/deck.txt', utf8.encode('4 Bolt'));
        final s = store(files);
        expect(await s.measure(picked), const ImageSize(1200, 900));
        expect(
          await s.measure('/support/picked/fan.jpg'),
          const ImageSize(500, 700),
        );
        expect(await s.measure('/support/picked/deck.txt'), isNull);
        expect(await s.measure('/support/picked/absent.png'), isNull);
      },
    );

    test('AC-5 - An entry whose image is gone is ignored', () async {
      final d = await store(files).add(
        name: 'Bolt alter',
        oracleId: 'OB',
        cardName: 'Lightning Bolt',
        front: const DesignSource(path: picked, rect: rect),
      );
      await files.delete(d.frontPath);
      expect(await store(files).load(), isEmpty);
    });

    test('AC-5 - rename, replace and remove keep the index in sync', () async {
      final s = store(files);
      final d = await s.add(
        name: 'Bolt alter',
        oracleId: 'OB',
        cardName: 'Lightning Bolt',
        front: const DesignSource(path: picked, rect: rect),
      );
      final renamed = await s.rename(d, 'Bolt alter v2');
      expect((await store(files).load()).single.name, 'Bolt alter v2');

      final replaced = await s.replaceImage(
        renamed,
        front: const DesignSource(
          path: picked,
          rect: CropRect(left: 0, top: 0, width: 322, height: 450),
        ),
      );
      expect(replaced.id, isNot(d.id));
      expect(files.exists(d.frontPath), isFalse);
      expect(
        (await store(files).load()).single.size,
        const ImageSize(322, 450),
      );

      await s.remove(replaced);
      expect(files.exists(replaced.frontPath), isFalse);
      expect(await store(files).load(), isEmpty);
    });

    test('AC-5 - An unreadable index gives an empty library', () async {
      await files.write('/support/designs/index.json', utf8.encode('{oups'));
      expect(await store(files).load(), isEmpty);
    });
  });
}
