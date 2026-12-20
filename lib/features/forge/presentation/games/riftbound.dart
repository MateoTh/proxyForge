import '../../../../l10n/en/game_texts_en.dart';
import '../../../../l10n/fr/game_texts_fr.dart';
import '../../domain/models/display_language.dart';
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
  formatHelp: GameTextsFr.riftboundFormatHelp,
  formatHelpShort: GameTextsFr.oneCardPerLine,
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

/// Image d'une carte sur le CDN de DotGG (relevée le 2026-12-10) : le seul
/// que le navigateur peut charger, Battlefields déjà tournés.
WebShowcaseCard _dotgg(String name, String code) => (
  name: name,
  image: Uri.parse('https://static.dotgg.gg/riftbound/cards/$code.webp'),
);

final WebShowcaseCard _legend = _dotgg('Volibear, Relentless Storm', 'OGN-249');
final WebShowcaseCard _champion = _dotgg('Volibear, Furious', 'OGN-041');
final WebShowcaseCard _scorcher = _dotgg('Blazing Scorcher', 'OGN-001');
final WebShowcaseCard _vi = _dotgg('Vi, Destructive', 'OGN-036');
final WebShowcaseCard _obelisk = _dotgg('Obelisk of Power', 'OGN-284');
final WebShowcaseCard _body = _dotgg('Body Rune', 'OGN-126');
final WebShowcaseCard _fury = _dotgg('Fury Rune', 'OGN-007');

/// Planche d'exemple de l'accueil : neuf cartes du deck d'exemple.
final List<WebShowcaseCard> riftboundShowcase = [
  _legend,
  _champion,
  _scorcher,
  _scorcher,
  _vi,
  _vi,
  _obelisk,
  _body,
  _fury,
];

final GamePresentation riftboundPresentation = GamePresentation(
  copy: riftboundCopy,
  copyEn: riftboundCopy.translated(
    language: DisplayLanguage.en,
    formatHelp: GameTextsEn.riftboundFormatHelp,
    formatHelpShort: GameTextsEn.oneCardPerLine,
    trademark: riftboundLegalNotice,
  ),
  showcase: riftboundShowcase,
);
