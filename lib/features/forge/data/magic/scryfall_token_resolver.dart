import 'face_extractor.dart';
import '../../domain/models/card_identifier.dart';
import '../../domain/models/deck_entry.dart';
import '../../domain/models/related_part.dart';
import '../../domain/models/resolved_card.dart';
import 'scryfall_gateway.dart';
import '../../domain/ports/token_resolver.dart';
import 'scryfall_card_mapper.dart';

/// Résolution des jetons, pure : `/cards/collection` par `id`, lots de 75,
/// appariement par `id` ; clé `<set>-<numéro>` de l'impression rendue (celle
/// de l'extension de la carte créatrice) ; **une carte par `oracle_id`**, la
/// première citée l'emporte (Treasure d'AFR et de 2X2 : un seul Trésor).
class ScryfallTokenResolver implements TokenResolver {
  const ScryfallTokenResolver({
    required this.gateway,
    required this.faces,
    this.batchSize = 75,
  });

  final ScryfallGateway gateway;
  final FaceExtractor faces;
  final int batchSize;

  @override
  Future<List<ResolvedCard>> resolve(
    List<RelatedPart> parts, {
    Set<String> excludeIdentities = const {},
  }) async {
    if (parts.isEmpty) return const [];
    final seenOracles = {...excludeIdentities};
    final out = <ResolvedCard>[];
    for (var start = 0; start < parts.length; start += batchSize) {
      final batch = parts.sublist(
        start,
        (start + batchSize).clamp(0, parts.length),
      );
      final response = await gateway.collection([
        for (final p in batch) IdIdentifier(p.id),
      ]);
      for (final part in batch) {
        final id = IdIdentifier(part.id);
        Map<String, Object?>? json;
        for (final card in response.cards) {
          if (ScryfallCardMapper.matches(id, card)) {
            json = card;
            break;
          }
        }
        if (json == null) continue;
        final set = json['set'];
        final number = json['collector_number'];
        if (set is! String || number is! String) continue;
        final card = ScryfallCardMapper.toResolved(
          json,
          key: CardKey('$set-$number'),
          faces: faces,
          fallbackName: part.name,
        );
        if (card == null) continue;
        final oracle = card.identity;
        if (oracle != null && !seenOracles.add(oracle)) continue;
        out.add(card);
      }
    }
    return out;
  }
}
