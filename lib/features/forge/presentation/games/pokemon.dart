import '../game_copy.dart';
import '../game_presentation.dart';
import '../web/web_formats.dart' show pokemonShowcaseSheet;

/// Pokémon (TCGdex, FT-112 et FT-114).
final GamePresentation pokemonPresentation = GamePresentation(
  copy: GameCopy.pokemon,
  showcase: pokemonShowcaseSheet,
);
