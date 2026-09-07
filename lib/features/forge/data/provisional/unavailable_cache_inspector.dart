import '../../domain/models/cache_stats.dart';
import '../../domain/ports/cache_inspector.dart';

/// Provisoire (FT-002) : cache non implémenté → état inconnu (« — »),
/// purge sans effet. Remplacé à FT-004.
class UnavailableCacheInspector implements CacheInspector {
  const UnavailableCacheInspector();

  @override
  Future<CacheStats?> stats() async => null;

  @override
  Future<void> clear() async {}
}
