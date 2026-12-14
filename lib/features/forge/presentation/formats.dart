import 'package:flutter/foundation.dart';

import '../domain/color_correction.dart';
import '../domain/models/forge_failure.dart';
import '../domain/models/related_part.dart';
import '../domain/models/forge_settings.dart';
import '../domain/models/pdf_document.dart';
import '../domain/models/print_plan.dart';
import '../domain/models/print_settings.dart';
import '../domain/print_planner.dart';
import '../domain/silhouette_layout.dart';
import '../domain/models/printing.dart';
import '../domain/pipeline/forge_event.dart';
import '../domain/crop_frame.dart';
import '../domain/decklist_parser.dart';
import '../domain/models/decklist_parse_result.dart';
import '../domain/design_library.dart';
import '../domain/models/design.dart';
import '../domain/models/card_language.dart';
import '../domain/game/card_format.dart';
import 'cubit/forge_state.dart';
import 'game_copy.dart';
import '../domain/game/deck_parser.dart';

const String _nbsp = ' ';

/// Copie de la decklist réécrite avec les impressions choisies à l'Aperçu
/// (FT-049 sur mobile, FT-052 sur desktop) et sa confirmation.
const String copyDecklistLabel = 'Copier la decklist actualisée';
const String decklistCopiedLabel = 'Decklist copiée';

/// `412 Mo` sous 1 Go (entier), sinon `1,3 Go` (une décimale, virgule).
/// Unités décimales comme le script (`/1e6`). Espace insécable.
String formatBytes(int bytes) {
  if (bytes < 1000000000) {
    return '${(bytes / 1000000).round()}${_nbsp}Mo';
  }
  final go = (bytes / 1000000000).toStringAsFixed(1).replaceAll('.', ',');
  return '$go${_nbsp}Go';
}

/// `(PMID) 122p`, ou le nom pour un identifiant par nom.
String notFoundChip(NotFoundCard card) {
  final set = card.setCode;
  final number = card.number;
  if (set != null && number != null) return '(${set.toUpperCase()}) $number';
  return card.name;
}

String parseDetail(int lineCount, int cardCount) =>
    '$lineCount lignes, $cardCount cartes';

String resolveDetail(int uniqueCount, int batchIndex, int batchCount) =>
    '$uniqueCount cartes uniques, lot $batchIndex/$batchCount';

String downloadDetail(int done, int total, int cacheHits) =>
    '$done / $total images ($cacheHits depuis le cache)';

String upscaleDetail(String model, Scale scale) => '$model, ${scale.label}';

/// FT-109 : temps restant pas encore fiable.
const String estimatingLabel = 'Estimation…';

/// FT-109 : « moins d'une minute », « environ 12 min », « environ 1 h 05 »
/// (arrondi à la minute) ; `null` : « Estimation… ».
String remainingLabel(Duration? remaining) {
  if (remaining == null) return estimatingLabel;
  if (remaining < const Duration(minutes: 1)) return "moins d'une minute";
  final minutes = (remaining.inSeconds / 60).round();
  if (minutes < 60) return 'environ $minutes min';
  final m = (minutes % 60).toString().padLeft(2, '0');
  return 'environ ${minutes ~/ 60} h $m';
}

/// « upscayl-standard-4x, ×2 · 17 / 185 » : la carte **en cours** (FT-014).
String upscaleProgressDetail(String model, Scale scale, int done, int total) {
  final current = total == 0 ? 0 : (done + 1).clamp(0, total);
  return '${upscaleDetail(model, scale)} · $current / $total';
}

/// « realesrgan-x4plus, ×2 · illustration 50 % · 33 / 75 » (FT-069) : la
/// carte **en cours** ; terminé, sans compteur.
String blendDetail(
  String model,
  Scale scale,
  int percent, {
  int? done,
  int? total,
}) {
  final base = '${upscaleDetail(model, scale)} · illustration $percent %';
  if (done == null || total == null) return base;
  final current = total == 0 ? 0 : (done + 1).clamp(0, total);
  return '$base · $current / $total';
}

// --- Écran Terminé desktop (FT-097) ----------------------------------------

const doneStatusLabel = 'Terminé';
const copyDecklistShortLabel = 'Copier la decklist';
const decklistCopiedToast =
    'Decklist copiée — collez-la dans Moxfield, Archidekt…';
const doneEditDecklistLabel = 'Modifier la decklist';

/// « 3 planches » : le héros de Terminé.
String sheetsLabel(int n) => n > 1 ? '$n planches' : '$n planche';

/// « · 22 cartes · 8 Mo », après le nom du PDF.
String doneFileDetail({required int cards, required int bytes}) =>
    ' · $cards ${cards > 1 ? 'cartes' : 'carte'} · ${formatBytes(bytes)}';

