import '../domain/game/game_id.dart';
import '../domain/models/display_language.dart';
import 'game_copy.dart';
import 'games/lorcana.dart';
import 'games/magic.dart';
import 'games/one_piece.dart';
import 'games/pokemon.dart';
import 'games/riftbound.dart';
import 'games/yugioh.dart';
import 'showcase_card.dart';

/// Ce que la présentation sait d'un jeu (EN-007) : ses textes et sa planche
/// d'exemple. Un fichier par jeu sous `games/` ; la FT d'un jeu ne modifie
/// que le sien. Les teintes sont dans `theme/game_accents.dart`.
class GamePresentation {
  const GamePresentation({
    required this.copy,
    required this.copyEn,
    required this.showcase,
  });

  /// Les textes du jeu en français.
  final GameCopy copy;

  /// FT-130 : les mêmes en anglais.
  final GameCopy copyEn;

  /// FT-130 : les textes dans la langue [language].
  GameCopy copyFor(DisplayLanguage language) => switch (language) {
    DisplayLanguage.fr => copy,
    DisplayLanguage.en => copyEn,
  };

  /// Cartes de la planche d'exemple de l'accueil ; vide : places neutres.
  final List<WebShowcaseCard> showcase;
}

GamePresentation gamePresentation(GameId game) => switch (game) {
  GameId.magic => magicPresentation,
  GameId.pokemon => pokemonPresentation,
  GameId.lorcana => lorcanaPresentation,
  GameId.onePiece => onePiecePresentation,
  GameId.yugioh => yugiohPresentation,
  GameId.riftbound => riftboundPresentation,
};

/// La planche d'exemple du jeu [game].
List<WebShowcaseCard> showcaseFor(GameId game) =>
    gamePresentation(game).showcase;
