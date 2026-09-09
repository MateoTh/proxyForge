import 'models/deck_entry.dart';
import 'models/related_part.dart';
import 'models/resolved_card.dart';

/// Parties liées **à proposer** à l'impression (FT-020) : les jetons stricts
/// (`component: token`) et, parmi les `combo_piece`, les emblèmes et les
/// donjons — Scryfall les range avec la carte elle-même, ses versions
/// Alchemy, les checklists et les cartes liées, qu'on écarte. Une seule
/// proposition par `id`, dans l'ordre de première apparition.
class TokenDetector {
  const TokenDetector();

  List<RelatedPart> detect(Iterable<ResolvedCard> resolved) {
    final seen = <String>{};
    final out = <RelatedPart>[];
    for (final card in resolved) {
      for (final part in card.parts) {
        if (!wanted(part) || !seen.add(part.id)) continue;
        out.add(part);
      }
    }
    return out;
  }

  /// Cartes créatrices par **nom** de jeton (FT-023) : `Treasure → {Innkeeper,
  /// Dockside}`. Par nom, car un même jeton est cité sous des `id`
  /// différents selon l'extension ; deux homonymes partagent leurs créateurs.
  Map<String, Set<CardKey>> creators(Iterable<ResolvedCard> resolved) {
    final out = <String, Set<CardKey>>{};
    for (final card in resolved) {
      for (final part in card.parts) {
        if (!wanted(part)) continue;
        out.putIfAbsent(part.name, () => {}).add(card.key);
      }
    }
    return out;
  }

  static bool wanted(RelatedPart part) => switch (part.component) {
    'token' => true,
    'combo_piece' =>
      part.typeLine.startsWith('Emblem') || part.typeLine.startsWith('Dungeon'),
    _ => false,
  };
}
