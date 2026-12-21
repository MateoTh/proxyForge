export '../../../../l10n/fr/token_print_formats_fr.dart';

// Copy de l'impression thermique de jetons (maquette
// refs/maquette/forge-6-mobile.dc.html, TH1 à TH5).

// --- Accueil (FT-070, rangée 1) ---------------------------------------------

// --- Jetons thermiques (FT-071, rangées 2 à 5) ---------------------------------

/// Longueur de papier par ticket en série (48 × 67 mm + 3 mm).
const int paperCmPerTicket = 7;

/// « SLD 2421 ».
String tokenCodeLabel(String set, String number) =>
    '${set.toUpperCase()} $number';

// --- Imprimante, impression, réglages (FT-072, rangées 6 à 8) ----------------

/// FT-104 (TH4) : compteur géant « 5 / 12 » + « jetons ».
String printCounterValue(int current, int total) => '$current / $total';

/// Trois messages d'échec de la maquette (7g).
enum PrintFailureKind { lost, stalled, connect }
