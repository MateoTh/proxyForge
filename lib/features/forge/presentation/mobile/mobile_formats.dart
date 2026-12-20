import '../../domain/models/cache_stats.dart';
import '../../domain/models/pdf_document.dart';
import '../../domain/models/forge_settings.dart';
import '../../domain/models/print_settings.dart';
import '../cubit/forge_state.dart';
import '../formats.dart';
import '../../domain/game/card_format.dart';
import '../../../../l10n/fr/mobile_formats_fr.dart';
export '../../../../l10n/fr/mobile_formats_fr.dart';

// Copy et formats propres aux écrans mobiles (FT-044, maquette refs/mobile).
// Tout ce qui est identique au desktop vient de `formats.dart`.

const String decklistSectionLabel = 'DECKLIST';
const String cancelLabel = 'Annuler';
const String retryLabel = 'Réessayer';
const String editDecklistLabel = 'Modifier la decklist';
const String rowOutputLabel = 'Sortie';
const String rowBackLabel = 'Recto-verso';

// --- Flux mobile (FT-101, refs/maquette page 6 : MB1 à MB4) ----------------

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

// --- Terminé (FT-046, maquette refs/mobile rangée 5) -------------------------

const String previewSectionLabel = 'APERÇU';

const String shareDecklistLabel = 'Partager la decklist';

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

/// Avertissements affichés sur mobile : l'upscale ignoré est l'état normal
/// (note de Repos), il n'est ni compté ni listé.
ForgeWarnings mobileWarnings(ForgeWarnings w) => w.withoutUpscale;

// --- Réglages (FT-047, maquette refs/mobile rangées 7 et 8) -----------------

// FT-103 (MB12) : une seule liste en trois groupes, titres sans capitales.
const String printGroupTitle = 'Impression';
const String cardsGroupTitle = 'Cartes';
const String filesGroupTitle = 'Fichiers';
const String paperRowLabel = 'Papier';
const String bleedRowLabel = 'Fond perdu';
const String duplexRowLabel = 'Recto-verso';
const String cutMarksRowLabel = 'Traits de coupe';
const String backRowTitle = 'Dos de carte';
const String outputDirRowLabel = 'Enregistrer les PDF dans';

/// FT-114 : le cache sert à tous les jeux.
const String cacheRowLabel = 'Images des cartes';
const String clearCacheLabel = 'Vider le cache';
const String cacheUnknownLabel = 'Inconnu';
const String mobileUpscaleLine =
    'Upscale indisponible sur mobile : il reste réservé à proxyforge Desktop.';

/// Valeur de la ligne Recto-verso (MB12) : « Non », « Bord long »,
/// « Bord court ».
String duplexValueLabel(Duplex duplex) =>
    duplex == Duplex.off ? 'Non' : duplexEdgeLabel(duplex);

/// Valeur de la ligne Dos de carte (MB12) : le modèle, « Personnalisée » ou
/// « Aucune ».
String backDesignValue(PrintSettings print) {
  if (print.backPreset case final preset?) return preset.label;
  return print.backImagePath != null ? backCustomLabel : backNoneLabel;
}

/// Valeur de la ligne Images Scryfall (MB12) : « 312 Mo ».
String cacheSizeValue(CacheStats? cache) =>
    cache == null ? cacheUnknownLabel : formatBytes(cache.bytes);

/// « 3 mm », « 0 mm ».
String bleedValueLabel(Bleed bleed) => '${bleed.mm.toInt()} mm';

/// Note du groupe Impression : l'axe du miroir appliqué au papier courant
/// (FT-055), ou l'absence de verso.
String duplexNote(PrintSettings print, {CardFormat format = CardFormat.magic}) {
  final phrase = duplexFlipPhrase(print, format: format);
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

// --- Jetons du deck (FT-103, MB11) ----------------------------------------

const String mobileTokenHintTail = '.';
const String mobileTokenHintText =
    '$mobileTokenHintLead$tokenHintSection$mobileTokenHintTail';

// --- Retours v1 (FT-049) -----------------------------------------------------

const String visualizeCardsLabel = 'Visualiser les cartes';
// `copyDecklistLabel` / `decklistCopiedLabel` : dans `formats.dart` depuis
// FT-052 — les deux plateformes partagent la même copy.

/// « 312 Mo · 412 images » ; « Inconnu » sans état.
String cacheSummary(CacheStats? cache) {
  if (cache == null) return cacheUnknownLabel;
  final images = cache.imageCount == 1
      ? '1 image'
      : '${cache.imageCount} images';
  return '${formatBytes(cache.bytes)} · $images';
}

// --- Accueil (FT-070, maquette refs/impression-thermique rangée 1) ----------
