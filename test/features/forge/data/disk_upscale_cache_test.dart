import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:proxyforge/features/forge/data/composite_cache_inspector.dart';
import 'package:proxyforge/features/forge/data/disk_upscale_cache.dart';
import 'package:proxyforge/features/forge/domain/models/cache_stats.dart';
import 'package:proxyforge/features/forge/domain/models/card_face.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/forge_settings.dart';
import 'package:proxyforge/features/forge/domain/ports/cache_inspector.dart';

class _FixedInspector implements CacheInspector {
  _FixedInspector(this._stats);

  final CacheStats? _stats;
  int cleared = 0;

  @override
  Future<CacheStats?> stats() async => _stats;

  @override
  Future<void> clear() async => cleared++;
}

void main() {
  late Directory dir;
  const bolt = CardKey('2ed-162');

  setUp(() => dir = Directory.systemTemp.createTempSync('proxyforge_ucache_'));
  tearDown(() => dir.deleteSync(recursive: true));

  test(
    'AC-3 - lookup misses, store copies, lookup hits; model and scale isolate',
    () async {
      final cache = DiskUpscaleCache(
        directory: Directory(p.join(dir.path, 'upscaled')),
      );
      final source = File(p.join(dir.path, 'out.png'))
        ..writeAsBytesSync([1, 2, 3]);

      expect(
        await cache.lookup(
          bolt,
          FaceSide.front,
          model: 'upscayl-standard-4x',
          scale: Scale.x2,
        ),
        isNull,
      );

      final stored = await cache.store(
        bolt,
        FaceSide.front,
        model: 'upscayl-standard-4x',
        scale: Scale.x2,
        sourcePath: source.path,
      );

      expect(
        stored,
        p.join(dir.path, 'upscaled', 'upscayl-standard-4x-x2', '2ed-162.png'),
      );
      expect(File(stored).readAsBytesSync(), [1, 2, 3]);
      expect(File('$stored.part').existsSync(), isFalse);
      expect(
        await cache.lookup(
          bolt,
          FaceSide.front,
          model: 'upscayl-standard-4x',
          scale: Scale.x2,
        ),
        stored,
      );
      expect(
        await cache.lookup(
          bolt,
          FaceSide.front,
          model: 'upscayl-standard-4x',
          scale: Scale.x4,
        ),
        isNull,
      );
      expect(
        await cache.lookup(
          bolt,
          FaceSide.front,
          model: 'upscayl-lite-4x',
          scale: Scale.x2,
        ),
        isNull,
      );
      expect(
        await cache.lookup(
          bolt,
          FaceSide.back,
          model: 'upscayl-standard-4x',
          scale: Scale.x2,
        ),
        isNull,
      );

      // Un fichier vide compte pour absent.
      File(stored).writeAsBytesSync([]);
      expect(
        await cache.lookup(
          bolt,
          FaceSide.front,
          model: 'upscayl-standard-4x',
          scale: Scale.x2,
        ),
        isNull,
      );
    },
  );

  test('AC-3 - stats counts recursively, clear empties', () async {
    final root = Directory(p.join(dir.path, 'upscaled'));
    final cache = DiskUpscaleCache(directory: root);
    expect(
      await cache.stats(),
      CacheStats(path: root.path, bytes: 0, imageCount: 0),
    );
    final source = File(p.join(dir.path, 'out.png'))
      ..writeAsBytesSync(List.filled(10, 1));
    await cache.store(
      bolt,
      FaceSide.front,
      model: 'm',
      scale: Scale.x2,
      sourcePath: source.path,
    );
    await cache.store(
      bolt,
      FaceSide.back,
      model: 'm',
      scale: Scale.x3,
      sourcePath: source.path,
    );

    expect(
      await cache.stats(),
      CacheStats(path: root.path, bytes: 20, imageCount: 2),
    );

    await cache.clear();
    expect(
      await cache.stats(),
      CacheStats(path: root.path, bytes: 0, imageCount: 0),
    );
    expect(
      await cache.lookup(bolt, FaceSide.front, model: 'm', scale: Scale.x2),
      isNull,
    );
  });

  test('AC-4 - CompositeCacheInspector sums stats and clears all', () async {
    final a = _FixedInspector(
      const CacheStats(path: '/c/scryfall', bytes: 100, imageCount: 3),
    );
    final b = _FixedInspector(
      const CacheStats(path: '/c/upscaled', bytes: 50, imageCount: 2),
    );
    final composite = CompositeCacheInspector(path: '/c', inspectors: [a, b]);

    expect(
      await composite.stats(),
      const CacheStats(path: '/c', bytes: 150, imageCount: 5),
    );
    await composite.clear();
    expect((a.cleared, b.cleared), (1, 1));

    final unknown = CompositeCacheInspector(
      path: '/c',
      inspectors: [a, _FixedInspector(null)],
    );
    expect(await unknown.stats(), isNull);
  });
}
