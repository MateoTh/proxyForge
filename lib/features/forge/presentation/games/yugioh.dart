import 'package:flutter/foundation.dart' show kIsWeb;

import '../game_copy.dart';
import '../game_presentation.dart';
import '../showcase_card.dart';

// FT-118 : tout ce que la présentation sait de Yu-Gi-Oh!. La source n'est
// pas la même partout : YGOPRODeck sur desktop et mobile, Yugipedia sur le
// web. Seul ce fichier change avec le jeu.

const String _exampleLines =
    '3 Ash Blossom & Joyous Spring\n1 Accesscode Talker';
const String _formatHelp =
    'Une carte par ligne : quantité et nom. Un fichier .ydk ou un lien '
    'ydke:// se colle tel quel.';
const String _formatHelpShort = 'Une carte par ligne, ou un .ydk.';
const String _lineExample = '3 Ash Blossom & Joyous Spring';
const String _trademark =
    'Yu-Gi-Oh! est une marque de Konami Digital Entertainment et de '
    'Shueisha ; © Studio Dice/SHUEISHA, TV TOKYO, KONAMI. proxyforge n\'y '
    'est pas affilié.';

// Extrait du deck « Ars Magna Elfnote » du YCS Santiago (deck 748906 de
// YGOPRODeck), au format « Export to List ».
const String _exampleDecklist =
    '== MONSTER CARDS (16 cards) ==\n'
    '3 Elfnote Lucina\n'
    '3 Ash Blossom & Joyous Spring\n'
    '3 Ghost Ogre & Snow Rabbit\n'
    '3 Effect Veiler\n'
    '3 Mulcharmy Fuwalos\n'
    '1 Droll & Lock Bird\n'
    '== EXTRA DECK (2 cards) ==\n'
    '1 Accesscode Talker\n'
    '1 S:P Little Knight';

/// Desktop et mobile.
const GameCopy yugiohCopy = GameCopy(
  name: 'Yu-Gi-Oh!',
  source: 'YGOPRODeck',
  exampleLines: _exampleLines,
  formatHelp: _formatHelp,
  formatHelpShort: _formatHelpShort,
  lineExample: _lineExample,
  trademark: _trademark,
  exampleDecklist: _exampleDecklist,
  dropExtension: '.ydk',
);

/// Web (AC-10) : mêmes textes, la source affichée est Yugipedia.
const GameCopy yugiohWebCopy = GameCopy(
  name: 'Yu-Gi-Oh!',
  source: 'Yugipedia',
  exampleLines: _exampleLines,
  formatHelp: _formatHelp,
  formatHelpShort: _formatHelpShort,
  lineExample: _lineExample,
  trademark: _trademark,
  exampleDecklist: _exampleDecklist,
  dropExtension: '.ydk',
);

/// Vignette d'un artwork (268 × 391). Elle n'est jamais chargée par le
/// réseau : le fournisseur de vignettes des racines desktop et mobile la
/// lit dans le magasin des images gardées (AC-6).
WebShowcaseCard _card(String name, String passcode) => (
  name: name,
  image: Uri.parse(
    'https://images.ygoprodeck.com/images/cards_small/$passcode.jpg',
  ),
);

/// Planche d'exemple de l'accueil : les huit cartes du deck d'exemple.
final List<WebShowcaseCard> yugiohShowcase = [
  _card('Elfnote Lucina', '13597785'),
  _card('Ash Blossom & Joyous Spring', '14558127'),
  _card('Ghost Ogre & Snow Rabbit', '59438931'),
  _card('Effect Veiler', '97268402'),
  _card('Mulcharmy Fuwalos', '42141493'),
  _card('Droll & Lock Bird', '94145022'),
  _card('Accesscode Talker', '86066372'),
  _card('S:P Little Knight', '29301450'),
];

/// Sur le web, la planche d'exemple est vide (places neutres) : Yugipedia
/// ne sert pas de vignettes, et huit originaux d'un mégaoctet à l'ouverture
/// de l'accueil seraient de trop.
GamePresentation yugiohPresentationFor({required bool web}) => web
    ? const GamePresentation(copy: yugiohWebCopy, showcase: [])
    : GamePresentation(copy: yugiohCopy, showcase: yugiohShowcase);

final GamePresentation yugiohPresentation = yugiohPresentationFor(web: kIsWeb);
