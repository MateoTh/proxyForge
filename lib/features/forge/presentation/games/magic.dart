import '../../../../l10n/en/game_texts_en.dart';
import '../../domain/models/display_language.dart';
import '../game_copy.dart';
import '../game_presentation.dart';
import '../web/web_formats.dart' show webShowcaseSheet;

/// Magic (Scryfall). Les textes restent `GameCopy.magic`, valeur par défaut
/// de plusieurs fonctions de format.
final GamePresentation magicPresentation = GamePresentation(
  copy: GameCopy.magic,
  copyEn: GameCopy.magic.translated(
    language: DisplayLanguage.en,
    formatHelp: GameTextsEn.magicFormatHelp,
    formatHelpShort: GameTextsEn.oneCardPerLine,
    trademark: GameTextsEn.magicTrademark,
  ),
  showcase: webShowcaseSheet,
);
