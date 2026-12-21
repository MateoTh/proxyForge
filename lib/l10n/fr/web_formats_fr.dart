// FT-130 : le français de l'app, déplacé tel quel depuis
// features/forge/presentation/web/web_formats.dart (I1 : au caractère près).
import '../../features/forge/domain/game/card_format.dart';
import '../../features/forge/domain/models/decklist_parse_result.dart';
import '../../features/forge/domain/models/print_plan.dart';
import '../../features/forge/domain/models/print_settings.dart';
import '../../features/forge/domain/print_planner.dart';
import '../../features/forge/presentation/game_copy.dart';
import 'formats_fr.dart';
import '../../features/forge/presentation/formats.dart' show formatBytes;
import '../../features/forge/presentation/web/web_formats.dart';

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

const String webHeroLine =
    'Collez votre decklist, récupérez un PDF prêt à imprimer et à découper.';

const String webDropLead = 'ou déposez un ';

const String webChooseFileLabel = 'Choisir un fichier…';

const String webTryExampleLabel = 'Essayer avec un exemple';

const String webExampleLoaded =
    'Exemple chargé — remplacez-le par votre decklist quand vous voulez.';

const String webExampleLoadedMobile =
    'Exemple chargé — remplacez-le quand vous voulez.';

const String webClearLabel = 'Effacer';

const String webNoCardRecognized = 'Aucune carte reconnue';

/// FT-105 : slug de la planche, « Massicot · A4 portrait · 3 × 3 » (rangées
/// × colonnes) ; une feuille coupée en deux : « 2 × (2 × 4) ».
/// [format] (FT-118) : la carte du jeu.
String webSheetSlug(
  PrintSettings print, {
  CardFormat format = CardFormat.magic,
}) {
  final g = PrintPlanner.grid(
    print.paper,
    print.bleed,
    layout: print.cutLayout,
    format: format,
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

String _plural(int n, String one, String many) => n == 1 ? one : many;

const String windowsDownloadLabel = 'Version Windows';

const String windowsDownloadTooltip =
    'Télécharger proxyforge pour Windows — upscale ×2 à ×4';

/// FT-129 : libellé lu de la marque de la barre (lecteurs d'écran), seul
/// texte de FT-129 ; aucune infobulle.
const String homeButtonLabel = 'Revenir à l\'accueil';

const String webDecklistTitle = 'Decklist';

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

/// FT-114 : [webSettingsKept] pour la source du jeu [copy].
String webSettingsKeptFor(GameCopy copy) =>
    'Vos réglages et vos designs perso sont gardés dans ce navigateur. Rien '
    'n’est envoyé ailleurs : ${copy.onlySource}';

const String webOnWebTitle = 'Sur le web';

const String webOnWebNote =
    'Pas d’upscale ni de dossier de sortie : les cartes sont imprimées en '
    '745 × 1040 et le PDF se télécharge. L’upscale ×2 à ×4 se fait sur '
    'proxyforge Desktop.';
