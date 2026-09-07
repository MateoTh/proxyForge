import '../models/cache_stats.dart';

/// Port : état et purge du cache disque des images Scryfall.
abstract interface class CacheInspector {
  /// `null` si l'état du cache est inconnu.
  Future<CacheStats?> stats();

  Future<void> clear();
}
