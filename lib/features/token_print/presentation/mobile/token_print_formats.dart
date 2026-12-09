// Copy de l'impression thermique de jetons (maquette
// refs/maquette/forge-6-mobile.dc.html, TH1 à TH5).

// --- Accueil (FT-070, rangée 1) ---------------------------------------------

const String tokensFlowTitle = 'Jetons thermiques';
const String tokensFlowSubtitle = 'Mini imprimante Bluetooth';
const String lastUsedPrinterSuffix = '· dernière utilisée';
const String noAssociatedPrinter = 'Aucune imprimante associée';

// --- Jetons thermiques (FT-071, rangées 2 à 5) ---------------------------------

const String tokenSearchHint = 'Nom du jeton';
const String noPrinterLabel = 'Aucune imprimante';
const String choosePrinterLabel = 'Choisir';

/// FT-104 (TH1) : lien du bandeau quand une imprimante est connectée.
const String changePrinterLabel = 'Changer';

/// FT-104 (TH1) : bouton du pied (le compte passe sur la ligne au-dessus).
const String printLabel = 'Imprimer';

/// FT-104 (TH2) : légende sous le ticket.
const String ticketPreviewNote =
    'Ticket 48 × 67 mm, noir et blanc, affiché tel qu’imprimé.';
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

/// FT-104 (TH3) : l'imprimante associée et connectée.
const String connectedDeviceLabel = 'Compatible · connectée';

/// FT-104 (TH3) : « 3 appareils Bluetooth à proximité ».
String nearbyDevicesLabel(int n) =>
    '${_plural(n, 'appareil')} Bluetooth à proximité';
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

/// FT-104 (TH4) : compteur géant « 5 / 12 » + « jetons ».
String printCounterValue(int current, int total) => '$current / $total';

String printCounterUnit(int total) => total == 1 ? 'jeton' : 'jetons';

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
    // FT-104 (TH5) : `retryPrint` reprend au ticket courant.
    'Impression arrêtée au jeton $current / $total. Rapproche le téléphone '
        'de l’imprimante. La série est conservée : « Réessayer » reprend au '
        'premier jeton non imprimé.',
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