/// Phrase de la ligne decklist ; `null` sans artwork changé.
String? changedArtworksLabel(int n) => switch (n) {
  <= 0 => null,
  1 => '1 artwork changé : la decklist a été mise à jour.',
  _ => '$n artworks changés : la decklist a été mise à jour.',
};

/// Légende d'une planche : « p. 3 », ou « recto-verso · p. 3 » quand le plan
/// est scindé en deux PDF (FT-054).
String doneSheetCaption(int page, PdfDocumentKind kind) => switch (kind) {
  PdfDocumentKind.single => 'p. $page',
  PdfDocumentKind.duplex => 'recto-verso · p. $page',
  PdfDocumentKind.simplex => 'recto · p. $page',
};

/// Note d'une ligne non reconnue dans les avertissements dépliés.
String unrecognizedNote(int line) => 'ligne $line · ignorée';

const notFoundNote = 'absente du PDF';

/// « Slaughter Specialist (PMID) 122p », ou le nom seul.
String notFoundLine(NotFoundCard card) {
  final set = card.setCode;
  final number = card.number;
  if (set == null || number == null) return card.name;
  return '${card.name} (${set.toUpperCase()}) $number';
}

// --- Écran En cours desktop (FT-096) ---------------------------------------

/// Unités du compteur géant.
const counterImages = 'images';
const counterCards = 'cartes';

/// « 18 trouvées, 1 introuvable » ; sans introuvable : « 19 trouvées ».
String resolvedDetail(int found, int notFound) {
  final base = '$found ${found > 1 ? 'trouvées' : 'trouvée'}';
  if (notFound == 0) return base;
  return '$base, $notFound ${notFound > 1 ? 'introuvables' : 'introuvable'}';
}

/// « 7 depuis le cache » : le compteur est dans le héros.
String cacheHitsDetail(int cacheHits) => '$cacheHits depuis le cache';

/// « 19 / 19 images » : téléchargement terminé.
String downloadDoneDetail(int total) => '$total / $total images';

/// « ×2 », ou « ×2 · illustration 50 % » pendant le mélange (FT-069).
String upscaleRunDetail(Scale scale, {int? blendPercent}) =>
    blendPercent == null
    ? scale.label
    : '${scale.label} · illustration $blendPercent %';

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

String cutLayoutLabel(CutLayout layout) => switch (layout) {
  CutLayout.guillotine => 'Massicot',
  CutLayout.press => 'Presse',
  CutLayout.silhouette => 'Silhouette',
};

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
const String unknownFrameTooltip = 'Cadre non reconnu : upscale complet';

/// `3 cartes en upscale complet`.
String fullUpscaleCount(int n) =>
    n == 1 ? '1 carte en upscale complet' : '$n cartes en upscale complet';

const String colorGroupTitle = 'Couleur d\u2019impression';

String colorPresetLabel(ColorPreset preset) => switch (preset) {
  ColorPreset.neutral => 'Neutre',
  ColorPreset.bright => 'Lumineux',
  ColorPreset.vivid => 'Vif',
  ColorPreset.custom => 'Personnalisé',
};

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

const String previewPrintColorsLabel = 'Couleurs d\u2019impression';
const String previewPrintColorsFooter =
    'Vignettes en couleurs d\u2019impression';

/// `Vif · +15 · +25 %`.
String previewPrintColorsDetail(PrintSettings print) =>
    '${colorPresetLabel(print.colorPreset)} · ${print.colorCorrection.summary}';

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

/// Nom affiché dans le résumé de run. « Decklist collée » est une copy
/// arbitrée (absente de la maquette).
String inputDisplayName(DecklistInput input) => switch (input) {
  FileDecklist(:final name) => name,
  PastedDecklist() => 'Decklist collée',
  NoDecklist() => '',
};

/// Détail de l'étape 5 pendant la conversion des images du PDF (FT-011).
String pdfDetail(int done, int total) => 'PDF · $done / $total images';

String stepTitle(ForgeStep step, {GameCopy copy = GameCopy.magic}) =>
    switch (step) {
      ForgeStep.parse => 'Lecture de la decklist',
      ForgeStep.resolve => copy.resolveStep,
      ForgeStep.download => 'Téléchargement',
      ForgeStep.upscale => 'Upscale',
      ForgeStep.pdf => 'Mise en page du PDF',
    };

/// EN-005 : sur le web, le fichier se télécharge — pas de Finder ni
/// d'Explorateur.
String revealLabel(TargetPlatform platform, {bool isWeb = false}) => isWeb
    ? webRevealLabel
    : platform == TargetPlatform.windows
    ? 'Révéler dans l’Explorateur'
    : 'Révéler dans le Finder';

/// Libellé des boutons « Révéler » sur le web (EN-005 AC-8).
const String webRevealLabel = 'Télécharger';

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

