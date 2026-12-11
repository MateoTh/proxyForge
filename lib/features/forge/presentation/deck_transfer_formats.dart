import '../domain/deck_archive/deck_archive.dart';
import 'cubit/deck_transfer_state.dart';
import 'formats.dart';

// FT-121 : copy du deck complet en ZIP (contrat UI de la spec, maquette
// `refs/export-deck/maquette/`).

/// « 1 design perso », « 3 designs perso ».
String designsPersoCount(int n) => '$n ${n > 1 ? 'designs' : 'design'} perso';

/// « 1 carte », « 24 cartes ».
String cardsCount(int n) => '$n ${n > 1 ? 'cartes' : 'carte'}';

// --- Menu « Exporter » (E1, E2, E8) ---------------------------------------

const String exportMenuLabel = 'Exporter';
const String exportMenuTooltip =
    'Copier la decklist, l’enregistrer en .txt ou exporter le deck complet '
    '(.zip).';
const String exportRunningLabel = 'Export en cours…';

const String exportCopyTitle = 'Copier la decklist';
const String exportCopyHint =
    'Dans le presse-papiers, avec vos choix d’artworks.';

String exportTextTitle({required bool isWeb}) => isWeb
    ? 'Télécharger la decklist (.txt)'
    : 'Enregistrer la decklist (.txt)…';
const String exportTextHint = 'Le texte seul, sans les images.';

String exportZipTitle({required bool isWeb}) =>
    isWeb ? 'Exporter le deck (.zip)' : 'Exporter le deck (.zip)…';

/// Explication de l'entrée ZIP ; le nombre suit le deck.
String exportZipHint(int designs) => switch (designs) {
  0 => 'La decklist, en un seul fichier à déposer dans proxyforge.',
  1 =>
    'La decklist et l’image de votre design perso, en un seul fichier à '
        'déposer dans proxyforge.',
  _ =>
    'La decklist et les images de vos $designs designs perso, en un seul '
        'fichier à déposer dans proxyforge.',
};

/// « Deck exporté : deck-test.zip · 24 cartes · 3 designs perso · 4,2 Mo ».
String exportDoneText(DeckExportDone done, {required bool isWeb}) =>
    '${isWeb ? 'Deck téléchargé' : 'Deck exporté'} : ${done.fileName}'
    ' · ${cardsCount(done.cards)}'
    '${done.designs > 0 ? ' · ${designsPersoCount(done.designs)}' : ''}'
    ' · ${formatBytes(done.bytes)}';

/// Export refusé (E7d) : les designs cités absents de Mes designs.
String exportRefusedText(List<String> names) {
  if (names.length == 1) {
    return 'Export impossible. Le design « ${names.single} » n’est plus '
        'dans Mes designs : réimportez son image ou retirez-le de la carte, '
        'puis exportez à nouveau.';
  }
  final quoted = [for (final n in names) '« $n »'];
  final list =
      '${quoted.sublist(0, quoted.length - 1).join(', ')} et ${quoted.last}';
  return 'Export impossible. Les designs $list ne sont plus dans Mes '
      'designs : réimportez leurs images ou retirez-les des cartes, puis '
      'exportez à nouveau.';
}

String removeDesignsLabel(int n) =>
    n > 1 ? 'Retirer les designs' : 'Retirer le design';

// --- Dépôt et lecture (E3–E5) --------------------------------------------

/// L'extension d'un deck complet, à la suite de « ou un deck ».
const String deckDropExtension = '.zip';

/// Fin de l'en-tête de la carte Decklist, après « ou déposez un ».
String dropExtensions(String decklistExtension) =>
    '$decklistExtension ou un deck .zip';

const String dropHoverTitle = 'Déposez le fichier pour l’ouvrir';

String dropHoverHint(String decklistExtension) =>
    '$decklistExtension : une decklist · .zip : un deck complet, avec ses '
    'designs perso';

String importReadingTitle(String fileName) => 'Lecture de $fileName…';
const String importReadingDetail = 'Vérification des images';
const String importCancelLabel = 'Annuler';

/// Bandeau de l'Aperçu après l'import (E5b, E5c) ; [gameName] et
/// [fromName] : les jeux, en cas de bascule.
String importNoticeText(
  DeckImportNotice notice, {
  String? gameName,
  String? fromName,
}) {
  final parts = <String>[];
  final added = notice.added;
  final replaced = notice.replaced;
  if (added > 0) {
    parts.add(
      '${designsPersoCount(added)} ${added > 1 ? 'ajoutés' : 'ajouté'} à '
      'Mes designs',
    );
  }
  if (replaced > 0) {
    final word = replaced > 1 ? 'remplacés' : 'remplacé';
    parts.add(
      added > 0
          ? '$replaced $word'
          : '${designsPersoCount(replaced)} $word dans Mes designs',
    );
  }
  final detail = parts.join(', ');
  if (gameName != null && fromName != null) {
    return 'Deck importé. Jeu : $gameName (vous étiez sur $fromName).'
        '${detail.isEmpty ? '' : ' $detail.'}';
  }
  return detail.isEmpty ? 'Deck importé.' : 'Deck importé : $detail.';
}

