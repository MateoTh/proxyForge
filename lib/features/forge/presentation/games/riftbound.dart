import '../game_copy.dart';
import '../game_presentation.dart';
import '../showcase_card.dart';

// FT-119 : tout ce que la présentation sait de Riftbound. Le nom du jeu
// s'écrit en texte seulement : aucun logo ni visuel de marque de Riot.

/// La formule exigée par la politique « Legal Jibber Jabber » de Riot Games
/// (`https://www.riotgames.com/en/legal`, § 6), mot pour mot, en anglais.
const String riftboundLegalNotice =
    'proxyforge was created under Riot Games\' "Legal Jibber Jabber" policy '
    'using assets owned by Riot Games. Riot Games does not endorse or sponsor '
    'this project.';

const GameCopy riftboundCopy = GameCopy(
  name: 'Riftbound',
  source: 'Riot Games',
  exampleLines: '1 Volibear, Relentless Storm\n3 Vi, Destructive',
  formatHelp:
      'Une carte par ligne : quantité et nom. L’export « Text list » de '
      'Piltover Archive se colle tel quel.',
  formatHelpShort: 'Une carte par ligne.',
  lineExample: '3 Vi, Destructive',
  trademark: riftboundLegalNotice,
  // Extrait du deck Piltover Archive 7206c312-8b52-4b83-bb7d-b82c9466c432.
  exampleDecklist:
      'Legend:\n'
      '1 Volibear, Relentless Storm\n'
      '\n'
      'Champion:\n'
      '1 Volibear, Furious\n'
      '\n'
      'MainDeck:\n'
      '3 Blazing Scorcher\n'
      '3 Vi, Destructive\n'
      '\n'
      'Battlefields:\n'
      '1 Obelisk of Power\n'
      '\n'
      'Runes:\n'
      '8 Body Rune\n'
      '4 Fury Rune',
);

/// Planche d'exemple de l'accueil ; vide : places neutres.
final List<WebShowcaseCard> riftboundShowcase = [];

final GamePresentation riftboundPresentation = GamePresentation(
  copy: riftboundCopy,
  showcase: riftboundShowcase,
);
