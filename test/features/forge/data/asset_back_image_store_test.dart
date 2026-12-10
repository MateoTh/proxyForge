import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proxyforge/features/forge/data/asset_back_image_store.dart';
import 'package:proxyforge/features/forge/domain/models/print_settings.dart';
import 'package:image/image.dart' as img;
import 'package:proxyforge/features/forge/domain/game/game_id.dart';

class CountingBundle extends CachingAssetBundle {
  int loads = 0;

  @override
  Future<ByteData> load(String key) async {
    loads++;
    return ByteData.sublistView(Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xD9]));
  }
}

class _KeyBundle extends CachingAssetBundle {
  _KeyBundle(this.keys);

  final List<String> keys;

  @override
  Future<ByteData> load(String key) async {
    keys.add(key);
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

  test('FT-114 AC-9 - the official back of Pokémon is its own asset', () async {
    final keys = <String>[];
    final bundle = _KeyBundle(keys);
    final store = AssetBackImageStore(directory: dir, bundle: bundle);

    final magic = await store.materialize(BackPreset.classic);
    final pokemon = await store.materialize(
      BackPreset.classic,
      game: GameId.pokemon,
    );
    final proxy = await store.materialize(
      BackPreset.proxy,
      game: GameId.pokemon,
    );

    expect(keys, [
      'assets/backs/classic.jpg',
      'assets/backs/pokemon.jpg',
      'assets/backs/proxy.jpg',
    ]);
    expect(magic, endsWith('${Platform.pathSeparator}classic.jpg'));
    expect(pokemon, endsWith('${Platform.pathSeparator}pokemon.jpg'));
    expect(proxy, endsWith('${Platform.pathSeparator}proxy.jpg'));
  });

  test('FT-114 AC-9 - the Pokémon back is bundled, 745 × 1040', () {
    expect(
      BackPreset.classic.assetFor(GameId.pokemon),
      'assets/backs/pokemon.jpg',
    );
    expect(
      BackPreset.classic.assetFor(GameId.magic),
      'assets/backs/classic.jpg',
    );
    expect(
      BackPreset.classicPlain.assetFor(GameId.pokemon),
      'assets/backs/classic-plain.jpg',
    );
    final bytes = File('assets/backs/pokemon.jpg').readAsBytesSync();
    final jpeg = img.decodeJpg(bytes)!;
    expect((jpeg.width, jpeg.height), (745, 1040));
    final corner = jpeg.getPixel(0, 0);
    expect(
      corner.r + corner.g + corner.b,
      lessThan(300),
      reason: 'coins remplis du cadre bleu, pas blancs',
    );
  });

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
