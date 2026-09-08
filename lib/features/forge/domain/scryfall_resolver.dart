import 'face_extractor.dart';
import 'models/border_color.dart';
import 'models/card_identifier.dart';
import 'models/deck_entry.dart';
import 'models/resolved_card.dart';
import 'pipeline/forge_event.dart';
import 'ports/card_resolver.dart';
import 'ports/scryfall_gateway.dart';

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
    // Une résolution par carte unique : première entrée de chaque clé.
    final uniques = <CardKey, DeckEntry>{};
    for (final e in entries) {
      uniques.putIfAbsent(e.key, () => e);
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
        final card = _match(entry.identifier, response.cards);
        if (card == null) {
          notFound.add(_notFound(entry));
          continue;
        }
        final cardFaces = faces.extract(card);
        if (cardFaces.isEmpty) {
          notFound.add(_notFound(entry));
          continue;
        }
        resolved[entry.key] = ResolvedCard(
          key: entry.key,
          name: card['name'] as String? ?? entry.name,
          faces: cardFaces,
          oracleId: card['oracle_id'] as String?,
          thumbnailUrl: _thumbnail(card),
          set: card['set'] as String?,
          number: card['collector_number'] as String?,
          borderColor: BorderColor.fromScryfall(
            card['border_color'] as String?,
          ),
        );
      }
    }

    return ResolveResult(resolved: resolved, notFound: notFound);
  }

  Map<String, Object?>? _match(
    CardIdentifier id,
    List<Map<String, Object?>> cards,
  ) {
    for (final card in cards) {
      if (_matches(id, card)) return card;
    }
    return null;
  }

  bool _matches(CardIdentifier id, Map<String, Object?> card) {
    switch (id) {
      case SetNumberIdentifier(:final set, :final number):
        return _eq(card['set'], set) && _eq(card['collector_number'], number);
      case NameIdentifier(:final name):
        if (_eq(card['name'], name)) return true;
        final faces = card['card_faces'];
        return faces is List &&
            faces.any((f) => f is Map && _eq(f['name'], name));
    }
  }

  /// `image_uris.normal`, ou celle de la première face (DFC).
  static Uri? _thumbnail(Map<String, Object?> card) {
    Uri? from(Object? uris) {
      if (uris is! Map) return null;
      final normal = uris['normal'];
      return normal is String ? Uri.parse(normal) : null;
    }

    final root = from(card['image_uris']);
    if (root != null) return root;
    final faces = card['card_faces'];
    if (faces is List && faces.isNotEmpty && faces.first is Map) {
      return from((faces.first as Map)['image_uris']);
    }
    return null;
  }

  static bool _eq(Object? a, String b) =>
      a is String && a.trim().toLowerCase() == b.trim().toLowerCase();

  static NotFoundCard _notFound(DeckEntry e) =>
      NotFoundCard(name: e.name, setCode: e.setCode, number: e.number);
}
