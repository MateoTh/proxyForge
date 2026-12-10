import '../game_copy.dart';
import '../game_presentation.dart';
import '../showcase_card.dart';

// EN-007 : tout ce que la présentation sait de Riftbound. FT-119 remplace ces
// textes provisoires (source, aide du champ, ligne type, mention légale,
// deck d'exemple) et remplit la planche d'exemple. Seul ce fichier change.

const GameCopy riftboundCopy = GameCopy(
  name: 'Riftbound',
  source: 'la source',
  exampleLines: '',
  formatHelp: 'Une carte par ligne.',
  formatHelpShort: 'Une carte par ligne.',
  lineExample: '',
  trademark: "Riftbound est une marque de Riot Games ; proxyforge n'y est pas affilié.",
  exampleDecklist: '',
);

/// Planche d'exemple de l'accueil ; vide : places neutres.
final List<WebShowcaseCard> riftboundShowcase = [];

final GamePresentation riftboundPresentation = GamePresentation(
  copy: riftboundCopy,
  showcase: riftboundShowcase,
);
