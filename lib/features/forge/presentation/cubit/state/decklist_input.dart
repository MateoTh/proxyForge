import 'package:equatable/equatable.dart';

import '../../../domain/ports/pickers.dart' show deckArchiveExtension;

/// Decklist chargée : rien, un fichier, ou du texte collé.
sealed class DecklistInput extends Equatable {
  const DecklistInput();

  String? get text;

  /// `<nom sans .txt ni .ydk>` ou `decklist`.
  String get baseName;
}

class NoDecklist extends DecklistInput {
  const NoDecklist();

  @override
  String? get text => null;

  @override
  String get baseName => 'decklist';

  @override
  List<Object?> get props => const [];
}

class FileDecklist extends DecklistInput {
  const FileDecklist({required this.name, required this.text});

  final String name;

  @override
  final String text;

  @override
  String get baseName {
    // FT-118 : `.ydk` comme `.txt`.
    final lower = name.toLowerCase();
    // FT-121 : un deck importé garde le nom de son ZIP.
    return lower.endsWith('.txt') ||
            lower.endsWith('.ydk') ||
            lower.endsWith('.$deckArchiveExtension')
        ? name.substring(0, name.length - 4)
        : name;
  }

  @override
  List<Object?> get props => [name, text];
}

class PastedDecklist extends DecklistInput {
  const PastedDecklist(this.text);

  @override
  final String text;

  @override
  String get baseName => 'decklist';

  @override
  List<Object?> get props => [text];
}
