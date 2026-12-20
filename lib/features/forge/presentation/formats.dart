import '../domain/color_correction.dart';
import '../domain/models/forge_failure.dart';
import '../domain/models/forge_settings.dart';
import '../domain/models/print_plan.dart';
import '../domain/models/print_settings.dart';
import '../domain/print_planner.dart';
import '../domain/silhouette_layout.dart';
import '../domain/pipeline/forge_event.dart';
import '../domain/decklist_parser.dart';
import '../domain/models/decklist_parse_result.dart';
import '../domain/models/design.dart';
import '../domain/models/card_language.dart';
import '../domain/game/card_format.dart';
import 'cubit/forge_state.dart';
import 'game_copy.dart';
import '../domain/game/deck_parser.dart';
import '../../../l10n/fr/formats_fr.dart';
export '../../../l10n/fr/formats_fr.dart';

/// Copie de la decklist réécrite avec les impressions choisies à l'Aperçu
/// (FT-049 sur mobile, FT-052 sur desktop) et sa confirmation.
const String copyDecklistLabel = 'Copier la decklist actualisée';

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

const String bundledEnginePath = 'Intégré à l’application';
const String engineUnavailableLabel = 'Moteur d’upscale indisponible';
const String continueWithoutUpscaleLabel = 'Continuer sans upscale';

/// FT-107 (retour de Matéo) : « Ne pas upscaler » coché, dit sur l'accueil
/// desktop.
const String upscaleOffLabel = 'Upscale désactivé';
const String reactivateUpscaleLabel = 'Réactiver';

/// FT-043 : réglage persistant, indépendant du statut du moteur ci-dessus.
const String skipUpscaleLabel = 'Ne pas upscaler';
const String skipUpscaleHelp =
    'Les cartes sont utilisées telles quelles, sans passer par le moteur '
    'd’upscale.';

// --- Sortie et impression (FT-012, maquette refs/impression) ----------------

String bleedLabel(Bleed bleed) =>
    bleed == Bleed.mm3 ? '3 mm' : '${bleed.mm.toInt()}';

/// FT-100 : « Bord court » (maquette S1), le segmenté tient à 480.
String duplexLabel(Duplex duplex) => switch (duplex) {
  Duplex.off => 'Désactivé',
  Duplex.longEdge => 'Bord long',
  Duplex.shortEdge => 'Bord court',
};

/// Libellé complet du bord (FT-055), là où la largeur n'est pas contrainte :
/// note du groupe Impression, rangée et feuille d'options du mobile.
String duplexEdgeLabel(Duplex duplex) =>
    duplex == Duplex.shortEdge ? 'Bord court' : 'Bord long';

/// Libellés courts (la maquette FT-012 avait « Au verso · Deux faces ·
/// Aucun » — pivot du 2026-09-09 ; FT-081 retire le verso et les deux).
String cutMarksLabel(CutMarks cutMarks) => switch (cutMarks) {
  CutMarks.front => 'Recto',
  CutMarks.none => 'Aucun',
};

const String cutMarksHelp = 'Recto : on découpe côté image.';

const String cutLayoutRowLabel = 'Découpe';

String cutLayoutTooltip(CutLayout layout) => switch (layout) {
  CutLayout.guillotine => 'Grille serrée. Pour couper au massicot.',
  CutLayout.press =>
    'Deux bandes de quatre, écartées. Trait à 1 cm pour aligner la presse.',
  CutLayout.silhouette =>
    'Repères Silhouette, 4 × 2 par A4 ou Letter. La machine découpe avec le '
        'gabarit SCM.',
};

/// FT-081 : où trouver les gabarits de découpe (texte simple, l'app n'ouvre
/// pas d'URL).
const String silhouetteTemplatesNote =
    'Gabarits : github.com/Alan-Cha/silhouette-card-maker, dossier '
    'cutting_templates.';

/// FT-081 : ce que la découpe Silhouette demande dans Silhouette Studio.
String silhouetteNote(PaperSize paper) =>
    'Silhouette : repères au recto, gabarit '
    '${SilhouetteLayout.templateName(paper)} (Silhouette Card Maker), machine '
    '« Cameo 5 » dans Studio.';