/// Corps de la section « Upscale ignoré », selon la raison. La mention
/// `745×1040` est rendue en mono par le panneau ; ici le texte qui précède.
String upscaleSkippedLead(UpscaleSkipReason reason) => switch (reason) {
  UpscaleSkipReason.failed =>
    'le moteur d’upscale a échoué, le PDF contient les images brutes ',
  UpscaleSkipReason.notInstalled =>
    'Moteur d’upscale indisponible, le PDF contient les images brutes ',
  UpscaleSkipReason.skippedByUser =>
    'Upscale désactivé dans les réglages, le PDF contient les images brutes ',
};

// --- Aperçu (FT-009) --------------------------------------------------------

/// « 2 lignes non reconnues, 1 introuvable, 8 places libres » — parties non
/// nulles, jointes.
String warningsSummary({
  required int unrecognized,
  required int notFound,
  int freeSlots = 0,
}) {
  final parts = <String>[
    if (unrecognized == 1) '1 ligne non reconnue',
    if (unrecognized > 1) '$unrecognized lignes non reconnues',
    if (notFound == 1) '1 carte introuvable',
    if (notFound > 1) '$notFound cartes introuvables',
    if (freeSlots == 1) '1 place libre',
    if (freeSlots > 1) '$freeSlots places libres',
  ];
  return parts.join(', ');
}

/// Conseil de remplissage de la dernière feuille (FT-017).
String sheetFillText(SheetFill f) {
  final sheets = f.sheets == 1
      ? '1 feuille ${f.paper}'
      : '${f.sheets} feuilles ${f.paper}';
  final free = f.free == 1 ? '1 place libre' : '${f.free} places libres';
  final where = f.sheets == 1 ? '' : ' sur la dernière';
  final add = f.free == 1 ? '1 carte' : '${f.free} cartes';
  return '${f.cards} cartes, $sheets de ${f.perSheet} places : $free$where. '
      'Ajoutez $add pour la remplir.';
}

// --- Section Jetons (FT-022, maquette refs/jetons) --------------------------

const String tokenSectionTitle = 'Jetons';
const String tokenDetecting = 'Détection…';
const String tokenCheckAllLabel = 'Tout cocher';
const String tokenUncheckAllLabel = 'Tout décocher';
const String changeBackLabel = 'Changer le dos';
const String addBackLabel = 'Ajouter un dos';
const String alreadyDuplexLabel = 'Déjà recto-verso';

/// FT-064 : infobulle / libellé d'accessibilité du badge ⧉ de l'Aperçu.
String dfcFlipLabel({required bool flipped}) =>
    flipped ? 'Voir le recto' : 'Voir le verso';
const String noBackLabel = 'Aucun — simple face';
const String backSelectedLabel = 'Sélectionné';

/// ` · 6 jetons` à la suite du résumé de run ; rien à 0.
String tokenCountSuffix(int count) => switch (count) {
  0 => '',
  1 => ' · 1 jeton',
  _ => ' · $count jetons',
};

String _tokensWord(int n) => n == 1 ? '1 jeton' : '$n jetons';

/// `6 jetons · 3 cartes recto-verso` ; `6 jetons` en simple face ou sans
/// paire.
String tokenSectionMeta({
  required int tokens,
  required int pairs,
  required bool duplex,
}) {
  final base = _tokensWord(tokens);
  if (!duplex || pairs == 0) return base;
  return '$base · $pairs ${pairs == 1 ? 'carte' : 'cartes'} recto-verso';
}

/// Étiquette de nature ; un jeton strict n'en a pas.
String? tokenKindLabel(CardKind kind) => switch (kind) {
  CardKind.card || CardKind.token => null,
  CardKind.emblem => 'Emblème',
  CardKind.dungeon => 'Donjon',
  CardKind.helper => 'Aide',
};

String tokenModeLabel(TokenMode mode) => switch (mode) {
  TokenMode.single => 'Simple face',
  TokenMode.duplex => 'Recto-verso',
};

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

String backPickerTitle(String name) => 'Au dos de $name';

String backPickerCount(int qty) => '× $qty ${qty == 1 ? 'carte' : 'cartes'}';

String busyWithLabel(String frontName) => 'au dos de $frontName';

// --- FT-099 : jetons et « Au dos de » desktop (maquette page 4) -------------

/// Méta de la section en simple face : `2 détectés · 1 à imprimer` (jetons
/// cochés).
String tokenDetectedMeta(int detected, int printed) =>
    '$detected ${detected == 1 ? 'détecté' : 'détectés'} · $printed à imprimer';

/// Aide sous la grille des jetons, en quatre morceaux (passages en mono).
const String tokenHintLead =
    'Ajoutez vos propres jetons dans la decklist sous une ligne ';
