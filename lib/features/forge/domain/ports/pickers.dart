import 'package:equatable/equatable.dart';

class PickedDecklist extends Equatable {
  const PickedDecklist({required this.name, required this.text});

  /// Nom de fichier (avec extension).
  final String name;
  final String text;

  @override
  List<Object?> get props => [name, text];
}

/// Extensions des fichiers de decklist, quel que soit le jeu : le texte
/// (`.txt`) et le fichier de deck de Yu-Gi-Oh! (`.ydk`, FT-118), un fichier
/// texte lui aussi.
const List<String> decklistExtensions = ['txt', 'ydk'];

/// Port : sélection d'un fichier de decklist ([decklistExtensions]). `null`
/// = annulé.
abstract interface class DecklistPicker {
  Future<PickedDecklist?> pick();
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
