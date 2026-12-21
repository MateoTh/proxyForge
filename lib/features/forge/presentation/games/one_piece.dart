import '../../../../l10n/en/game_texts_en.dart';
import '../../../../l10n/fr/game_texts_fr.dart';
import '../../domain/models/display_language.dart';
import '../game_copy.dart';
import '../game_presentation.dart';
import '../showcase_card.dart';

// EN-007 : tout ce que la présentation sait de One Piece. FT-117 remplace ces
// textes provisoires (source, aide du champ, ligne type, mention légale,
// deck d'exemple) et remplit la planche d'exemple. Seul ce fichier change.

const GameCopy onePieceCopy = GameCopy(
  name: 'One Piece',
  source: GameTextsFr.onePieceSource,
  exampleLines: '',
  formatHelp: GameTextsFr.oneCardPerLine,
  formatHelpShort: GameTextsFr.oneCardPerLine,
  lineExample: '',
  trademark: GameTextsFr.onePieceTrademark,
  exampleDecklist: '',
);

/// Planche d'exemple de l'accueil ; vide : places neutres.
final List<WebShowcaseCard> onePieceShowcase = [];

final GamePresentation onePiecePresentation = GamePresentation(
  copy: onePieceCopy,
  copyEn: onePieceCopy.translated(
    language: DisplayLanguage.en,
    source: GameTextsEn.onePieceSource,
    formatHelp: GameTextsEn.oneCardPerLine,
    formatHelpShort: GameTextsEn.oneCardPerLine,
    trademark: GameTextsEn.onePieceTrademark,
  ),
  showcase: onePieceShowcase,
);