const String tokenHintSection = '// Jetons';
const String tokenHintMiddle = ', par exemple ';
const String tokenHintExample = '2 Treasure (TAFR) 15';
const String tokenHintTail = '. Les jetons restent en anglais.';
const String tokenHintText =
    '$tokenHintLead$tokenHintSection$tokenHintMiddle$tokenHintExample'
    '$tokenHintTail';

/// Noms d'une paire : `Treasure / Soldier`.
String tokenPairText(String front, String back) => '$front / $back';

/// Codes d'une paire l'un sous l'autre, à côté du compteur : `TAFR 15` puis
/// `TMKC 3`.
String tokenPairCodes(String front, String back) => '$front\n$back';

const String backPickerNoneLabel = 'Aucun';
const String backPickerNoneCaption = 'simple face';

String modifiedLabel(int count) => switch (count) {
  0 => '',
  1 => '1 carte modifiée',
  _ => '$count cartes modifiées',
};

// --- Répartition des exemplaires (FT-065, maquette refs/exemplaires) --------

/// Légende d'une carte répartie : `11 = 5 + 6`.
String splitLegend(List<int> quantities) =>
    '${quantities.fold(0, (a, b) => a + b)} = ${quantities.join(' + ')}';

const String applyToLabel = 'Appliquer à';

String applyOfLabel(int total) => 'sur $total';

/// À la place du compteur, pour un groupe d'un seul exemplaire.
const String singleCopyLabel = '1 exemplaire';

/// En-tête du panneau d'une carte répartie : `· groupe BLB 262`.
String groupHeader(String code) => '· groupe $code';

/// Infobulle d'une impression selon le compteur.
String applyTooltip(int n, {required int total}) => n >= total
    ? 'Appliquer à tous les exemplaires'
    : 'Appliquer à ${_copies(n)}';

const String regroupLabel = 'Tout regrouper';

String regroupTooltip(int total, String code) =>
    'Remettre les $total exemplaires sur $code';

const String undoLabel = 'Annuler';

String undoMessage(PreviewUndo undo) => switch (undo.kind) {
  PreviewUndoKind.merged => 'Groupes fusionnés : ${undo.qty} × ${undo.code}',
  PreviewUndoKind.regrouped =>
    '${undo.name} regroupé : ${undo.qty} × ${undo.code}',
  PreviewUndoKind.designImported =>
    '${undo.name} appliquée à ${_copies(undo.qty)} · ajoutée à Mes designs',
  PreviewUndoKind.designApplied =>
    '${undo.name} appliquée à ${_copies(undo.qty)}',
  PreviewUndoKind.languageApplied => languageAppliedMessage(undo),
  PreviewUndoKind.appliedToAll =>
    '${undo.code} appliquée aux ${undo.qty} exemplaires de ${undo.name}',
};

/// Note sous la bande de la feuille mobile, quand n < N.
String sheetApplyNote(int n, {required int total, required String code}) {
  final rest = total - n;
  final others = rest == 1
      ? "l'autre garde $code"
      : 'les $rest autres gardent $code';
  return 'Touchez une impression pour y placer ${_copies(n)} ; $others.';
}

String _copies(int n) => n == 1 ? '1 exemplaire' : '$n exemplaires';

/// « 0 impression », « 1 impression », « 6 impressions » (zéro au singulier).
String printingsMeta(int count) =>
    count <= 1 ? '$count impression' : '$count impressions';

/// `CMR 136`.
String cardCode(String set, String number) => '${set.toUpperCase()} $number';

/// Étiquette de cadre, une seule, par priorité (FT-009 AC-5).
String? frameLabel(Printing p) => frameLabelOf(
  frameEffects: p.frameEffects,
  borderColor: p.borderColor,
  promo: p.promo,
  fullArt: p.fullArt,
);

/// [frameLabel] à partir des champs (FT-084 : aussi pour une tuile).
String? frameLabelOf({
  required List<String> frameEffects,
  required String? borderColor,
  required bool promo,
  bool fullArt = false,
}) {
  if (frameEffects.contains('inverted')) return 'Cadre inversé';
  if (frameEffects.contains('extendedart')) return 'Bordure étendue';
  if (borderColor == 'borderless') return 'Sans bordure';
  // FT-116 : cadres Lorcana (aucun effet de cadre Scryfall ne porte ces noms).
  if (frameEffects.contains('enchanted')) return 'Enchantée';
  if (frameEffects.contains('epic')) return 'Épique';
  if (frameEffects.contains('iconic')) return 'Iconique';
  // FT-124 : `full_art` de Scryfall (maquette : « Pleine illustration »).
  if (fullArt) return filterFullArtLabel;
  if (promo) return 'Promo';
  return null;
}

// --- Mes designs (FT-077, maquette refs/designs-perso) ----------------------

const String designsTitle = 'Mes designs';
const String persoLabel = 'Perso';
const String importDesignLabel = 'Importer une image';
const String importDesignHint = 'PNG ou JPEG, ou déposez-la ici';

