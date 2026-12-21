import '../domain/models/forge_settings.dart';
import '../domain/pipeline/forge_event.dart';
import '../domain/decklist_parser.dart';
import '../domain/models/decklist_parse_result.dart';
import '../domain/models/design.dart';
import '../domain/models/card_language.dart';
import '../domain/game/card_format.dart';
import 'game_copy.dart';
import '../domain/game/deck_parser.dart';
import '../../../l10n/fr/formats_fr.dart';
export '../../../l10n/fr/formats_fr.dart';

/// `(PMID) 122p`, ou le nom pour un identifiant par nom.
String notFoundChip(NotFoundCard card) {
  final set = card.setCode;
  final number = card.number;
  if (set != null && number != null) return '(${set.toUpperCase()}) $number';
  return card.name;
}

String upscaleDetail(String model, Scale scale) => '$model, ${scale.label}';

/// « upscayl-standard-4x, ×2 · 17 / 185 » : la carte **en cours** (FT-014).
String upscaleProgressDetail(String model, Scale scale, int done, int total) {
  final current = total == 0 ? 0 : (done + 1).clamp(0, total);
  return '${upscaleDetail(model, scale)} · $current / $total';
}

// --- Écran Terminé desktop (FT-097) ----------------------------------------

/// « Slaughter Specialist (PMID) 122p », ou le nom seul.
String notFoundLine(NotFoundCard card) {
  final set = card.setCode;
  final number = card.number;
  if (set == null || number == null) return card.name;
  return '${card.name} (${set.toUpperCase()}) $number';
}

// --- Écran En cours desktop (FT-096) ---------------------------------------

/// « ×2 · upscayl-standard-4x » ; sans modèle : « ×2 ».
String settingsSummary(ForgeSettings settings) {
  final model = settings.model;
  final base = model == null
      ? settings.scale.label
      : '${settings.scale.label} · $model';
  return base;
}

// --- Moteur d'upscale embarqué (FT-031) --------------------------------------

// --- Sortie et impression (FT-012, maquette refs/impression) ----------------

// --- Réglages v2 (FT-032, maquette refs/reglages-v2) ------------------------

/// Dernier segment d'un chemin, quel que soit le séparateur.
String fileNameOf(String path) {
  final parts = path.split(RegExp(r'[\\/]')).where((s) => s.isNotEmpty);
  return parts.isEmpty ? path : parts.last;
}

// --- Planche de calibrage (FT-057) ------------------------------------------

// --- Couleur d'impression (FT-060, maquette refs/rendu) ----------------------

// --- Upscale de l'illustration (FT-063, maquette refs/rendu A2) -----------

/// `+20` ; `0` à zéro.
String signedValue(int value) => value == 0 ? '0' : '+$value';

// --- Aperçu (FT-009) --------------------------------------------------------

// --- Section Jetons (FT-022, maquette refs/jetons) --------------------------

/// `TAFR 15 · TMKC 3` ou `TAFR 15`.
String tokenCodes(
  String frontSet,
  String frontNumber,
  String? backSet,
  String? backNumber,
) {
  final front = cardCode(frontSet, frontNumber);
  if (backSet == null || backNumber == null) return front;
  return '$front · ${cardCode(backSet, backNumber)}';
}

// --- FT-099 : jetons et « Au dos de » desktop (maquette page 4) -------------

const String tokenHintText =
    '$tokenHintLead$tokenHintSection$tokenHintMiddle$tokenHintExample'
    '$tokenHintTail';

/// Noms d'une paire : `Treasure / Soldier`.
String tokenPairText(String front, String back) => '$front / $back';

/// Codes d'une paire l'un sous l'autre, à côté du compteur : `TAFR 15` puis
/// `TMKC 3`.
String tokenPairCodes(String front, String back) => '$front\n$back';

// --- Répartition des exemplaires (FT-065, maquette refs/exemplaires) --------

/// `CMR 136`.
String cardCode(String set, String number) => '${set.toUpperCase()} $number';

// --- Mes designs (FT-077, maquette refs/designs-perso) ----------------------

/// Magic ; FT-114 : `GameCopy.revertLabel` pour le jeu courant.
final String revertLabel = GameCopy.magic.revertLabel;

String cropSubtitle(String fileName, int width, int height) =>
    '$fileName · $width × $height';

/// « 63:88 », « 59:86 » : le rapport de la carte du jeu.
String cardRatioLabel(CardFormat format) {
  String mm(double v) => v == v.roundToDouble()
      ? v.toInt().toString()
      : v.toString().replaceAll('.', ',');
  return '${mm(format.widthMm)}:${mm(format.heightMm)}';
}

const String cropFitLabel = 'Ajuster';
const String cropForLabel = 'Pour';

/// FT-099 : légende d'une ligne de Mes designs, `Lightning Bolt · 1200 × 900`.
String designRowCaption(Design d) => '${d.cardName} · ${d.size}';

/// Feuille d'import mobile.
// FT-102 (MB10) : feuille « Importer une image » (titre `importDesignLabel`).

// --- Langue des cartes (FT-079, maquette refs/langue) ------------------------

/// La langue à afficher dans les Réglages : la préférée si le jeu courant la
/// propose, sinon l'anglais. Le choix enregistré n'est pas touché, il vaut
/// pour les autres jeux.
CardLanguage shownLanguage(
  List<CardLanguage> offered,
  CardLanguage preferred,
) => offered.contains(preferred) ? preferred : CardLanguage.en;

// --- Langue par carte (FT-080, maquette refs/langue, approche 1) -----------

// --- Voir une carte en grand (FT-084, maquette refs/agrandir, approche 2) ---

/// Ligne Image : « Scryfall png · 745 × 1040 », « Gatherer · 672 × 936 »,
/// « Design perso · 744 × 1039 » ; [size] `null` : sans dimensions.
String zoomImageLabel(String source, String? size) =>
    size == null ? source : '$source · $size';

// --- Repos desktop (FT-092) --------------------------------------------------

const String noCardRecognizedExample = '4 Lightning Bolt (2ED) 162';

/// Ce que le champ decklist contient, lu à chaque saisie : cartes reconnues
/// (somme des quantités, jetons compris, comme `webCountLine`) et lignes non
/// reconnues.
class DecklistDraft {
  const DecklistDraft({
    required this.cardCount,
    required this.unrecognized,
    required this.hasText,
  });

  final int cardCount;
  final List<UnrecognizedLine> unrecognized;

  /// Le champ contient autre chose que des espaces.
  final bool hasText;

  bool get hasCards => cardCount > 0;

  /// X1 : du texte, mais aucune carte.
  bool get noCardRecognized => hasText && !hasCards;
}

DecklistDraft decklistDraft(
  String text, {
  DeckParser parser = const DecklistParser(),
}) {
  if (text.trim().isEmpty) {
    return const DecklistDraft(cardCount: 0, unrecognized: [], hasText: false);
  }
  final result = parser.parse(text);
  return DecklistDraft(
    cardCount: result.entries.fold(0, (sum, e) => sum + e.qty),
    unrecognized: result.unrecognized,
    hasText: true,
  );
}

// FT-098 : Aperçu desktop recomposé (maquette page 3).

String filterSetOption(String code, String name) =>
    '${code.toUpperCase()} · $name';

String splitCodesLegend(List<({int qty, String code})> groups) =>
    groups.map((g) => '${g.qty} × ${g.code}').join(' · ');

/// Ligne de code de la grande carte (A3) : « MH3 275 · 2024 · EN ».
String zoomCodeLine({
  required String code,
  int? year,
  required CardLanguage language,
}) => [code, ?year?.toString(), language.tag].join(' · ');