/// FT-059 : forme des traits posés sur les cartes, dans les deux découpes.
const String cardMarksRowLabel = 'Traits aux cartes';

String cardMarksLabel(CardMarks marks) => switch (marks) {
  CardMarks.none => 'Aucun',
  CardMarks.straight => 'Droits',
  CardMarks.rounded => 'Arrondis',
};

/// FT-054 : sans dos, les cartes à verso partent dans leur propre fichier.
const String backImageHelp =
    'Aucune — les cartes à verso partent dans un second PDF, recto-verso.';
const String backImageHelpNoDuplex =
    'Sans recto-verso, aucun verso n’est imprimé.';

// --- Réglages v2 (FT-032, maquette refs/reglages-v2) ------------------------

String settingsTabLabel(SettingsTab tab) => switch (tab) {
  SettingsTab.deck => 'Deck',
  SettingsTab.render => 'Rendu',
  SettingsTab.installation => 'Installation',
};

const String engineAutoLabel = 'Détecté automatiquement';

/// FT-100 : titre du groupe Cache des Réglages desktop (maquette S5).
const String cacheImagesTitle = 'Cache des images';
const String noPathLabel = 'Aucun chemin';
const String backNoneLabel = 'Aucune';
const String backCustomLabel = 'Personnalisée';
const String backCustomPickLabel = 'Personnalisée…';

/// Phrase du recto-verso (FT-055), sans point final : l'axe **réellement**
/// appliqué au papier courant, puisque « bord long » ne tombe pas sur le même
/// côté en portrait et en paysage. Rend `null` sans recto-verso — chaque
/// plateforme a sa propre phrase pour ce cas.
///
/// [format] (FT-118) : la carte du jeu ; l'orientation de la grille en
/// dépend.
String? duplexFlipPhrase(
  PrintSettings print, {
  CardFormat format = CardFormat.magic,
}) {
  final hinge = PrintPlanner.hinge(
    PrintPlanner.grid(
      print.paper,
      print.bleed,
      layout: print.cutLayout,
      format: format,
    ).orientation,
    print.duplex,
  );
  if (hinge == null) return null;
  final edge = duplexEdgeLabel(print.duplex);
  return switch (hinge) {
    FlipHinge.horizontal =>
      '$edge : retournement par le haut (calendrier), versos en miroir '
          'haut/bas',
    FlipHinge.vertical =>
      '$edge : retournement par le côté (livre), versos en miroir '
          'gauche/droite',
  };
}

/// Note unique du groupe Impression : recto-verso, puis traits de coupe
/// (« Désactivé » seul quand il n'y a pas de recto-verso).
String printNote(PrintSettings print, {CardFormat format = CardFormat.magic}) {
  final duplexPart = duplexFlipPhrase(print, format: format);
  final silhouette = print.cutLayout == CutLayout.silhouette
      ? silhouetteNote(print.paper)
      : null;
  if (duplexPart == null) {
    return silhouette ?? 'Désactivé : le verso occupe l’emplacement suivant.';
  }
  if (silhouette != null) return '$duplexPart · $silhouette';
  final cutPart = switch (print.cutMarks) {
    CutMarks.front => 'Recto : on découpe côté image.',
    CutMarks.none => 'Aucun trait de coupe.',
  };
  // FT-057 : les quatre repères d'angle sortent du réglage ; FT-081 : au
  // recto seulement (la planche de calibrage les porte des deux côtés).
  return '$duplexPart · $cutPart · $registrationMarksNote';
}

/// FT-100 : note du groupe Impression des Réglages desktop — seulement ce
/// qui informe : le bord de retournement (FT-055) et, en Silhouette, ce que
/// demande la machine (FT-081). `null` sans l'un ni l'autre.
String? settingsPrintNote(
  PrintSettings print, {
  CardFormat format = CardFormat.magic,
}) {
  final flip = duplexFlipPhrase(print, format: format);
  final silhouette = print.cutLayout == CutLayout.silhouette
      ? silhouetteNote(print.paper)
      : null;
  if (flip == null) return silhouette;
  if (silhouette != null) return '$flip · $silhouette';
  return '$flip.';
}

