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

/// Port : sélection d'un dossier (sortie) ou d'un fichier (binaire Upscayl).
/// `null` = annulé.
abstract interface class PathPicker {
  Future<String?> pickDirectory();

  Future<String?> pickFile();

  /// Image de dos (FT-012) : fichiers image seulement. `null` = annulé.
  Future<String?> pickImage();
}
