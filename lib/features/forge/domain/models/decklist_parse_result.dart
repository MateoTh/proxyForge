import 'package:equatable/equatable.dart';

import 'deck_entry.dart';

/// Ligne ni reconnue, ni vide, ni commentaire : remontée à l'utilisateur,
/// jamais jetée.
class UnrecognizedLine extends Equatable {
  const UnrecognizedLine({required this.lineNumber, required this.raw});

  /// Numéro de ligne dans le texte source, à partir de 1.
  final int lineNumber;
  final String raw;

  @override
  List<Object?> get props => [lineNumber, raw];
}

class DecklistParseResult extends Equatable {
  const DecklistParseResult({
    required this.entries,
    required this.unrecognized,
    this.hasTokenSection = false,
  });

  final List<DeckEntry> entries;
  final List<UnrecognizedLine> unrecognized;

  /// Une ligne `// Jetons` est présente (FT-021) : la section fait foi, même
  /// vide — pas de détection automatique.
  final bool hasTokenSection;

  @override
  List<Object?> get props => [entries, unrecognized, hasTokenSection];
}
