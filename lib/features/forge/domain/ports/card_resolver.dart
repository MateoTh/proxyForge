import '../models/deck_entry.dart';
import '../models/resolved_card.dart';

/// `(cartes uniques, lot courant 1-based, nombre de lots)`, avant chaque lot.
typedef ResolveProgressCallback = void Function(
  int uniqueCount,
  int batchIndex,
  int batchCount,
);

/// Port : étape 2 du pipeline.
abstract interface class CardResolver {
  Future<ResolveResult> resolve(
    List<DeckEntry> entries, {
    ResolveProgressCallback? onProgress,
  });
}
