import 'package:flutter/widgets.dart';

import '../../domain/game/game_id.dart';
import '../game_copy.dart';

/// Le jeu courant et le sélecteur (FT-114), posés au-dessus du navigateur
/// comme `CardFormatScope` : tout écran lit le jeu, ses textes et la liste
/// des jeux sans les recevoir en paramètre. Sans scope : Magic seul.
class GameScope extends InheritedWidget {
  const GameScope({
    super.key,
    required this.game,
    required this.games,
    required this.onSelect,
    required super.child,
  });

  final GameId game;
  final List<GameId> games;
  final ValueChanged<GameId>? onSelect;

  static GameScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<GameScope>();

  static GameId gameOf(BuildContext context) =>
      maybeOf(context)?.game ?? GameId.magic;

  static GameCopy copyOf(BuildContext context) => gameCopy(gameOf(context));

  @override
  bool updateShouldNotify(GameScope old) =>
      game != old.game || games.length != old.games.length;
}
