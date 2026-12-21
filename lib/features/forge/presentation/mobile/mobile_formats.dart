import '../../domain/models/pdf_document.dart';
import '../../domain/models/forge_settings.dart';
import '../../domain/models/print_settings.dart';
import '../cubit/forge_state.dart';
import '../formats.dart';
import '../../../../l10n/fr/mobile_formats_fr.dart';
export '../../../../l10n/fr/mobile_formats_fr.dart';

// Copy et formats propres aux écrans mobiles (FT-044, maquette refs/mobile).
// Tout ce qui est identique au desktop vient de `formats.dart`.

const String decklistSectionLabel = 'DECKLIST';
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

// --- Accueil (FT-070, maquette refs/impression-thermique rangée 1) ----------
