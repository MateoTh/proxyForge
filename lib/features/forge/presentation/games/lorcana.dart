import 'package:flutter/foundation.dart' show kIsWeb;

import '../../../../l10n/en/game_texts_en.dart';
import '../../../../l10n/fr/game_texts_fr.dart';
import '../../domain/models/display_language.dart';
import '../game_copy.dart';
import '../game_presentation.dart';
import '../showcase_card.dart';

// FT-116 : tout ce que la présentation sait de Lorcana. Les données viennent
// de LorcanaJSON et les images de Ravensburger sur desktop et mobile ; sur le
// web, tout vient de dreamborn.ink, la seule source qu'un navigateur peut
// charger. Jamais un hôte de l'autre plateforme.

const String _exampleLines = '4 Elsa - Snow Queen\n4 Let It Go';

/// Extrait du deck réel « Sonic Boom Infinity »
/// (`dreamborn.ink/decks/41C8dslTkaqNHLEYAFM0`), 25 cartes.
const String _exampleDecklist =
    '4 Tipo - Growing Son\n'
    '4 Tinker Bell - Giant Fairy\n'
    '4 Ariel - Sonic Warrior\n'
    '2 Cogsworth - Grandfather Clock\n'
    '2 Hades - Infernal Schemer\n'
    '4 Sail the Azurite Sea\n'
    '3 Strength of a Raging Fire\n'
    '2 Grab Your Sword';

const GameCopy _desktopCopy = GameCopy(
  name: 'Lorcana',
  source: 'LorcanaJSON',
  imageSource: 'Ravensburger',
  exampleLines: _exampleLines,
  formatHelp: GameTextsFr.lorcanaFormatHelp,
  formatHelpShort: GameTextsFr.oneCardPerLine,
  lineExample: '4 Elsa - Snow Queen',
  trademark: GameTextsFr.lorcanaTrademark,
  exampleDecklist: _exampleDecklist,
);

const GameCopy _webCopy = GameCopy(
  name: 'Lorcana',
  source: 'dreamborn.ink',
  exampleLines: _exampleLines,
  formatHelp: GameTextsFr.lorcanaFormatHelp,
  formatHelpShort: GameTextsFr.oneCardPerLine,
  lineExample: '4 Elsa - Snow Queen',
  trademark: GameTextsFr.lorcanaTrademark,
  exampleDecklist: _exampleDecklist,
);

/// Les textes de Lorcana sur le web ([web]) ou sur desktop et mobile ;
/// FT-130 : dans la langue [language] (français par défaut).
GameCopy lorcanaCopyFor({
  required bool web,
  DisplayLanguage language = DisplayLanguage.fr,
}) {
  final fr = web ? _webCopy : _desktopCopy;
  return switch (language) {
    DisplayLanguage.fr => fr,
    DisplayLanguage.en => fr.translated(
      language: language,
      formatHelp: GameTextsEn.lorcanaFormatHelp,
      formatHelpShort: GameTextsEn.oneCardPerLine,
      trademark: GameTextsEn.lorcanaTrademark,
    ),
  };
}

final GameCopy lorcanaCopy = lorcanaCopyFor(web: kIsWeb);

/// Une carte de la planche : son nom, sa vignette chez Ravensburger (URL
/// relevée dans LorcanaJSON le 2026-12-10) et son identifiant dreamborn.
typedef _Sample = ({String name, String ravensburger, String dreamborn});

const _Sample _tipo = (
  name: 'Tipo - Growing Son',
  ravensburger: 'set5/157_ade0244b87db43956c78d023fea9de1f7e0735b2.jpg',
  dreamborn: '005-157',
);
const _Sample _tinkerBell = (
  name: 'Tinker Bell - Giant Fairy',
  ravensburger: 'set9/188_3514bb302f65377a067f565cb92263845d421dc0.jpg',
  dreamborn: '009-188',
);
const _Sample _ariel = (
  name: 'Ariel - Sonic Warrior',
  ravensburger: 'set9/195_c5cfbac152cccc4f63160739dbb9277510b008e7.jpg',
  dreamborn: '009-195',
);
const _Sample _cogsworth = (
  name: 'Cogsworth - Grandfather Clock',
  ravensburger: 'set2/142_099eb671939713d36bfd0945b75c086edb72236c.jpg',
  dreamborn: '002-142',
);
const _Sample _hades = (
  name: 'Hades - Infernal Schemer',
  ravensburger: 'set9/151_89606004320251c988e166d43089aabedd668f35.jpg',
  dreamborn: '009-151',
);
const _Sample _sail = (
  name: 'Sail the Azurite Sea',
  ravensburger: 'set6/163_1964c890c423a28d61639edae4ffc0c65847a8b4.jpg',
  dreamborn: '006-163',
);

/// Les neuf premières cases de l'exemple, à l'impression que la résolution
/// retient.
const List<_Sample> _sheet = [
  _tipo,
  _tipo,
  _tinkerBell,
  _tinkerBell,
  _ariel,
  _ariel,
  _cogsworth,
  _hades,
  _sail,
];

/// Planche d'exemple de l'accueil : vignettes Ravensburger, ou images
/// dreamborn sur le web ([web]). Une URL qui ne répond plus laisse une place
/// neutre.
List<WebShowcaseCard> lorcanaShowcaseFor({required bool web}) => [
  for (final card in _sheet)
    (
      name: card.name,
      image: Uri.parse(
        web
            ? 'https://cdn.dreamborn.ink/images/en/cards/${card.dreamborn}'
            : 'https://api.lorcana.ravensburger.com/images/en/'
                  '${card.ravensburger}',
      ),
    ),
];

final List<WebShowcaseCard> lorcanaShowcase = lorcanaShowcaseFor(web: kIsWeb);

final GamePresentation lorcanaPresentation = GamePresentation(
  copy: lorcanaCopy,
  copyEn: lorcanaCopyFor(web: kIsWeb, language: DisplayLanguage.en),
  showcase: lorcanaShowcase,
);
