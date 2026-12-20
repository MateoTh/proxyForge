// FT-130 : le français de l'app, déplacé tel quel depuis
// features/forge/presentation/deck_transfer_formats.dart (I1).

/// Fin de l'en-tête de la carte Decklist, après « ou déposez un ».
String dropExtensions(String decklistExtension) =>
    '$decklistExtension ou un deck .zip';

const String dropHoverTitle = 'Déposez le fichier pour l’ouvrir';

String dropHoverHint(String decklistExtension) =>
    '$decklistExtension : une decklist · .zip : un deck complet, avec ses '
    'designs perso';

/// FT-130 : entre l'extension de la decklist et « .zip » dans l'en-tête de
/// la carte Decklist (déplacé de web_home_view.dart, FT-121).
const String deckDropJoiner = ' ou un deck ';
