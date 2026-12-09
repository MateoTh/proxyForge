import '../../domain/models/deck_entry.dart';
import '../../domain/models/decklist_parse_result.dart';
import '../../domain/models/print_settings.dart';
import '../../domain/print_planner.dart';

// FT-089 : copie et fonctions pures de l'accueil web
// (`refs/web-accueil/maquette/proxyforge-web.dc.html`, direction A).

const String webHeroTitle = 'Vos proxies Magic, prêts à imprimer.';
const String webHeroLine =
    'Collez votre decklist, récupérez un PDF prêt à imprimer et à découper.';
const String webHeroLineMobile =
    'Collez votre decklist, récupérez un PDF prêt à découper.';
const String webReadyTitle = 'Votre decklist';
const String webReadyLine =
    'prête — choisissez les impressions ou forgez directement';
const String webExampleReadyLine = 'exemple — prêt à essayer';
const String webDropLead = 'ou déposez un ';
const String webDropExt = '.txt';
const String webChooseFileLabel = 'Choisir un fichier…';
const String webDecklistPlaceholder =
    '1 Kambal, Profiteering Mayor (OTJ) 211\n4 Lightning Bolt (2ED) 162\n…\n\n'
    'Une carte par ligne : quantité, nom, (SET) et numéro.';
const String webTryExampleLabel = 'Essayer avec un exemple';
const String webExampleLoaded =
    'Exemple chargé — remplacez-le par votre decklist quand vous voulez.';
const String webExampleLoadedMobile =
    'Exemple chargé — remplacez-le quand vous voulez.';
const String webClearLabel = 'Effacer';
const List<String> webGuarantees = [
  'Gratuit, rien à installer',
  'Vraies impressions Scryfall en HD, en français si vous voulez',
  'Seul Scryfall est contacté',
];
const String webHowItWorksLabel = 'Comment ça marche';
const String webHowStepsValue = '3 étapes';
const List<(String, String)> webSteps = [
  (
    'Collez votre decklist',
    'Une carte par ligne : quantité, nom, (SET) et numéro. Un fichier .txt '
        'marche aussi.',
  ),
  (
    'Choisissez les impressions',
    'Toutes les versions Scryfall de chaque carte, en HD, en français si '
        'vous voulez — ou vos propres designs.',
  ),
  (
    'Imprimez et découpez',
    'Un PDF A4 avec fond perdu et repères de coupe, recto-verso possible. '
        'Les jetons sont ajoutés.',
  ),
];
const String webDeliverablesTitle = 'CE QUE VOUS OBTENEZ';
const List<String> webDeliverables = [
  'Un PDF A4, 9 cartes par page, au format réel (63 × 88 mm).',
  'Fond perdu et repères de coupe, pour le massicot ou un plotter '
      '(silhouette).',
  'Recto-verso possible, avec le dos de carte, retournement par le bord '
      'court.',
  'Les jetons de la decklist, détectés et ajoutés.',
  'Les vraies impressions Scryfall, dans la langue choisie.',
];
const String webYourCardsTitle = 'Vos cartes';
const String webYourCardsMobileTitle = 'VOS CARTES';
const String webSeeAllLabel = 'Tout voir';
const String webYourCardsNoteLead =
    "Chaque carte arrive de Scryfall dans l'impression de votre decklist. "
    "Pour en changer, ouvrez l'";
const String webYourCardsNoteStrong = 'Aperçu des cartes';
const String webYourCardsNoteTail = '.';
const String webPreviewCardsLabel = 'Aperçu des cartes';
const String webTrailPasted = 'Decklist collée';
const String webTrailChoose = 'Choisir les impressions';
const String webTrailOptional = '— facultatif';
const String webTrailForge = 'Forger, imprimer, découper';
const String webNoCardRecognized = 'Aucune carte reconnue';
const String webMentionLong =
    'Proxies pour un usage personnel — jouer entre amis, tester un deck —, '
    'pas pour la revente. Images et données : Scryfall. Magic: The Gathering '
    "est une marque de Wizards of the Coast ; proxyforge n'y est pas affilié.";
