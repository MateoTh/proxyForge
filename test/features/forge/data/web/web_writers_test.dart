import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/web/virtual_files.dart';
import 'package:proxyforge/features/forge/data/web/web_back_image_store.dart';
import 'package:proxyforge/features/forge/data/web/web_text_writer.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';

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

/// EN-005 AC-5 : texte et dos intégrés dans les fichiers virtuels.
void main() {
  late VirtualFiles files;
  setUp(() async => files = await VirtualFiles.open(MemoryBlobs()));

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
