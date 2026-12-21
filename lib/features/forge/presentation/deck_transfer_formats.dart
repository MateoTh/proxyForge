export '../../../l10n/fr/deck_transfer_formats_fr.dart';

// FT-121 : copy du deck complet en ZIP (contrat UI de la spec, maquette
// `refs/export-deck/maquette/`).

/// « 1 carte », « 24 cartes ».
String cardsCount(int n) => '$n ${n > 1 ? 'cartes' : 'carte'}';

// --- Menu « Exporter » (E1, E2, E8) ---------------------------------------

// --- Dépôt et lecture (E3–E5) --------------------------------------------

/// L'extension d'un deck complet, à la suite de « ou un deck ».
const String deckDropExtension = '.zip';

// --- Erreurs d'import (E7a–E7c) ------------------------------------------

// --- Conflit de noms (E6) -------------------------------------------------