/// Dernier segment d'un chemin, quel que soit le séparateur.
String fileNameOf(String path) {
  final parts = path.split(RegExp(r'[\\/]')).where((s) => s.isNotEmpty);
  return parts.isEmpty ? path : parts.last;
}

// --- Planche de calibrage (FT-057) ------------------------------------------

const String registrationMarksNote = 'Repères d\u2019angle au recto.';

const String calibrationButtonLabel = 'Planche de calibrage';

const String calibrationHelp =
    'Feuille d\u2019essai recto-verso, sans carte : à imprimer pour caler la '
    'machine.';

/// Légende sous le bouton, partagée desktop / mobile : ce qu'est la planche,
/// puis ce qu'est devenue la dernière demandée.
/// FT-100 : phrase à côté du bouton (maquette S1), remplacée par l'état de
/// la planche (FT-057).
const String calibrationInlineHelp =
    'Vérifie l\u2019échelle à 100 % et l\u2019alignement recto-verso.';

String calibrationInlineNote(CalibrationStatus? status) =>
    status == null ? calibrationInlineHelp : calibrationNote(status);

String calibrationNote(CalibrationStatus? status) => switch (status) {
  null => calibrationHelp,
  CalibrationRunning() => 'Écriture de la planche…',
  CalibrationReady(:final path) => 'Planche écrite : ${fileNameOf(path)}',
  CalibrationFailed(:final reason) => 'Planche impossible : $reason',
};

// --- Couleur d'impression (FT-060, maquette refs/rendu) ----------------------

// --- Upscale de l'illustration (FT-063, maquette refs/rendu A2) -----------

const String illustrationGroupTitle = 'Upscale de l\u2019illustration';
const String illustrationMinLabel = 'Texte seul';
const String illustrationMaxLabel = 'Toute la carte';
const String illustrationNote =
    'Le texte est toujours upscalé. En baissant ce réglage, '
    'l\u2019illustration garde le grain de l\u2019image d\u2019origine.';
const String illustrationOffNote = 'Upscale désactivé dans Installation.';

/// `3 cartes en upscale complet`.
String fullUpscaleCount(int n) =>
    n == 1 ? '1 carte en upscale complet' : '$n cartes en upscale complet';

const String colorGroupTitle = 'Couleur d\u2019impression';

const String colorMidtonesLabel = 'Tons moyens';
const String colorVibranceLabel = 'Vibrance';

/// `+20` ; `0` à zéro.
String signedValue(int value) => value == 0 ? '0' : '+$value';

const String colorNeutralNote = 'Couleurs telles quelles.';
const String colorActiveNote =
    'Corrige les impressions sombres. N\u2019ajoutez pas de correction de '
    'couleur dans le pilote de l\u2019imprimante : les deux '
    's\u2019additionneraient.';

String colorNote(ColorPreset preset) =>
    preset == ColorPreset.neutral ? colorNeutralNote : colorActiveNote;

const String renderBefore = 'Avant';
const String renderAfter = 'Après';
const String renderNoDeck = 'Chargez un deck pour voir l\u2019aperçu.';
const String renderFailed =
    'Aperçu indisponible : aucune carte du deck n\u2019a pu être chargée.';

const String colorSheetButtonLabel = 'Planche couleur';
const String colorSheetHelp =
    'Imprimez, plastifiez, comparez, puis choisissez ci-dessus.';
const String colorSheetNoDeck =
    'Chargez un deck : la planche utilise sa première carte.';

/// Légende sous le bouton Planche couleur : aide, ou suite du dernier appui
/// (mêmes phrases que la planche de calibrage, FT-057).
String colorSheetNote(ColorSheetStatus? status, {required bool hasDeck}) =>
    switch (status) {
      null => hasDeck ? colorSheetHelp : colorSheetNoDeck,
      ColorSheetRunning(upscaling: true, :final scales) =>
        'Upscale de la carte d\u2019exemple ($scales)…',
      ColorSheetRunning() => 'Écriture de la planche…',
      ColorSheetReady(:final path) => 'Planche écrite : ${fileNameOf(path)}',
      ColorSheetFailed(:final reason) => 'Planche impossible : $reason',
    };