/// Magic ; FT-114 : `GameCopy.revertLabel` pour le jeu courant.
final String revertLabel = GameCopy.magic.revertLabel;

/// FT-099 : méta de l'en-tête du panneau quand la carte a des designs.
String designsPrintingsMeta(int designs, int printings) => designs == 0
    ? printingsMeta(printings)
    : '$designs ${designs == 1 ? 'design' : 'designs'} · '
          '${printingsMeta(printings)}';

/// FT-099 : barre d'image manquante (M5) et pied.
String missingDesignBarText(String name) =>
    "« $name » n'est plus dans Mes designs.";
const String missingDesignImportLabel = "Importer l'image…";
String keepPrintingLabel(String code) => 'Garder $code';
String missingDesignsCount(int n) =>
    n == 1 ? '1 image manquante' : '$n images manquantes';

String dropOnPanelLabel(String cardName) =>
    "Déposez l'image : elle devient une impression de $cardName";
const String dropOnPanelHint =
    'PNG ou JPEG · cadrage à l\'étape suivante si besoin';
String dropOnTileLabel(String cardName) => 'Déposer pour $cardName';

/// Infobulle de l'indicateur de grille.
String designCountTooltip(int n) => n == 1
    ? '1 design perso pour cette carte — ouvrez-la pour le voir'
    : '$n designs perso pour cette carte — ouvrez-la pour les voir';

const String cropTitle = "Cadrer l'image";
String cropSubtitle(String fileName, int width, int height) =>
    '$fileName · $width × $height';

/// FT-099 : `bolt-alter.png · 1200 × 900 · paysage`.
String cropFileLine(String fileName, int width, int height) =>
    '${cropSubtitle(fileName, width, height)} · '
    '${width > height
        ? 'paysage'
        : width < height
        ? 'portrait'
        : 'carré'}';
const String cropDragHint =
    "Faites glisser l'image dans le cadre. Trait plein : la coupe. "
    'Pointillé : la marge de sécurité.';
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
const String cropMobileHint = 'Pincez pour zoomer · glissez pour déplacer';
const String cropZoomLabel = 'Zoom';
const String cropFitLabel = 'Ajuster';
const String cropForLabel = 'Pour';
const String cropNameLabel = 'Nom dans Mes designs';
const String cropFrontTab = 'Recto';
const String cropBackTab = 'Verso';
const String cropPickFile = 'Choisir un fichier…';
const String cropCancelLabel = 'Annuler';
const String cropUseLabel = 'Utiliser';
String cropBackDrop(String cardName) => 'Déposez le verso de $cardName';
String cropBackNote(String code) =>
    'Facultatif. Sans verso perso, la 2e face reste celle de $code.';

/// Bouton du cadrage : « Enregistrer et appliquer à 4 » ; sans exemplaire
/// visé (remplacement d'image), « Enregistrer ».
String cropConfirmLabel(int n) =>
    n > 0 ? 'Enregistrer et appliquer à $n' : 'Enregistrer';

/// Statut du cadrage : correct, déjà au format, ou image petite.
/// [upscale] : l'upscale suivra (desktop).
/// [format] (FT-118) : la carte du jeu, pour le rapport cité.
String cropStatus(
  CropFrame frame, {
  required bool upscale,
  CardFormat format = CardFormat.magic,
}) {
  final ratio = cardRatioLabel(format);
  final r = frame.rect;
  final px = '${r.width} × ${r.height} px';
  if (frame.isSmall) {
    final rec = frame.recommended;
    return 'Image petite : $px, environ ${frame.ppi} ppp. Conseillé : '
        '${rec.width} × ${rec.height} px (300 ppp) ou plus. '
        '${upscale ? "L'upscale compense en partie ; vous pouvez l'utiliser quand même." : "Sans upscale sur mobile, elle sera floue à l'impression."}';
  }
  if (!frame.needsCrop) {
    return 'Déjà au format $ratio, ${frame.ppi} ppp : rien à cadrer.';
  }
  final what = frame.image.width > frame.image.height
      ? 'Paysage recadré'
      : 'Recadrée';
  return '$what en $ratio : $px utiles, environ ${frame.ppi} ppp.'
      '${upscale ? " L'upscale ×2 fera le reste." : ''}';
}

const String missingDesignTitle = 'Image manquante';
const String missingDesignHint = 'Déposez-la ici ou ouvrez la carte';

/// Pied de l'Aperçu : « 1 image manquante — Forger utilisera 2X2 117 ».
String missingDesignsLabel(
  int n, {
  required String code,
  GameCopy copy = GameCopy.magic,
}) => n == 1
    ? '1 image manquante — Forger utilisera $code'
    : '$n images manquantes — Forger utilisera ${copy.source}';