const String seeDesignsLabel = 'Voir Mes designs';

// --- Erreurs d'import (E7a–E7c) ------------------------------------------

const String nothingChanged = 'Rien n’a été modifié.';

String importErrorTitle(DeckImportFailed failed) => switch (failed.error) {
  null => 'Import impossible',
  DeckArchiveError.notZip ||
  DeckArchiveError.notProxyforge ||
  DeckArchiveError.invalidManifest ||
  DeckArchiveError.missingDesigns => 'Fichier non reconnu',
  DeckArchiveError.tooRecent => 'Version trop récente',
  DeckArchiveError.missingImage ||
  DeckArchiveError.badImage ||
  DeckArchiveError.missingDesign => 'Image manquante',
  DeckArchiveError.tooLarge ||
  DeckArchiveError.tooManyFiles ||
  DeckArchiveError.unsafePath => 'ZIP refusé',
  DeckArchiveError.unknownGame => 'Jeu inconnu',
};

/// Le message, sans « Rien n'a été modifié. ».
String importErrorMessage(DeckImportFailed failed, {required bool isWeb}) {
  final update = isWeb
      ? 'rechargez la page pour la mettre à jour'
      : 'mettez l’app à jour';
  return switch (failed.error) {
    null => 'Les designs n’ont pas pu être enregistrés dans Mes designs.',
    DeckArchiveError.notZip ||
    DeckArchiveError.notProxyforge ||
    DeckArchiveError.invalidManifest ||
    DeckArchiveError.missingDesigns =>
      'Ce fichier n’est pas un deck proxyforge. Déposez un .zip exporté '
          'depuis proxyforge, ou une decklist .txt.',
    DeckArchiveError.tooRecent =>
      'Ce deck vient d’une version plus récente de proxyforge : $update, '
          'puis déposez-le à nouveau.',
    DeckArchiveError.missingImage ||
    DeckArchiveError.badImage ||
    DeckArchiveError.missingDesign =>
      'L’image du design « ${failed.names.firstOrNull ?? ''} »'
          '${failed.back ? ' (verso)' : ''} est absente ou illisible dans le '
          'ZIP. Demandez un nouvel export à l’auteur du deck.',
    DeckArchiveError.tooLarge ||
    DeckArchiveError.tooManyFiles ||
    DeckArchiveError.unsafePath =>
      'Ce ZIP est trop volumineux ou contient des fichiers inattendus : il '
          'n’a pas été ouvert. Demandez un nouvel export à l’auteur du deck.',
    DeckArchiveError.unknownGame =>
      'Ce deck est pour un jeu que cette version de proxyforge ne connaît '
          'pas. ${update[0].toUpperCase()}${update.substring(1)}, puis '
          'déposez-le à nouveau.',
  };
}

// --- Conflit de noms (E6) -------------------------------------------------

const String conflictTitleOne = 'Ce nom de design existe déjà';
String conflictTitleMany(int n) => '$n noms de designs existent déjà';

String conflictTextOne(String name) =>
    'Le deck importé contient un design « $name », et Mes designs en a déjà '
    'un du même nom, avec une autre image.';
const String conflictTextMany =
    'Ces designs existent déjà dans Mes designs, avec une autre image. À '
    'gauche le vôtre, à droite celui du deck importé.';

const String conflictMine = 'Le mien';
const String conflictTheirs = 'Celui du deck importé';

/// « Mes designs · créé le 04/11/2026 » (arbitrage de Matéo : pas de
/// « utilisé dans N decks »).
String conflictMineDetail(DateTime createdAt) {
  final d = createdAt.toLocal();
  String two(int v) => v.toString().padLeft(2, '0');
  return 'Mes designs · créé le ${two(d.day)}/${two(d.month)}/${d.year}';
}

const String conflictRenameTitle = 'Renommer le design importé';
const String conflictRenameHint = 'Les deux designs restent dans Mes designs.';
const String conflictRenameShort = 'Renommer';
const String conflictNewNameLabel = 'Nouveau nom';
String conflictRenameFollows(String name) =>
    'La decklist importée suivra : [perso: $name]';

const String conflictReplaceTitle = 'Remplacer le mien';
const String conflictReplaceShort = 'Remplacer';
String conflictReplaceHint(String name) =>
    'Vos autres decks qui utilisent « $name » afficheront la nouvelle image.';

const String conflictKeepTitle = 'Garder le mien';
const String conflictKeepHint =
    'Le deck importé utilisera votre design ; l’image du ZIP n’est pas '
    'ajoutée.';
String conflictKeepImpossible(String cardName) =>
    'Impossible : votre design est sur une autre carte ($cardName).';

const String conflictApplyAll = 'Appliquer à tous';
const String conflictNameEmpty = 'Donnez un nom au design.';
String conflictNameTaken(String name) =>
    '« $name » existe déjà dans Mes designs.';
const String conflictNameBracket =
    'Un nom de design ne peut pas contenir [ ni ].';

String conflictFooter(int n) =>
    '${n > 1 ? '$n conflits' : '1 conflit'} · rien n’est écrit avant '
    '« Importer le deck ».';

const String conflictCancel = 'Annuler l’import';
const String conflictConfirm = 'Importer le deck';
