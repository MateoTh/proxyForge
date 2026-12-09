import '../../domain/models/card_language.dart';
import '../../domain/decklist_parser.dart';
import '../../domain/models/cache_stats.dart';
import '../../domain/models/decklist_parse_result.dart';
import '../../domain/models/pdf_document.dart';
import '../../domain/models/forge_settings.dart';
import '../../domain/models/print_plan.dart';
import '../../domain/models/print_settings.dart';
import '../cubit/forge_state.dart';
import '../formats.dart';

// Copy et formats propres aux écrans mobiles (FT-044, maquette refs/mobile).
// Tout ce qui est identique au desktop vient de `formats.dart`.

const String decklistSectionLabel = 'DECKLIST';
const String pasteLabel = 'Coller';
const String forgeLabel = 'Forger';
const String cancelLabel = 'Annuler';
const String retryLabel = 'Réessayer';
const String editDecklistLabel = 'Modifier la decklist';
const String rowOutputLabel = 'Sortie';
const String rowBackLabel = 'Recto-verso';
const String rowTokensLabel = 'Jetons';

/// Valeur fixe de la ligne « Jetons » tant que l'écran Jetons n'existe pas
/// (FT-048).
const String tokensRowValue = 'Détection auto';

// --- Flux mobile (FT-101, refs/maquette page 6 : MB1 à MB4) ----------------

/// Note du Repos (MB2), d'un seul tenant.
const String mobileUpscaleNote =
    'Impression en 745 × 1040. L’upscale ×2 à ×4 se fait sur '
    'proxyforge Desktop.';

/// Lien de la ligne compteur : vide la decklist.
const String clearDecklistLabel = 'Effacer';

/// Ligne compteur sans carte reconnue (en `er`).
const String noCardRecognizedLabel = 'Aucune carte reconnue';

/// Bouton de la ligne decklist de Terminé.
const String copyShortLabel = 'Copier';

/// « Ligne 20 non reconnue », « 2 lignes non reconnues » ; `null` sans ligne.
String? mobileUnrecognizedLabel(List<UnrecognizedLine> lines) =>
    switch (lines.length) {
      0 => null,
      1 => 'Ligne ${lines.single.lineNumber} non reconnue',
      final n => '$n lignes non reconnues',
    };

/// Puces du Repos (MB2), en lecture seule : découpe et papier, recto-verso,
/// dos (avec recto-verso), langue préférée.
List<String> mobileSettingsChips(ForgeSettings settings) {
  final print = settings.print;
  final duplex = print.duplex != Duplex.off;
  final preset = print.backPreset;
  return [
    '${cutLayoutLabel(print.cutLayout)} · ${print.paper.label}',
    duplex ? 'Recto-verso' : 'Recto seul',
    if (duplex)
      preset != null
          ? 'Dos ${preset.label}'
          : print.backImagePath != null
          ? 'Dos personnalisé'
          : 'Sans dos',
    settings.preferredLanguage.tag,
  ];
}

/// Titre de la barre d'En cours et de Terminé : le fichier sans extension,
/// sinon « Proxies d'un deck ».
String mobileDeckTitle(DecklistInput input) => switch (input) {
  FileDecklist(:final name) =>
    name.contains('.') ? name.substring(0, name.lastIndexOf('.')) : name,
  _ => deckFlowTitle,
};

/// Note sous les lignes de réglage : la taille est rendue en mono.
const String mobileUpscaleNoteLead = 'Impression en ';
const String mobileUpscaleNoteSize = '745×1040';
const String mobileUpscaleNoteTail =
    ' — l’upscale ×2 à ×4 se fait sur proxyforge Desktop.';

/// Aide de l'écran En cours. La copy d'origine promettait un travail en
/// arrière-plan : c'est faux (iOS suspend l'app en ~30 s, et Android sans
/// service au premier plan la suspend aussi). Corrigée le 2026-09-11.
const String mobileRunningHelp =
    'Gardez l’application ouverte jusqu’à la fin de la forge.';

/// Titres d'étape : les mêmes que sur desktop depuis FT-095.
String mobileStepTitle(ForgeStep step) => stepTitle(step);

/// « PDF · A4 ».
String outputRowValue(ForgeSettings settings) =>
    'PDF · ${settings.print.paper.label}';

/// Ligne « Recto-verso » : désactivé, dos intégré, image personnalisée, rien.
String backRowValue(PrintSettings print) {
  if (print.duplex == Duplex.off) return 'Désactivé';
  final preset = print.backPreset;
  if (preset != null) return 'Dos ${preset.label}';
  if (print.backImagePath != null) return 'Dos personnalisé';
  return 'Sans image de dos';
}

// --- Aperçu (FT-045, maquette refs/mobile rangées 2 et 3) --------------------

const String previewTitle = 'Aperçu des cartes';
const String printingsLoadingMeta = 'Chargement des impressions…';
const String printingsFailedMeta = 'Impressions indisponibles';
const String _previewHintTail =
    'toucher une carte pour changer son illustration';