/// Note du groupe Dos de carte, par priorité : recto-verso désactivé, image personnalisée (aucune note), dos intégré, aucune.
String? backNote({
  required bool duplexOff,
  required bool custom,
  BackPreset? preset,
}) {
  if (duplexOff) return backImageHelpNoDuplex;
  if (custom) return null;
  if (preset != null) return 'Dos ${preset.label} sur tous les versos vides.';
  return backImageHelp;
}

/// FT-100 : ligne de grille des Réglages desktop (maquette S1), papier et
/// orientation en tête : « A4 portrait · 3 × 3 → 9 cartes par feuille ».
/// [format] (FT-118) : la carte du jeu.
String gridSlug(PrintSettings print, {CardFormat format = CardFormat.magic}) {
  final g = PrintPlanner.grid(
    print.paper,
    print.bleed,
    layout: print.cutLayout,
    format: format,
  );
  final orientation = g.orientation == PageOrientation.portrait
      ? 'portrait'
      : 'paysage';
  final shape = g.split == SheetSplit.none
      ? '${g.columns} × ${g.rows}'
      : '2 × (${g.blockColumns} × ${g.blockRows})';
  return '${print.paper.label} $orientation · $shape → ${g.perPage} cartes '
      'par feuille';
}

/// « 6 × 3 → 18 cartes par feuille · paysage », toujours calculée.
/// [format] (FT-118) : la carte du jeu.
String gridIndication(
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
  // Feuille coupée en deux (FT-016) : « 2 × (3 × 3) ».
  final shape = g.split == SheetSplit.none
      ? '${g.columns} × ${g.rows}'
      : '2 × (${g.blockColumns} × ${g.blockRows})';
  return '$shape → ${g.perPage} cartes par feuille · $orientation';
}

/// « — 4 feuilles · A3 · recto-verso, 10 Mo » ; section partielle (FT-015) :
/// « — 2 feuilles · A4 · recto-verso p. 1–2, 1 Mo » ; sans recto-verso :
/// « — 1 feuille · A4, 1 Mo ».
String pdfOutcomeDetail(PdfOutcome pdf) {
  final n = pdf.sheets;
  final sheets = n == 1 || n == 0 ? 'feuille' : 'feuilles';
  final duplex = pdf.duplexPages == 0
      ? ''
      : pdf.duplexPages == pdf.pageCount
      ? ' · recto-verso'
      : ' · recto-verso p. 1–${pdf.duplexPages}';
  return '— $n $sheets · ${pdf.paper}$duplex, ${formatBytes(pdf.bytes)}';
}

String failureTitle(ForgeFailure failure) => switch (failure) {
  SourceUnreachable(:final source) => '$source injoignable',
  NoCardRecognized() => 'Aucune carte reconnue',
  OutputWriteFailed() => 'Écriture impossible',
};

String failureBody(
  ForgeFailure failure, {
  GameCopy copy = GameCopy.magic,
}) => switch (failure) {
  SourceUnreachable(:final host, :final attempts, :final timeoutSeconds) =>
    '$host n’a pas répondu après $attempts tentatives '
        '(délai $timeoutSeconds s). Vérifiez la connexion réseau, puis '
        'relancez.',
  NoCardRecognized(:final lineCount) =>
    copy == GameCopy.magic
        ? 'Aucune des $lineCount lignes lues ne correspond au format attendu '
              '« 1 Nom de la carte (EXT) 123 ». Rien n’a été envoyé à '
              '${copy.source}.'
        : 'Aucune des $lineCount lignes lues ne correspond au format '
              'attendu, par exemple ${copy.lineExample}. Rien n’a été '
              'envoyé à ${copy.source}.',
  OutputWriteFailed(:final path, :final reason) =>
    'Le fichier $path n’a pas pu être écrit : $reason.',
};

// --- Aperçu (FT-009) --------------------------------------------------------

// --- Section Jetons (FT-022, maquette refs/jetons) --------------------------

const String backSelectedLabel = 'Sélectionné';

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

