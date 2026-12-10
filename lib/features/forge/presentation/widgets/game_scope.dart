import 'package:flutter/widgets.dart';

import '../../domain/game/game_id.dart';
import '../game_copy.dart';
import '../../domain/decklist_parser.dart';
import '../../domain/game/deck_parser.dart';
import '../../domain/game/deck_detection.dart';

/// Le jeu courant et le sélecteur (FT-114), posés au-dessus du navigateur
/// comme `CardFormatScope` : tout écran lit le jeu, ses textes et la liste
/// des jeux sans les recevoir en paramètre. Sans scope : Magic seul.
class GameScope extends InheritedWidget {
  const GameScope({
    super.key,
    required this.game,
    required this.games,
    required this.onSelect,
    this.parser = const DecklistParser(),
    this.parsers = const {},
    this.showIntro = false,
    this.onDismissIntro,
    required super.child,
  });

  /// AC-10 : la bulle « Nouveau : Pokémon » n'a pas encore été fermée.
  final bool showIntro;
  final VoidCallback? onDismissIntro;

  /// Les parseurs de tous les jeux, pour reconnaître la liste d'un autre jeu
  /// (AC-7).
  final Map<GameId, DeckParser> parsers;

  /// AC-7 : la liste [text] est-elle d'un autre jeu ?
  DeckDetection detect(String text) =>
      detectDeckGame(text, current: game, parsers: parsers);

  /// Le parseur du jeu, pour lire la decklist à l'accueil (AC-6).
  final DeckParser parser;

  static DeckParser parserOf(BuildContext context) =>
      maybeOf(context)?.parser ?? const DecklistParser();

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
      game != old.game ||
      games.length != old.games.length ||
      showIntro != old.showIntro;
}
