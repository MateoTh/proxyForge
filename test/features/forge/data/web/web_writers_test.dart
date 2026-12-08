import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:proxyforge/features/forge/data/archive_zip_writer.dart';
import 'package:proxyforge/features/forge/data/web/virtual_files.dart';
import 'package:proxyforge/features/forge/data/web/web_back_image_store.dart';
import 'package:proxyforge/features/forge/data/web/web_text_writer.dart';
import 'package:proxyforge/features/forge/data/web/web_zip_writer.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:proxyforge/features/forge/domain/models/zip_entry.dart';

import '../../../../support/web_fakes.dart';

class CountingBundle extends CachingAssetBundle {
  CountingBundle(this.bytes);

  List<int> bytes;
  int loads = 0;

  @override
  Future<ByteData> load(String key) async {
    loads++;
    return ByteData.sublistView(Uint8List.fromList(bytes));
  }
}

/// EN-005 AC-5 : ZIP, texte et dos intégrés dans les fichiers virtuels.
void main() {
  late VirtualFiles files;
  setUp(() async => files = await VirtualFiles.open(MemoryBlobs()));

  group('EN-005 AC-5 — WebZipWriter', () {
    test(
      'AC-5 - The web ZIP holds the same entries as the native one',
      () async {
        final dir = Directory.systemTemp.createTempSync('zip_parity_');
        addTearDown(() => dir.deleteSync(recursive: true));
        final contents = {
          'bolt.png': [1, 2, 3],
          'dfc.png': [4, 5],
          'dfc-back.png': [6],
        };
        final nativeEntries = <ZipEntry>[];
        final webEntries = <ZipEntry>[];
        for (final MapEntry(:key, :value) in contents.entries) {
          final disk = p.join(dir.path, key);
          File(disk).writeAsBytesSync(value);
          nativeEntries.add(ZipEntry(arcname: 'cards/$key', sourcePath: disk));
          await files.write('/cache/scryfall/$key', value);
          webEntries.add(
            ZipEntry(arcname: 'cards/$key', sourcePath: '/cache/scryfall/$key'),
          );
        }

        final nativePath = p.join(dir.path, 'deck.zip');
        await const ArchiveZipWriter().write(
          zipPath: nativePath,
          entries: nativeEntries,
        );
        final result = await WebZipWriter(
          files: files,
          clock: () => DateTime(2026, 12, 8, 12),
        ).write(zipPath: '/out/deck.zip', entries: webEntries);

        // Records : les listes s'y comparent par identité, d'où le texte.
        List<(String, String)> read(List<int> zip) => [
          for (final f in ZipDecoder().decodeBytes(zip).files)
            (f.name, (f.content as List<int>).join(',')),
        ];
        expect(
          read(files.read('/out/deck.zip')),
          read(File(nativePath).readAsBytesSync()),
        );
        expect(result.path, '/out/deck.zip');
        expect(result.fileCount, 3);
        expect(result.bytes, files.length('/out/deck.zip'));
      },
    );

    test('AC-5 - Web entries are stored, not compressed', () async {
      await files.write('/cache/scryfall/a.png', List.filled(500, 7));
      await WebZipWriter(
        files: files,
        clock: () => DateTime(2026, 12, 8),
      ).write(
        zipPath: '/out/a.zip',
        entries: const [
          ZipEntry(arcname: 'a.png', sourcePath: '/cache/scryfall/a.png'),
        ],
      );
      final entry = ZipDecoder().decodeBytes(files.read('/out/a.zip')).first;
      expect(entry.compression, CompressionType.none);
    });
  });

  test('AC-5 - WebTextWriter writes UTF-8 text', () async {
    await WebTextWriter(files: files).write('/out/deck.txt', '1 Éclair');
    expect(utf8.decode(files.read('/out/deck.txt')), '1 Éclair');
  });

  group('EN-005 AC-5 — WebBackImageStore', () {
    test(
      'AC-5 - A built-in back is copied once, under its asset name',
      () async {
        final bundle = CountingBundle([0xFF, 0xD8, 0xFF, 0xD9]);
        final store = WebBackImageStore(files: files, bundle: bundle);

        final first = await store.materialize(BackPreset.proxy);
        final second = await store.materialize(BackPreset.proxy);

        expect(first, '/cache/backs/${BackPreset.proxy.fileName}');
        expect(second, first);
        expect(files.read(first), [0xFF, 0xD8, 0xFF, 0xD9]);
      },
    );

    test('AC-5 - A copy of another size is replaced', () async {
      final bundle = CountingBundle([1, 2, 3, 4]);
      final store = WebBackImageStore(files: files, bundle: bundle);
      final path = await store.materialize(BackPreset.proxy);
      bundle.bytes = [9, 9];
      await store.materialize(BackPreset.proxy);
      expect(files.read(path), [9, 9]);
    });
  });
}
