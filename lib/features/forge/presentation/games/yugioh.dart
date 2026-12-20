import 'package:flutter/foundation.dart' show kIsWeb;

import '../../../../l10n/en/game_texts_en.dart';
import '../../../../l10n/fr/game_texts_fr.dart';
import '../../domain/models/display_language.dart';
import '../game_copy.dart';
import '../game_presentation.dart';
import '../showcase_card.dart';

// FT-118 : tout ce que la présentation sait de Yu-Gi-Oh!. La source n'est
// pas la même partout : YGOPRODeck sur desktop et mobile, Yugipedia sur le
// web. Seul ce fichier change avec le jeu.

const String _exampleLines =
    '3 Ash Blossom & Joyous Spring\n1 Accesscode Talker';
const String _lineExample = '3 Ash Blossom & Joyous Spring';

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
  formatHelp: GameTextsFr.yugiohFormatHelp,
  formatHelpShort: GameTextsFr.yugiohFormatHelpShort,
  lineExample: _lineExample,
  trademark: GameTextsFr.yugiohTrademark,
  exampleDecklist: _exampleDecklist,
  dropExtension: '.ydk',
);

/// Web (AC-10) : mêmes textes, la source affichée est Yugipedia.
const GameCopy yugiohWebCopy = GameCopy(
  name: 'Yu-Gi-Oh!',
  source: 'Yugipedia',
  exampleLines: _exampleLines,
  formatHelp: GameTextsFr.yugiohFormatHelp,
  formatHelpShort: GameTextsFr.yugiohFormatHelpShort,
  lineExample: _lineExample,
  trademark: GameTextsFr.yugiohTrademark,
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

/// Vignette 300 px d'un fichier de Yugipedia ([file] : `a/ab/Nom.png`).
/// Le wiki ne fabrique aucune vignette à la demande : celle-ci existe parce
/// que ses pages de cartes l'affichent (relevé du 2026-12-14). Elle passe
/// par le cache de la visite comme toute image de `img.yugipedia.com`.
WebShowcaseCard _yugipedia(String name, String file) => (
  name: name,
  image: Uri.parse(
    'https://img.yugipedia.com/thumb/$file/300px-${file.split('/').last}',
  ),
);

/// FT-127 : la planche d'exemple du web, les mêmes huit cartes en vignettes
/// 300 px de Yugipedia (2,4 Mo en tout ; les originaux en font 6,7).
final List<WebShowcaseCard> yugiohWebShowcase = [
  _yugipedia('Elfnote Lucina', '4/43/ElfnoteLucina-MAMS-EN-UR-1E.png'),
  _yugipedia(
    'Ash Blossom & Joyous Spring',
    '6/66/AshBlossomJoyousSpring-LAVD-EN-C-1E.png',
  ),
  _yugipedia(
    'Ghost Ogre & Snow Rabbit',
    '0/0f/GhostOgreSnowRabbit-RA05-EN-UR-1E.png',
  ),
  _yugipedia('Effect Veiler', 'e/eb/EffectVeiler-LAVD-EN-C-1E.png'),
  _yugipedia('Mulcharmy Fuwalos', '1/1f/MulcharmyFuwalos-LAVD-EN-C-1E.png'),
  _yugipedia('Droll & Lock Bird', 'b/b0/DrollLockBird-LAVD-EN-C-1E.png'),
  _yugipedia('Accesscode Talker', '2/23/AccesscodeTalker-LAVD-EN-UR-1E.png'),
  _yugipedia('S:P Little Knight', 'e/e6/SPLittleKnight-MAMO-EN-UR-1E.png'),
];

/// Desktop et mobile : YGOPRODeck, lu dans le magasin. Web : Yugipedia
/// (FT-127, qui remplace la planche vide de FT-118 AC-10).
GamePresentation yugiohPresentationFor({required bool web}) => web
    ? GamePresentation(
        copy: yugiohWebCopy,
        copyEn: _english(yugiohWebCopy),
        showcase: yugiohWebShowcase,
      )
    : GamePresentation(
        copy: yugiohCopy,
        copyEn: _english(yugiohCopy),
        showcase: yugiohShowcase,
      );

/// FT-130 : les textes de Yu-Gi-Oh! en anglais.
GameCopy _english(GameCopy fr) => fr.translated(
  language: DisplayLanguage.en,
  formatHelp: GameTextsEn.yugiohFormatHelp,
  formatHelpShort: GameTextsEn.yugiohFormatHelpShort,
  trademark: GameTextsEn.yugiohTrademark,
);

final GamePresentation yugiohPresentation = yugiohPresentationFor(web: kIsWeb);
