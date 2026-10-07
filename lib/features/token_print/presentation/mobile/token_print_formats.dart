// Copy de l'impression thermique de jetons (maquette
// refs/impression-thermique/proxyforge-mobile-jetons.html).

// --- Accueil (FT-070, rangée 1) ---------------------------------------------

const String tokensFlowTitle = 'Jetons thermiques';
const String tokensFlowSubtitle = 'Mini imprimante Bluetooth';
const String lastUsedPrinterSuffix = '· dernière utilisée';
const String noAssociatedPrinter = 'Aucune imprimante associée';

// --- Jetons thermiques (FT-071, rangées 2 à 5) ---------------------------------

const String tokenSearchHint = 'Nom du jeton';
const String noPrinterLabel = 'Aucune imprimante';
const String choosePrinterLabel = 'Choisir';
const String emptySeriesLabel = 'Cherche un jeton pour commencer une série.';
const String searchLoadingLabel = 'Recherche sur Scryfall...';
const String noTokenHelp =
    'Les noms de jetons sont en anglais, comme sur Scryfall.';
const String scryfallDownTitle = 'Scryfall injoignable';
const String scryfallDownBody =
    'api.scryfall.com ne répond pas. Vérifie la connexion.';
const String retryLabel = 'Réessayer';
const String quantityLabel = 'Quantité';
const String addToSeriesLabel = 'Ajouter à la série';
const String printNowLabel = 'Imprimer maintenant';

/// Écart à la maquette (FT-071, journal) : échec de composition du ticket.
const String artUnavailableLabel = 'Illustration indisponible';
const String seriesTitle = 'SÉRIE';
const String showStripLabel = 'Voir la bande';
const String removeLabel = 'Supprimer';
const String stripTitle = 'Bande à imprimer';
const String stripNote =
    'Tickets séparés de 3 mm, pointillé de découpe entre chaque jeton.';

/// Longueur de papier par ticket en série (48 × 67 mm + 3 mm).
const int paperCmPerTicket = 7;

String _plural(int n, String word) => n == 1 ? '1 $word' : '$n ${word}s';

String illustrationCountLabel(int n) => _plural(n, 'illustration');

String noTokenNamedLabel(String query) => 'Aucun jeton nommé “$query”';

/// « 5 jetons · 12 tickets ».
String seriesCountLabel(int tokens, int tickets) =>
    '${_plural(tokens, 'jeton')} · ${_plural(tickets, 'ticket')}';

/// « Imprimer la série — 12 jetons » ; série vide : « Imprimer la série ».
String printSeriesLabel(int tickets) => tickets == 0
    ? 'Imprimer la série'
    : 'Imprimer la série — ${_plural(tickets, 'jeton')}';

String paperEstimateLabel(int tickets) =>
    '≈ ${tickets * paperCmPerTicket} cm de papier';

/// Sous-titre de la bande : « 12 tickets · ≈ 84 cm ».
String stripSubtitleLabel(int tickets) =>
    '${_plural(tickets, 'ticket')} · ≈ ${tickets * paperCmPerTicket} cm';

/// Ligne de type de la grille : sans le « Token » de tête.
String gridTypeLine(String typeLine) =>
    typeLine.startsWith('Token ') ? typeLine.substring(6) : typeLine;

/// « SLD 2421 ».
String tokenCodeLabel(String set, String number) =>
    '${set.toUpperCase()} $number';