String designNoticeLabel(DesignNotice notice) => switch (notice) {
  DesignNotice.unreadable =>
    'Image illisible : choisissez un fichier PNG ou JPEG.',
  DesignNotice.saveFailed =>
    "Impossible d'enregistrer l'image dans Mes designs.",
};

const String designsDropLabel = 'Déposez des images ici';
const String designsCardsGroup = 'Images de cartes';
const String designsEmptyTitle = "Aucun design pour l'instant";
const String designsEmptyText =
    "Ouvrez une carte de l'Aperçu et choisissez « Importer une image ». Les "
    'images importées restent ici pour tous vos decks.';
const String designRenameLabel = 'Renommer';
const String designReplaceLabel = "Remplacer l'image…";
const String designDeleteLabel = 'Supprimer';

String designUsageLabel(int copies) =>
    copies == 0 ? 'Pas dans ce deck' : 'Dans ce deck · ×$copies';

/// FT-099 : légende d'une ligne de Mes designs, `Lightning Bolt · 1200 × 900`.
String designRowCaption(Design d) => '${d.cardName} · ${d.size}';
const String designsFooterNote =
    'Les images importées restent ici pour tous vos decks.';
const String designsCloseLabel = 'Fermer';

String deleteDesignTitle(String name) => 'Supprimer « $name » ?';

/// Corps de la confirmation : l'usage dans le deck ouvert, puis la portée.
String deleteDesignBody(
  Design design, {
  required int usage,
  required String code,
  GameCopy copy = GameCopy.magic,
}) {
  const scope = "L'image sera retirée de Mes designs pour tous les decks.";
  if (usage == 0) return scope;
  return 'Elle sert à ${_copies(usage)} de ${design.cardName} dans ce deck. '
      "Ils reviendront à l'impression ${copy.source} $code. $scope";
}

String designNameErrorLabel(DesignNameError error) => switch (error) {
  DesignNameError.empty => 'Donnez un nom au design.',
  DesignNameError.bracket => 'Le nom ne peut pas contenir de crochets.',
  DesignNameError.taken => 'Ce nom est déjà pris dans Mes designs.',
};

/// Feuille d'import mobile.
// FT-102 (MB10) : feuille « Importer une image » (titre `importDesignLabel`).
const String importFromPhotos = 'Photothèque';
const String importPhotosHint = 'Une photo ou une image enregistrée';
const String importFilesLabel = 'Fichiers';
const String importFilesHint = 'PNG ou JPEG';

/// « 2 designs pour Lightning Bolt », « Aucun design pour … ».
String designsForCardLabel(int n, String cardName) => switch (n) {
  0 => 'Aucun design pour $cardName',
  1 => '1 design pour $cardName',
  _ => '$n designs pour $cardName',
};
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
const String preferredLanguageLabel = 'Langue préférée';
final String preferredLanguageNote =
    "S'applique aux cartes dont la langue n'est pas choisie dans l'Aperçu. "
    'Une impression absente dans cette langue reste en anglais. Les jetons '
    'restent en anglais : ${GameCopy.magic.source} ne les traduit pas.';
const String preferredLanguageDefault = 'par défaut';
const String mobileLanguageSheetNote =
    "Les cartes déjà réglées à la main dans l'Aperçu ne changent pas.";
const String tokensInEnglish = '· en anglais';
const String fallbacksTitle = 'Restées en anglais';
const String fallbackReason = "Cette impression n'existe qu'en anglais.";
const String seeLabel = 'Voir';
const String lowResMobileLabel = 'Basse déf.';

/// « Français 34 / 83 » : recherche des impressions localisées (FT-079).
String languageProgressLabel(CardLanguage language, int done, int total) =>
    '${language.label} $done / $total';

String fallbacksLabel(int n) =>
    n == 1 ? '1 restée en anglais' : '$n restées en anglais';

String fallbacksHint(CardLanguage language) =>
    'Ouvrez une carte pour choisir une impression qui existe '
    '${language.inLabel}.';

String fallbackTooltip(CardLanguage language, String code) =>
    "Pas d'impression ${language.adjective} pour $code — la carte reste en "
    'anglais.';

String lowResTooltip(CardLanguage language) =>
    'Image ${language.adjective} en basse définition — l\'upscale la '
    'compense en partie.';

// --- Langue par carte (FT-080, maquette refs/langue, approche 1) -----------

const String languageSelectorLabel = 'Langue';
const String preferredLanguageSuffix = '· préférée';
const String onlyLanguageSuffix = '· seule langue';
const String lowResShort = 'basse déf.';
const String languagesLoading = 'Chargement…';
const String languagesFailed = 'Langues indisponibles';
const String languagesRetryLabel = 'Réessayer';
const String printInEnglishLabel = 'Imprimer en anglais';