/// « 64 cartes uniques · 71 au total ».
String previewSubtitle(
  int unique,
  int total, {
  CardLanguage language = CardLanguage.en,
  LanguageProgress? progress,
}) {
  final cards = unique == 1 ? '1 carte unique' : '$unique cartes uniques';
  // FT-079 : la langue préférée quand elle n'est pas l'anglais, ou
  // l'avancement de sa recherche.
  final lang = progress != null
      ? ' · ${languageProgressLabel(progress.language, progress.done, progress.total)}'
      : language == CardLanguage.en
      ? ''
      : ' · ${language.tag}';
  return '$cards · $total au total$lang';
}

/// « Forger 71 cartes ».
String forgeCountLabel(int cards) =>
    cards == 1 ? 'Forger 1 carte' : 'Forger $cards cartes';

/// Aide sous le bouton : « 1 carte modifiée · toucher une carte… » ou la
/// phrase seule, capitalisée.
String previewHint(int modified, {int fallbacks = 0}) {
  final base = modified == 0
      ? 'Toucher une carte pour changer son illustration'
      : '${modifiedLabel(modified)} · $_previewHintTail';
  // FT-079 : cartes restées en anglais.
  return fallbacks == 0 ? base : '$base · ${fallbacksLabel(fallbacks)}';
}

/// Méta de la feuille : « 6 impressions · ligne de la decklist » (carte non
/// modifiée), « 6 impressions · CMM 641 choisie » (modifiée), ou l'état.
String sheetMeta(
  PrintingsLoad load,
  int count, {
  required bool modified,
  required String code,
}) => switch (load) {
  PrintingsLoad.loading || PrintingsLoad.idle => printingsLoadingMeta,
  PrintingsLoad.failed => printingsFailedMeta,
  PrintingsLoad.ready =>
    '${printingsMeta(count)} · '
        '${modified ? '$code choisie' : 'ligne de la decklist'}',
};

/// « Conserver CMR 136 » / « Utiliser CMM 641 » — le bouton ferme la feuille.
String sheetButtonLabel({required bool modified, required String code}) =>
    modified ? 'Utiliser $code' : 'Conserver $code';

// --- Terminé (FT-046, maquette refs/mobile rangée 5) -------------------------

const String previewSectionLabel = 'APERÇU';
const String sharePdfLabel = 'Partager le PDF';

/// FT-054 : deux fichiers partent ensemble dans la feuille de partage.
const String sharePdfsLabel = 'Partager les PDF';
const String shareDecklistLabel = 'Partager la decklist';

/// FT-086 : sur le web, le bouton principal du Terminé télécharge.
const String downloadPdfLabel = 'Télécharger le PDF';
const String downloadPdfsLabel = 'Télécharger les PDF';
const String newDecklistLabel = 'Nouvelle decklist';
const String warningsLabel = 'Avertissements';
const String unrecognizedSectionTitle = 'Lignes non reconnues';
const String notFoundSectionTitle = 'Introuvables sur Scryfall';
const String sheetFillSectionTitle = 'Dernière feuille incomplète';

/// « 8 pages A4 recto-verso · 71 cartes · 24 Mo » ; recto-verso partiel :
/// « p. 1–N » (FT-015) ; sans cartes connues : la partie est omise.
String pdfSummary(PdfOutcome pdf, int? cardCount) {
  final pages = pdf.pageCount == 1 ? '1 page' : '${pdf.pageCount} pages';
  final duplex = pdf.duplexPages == 0
      ? ''
      : pdf.duplexPages == pdf.pageCount
      ? ' recto-verso'
      : ' recto-verso p. 1–${pdf.duplexPages}';
  final cards = cardCount == null
      ? ''
      : ' · ${cardCount == 1 ? '1 carte' : '$cardCount cartes'}';
  return '$pages ${pdf.paper}$duplex$cards · ${formatBytes(pdf.bytes)}';
}

/// En-tête de la section Aperçu (FT-054) : « APERÇU » tant qu'il n'y a qu'un
/// fichier, sinon le nom de la section que la vignette illustre.
String pdfSectionLabel(PdfDocumentKind kind) => switch (kind) {
  PdfDocumentKind.single => previewSectionLabel,
  PdfDocumentKind.duplex => 'RECTO-VERSO',
  PdfDocumentKind.simplex => 'RECTO',
};

/// « 8 pages ».
String pageCountLabel(int pages) => pages == 1 ? '1 page' : '$pages pages';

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

/// Avertissements affichés sur mobile : l'upscale ignoré est l'état normal
/// (note de Repos), il n'est ni compté ni listé.
ForgeWarnings mobileWarnings(ForgeWarnings w) => w.withoutUpscale;

/// « Slaughter Specialist — carte ignorée ».
String ignoredCardLabel(String name) => '$name — carte ignorée';

// --- Réglages (FT-047, maquette refs/mobile rangées 7 et 8) -----------------

