import '../../../../l10n/app_strings.dart';

import 'package:flutter/widgets.dart';

import '../../domain/game/game_id.dart';
import '../game_copy.dart';
import '../../domain/decklist_parser.dart';
import '../../domain/game/deck_parser.dart';
import '../../domain/game/deck_detection.dart';
import '../../domain/models/card_language.dart';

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
    this.languages = CardLanguage.values,
    this.mpc = false,
    this.cardSearch = false,
    this.showIntro = false,
    this.onDismissIntro,
    required super.child,
  });

  /// AC-10 : la bulle « Nouveau : Pokémon » n'a pas encore été fermée.
  final bool showIntro;
  final VoidCallback? onDismissIntro;

  /// Les langues que le jeu courant propose (FIX du 2026-12-11) : les
  /// Réglages n'en montrent pas d'autres. Yu-Gi-Oh! et Riftbound n'ont que
  /// l'anglais.
  final List<CardLanguage> languages;

  static List<CardLanguage> languagesOf(BuildContext context) =>
      maybeOf(context)?.languages ?? CardLanguage.values;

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

  /// FT-138 : le jeu a le catalogue MPC Autofill ici. Sinon (site, store,
  /// autres jeux) les suffixes `[mpc: …]` sont ignorés, à l'accueil comme à la
  /// forge.
  final bool mpc;

  static bool mpcOf(BuildContext context) => maybeOf(context)?.mpc ?? false;

  /// FT-140 : le jeu sait chercher une carte ; sinon, pas de champ à
  /// l'accueil.
  final bool cardSearch;

  static bool cardSearchOf(BuildContext context) =>
      maybeOf(context)?.cardSearch ?? false;

  final GameId game;
  final List<GameId> games;
  final ValueChanged<GameId>? onSelect;

  static GameScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<GameScope>();

  static GameId gameOf(BuildContext context) =>
      maybeOf(context)?.game ?? GameId.magic;

  /// FT-130 : les textes du jeu courant dans la langue affichée.
  static GameCopy copyOf(BuildContext context) =>
      gameCopyIn(gameOf(context), AppStrings.of(context).language);

  @override
  bool updateShouldNotify(GameScope old) =>
      game != old.game ||
      mpc != old.mpc ||
      cardSearch != old.cardSearch ||
      games.length != old.games.length ||
      languages.length != old.languages.length ||
      showIntro != old.showIntro;
}
