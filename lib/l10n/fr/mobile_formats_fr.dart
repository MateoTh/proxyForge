// FT-130 : le français de l'app, déplacé tel quel depuis
// features/forge/presentation/mobile/mobile_formats.dart (I1).
import '../../features/forge/domain/models/decklist_parse_result.dart';
import '../../features/forge/domain/models/card_language.dart';
import '../../features/forge/domain/models/print_plan.dart';
import '../../features/forge/presentation/cubit/forge_state.dart';
import '../../features/forge/presentation/formats.dart';

const String pasteLabel = 'Coller';

const String forgeLabel = 'Forger';

/// « Ligne 20 non reconnue », « 2 lignes non reconnues » ; `null` sans ligne.
String? mobileUnrecognizedLabel(List<UnrecognizedLine> lines) =>
    switch (lines.length) {
      0 => null,
      1 => 'Ligne ${lines.single.lineNumber} non reconnue',
      final n => '$n lignes non reconnues',
    };

/// Titre de l'entrée d'Accueil et de la barre du Repos ouvert depuis elle.
const String deckFlowTitle = "Proxies d'un deck";

const String deckFlowSubtitle = 'Decklist → PDF à imprimer';

/// Bouton de la ligne decklist de Terminé.
const String copyShortLabel = 'Copier';

/// Titre de la barre d'En cours et de Terminé : le fichier sans extension,
/// sinon « Proxies d'un deck ».
String mobileDeckTitle(DecklistInput input) => switch (input) {
  FileDecklist(:final name) =>
    name.contains('.') ? name.substring(0, name.lastIndexOf('.')) : name,
  _ => deckFlowTitle,
};

/// Aide de l'écran En cours. La copy d'origine promettait un travail en
/// arrière-plan : c'est faux (iOS suspend l'app en ~30 s, et Android sans
/// service au premier plan la suspend aussi). Corrigée le 2026-09-11.
const String mobileRunningHelp =
    'Gardez l’application ouverte jusqu’à la fin de la forge.';

const String previewTitle = 'Aperçu des cartes';

const String printingsLoadingMeta = 'Chargement des impressions…';

const String printingsFailedMeta = 'Impressions indisponibles';

/// FT-126 : « Exemplaire 8 / 11 » en tête de la feuille, et l'aide.
String mobileCopyNav(int index, int total) => 'Exemplaire $index / $total';

const String mobileCopyHint = 'touchez un exemplaire pour le choisir';

/// FT-102 (MB5) : « 18 cartes · 22 exemplaires », puis la langue préférée
/// hors anglais (« · FR ») ou l'avancement de sa recherche (FT-079) ;
/// FT-103 (MB11) : « · 2 jetons », les jetons cochés.
String mobilePreviewSubtitle(
  int unique,
  int total, {
  CardLanguage language = CardLanguage.en,
  LanguageProgress? progress,
  int tokens = 0,
}) {
  final cards = unique == 1 ? '1 carte' : '$unique cartes';
  final copies = total == 1 ? '1 exemplaire' : '$total exemplaires';
  final lang = progress != null
      ? ' · ${languageProgressLabel(progress.language, progress.done, progress.total)}'
      : language == CardLanguage.en
      ? ''
      : ' · ${language.tag}';
  final jetons = switch (tokens) {
    0 => '',
    1 => ' · 1 jeton',
    _ => ' · $tokens jetons',
  };
  return '$cards · $copies$lang$jetons';
}

/// Aide du pied (MB5) : « 1 carte modifiée », sinon la phrase d'usage ;
/// puis les cartes restées en anglais (FT-079).
String mobilePreviewFooter(int modified, {int fallbacks = 0}) {
  final base = modified == 0
      ? 'Toucher une carte pour changer son illustration'
      : modifiedLabel(modified);
  return fallbacks == 0 ? base : '$base · ${fallbacksLabel(fallbacks)}';
}

/// Champ Langue de la feuille (MB9) : « Français (préférée) », « Anglais
/// (seule langue) », ou la langue choisie seule.
String languageFieldLabel(
  CardLanguage language, {
  bool only = false,
  bool preferred = false,
}) => only
    ? '${language.label} (seule langue)'
    : preferred
    ? '${language.label} (préférée)'
    : language.label;

const String sharePdfLabel = 'Partager le PDF';

/// FT-054 : deux fichiers partent ensemble dans la feuille de partage.
const String sharePdfsLabel = 'Partager les PDF';

/// FT-086 : sur le web, le bouton principal du Terminé télécharge.
const String downloadPdfLabel = 'Télécharger le PDF';

const String downloadPdfsLabel = 'Télécharger les PDF';

const String newDecklistLabel = 'Nouvelle decklist';

const String warningsLabel = 'Avertissements';

const String unrecognizedSectionTitle = 'Lignes non reconnues';

const String sheetFillSectionTitle = 'Dernière feuille incomplète';

/// « Recto 1 », « Verso 1 », « Recto 2 »… : numéro de feuille dans la
/// section recto-verso (deux pages par feuille), puis une feuille par page.
String pageLabel(PrintPlan plan, int index) {
  final duplex = plan.duplexPageCount;
  final sheet = index < duplex
      ? index ~/ 2 + 1
      : duplex ~/ 2 + (index - duplex) + 1;
  final side = plan.pages[index].side == PageSide.back ? 'Verso' : 'Recto';
  return '$side $sheet';
}

/// « Slaughter Specialist — carte ignorée ».
String ignoredCardLabel(String name) => '$name — carte ignorée';

/// Aide sous la section Jetons, en trois morceaux (le repère en mono).
const String mobileTokenHintLead =
    'Les jetons restent en anglais. Ajoutez les vôtres dans la decklist sous '
    'une ligne ';
