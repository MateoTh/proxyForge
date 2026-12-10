import '../game_copy.dart';
import '../game_presentation.dart';
import '../showcase_card.dart';

// EN-007 : tout ce que la présentation sait de Lorcana. FT-116 remplace ces
// textes provisoires (source, aide du champ, ligne type, mention légale,
// deck d'exemple) et remplit la planche d'exemple. Seul ce fichier change.

const GameCopy lorcanaCopy = GameCopy(
  name: 'Lorcana',
  source: 'la source',
  exampleLines: '',
  formatHelp: 'Une carte par ligne.',
  formatHelpShort: 'Une carte par ligne.',
  lineExample: '',
  trademark: "Disney Lorcana est une marque de Disney et de Ravensburger ; proxyforge n'y est pas affilié.",
  exampleDecklist: '',
);

/// Planche d'exemple de l'accueil ; vide : places neutres.
final List<WebShowcaseCard> lorcanaShowcase = [];

final GamePresentation lorcanaPresentation = GamePresentation(
  copy: lorcanaCopy,
  showcase: lorcanaShowcase,
);
