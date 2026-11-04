import 'package:equatable/equatable.dart';

class PickedDecklist extends Equatable {
  const PickedDecklist({required this.name, required this.text});

  /// Nom de fichier (avec extension).
  final String name;
  final String text;

  @override
  List<Object?> get props => [name, text];
}

/// Port : sélection d'un fichier `.txt` de decklist. `null` = annulé.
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