const String settingsTitle = 'Réglages';
const String printGroupTitle = 'IMPRESSION';
const String backGroupTitle = 'IMAGE DU DOS';
const String filesGroupTitle = 'FICHIERS';
const String cacheGroupTitle = 'CACHE';
const String upscaleGroupTitle = 'UPSCALE';
const String paperRowLabel = 'Papier';
const String bleedRowLabel = 'Fond perdu';
const String duplexRowLabel = 'Recto-verso';
const String duplexEdgeRowLabel = 'Sens de retournement';
const String outputDirRowLabel = 'Enregistrer les PDF dans';
const String cacheRowLabel = 'Images Scryfall';
const String clearCacheLabel = 'Vider';
const String cacheUnknownLabel = 'Inconnu';
const String mobileUpscaleSettingsLead =
    'Indisponible sur mobile. Les images sont imprimées en ';
const String mobileUpscaleSettingsTail =
    ' ; l’upscale ×2 à ×4 reste réservé à proxyforge Desktop.';

/// « 3 mm », « 0 mm ».
String bleedValueLabel(Bleed bleed) => '${bleed.mm.toInt()} mm';

/// Note du groupe Impression : l'axe du miroir appliqué au papier courant
/// (FT-055), ou l'absence de verso.
String duplexNote(PrintSettings print) {
  final phrase = duplexFlipPhrase(print);
  return phrase == null ? backImageHelpNoDuplex : '$phrase.';
}

/// Deux derniers segments du dossier de sortie (« Documents/proxyforge »).
String outputDirLabel(String path) {
  final parts = path
      .split(RegExp(r'[\\/]'))
      .where((s) => s.isNotEmpty)
      .toList();
  if (parts.isEmpty) return path;
  return parts.length == 1
      ? parts.single
      : parts.sublist(parts.length - 2).join('/');
}

// --- Jetons (FT-048, maquette refs/mobile rangée 9) --------------------------

const String tokensTitle = 'Jetons';
const String cardsSectionLabel = 'CARTES';
const String tokensSectionLabel = 'JETONS';
const String tokensFromDecklistValue = 'Depuis la decklist';

/// « 5 détectés », « 1 détecté », « 0 détecté ».
String detectedCountLabel(int count) =>
    count <= 1 ? '$count détecté' : '$count détectés';

/// « Forger 71 cartes + 12 jetons » ; sans jeton coché : « Forger 71 cartes ».
String forgeTokensLabel(int cards, int tokens) {
  final base = forgeCountLabel(cards);
  if (tokens == 0) return base;
  return '$base + ${tokens == 1 ? '1 jeton' : '$tokens jetons'}';
}

/// Ligne « Jetons » de Repos : la section `// Jetons` de la decklist est
/// autoritaire (FT-021), sinon les jetons sont détectés automatiquement.
String tokensRowValueFor(String? text) {
  if (text == null || text.trim().isEmpty) return tokensRowValue;
  return const DecklistParser().parse(text).hasTokenSection
      ? tokensFromDecklistValue
      : tokensRowValue;
}

/// Sous-ligne d'un jeton : ses créateurs (« Kambal · Bolt »), sinon sa nature
/// (« Emblème »), sinon son code (« TMID 3 »).
String creatorsLabel(PreviewState preview, PreviewToken token) {
  final names = [
    for (final key in token.creators)
      if (preview.cardFor(key) case final card?) card.name,
  ];
  if (names.isNotEmpty) return names.join(' · ');
  return tokenKindLabel(token.kind) ?? token.card.code;
}

// --- Retours v1 (FT-049) -----------------------------------------------------

const String visualizeCardsLabel = 'Visualiser les cartes';
// `copyDecklistLabel` / `decklistCopiedLabel` : dans `formats.dart` depuis
// FT-052 — les deux plateformes partagent la même copy.

/// Sous-ligne « Dos » d'un jeton en recto-verso : « Déjà recto-verso »
/// (double face), « Ajouter un dos » (aucune paire), « Dos : Food ».
String tokenBackLabel(PreviewState preview, PreviewToken token) {
  if (token.card.dfc) return alreadyDuplexLabel;
  final back = preview.primaryPairing(token.key)?.back;
  if (back == null) return addBackLabel;
  return 'Dos : ${preview.cardFor(back)?.name ?? ''}';
}

/// « 312 Mo · 412 images » ; « Inconnu » sans état.
String cacheSummary(CacheStats? cache) {
  if (cache == null) return cacheUnknownLabel;
  final images = cache.imageCount == 1
      ? '1 image'
      : '${cache.imageCount} images';
  return '${formatBytes(cache.bytes)} · $images';
}

// --- Accueil (FT-070, maquette refs/impression-thermique rangée 1) ----------

/// Titre de l'entrée d'Accueil et de la barre du Repos ouvert depuis elle.
const String deckFlowTitle = "Proxies d'un deck";
const String deckFlowSubtitle = 'Decklist → PDF à imprimer';
