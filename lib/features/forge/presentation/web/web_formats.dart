import '../../domain/models/deck_entry.dart';
import '../../domain/models/decklist_parse_result.dart';
import '../../domain/models/print_settings.dart';
import '../../domain/models/print_plan.dart';
import '../../domain/print_planner.dart';
import '../formats.dart' show cutLayoutLabel, formatBytes;
import '../game_copy.dart';
import '../../domain/game/game_id.dart';

// FT-089, FT-105 : copie et fonctions pures des accueils web
// (`refs/maquette/forge-7-web.dc.html`, W1 à W4 et W8).

// FT-114 : le titre de l'accueil est dans `game_copy.dart` (trois lignes,
// le nom du jeu au milieu).
const String webDecklistTitle = 'Decklist';
const String webTryExampleShortLabel = 'Essayer un exemple';

const List<String> _steps = [
  '01',
  'Collez votre decklist.',
  '02',
  'Choisissez les artworks.',
  '03',
  'Imprimez et découpez.',
];

/// FT-105 : la ligne d'étapes de l'accueil vide (W1) ; FT-114 : la source
/// du jeu [copy].
List<String> webStepsLineFor(GameCopy copy) => [
  ..._steps,
  'Gratuit, rien à installer, ${copy.onlySource}',
];

/// FT-107 : la ligne d'étapes de l'accueil desktop, qui s'installe ;
/// FT-114 : la source du jeu [copy].
List<String> desktopStepsLineFor(GameCopy copy) => [
  ..._steps,
  'Upscale ×2 à ×4 sur votre machine, ${copy.onlySource}',
];

/// Les lignes d'étapes de Magic.
final List<String> webStepsLine = webStepsLineFor(GameCopy.magic);
final List<String> desktopStepsLine = desktopStepsLineFor(GameCopy.magic);
const String webHeroLine =
    'Collez votre decklist, récupérez un PDF prêt à imprimer et à découper.';
const String webDropLead = 'ou déposez un ';
const String webDropExt = '.txt';
const String webChooseFileLabel = 'Choisir un fichier…';

/// Aide du champ en Magic ; FT-114 : `GameCopy.placeholder` du jeu courant.
final String webDecklistPlaceholder = GameCopy.magic.placeholder;
final String webDecklistPlaceholderMobile = GameCopy.magic.placeholderShort;
const String webTryExampleLabel = 'Essayer avec un exemple';
const String webExampleLoaded =
    'Exemple chargé — remplacez-le par votre decklist quand vous voulez.';
const String webExampleLoadedMobile =
    'Exemple chargé — remplacez-le quand vous voulez.';
const String webClearLabel = 'Effacer';
const String webNoCardRecognized = 'Aucune carte reconnue';

/// Mention légale de Magic ; FT-114 : `GameCopy.mention*` du jeu courant.
final String webMentionLong = GameCopy.magic.mentionLong;
final String webMentionShort = GameCopy.magic.mentionShort;

/// L'exemple de Magic ; FT-114 : `GameCopy.exampleDecklist` du jeu courant.
final String webExampleDecklist = GameCopy.magic.exampleDecklist;

/// Une carte de la vitrine : nom affiché, URL fixe `normal` de
/// `cards.scryfall.io` (relevée le 2026-12-09 ; le CDN d'images n'a pas de
/// limite de débit).
typedef WebShowcaseCard = ({String name, Uri image});

WebShowcaseCard _cdn(String name, String path) =>
    (name: name, image: Uri.parse('https://cards.scryfall.io/normal/$path'));

