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

/// FT-075 : la recherche accepte le français (écart à la maquette 3e).
const String noTokenHelp = 'Cherche en français ou en anglais.';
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

// --- Imprimante, impression, réglages (FT-072, rangées 6 à 8) ----------------

/// Suffixe du bandeau connecté : « GB03 » (mono) + « connectée ».
const String connectedSuffix = ' connectée';
const String pickerTitle = 'Imprimante';
const String scanningLabel = 'Recherche en cours...';
const String compatibleLabel = 'Compatible';
const String unsupportedModelLabel = 'Modèle non pris en charge';
const String otherDevicesLabel = 'Autres appareils';
const String bluetoothOffTitle =
    'Active le Bluetooth pour trouver l’imprimante';
const String bluetoothOffBody =
    'La recherche reprend dès que le Bluetooth est activé.';
const String bluetoothDeniedTitle = 'proxyforge n’a pas accès au Bluetooth';
const String bluetoothDeniedBody =
    'Autorise l’accès au Bluetooth dans les réglages du téléphone.';
const String openSettingsLabel = 'Ouvrir les réglages';
const String noPrinterFoundTitle = 'Aucune imprimante trouvée';
const String noPrinterFoundBody = 'Allume l’imprimante et rapproche-la.';
const String relaunchLabel = 'Relancer';

const String printTitle = 'Impression';
const String keepAppOpenLabel =
    'Garde l\'application ouverte pendant l\'impression.';
const String printPausedLabel =
    'L\'imprimante a demandé une pause... L\'impression reprend '
    'automatiquement.';
const String cancelLabel = 'Annuler';
const String printAgainLabel = 'Imprimer à nouveau';
const String newSeriesLabel = 'Nouvelle série';
const String backToSeriesLabel = 'Retour à la série';

/// « Impression — jeton 5 / 12 ».
String printProgressLabel(int current, int total) =>
    'Impression — jeton $current / $total';

/// « Treasure · 2 sur 4 ».
String printCopyLabel(String name, int copy, int copies) =>
    '$name · $copy sur $copies';

/// « 12 jetons imprimés » / « 1 jeton imprimé ».
String printedLabel(int tickets) =>
    tickets == 1 ? '1 jeton imprimé' : '$tickets jetons imprimés';

/// « 5 jetons distincts · ≈ 84 cm · » (le nom de l'imprimante suit, en mono).
String printedDetailLabel(int distinct, int tickets) =>
    '${distinct == 1 ? '1 jeton distinct' : '$distinct jetons distincts'}'
    ' · ≈ ${tickets * paperCmPerTicket} cm · ';

/// Titre et texte d'un échec d'impression (maquette 7g).
(String, String) printFailureCopy(
  PrintFailureKind kind,
  String printer,
  int current,
  int total,
) => switch (kind) {
  PrintFailureKind.lost => (
    'Connexion perdue avec $printer',
    'La liaison Bluetooth a été coupée au jeton $current / $total. '
        'Rapproche le téléphone de l’imprimante.',
  ),
  PrintFailureKind.stalled => (
    'L’imprimante ne répond plus',
    '$printer est restée en pause plus de 15 s. Vérifie le papier et le '
        'capot.',
  ),
  PrintFailureKind.connect => (
    'Impossible de se connecter à $printer',
    'L’imprimante est peut-être éteinte ou déjà connectée à un autre '
        'téléphone.',
  ),
};

/// Trois messages d'échec de la maquette (7g).
enum PrintFailureKind { lost, stalled, connect }

const String printSettingsTitle = 'Réglages d\'impression';
const String densitySection = 'NOIRCEUR';
const String densityHelp = 'À ajuster selon le papier.';
const String associatedPrinterSection = 'IMPRIMANTE ASSOCIÉE';
const String lastUsedLabel = 'Dernière utilisée';
const String connectedLabel = 'Connectée';
const String forgetPrinterLabel = 'Oublier cette imprimante';
const String paperSection = 'PAPIER';
const String paperNoteBefore = 'Ticket de ';
const String paperNoteSize = '48 × 67 mm';
const String paperNoteAfter = ' · environ 140 jetons par rouleau de 10 m.';

String densityLabel(int index) => const ['Léger', 'Normal', 'Foncé'][index];
