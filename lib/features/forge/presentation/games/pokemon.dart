import '../../../../l10n/en/game_texts_en.dart';
import '../../domain/models/display_language.dart';
import '../game_copy.dart';
import '../game_presentation.dart';
import '../web/web_formats.dart' show pokemonShowcaseSheet;

/// Pokémon (TCGdex, FT-112 et FT-114).
final GamePresentation pokemonPresentation = GamePresentation(
  copy: GameCopy.pokemon,
  copyEn: GameCopy.pokemon.translated(
    language: DisplayLanguage.en,
    formatHelp: GameTextsEn.pokemonFormatHelp,
    formatHelpShort: GameTextsEn.oneCardPerLine,
    trademark: GameTextsEn.pokemonTrademark,
  ),
  showcase: pokemonShowcaseSheet,
);
