import '../domain/models/cache_stats.dart';
import '../domain/ports/cache_inspector.dart';

/// Réglages › Cache : Scryfall + images upscalées sommés, purge de tous
/// (FT-018). `stats` rend `null` dès qu'un inspecteur ignore son état.
class CompositeCacheInspector implements CacheInspector {
  const CompositeCacheInspector({required this.path, required this.inspectors});

  /// Chemin affiché (racine du cache).
  final String path;
  final List<CacheInspector> inspectors;

  @override
  Future<CacheStats?> stats() async {
    var bytes = 0;
    var count = 0;
    for (final inspector in inspectors) {
      final s = await inspector.stats();
      if (s == null) return null;
      bytes += s.bytes;
      count += s.imageCount;
    }
    return CacheStats(path: path, bytes: bytes, imageCount: count);
  }

  @override
  Future<void> clear() async {
    for (final inspector in inspectors) {
      await inspector.clear();
    }
  }
}