final WebShowcaseCard _kambal = _cdn(
  'Kambal, Profiteering Mayor',
  'front/d/5/d53a775d-5898-41a8-b404-9b7d4721c6ba.jpg?1783911793',
);
final WebShowcaseCard _swords = _cdn(
  'Swords to Plowshares',
  'front/4/b/4bc8dea8-a6af-4bba-affa-92aca36a8413.jpg?1783914603',
);
final WebShowcaseCard _tolvada = _cdn(
  'Invasion of Tolvada',
  'front/0/0/00255899-aaaf-46c6-8037-bd0e3c06250c.jpg?1783916950',
);
final WebShowcaseCard _skyclave = _cdn(
  'Skyclave Apparition',
  'front/b/8/b83cfbaa-7890-4f6f-878b-4edb45677371.jpg?1783929406',
);
final WebShowcaseCard _solRing = _cdn(
  'Sol Ring',
  'front/4/c/4cbc6901-6a4a-4d0a-83ea-7eefa3b35021.jpg?1783927506',
);
final WebShowcaseCard _signet = _cdn(
  'Arcane Signet',
  'front/1/4/1486170d-4ad3-4318-bf72-f948617d567f.jpg?1783931139',
);
final WebShowcaseCard _plains = _cdn(
  'Plains',
  'front/c/f/cfe51d97-66f6-4ac3-b926-01ab7e4c5686.jpg?1783911771',
);
final WebShowcaseCard _swamp = _cdn(
  'Swamp',
  'front/3/b/3b383b16-8128-4d9e-a0d0-9b8ccc9ad6df.jpg?1783911770',
);

/// Les 9 cartes de la planche, dans l'ordre de la grille.
final List<WebShowcaseCard> webShowcaseSheet = [
  _kambal,
  _swords,
  _tolvada,
  _skyclave,
  _solRing,
  _signet,
  _plains,
  _plains,
  _swamp,
];

/// Image `low` d'une carte sur le CDN de TCGdex (relevée le 2026-12-10).
WebShowcaseCard _tcgdex(String name, String path) => (
  name: name,
  image: Uri.parse('https://assets.tcgdex.net/en/sv/$path/low.png'),
);

final WebShowcaseCard _charizard = _tcgdex('Charizard ex', 'sv03/125');
final WebShowcaseCard _pidgeot = _tcgdex('Pidgeot ex', 'sv03/164');
final WebShowcaseCard _arven = _tcgdex('Arven', 'sv01/166');
final WebShowcaseCard _rareCandy = _tcgdex('Rare Candy', 'sv01/191');

/// SVE 2 n'a pas d'image chez TCGdex : la même énergie en OBF 230.
final WebShowcaseCard _fire = _tcgdex('Basic Fire Energy', 'sv03/230');

/// FT-114 AC-6 : la planche d'exemple de Pokémon, les cartes de son exemple.
final List<WebShowcaseCard> pokemonShowcaseSheet = [
  _charizard,
  _charizard,
  _pidgeot,
  _arven,
  _arven,
  _rareCandy,
  _rareCandy,
  _fire,
  _fire,
];

/// La planche d'exemple du jeu [game].
List<WebShowcaseCard> showcaseFor(GameId game) => switch (game) {
  GameId.magic => webShowcaseSheet,
  GameId.pokemon => pokemonShowcaseSheet,
};

String _plural(int n, String one, String many) => n == 1 ? one : many;

/// FT-105 : slug de la planche, « Massicot · A4 portrait · 3 × 3 » (rangées
/// × colonnes) ; une feuille coupée en deux : « 2 × (2 × 4) ».
String webSheetSlug(PrintSettings print) {
  final g = PrintPlanner.grid(
    print.paper,
    print.bleed,
    layout: print.cutLayout,
  );
  final orientation = g.orientation == PageOrientation.portrait
      ? 'portrait'
      : 'paysage';
  final grid = g.split == SheetSplit.none
      ? '${g.rows} × ${g.columns}'
      : '2 × (${g.blockRows} × ${g.blockColumns})';
  return '${cutLayoutLabel(print.cutLayout)} · ${print.paper.label} '
      '$orientation · $grid';
}