String backPickerCount(int qty) => '× $qty ${qty == 1 ? 'carte' : 'cartes'}';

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

const String cropCutLegend = 'Coupe — bord de la carte, 63 × 88 mm';

/// FT-118 : la même légende, à la taille de la carte du jeu.
String cropCutLegendOf(CardFormat format) =>
    'Coupe — bord de la carte, ${format.label}';

/// « 63:88 », « 59:86 » : le rapport de la carte du jeu.
String cardRatioLabel(CardFormat format) {
  String mm(double v) => v == v.roundToDouble()
      ? v.toInt().toString()
      : v.toString().replaceAll('.', ',');
  return '${mm(format.widthMm)}:${mm(format.heightMm)}';
}

const String cropSafeLegend = 'Marge de sécurité — gardez-y le texte';
const String cropDesktopHint = 'Glisser pour déplacer · molette pour zoomer';
const String cropFitLabel = 'Ajuster';
const String cropForLabel = 'Pour';

const String missingDesignHint = 'Déposez-la ici ou ouvrez la carte';

const String designsDropLabel = 'Déposez des images ici';

/// FT-099 : légende d'une ligne de Mes designs, `Lightning Bolt · 1200 × 900`.
String designRowCaption(Design d) => '${d.cardName} · ${d.size}';

/// Feuille d'import mobile.
// FT-102 (MB10) : feuille « Importer une image » (titre `importDesignLabel`).

const String importMobileLabel = 'Importer';
const String importMobileHint = 'Photos ou fichiers';

// --- Langue des cartes (FT-079, maquette refs/langue) ------------------------

const String languageGroupTitle = 'Langue des cartes';

/// La langue à afficher dans les Réglages : la préférée si le jeu courant la
/// propose, sinon l'anglais. Le choix enregistré n'est pas touché, il vaut
/// pour les autres jeux.
CardLanguage shownLanguage(
  List<CardLanguage> offered,
  CardLanguage preferred,
) => offered.contains(preferred) ? preferred : CardLanguage.en;
final String preferredLanguageNote =
    "S'applique aux cartes dont la langue n'est pas choisie dans l'Aperçu. "
    'Une impression absente dans cette langue reste en anglais. Les jetons '
    'restent en anglais : ${GameCopy.magic.source} ne les traduit pas.';
const String preferredLanguageDefault = 'par défaut';
const String mobileLanguageSheetNote =
    "Les cartes déjà réglées à la main dans l'Aperçu ne changent pas.";
const String tokensInEnglish = '· en anglais';

// --- Langue par carte (FT-080, maquette refs/langue, approche 1) -----------

/// Repère de bande d'une impression absente dans la langue : « pas en FR ».
String notInLanguage(CardLanguage language) => 'pas en ${language.tag}';

// --- Voir une carte en grand (FT-084, maquette refs/agrandir, approche 2) ---

/// Ligne Image : « Scryfall png · 745 × 1040 », « Gatherer · 672 × 936 »,
/// « Design perso · 744 × 1039 » ; [size] `null` : sans dimensions.
String zoomImageLabel(String source, String? size) =>
    size == null ? source : '$source · $size';

// --- Repos desktop (FT-092) --------------------------------------------------

/// Exemple du champ decklist vide, une entrée par ligne.
const List<String> decklistHintLines = [
  '1 Kambal, Profiteering Mayor (OTJ) 211',
  '4 Lightning Bolt (2ED) 162',
  '…',
  'Une carte par ligne : quantité, nom, (SET) et numéro.',
];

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

/// Légende de la planche : « Massicot · A4 · 9 cartes 63 × 88 mm » ;
/// [format] : celui du jeu (EN-006).
String sheetLegend(
  PrintSettings print, {
  CardFormat format = CardFormat.magic,
}) {
  final n = PrintPlanner.grid(
    print.paper,
    print.bleed,
    layout: print.cutLayout,
    format: format,
  ).perPage;
  return '${cutLayoutLabel(print.cutLayout)} · ${print.paper.label} · '
      '$n ${n > 1 ? 'cartes' : 'carte'} ${format.label}';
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
