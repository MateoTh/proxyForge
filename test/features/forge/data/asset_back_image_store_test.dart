import 'dart:io';
import 'dart:typed_data';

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
    'FT-030 AC-2 - materialize copies the asset once and returns its path',
    () async {
      final bundle = CountingBundle();
      final store = AssetBackImageStore(directory: dir, bundle: bundle);

      final first = await store.materialize(BackPreset.proxy);
      final second = await store.materialize(BackPreset.proxy);

      expect(first, second);
      expect(first, endsWith('${Platform.pathSeparator}proxy.jpg'));
      expect(File(first).lengthSync(), 4);
      expect(bundle.loads, 1, reason: 'le fichier existant est réutilisé');
      expect(dir.listSync().where((e) => e.path.endsWith('.part')), isEmpty);
    },
  );
}