/// « 8 lignes, 25 cartes reconnues » ; « Aucune carte reconnue ».
String webCountLine(DecklistParseResult result) {
  final lines = result.entries.length;
  if (lines == 0) return webNoCardRecognized;
  final cards = result.entries.fold(0, (sum, e) => sum + e.qty);
  return '$lines ${_plural(lines, 'ligne', 'lignes')}, '
      '$cards ${_plural(cards, 'carte reconnue', 'cartes reconnues')}';
}

/// `https://api.scryfall.com/cards/<set>/<numéro>[/<lang>]?format=image&version=normal[&face=back]`.
Uri webCardImageUrl(
  String set,
  String number, {
  String? lang,
  bool back = false,
}) => Uri(
  scheme: 'https',
  host: 'api.scryfall.com',
  pathSegments: ['cards', set, number, ?lang],
  queryParameters: {
    'format': 'image',
    'version': 'normal',
    if (back) 'face': 'back',
  },
);

/// Image d'une ligne de la mosaïque ; `null` sans extension (pas de
/// `/cards/named` : débit limité, langue ignorée).
Uri? webEntryImageUrl(DeckEntry entry) {
  final set = entry.setCode;
  final number = entry.number;
  if (set == null || number == null) return null;
  return webCardImageUrl(set, number, lang: entry.lang?.code);
}

// FT-106 : forge, résultat et réglages web (W5 à W7).

/// W5 : sous les étapes.
const String webRunNote =
    'Gardez cet onglet ouvert : tout se passe dans votre navigateur.';

/// W6 : « Télécharger le PDF » ; deux PDF (FT-054) : « Télécharger les PDF ».
String webDownloadPdfLabel(int pdfs) =>
    pdfs > 1 ? 'Télécharger les PDF' : 'Télécharger le PDF';

const String webOpenInTabLabel = 'Ouvrir dans un onglet';

/// W6 : rappel d'impression, « Imprimez à **100 %**, … ».
const String webPrintReminderLead = 'Imprimez à ';
const String webPrintReminderStrong = '100 %';

String webPrintReminderTail(Duplex duplex) {
  final edge = switch (duplex) {
    Duplex.off => '',
    Duplex.longEdge => ' ; recto-verso sur le bord long',
    Duplex.shortEdge => ' ; recto-verso sur le bord court',
  };
  return ', sans mise à l’échelle$edge. Premier tirage ? Imprimez d’abord '
      'la planche de calibrage (Réglages).';
}

/// W7 : l'onglet Installation sur le web.
const String webBrowserTabLabel = 'Ce navigateur';
const String webImagesTitle = 'Images';
const String webImagesKept = 'Gardées le temps de la visite';

/// « 19 images · 14 Mo ».
String webCacheLine(int images, int bytes) =>
    '$images images · ${formatBytes(bytes)}';

const String webSettingsKeptTitle = 'Réglages';
final String webSettingsKept = webSettingsKeptFor(GameCopy.magic);

/// FT-114 : [webSettingsKept] pour la source du jeu [copy].
String webSettingsKeptFor(GameCopy copy) =>
    'Vos réglages et vos designs perso sont gardés dans ce navigateur. Rien '
    'n’est envoyé ailleurs : ${copy.onlySource}';
const String webOnWebTitle = 'Sur le web';
const String webOnWebNote =
    'Pas d’upscale ni de dossier de sortie : les cartes sont imprimées en '
    '745 × 1040 et le PDF se télécharge. L’upscale ×2 à ×4 se fait sur '
    'proxyforge Desktop.';

// --- FT-110 : lien de la version Windows ----------------------------------

/// Dernier installeur Windows publié (version normale, nom fixe).
const String windowsDownloadUrl =
    'https://github.com/MateoTh/proxyForge/releases/latest/download/'
    'proxyforge-windows-setup.exe';
const String windowsDownloadLabel = 'Version Windows';
const String windowsDownloadTooltip =
    'Télécharger proxyforge pour Windows — upscale ×2 à ×4';
