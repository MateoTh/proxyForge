import '../game_copy.dart';
import '../game_presentation.dart';
import '../web/web_formats.dart' show webShowcaseSheet;

/// Magic (Scryfall). Les textes restent `GameCopy.magic`, valeur par défaut
/// de plusieurs fonctions de format.
final GamePresentation magicPresentation = GamePresentation(
  copy: GameCopy.magic,
  showcase: webShowcaseSheet,
);
