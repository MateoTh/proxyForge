import '../game_copy.dart';
import '../game_presentation.dart';
import '../showcase_card.dart';

// EN-007 : tout ce que la présentation sait de One Piece. FT-117 remplace ces
// textes provisoires (source, aide du champ, ligne type, mention légale,
// deck d'exemple) et remplit la planche d'exemple. Seul ce fichier change.

const GameCopy onePieceCopy = GameCopy(
  name: 'One Piece',
  source: 'la source',
  exampleLines: '',
  formatHelp: 'Une carte par ligne.',
  formatHelpShort: 'Une carte par ligne.',
  lineExample: '',
  trademark: "One Piece Card Game est une marque de Bandai ; proxyforge n'y est pas affilié.",
  exampleDecklist: '',
);

/// Planche d'exemple de l'accueil ; vide : places neutres.
final List<WebShowcaseCard> onePieceShowcase = [];

final GamePresentation onePiecePresentation = GamePresentation(
  copy: onePieceCopy,
  showcase: onePieceShowcase,
);
