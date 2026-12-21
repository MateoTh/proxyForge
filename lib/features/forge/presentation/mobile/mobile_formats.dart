import '../cubit/forge_state.dart';
import '../formats.dart';
import '../../../../l10n/fr/mobile_formats_fr.dart';
export '../../../../l10n/fr/mobile_formats_fr.dart';

// Copy et formats propres aux écrans mobiles (FT-044, maquette refs/mobile).
// Tout ce qui est identique au desktop vient de `formats.dart`.

// --- Flux mobile (FT-101, refs/maquette page 6 : MB1 à MB4) ----------------

/// Titres d'étape : les mêmes que sur desktop depuis FT-095.
String mobileStepTitle(ForgeStep step) => stepTitle(step);

// --- Aperçu (FT-045, maquette refs/mobile rangées 2 et 3) --------------------

// --- Terminé (FT-046, maquette refs/mobile rangée 5) -------------------------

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

// `copyDecklistLabel` / `decklistCopiedLabel` : dans `formats.dart` depuis
// FT-052 — les deux plateformes partagent la même copy.

// --- Accueil (FT-070, maquette refs/impression-thermique rangée 1) ----------
