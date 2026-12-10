import 'package:equatable/equatable.dart';

import '../models/decklist_parse_result.dart';
import 'deck_parser.dart';
import 'game_id.dart';

/// FT-114 AC-7 : la decklist collée est-elle d'un autre jeu ? Une ligne
/// « complète » a une extension et un numéro : c'est elle qui signe un
/// format.
sealed class DeckDetection extends Equatable {
  const DeckDetection();

  @override
  List<Object?> get props => [];
}

/// Rien à signaler (y compris un texte qu'aucun jeu ne reconnaît).
final class DeckFits extends DeckDetection {
  const DeckFits();
}

/// K5 : le jeu courant ne reconnaît aucune ligne ; [game] en reconnaît.
final class DeckOfOtherGame extends DeckDetection {
  const DeckOfOtherGame(this.game);

  final GameId game;

  @override
  List<Object?> get props => [game];
}

/// K6 : [game] reconnaît plus de lignes complètes que le jeu courant.
final class DeckSuggestsGame extends DeckDetection {
  const DeckSuggestsGame(this.game);

  final GameId game;

  @override
  List<Object?> get props => [game];
}

int _complete(DecklistParseResult r) =>
    r.entries.where((e) => e.setCode != null && e.number != null).length;

/// Compare le jeu [current] aux autres jeux de [parsers] ; à égalité, le
/// premier dans l'ordre de [GameId].
DeckDetection detectDeckGame(
  String text, {
  required GameId current,
  required Map<GameId, DeckParser> parsers,
}) {
  final own = parsers[current];
  if (text.trim().isEmpty || own == null) return const DeckFits();
  final mine = own.parse(text);
  GameId? best;
  var bestCount = 0;
  for (final id in GameId.values) {
    final parser = parsers[id];
    if (id == current || parser == null) continue;
    final n = _complete(parser.parse(text));
    if (n > bestCount) {
      best = id;
      bestCount = n;
    }
  }
  if (best == null) return const DeckFits();
  if (mine.entries.isEmpty) return DeckOfOtherGame(best);
  if (bestCount > _complete(mine)) return DeckSuggestsGame(best);
  return const DeckFits();
}
