import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/asset_back_image_store.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';

class CountingBundle extends CachingAssetBundle {
  int loads = 0;

  @override
  Future<ByteData> load(String key) async {
    loads++;
    return ByteData.sublistView(Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xD9]));
  }
}

void main() {
  late Directory dir;

  setUp(() => dir = Directory.systemTemp.createTempSync('pf-backs-'));
  tearDown(() => dir.deleteSync(recursive: true));

  test(
    'FT-030 AC-2 - materialize copies the asset and reuses an identical copy',
    () async {
      final bundle = CountingBundle();
      final store = AssetBackImageStore(directory: dir, bundle: bundle);

      final first = await store.materialize(BackPreset.proxy);
      final stamp = File(first).lastModifiedSync();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      final second = await store.materialize(BackPreset.proxy);

      expect(first, second);
      expect(first, endsWith('${Platform.pathSeparator}proxy.jpg'));
      expect(File(first).lengthSync(), 4);
      expect(
        File(first).lastModifiedSync(),
        stamp,
        reason: 'copie identique conservée',
      );
      expect(dir.listSync().where((e) => e.path.endsWith('.part')), isEmpty);
    },
  );

  test(
    'FT-030 correction 2026-09-10 - a stale copy (other size) is replaced',
    () async {
      final bundle = CountingBundle();
      final store = AssetBackImageStore(directory: dir, bundle: bundle);
      final stale = File('${dir.path}${Platform.pathSeparator}classic.jpg')
        ..writeAsBytesSync(List.filled(10, 0));

      final path = await store.materialize(BackPreset.classic);

      expect(path, stale.path);
      expect(
        File(path).lengthSync(),
        4,
        reason: 'remplacée par l’asset courant',
      );
    },
  );
}