const String webMentionShort =
    'Usage personnel, pas de revente. Images et données : Scryfall. Magic: '
    'The Gathering est une marque de Wizards of the Coast ; proxyforge n\'y '
    'est pas affilié.';
const String webExampleDecklist =
    '1 Kambal, Profiteering Mayor (OTJ) 211\n'
    '1 Swords to Plowshares (WHO) 212\n'
    '1 Invasion of Tolvada (MOM) 241\n'
    '1 Skyclave Apparition (ZNR) 39\n'
    '1 Sol Ring (C21) 263\n'
    '1 Arcane Signet (C20) 237\n'
    '11 Plains (OTJ) 272\n'
    '8 Swamp (OTJ) 274';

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
final WebShowcaseCard _brokenSky = _cdn(
  'The Broken Sky',
  'back/0/0/00255899-aaaf-46c6-8037-bd0e3c06250c.jpg?1783916950',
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

/// L'éventail : Skyclave, Swords, Kambal.
final List<WebShowcaseCard> webShowcaseFan = [_skyclave, _swords, _kambal];
final WebShowcaseCard webShowcaseFlipFront = _tolvada;
final WebShowcaseCard webShowcaseFlipBack = _brokenSky;

/// Décor de l'accueil téléphone : Swords, Kambal, Tolvada.
final List<WebShowcaseCard> webShowcaseMobile = [_swords, _kambal, _tolvada];

String _plural(int n, String one, String many) => n == 1 ? one : many;

/// « 8 lignes, 25 cartes reconnues » ; « Aucune carte reconnue ».
String webCountLine(DecklistParseResult result) {
  final lines = result.entries.length;
  if (lines == 0) return webNoCardRecognized;
  final cards = result.entries.fold(0, (sum, e) => sum + e.qty);
  return '$lines ${_plural(lines, 'ligne', 'lignes')}, '
      '$cards ${_plural(cards, 'carte reconnue', 'cartes reconnues')}';
}

/// « 71 cartes » ; avec [pages], « 71 cartes · 8 pages A4 » (estimation des
/// rectos de la decklist). « 0 carte », sans pages.
String webCardsMeta(int cards, PrintSettings print, {required bool pages}) {
  final head = '$cards ${_plural(cards, 'carte', 'cartes')}';
  if (!pages || cards == 0) return cards == 0 ? '0 carte' : head;
  final grid = PrintPlanner.grid(
    print.paper,
    print.bleed,
    layout: print.cutLayout,
  );
  final count = (cards / grid.perPage).ceil();
  return '$head · $count ${_plural(count, 'page', 'pages')} '
      '${print.paper.label}';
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

String _mosaicKey(DeckEntry e) {
  final lang = e.lang?.code ?? '';
  final set = e.setCode;
  final number = e.number;
  if (set != null && number != null) return 'p:$set/$number/$lang';
  return 'n:${e.name.toLowerCase()}/$lang';
}

/// Au plus [max] entrées, dans l'ordre de la decklist, doublons fusionnés
/// (quantités additionnées, nom de la première ligne).
List<DeckEntry> webMosaicEntries(DecklistParseResult result, int max) {
  final merged = <String, DeckEntry>{};
  for (final e in result.entries) {
    final key = _mosaicKey(e);
    final first = merged[key];
    if (first == null) {
      merged[key] = e;
    } else {
      merged[key] = DeckEntry(
        qty: first.qty + e.qty,
        name: first.name,
        setCode: first.setCode,
        number: first.number,
        section: first.section,
        back: first.back,
        design: first.design,
        designId: first.designId,
        lang: first.lang,
        resolvedLang: first.resolvedLang,
      );
    }
  }
  return merged.values.take(max).toList();
}
