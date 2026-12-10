import '../game_copy.dart';
import '../game_presentation.dart';
import '../showcase_card.dart';

// FT-118 : tout ce que la présentation sait de Yu-Gi-Oh! sur desktop et
// mobile (YGOPRODeck). Seul ce fichier change avec le jeu.

const GameCopy yugiohCopy = GameCopy(
  name: 'Yu-Gi-Oh!',
  source: 'YGOPRODeck',
  exampleLines: '3 Ash Blossom & Joyous Spring\n1 Accesscode Talker',
  formatHelp:
      'Une carte par ligne : quantité et nom. Un fichier .ydk ou un lien '
      'ydke:// se colle tel quel.',
  formatHelpShort: 'Une carte par ligne, ou un .ydk.',
  lineExample: '3 Ash Blossom & Joyous Spring',
  trademark:
      'Yu-Gi-Oh! est une marque de Konami Digital Entertainment et de '
      'Shueisha ; © Studio Dice/SHUEISHA, TV TOKYO, KONAMI. proxyforge n\'y '
      'est pas affilié.',
  // Extrait du deck « Ars Magna Elfnote » du YCS Santiago (deck 748906 de
  // YGOPRODeck), au format « Export to List ».
  exampleDecklist:
      '== MONSTER CARDS (16 cards) ==\n'
      '3 Elfnote Lucina\n'
      '3 Ash Blossom & Joyous Spring\n'
      '3 Ghost Ogre & Snow Rabbit\n'
      '3 Effect Veiler\n'
      '3 Mulcharmy Fuwalos\n'
      '1 Droll & Lock Bird\n'
      '== EXTRA DECK (2 cards) ==\n'
      '1 Accesscode Talker\n'
      '1 S:P Little Knight',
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

final GamePresentation yugiohPresentation = GamePresentation(
  copy: yugiohCopy,
  showcase: yugiohShowcase,
);