/// « (Français) » après « Langue préférée » dans le menu.
String preferredLanguageHint(CardLanguage language) => '(${language.label})';

/// Légende du menu : « Langues de FRC 37 ».
String printLanguagesCaption(String code) => 'Langues de $code';

/// Repère de bande d'une impression absente dans la langue : « pas en FR ».
String notInLanguage(CardLanguage language) => 'pas en ${language.tag}';

/// Raison d'une carte restée en anglais, avec l'autre impression connue.
String fallbackReasonWith(String? alternative, CardLanguage language) =>
    alternative == null
    ? fallbackReason
    : '$fallbackReason · $alternative existe ${language.inLabel}.';

/// Encart mobile d'une image basse définition (maquette G3a).
String lowResMobileInset(CardLanguage language, String code) =>
    'Image ${language.adjective} de $code en basse définition. Sans upscale '
    "sur mobile, elle sera floue à l'impression.";

/// Résumé après changement de langue préférée.
String languageAppliedMessage(PreviewUndo undo) {
  final inLabel = undo.language?.inLabel ?? 'en ${undo.name.toLowerCase()}';
  final cards = undo.qty == 1 ? '1 carte' : '${undo.qty} cartes';
  final rest = undo.fallbacks == 0 ? '' : ', ${fallbacksLabel(undo.fallbacks)}';
  return '${undo.name} appliqué : $cards $inLabel$rest';
}

// --- Voir une carte en grand (FT-084, maquette refs/agrandir, approche 2) ---

const String zoomSemanticLabel = 'Agrandir';
const String zoomPrintingSemanticLabel =
    "Agrandir — n'applique pas l'impression";
const String zoomChangeLabel = "Changer d'impression";
const String zoomUseLabel = 'Utiliser cette impression';
const String zoomReturnLabel = 'Retour aux impressions';
const String zoomSelectedLabel = 'Sélectionnée';
const String zoomLoadingLabel = "Chargement de l'image HD…";
const String zoomFailedLabel = 'Image HD indisponible — vignette affichée';
const String zoomFrontLabel = 'Recto';
const String zoomBackLabel = 'Verso';
const String zoomEscapeKey = 'Échap';

String zoomPrevLabel({required bool printings}) =>
    printings ? 'Impression précédente' : 'Carte précédente';
String zoomNextLabel({required bool printings}) =>
    printings ? 'Impression suivante' : 'Carte suivante';

/// « Verso : The Broken Sky » sous le titre du recto, et l'inverse.
String zoomOtherFace({required bool backShown, required String name}) =>
    backShown ? 'Recto : $name' : 'Verso : $name';

/// « Perso · Mon Kambal » (ligne Impression d'un design).
String zoomPersoPrinting(String design) => '$persoLabel · $design';

/// Ligne Image : « Scryfall png · 745 × 1040 », « Gatherer · 672 × 936 »,
/// « Design perso · 744 × 1039 » ; [size] `null` : sans dimensions.
String zoomImageLabel(String source, String? size) =>
    size == null ? source : '$source · $size';

// --- Repos desktop (FT-092) --------------------------------------------------

/// Action de Repos qui ouvre l'Aperçu : la maquette nomme l'action, pas
/// l'écran.
const String changeArtworksLabel = 'Changer les artworks';

/// Exemple du champ decklist vide, une entrée par ligne.
const List<String> decklistHintLines = [
  '1 Kambal, Profiteering Mayor (OTJ) 211',
  '4 Lightning Bolt (2ED) 162',
  '…',
  'Une carte par ligne : quantité, nom, (SET) et numéro.',
];

/// Message « aucune carte reconnue » (X1) : début en gras, aide, exemple en
/// mono, point final.
const String noCardRecognizedLead = 'Aucune carte reconnue.';
const String noCardRecognizedHelp =
    ' Une carte par ligne : quantité, nom, (SET) et numéro — par exemple ';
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

/// « Ligne 20 non reconnue : » + le texte de la ligne ; à plusieurs,
/// « 3 lignes non reconnues : » + leurs numéros (cinq au plus, puis « … »).
({String lead, String detail})? unrecognizedNotice(
  List<UnrecognizedLine> lines,
) {
  if (lines.isEmpty) return null;
  if (lines.length == 1) {
    return (
      lead: 'Ligne ${lines.single.lineNumber} non reconnue :',
      detail: lines.single.raw,
    );
  }
  const shown = 5;
  final numbers = lines.take(shown).map((l) => l.lineNumber).join(', ');
  return (
    lead: '${lines.length} lignes non reconnues :',
    detail: lines.length > shown ? '$numbers…' : numbers,
  );
}

/// Étiquette de la planche : « 23 cartes reconnues ».
String recognizedCardsLabel(int count) =>
    count > 1 ? '$count cartes reconnues' : '$count carte reconnue';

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

