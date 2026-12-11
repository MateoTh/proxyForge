import 'dart:typed_data';

import 'package:equatable/equatable.dart';

class PickedDecklist extends Equatable {
  const PickedDecklist({required this.name, required this.text, this.archive});

  /// Nom de fichier (avec extension).
  final String name;
  final String text;

  /// FT-121 : octets d'un deck `.zip` choisi ; [text] est alors vide.
  final Uint8List? archive;

  @override
  List<Object?> get props => [name, text, archive];
}

/// Extensions des fichiers de decklist, quel que soit le jeu : le texte
/// (`.txt`) et le fichier de deck de Yu-Gi-Oh! (`.ydk`, FT-118), un fichier
/// texte lui aussi.
const List<String> decklistExtensions = ['txt', 'ydk'];

/// FT-121 : extension d'un deck complet (decklist + designs perso).
const String deckArchiveExtension = 'zip';

/// FT-121 : [name] est-il un deck complet en ZIP ?
bool isDeckArchiveName(String name) =>
    name.toLowerCase().endsWith('.$deckArchiveExtension');

/// Port : sélection d'un fichier de decklist ([decklistExtensions]). `null`
/// = annulé.
abstract interface class DecklistPicker {
  /// FT-121 : [archives] ajoute les decks `.zip` (desktop, web large).
  Future<PickedDecklist?> pick({bool archives = false});
}

/// Port : sélection d'un dossier (sortie) ou d'une image (dos). `null` =
/// annulé.
abstract interface class PathPicker {
  Future<String?> pickDirectory();

  /// Image de dos (FT-012) ou de design (FT-077) : fichiers image
  /// seulement. [fromFiles] : le navigateur de fichiers plutôt que la
  /// photothèque (mobile). `null` = annulé.
  Future<String?> pickImage({bool fromFiles = false});
}
