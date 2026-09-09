import '../models/related_part.dart';
import '../models/resolved_card.dart';

/// Port : parties liées (FT-020) → cartes-jetons résolues, une par
/// `oracle_id`, sans celles de [excludeOracleIds] (déjà dans la decklist).
/// Une partie introuvable est ignorée ; un `ScryfallError` est propagé.
abstract interface class TokenResolver {
  Future<List<ResolvedCard>> resolve(
    List<RelatedPart> parts, {
    Set<String> excludeOracleIds = const {},
  });
}
