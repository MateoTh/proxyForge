import '../game_copy.dart';
import '../game_presentation.dart';
import '../showcase_card.dart';

// EN-007 : tout ce que la présentation sait de Yu-Gi-Oh!. FT-118 remplace ces
// textes provisoires (source, aide du champ, ligne type, mention légale,
// deck d'exemple) et remplit la planche d'exemple. Seul ce fichier change.

const GameCopy yugiohCopy = GameCopy(
  name: 'Yu-Gi-Oh!',
  source: 'la source',
  exampleLines: '',
  formatHelp: 'Une carte par ligne.',
  formatHelpShort: 'Une carte par ligne.',
  lineExample: '',
  trademark:
      "Yu-Gi-Oh! est une marque de Konami ; proxyforge n'y est pas affilié.",
  exampleDecklist: '',
);

/// Planche d'exemple de l'accueil ; vide : places neutres.
final List<WebShowcaseCard> yugiohShowcase = [];

final GamePresentation yugiohPresentation = GamePresentation(
  copy: yugiohCopy,
  showcase: yugiohShowcase,
);
