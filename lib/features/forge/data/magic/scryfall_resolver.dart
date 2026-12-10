import 'face_extractor.dart';
import '../../domain/models/card_identifier.dart';
import '../../domain/models/deck_entry.dart';
import '../../domain/models/resolved_card.dart';
import '../../domain/pipeline/forge_event.dart';
import '../../domain/ports/card_resolver.dart';
import 'scryfall_gateway.dart';
import 'scryfall_card_mapper.dart';

/// Résolution Scryfall, pure. Transposition de `resolve` du script **sauf**
/// l'appariement : ici chaque carte renvoyée est rapprochée de son
/// identifiant (set + numéro, ou nom / nom de face), jamais de sa position —
/// `data` est plus court que la requête dès qu'il y a des `not_found`.
class ScryfallResolver implements CardResolver {
  const ScryfallResolver({
    required this.gateway,
    required this.faces,
    this.batchSize = 75,
  });

  final ScryfallGateway gateway;
  final FaceExtractor faces;

  /// Limite de `/cards/collection`.
  final int batchSize;

  @override
  Future<ResolveResult> resolve(
    List<DeckEntry> entries, {
    ResolveProgressCallback? onProgress,
  }) async {
    // Une résolution par carte unique : première entrée de chaque clé ; le
    // dos d'une paire (FT-023) est une carte comme une autre.
    final uniques = <CardKey, DeckEntry>{};
    for (final e in entries) {
      uniques.putIfAbsent(e.key, () => e);
      if (e.backAsEntry case final back?) {
        uniques.putIfAbsent(back.key, () => back);
      }
    }
    final ordered = uniques.values.toList();
    final batchCount = (ordered.length / batchSize).ceil();

    final resolved = <CardKey, ResolvedCard>{};
    final notFound = <NotFoundCard>[];

    for (var b = 0; b < batchCount; b++) {
      onProgress?.call(ordered.length, b + 1, batchCount);
      final batch = ordered.sublist(
        b * batchSize,
        ((b + 1) * batchSize).clamp(0, ordered.length),
      );
      final response = await gateway.collection([
        for (final e in batch) e.identifier,
      ]);

      for (final entry in batch) {
        final json = _match(entry.identifier, response.cards);
        final card = json == null
            ? null
            : ScryfallCardMapper.toResolved(
                json,
                key: entry.key,
                faces: faces,
                fallbackName: entry.name,
              );
        if (card == null) {
          notFound.add(_notFound(entry));
          continue;
        }
        resolved[entry.key] = card;
      }
    }

    return ResolveResult(resolved: resolved, notFound: notFound);
  }

  Map<String, Object?>? _match(
    CardIdentifier id,
    List<Map<String, Object?>> cards,
  ) {
    for (final card in cards) {
      if (ScryfallCardMapper.matches(id, card)) return card;
    }
    return null;
  }

  static NotFoundCard _notFound(DeckEntry e) =>
      NotFoundCard(name: e.name, setCode: e.setCode, number: e.number);
}