/// Légende d'une carte répartie (P2) : « 2 × 2ED 162 · 2 × STA 42 ».
/// FT-122 : légende d'un éventail dont tous les exemplaires portent le même
/// art (« 11 exemplaires · OTJ 272 »).
String copiesLegend(int total, String code) => '$total exemplaires · $code';

/// FT-122 : libellé accessible d'une tranche de l'éventail.
String copyTileLabel(String name, int index) =>
    '$name, exemplaire ${index + 1}';

/// FT-122 : en-tête du panneau (le numéro est en gras).
const String copyNavPrefix = 'Exemplaire ';
String copyNavSuffix(int total) => ' sur $total';
const String copyPrevLabel = 'Exemplaire précédent';
const String copyNextLabel = 'Exemplaire suivant';

/// FT-122 : « Appliquer aux 11 exemplaires » et « Aux 11 ».
String applyAllLabel(int total) => 'Appliquer aux $total exemplaires';
String applyAllShort(int total) => 'Aux $total';
const String applyAllSemantics = 'Appliquer à tous les exemplaires';

/// FT-123 : titres et copy des catégories du panneau.
const String categoryThisCopy = 'Cet exemplaire';
const String categoryDesigns = 'Designs perso';
const String categoryApplied = 'Déjà appliqués';
const String categoryAppliedNote = 'aux autres exemplaires';
const String categoryPrintings = 'Impressions';
const String categoryLoading = 'chargement…';
String copiesCount(int n) => n > 1 ? '$n exemplaires' : '$n exemplaire';
String categoryToggleLabel(String title, {required bool collapsed}) =>
    '${collapsed ? 'Déplier' : 'Replier'} $title';
const String printingsUnavailableTitle = 'Impressions indisponibles';
const String printingsUnavailableBody =
    'Vérifiez la connexion. La carte garde son impression actuelle.';
const String printingsRetry = 'Réessayer';

/// FT-124 : filtres des impressions.
const String filterFullArtLabel = 'Pleine illustration';
const String filterSetLabel = 'Extension';
String filterArtistLabel({required bool illustrator}) =>
    illustrator ? 'Illustrateur' : 'Artiste';
String filterSetActive(String code) => 'Extension : ${code.toUpperCase()}';
String filterSetOption(String code, String name) =>
    '${code.toUpperCase()} · $name';

/// [kind] : `extension`, `artiste`, `illustrateur`.
String filterSearchHint(String kind) =>
    kind == 'extension' ? 'Rechercher une extension' : 'Rechercher un $kind';
const String filterClearAllLabel = 'Tout retirer';
const String filterClearLabel = 'Retirer ce filtre';
String filterCount(int shown, int total, {required bool filtered}) {
  String n(int x) => x > 1 ? '$x impressions' : '$x impression';
  return filtered ? '${n(shown)} sur $total' : n(total);
}

const String filtersEmptyTitle = 'Aucune impression ne correspond';
String filtersEmptyBody(String name, int active) => active > 1
    ? 'Aucune impression de $name ne réunit ces $active filtres.'
    : 'Aucune impression de $name ne correspond à ce filtre.';
const String filtersEmptyAction = 'Retirer les filtres';

String splitCodesLegend(List<({int qty, String code})> groups) =>
    groups.map((g) => '${g.qty} × ${g.code}').join(' · ');

/// Puce d'une impression absente de la langue du groupe (L2).
const String notInLanguageChip = 'EN seulement';

/// Puce d'une impression en basse définition (L2).
const String lowResChip = 'Basse déf.';

/// Note du panneau quand la carte ouverte est restée en anglais (L2).
String fallbackPanelNote(String code, CardLanguage language) =>
    "$code n'existe pas ${language.inLabel} : la carte reste en anglais. "
    'Les impressions marquées ${language.tag} existent ${language.inLabel}.';

String zoomIllustration(String artist) => 'Illustration : $artist';
const String zoomHighRes = 'Image haute définition';
const String zoomLowRes = 'Image basse définition';
String zoomPrintingCount(int i, int n) => 'impression $i / $n';
String zoomCardCount(int i, int n) => 'carte $i / $n';
const String zoomStepPrinting = "changer d'impression";
const String zoomStepCard = 'changer de carte';
const String zoomEscapePrinting = 'fermer, sans rien appliquer';
const String zoomEscapeCard = 'fermer';

/// Ligne de code de la grande carte (A3) : « MH3 275 · 2024 · EN ».
String zoomCodeLine({
  required String code,
  int? year,
  required CardLanguage language,
}) => [code, ?year?.toString(), language.tag].join(' · ');

const String previewPreferredLanguage = 'Langue préférée';
const String designsLabel = 'Mes designs';

/// FT-092, FT-107 : libellé du segmenté d'échelle.
const String scaleLabel = 'Échelle';
