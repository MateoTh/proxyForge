import 'package:equatable/equatable.dart';

import '../../../domain/models/card_language.dart';
import '../forge_state.dart';
import 'preview_state.dart';

enum PreviewUndoKind {
  merged,
  designImported,
  designApplied,
  languageApplied,

  /// FT-122 : « Appliquer aux N exemplaires » ou « Aux N ».
  appliedToAll,

  /// FT-134 : « Retirer du deck » (« Nadier’s Nightblade retirée du
  /// deck »).
  removed,
}

/// Fusion ou regroupement annulable (FT-065) : de quoi écrire le message
/// (« Groupes fusionnés : 7 × BLB 262 ») et l'état à rétablir.
class PreviewUndo extends Equatable {
  const PreviewUndo({
    required this.kind,
    required this.name,
    required this.qty,
    required this.code,
    required this.previousText,
    required this.previous,
    this.fallbacks = 0,
    this.language,
    this.previousLanguage,
  });

  final PreviewUndoKind kind;

  /// FT-079 : cartes restées en anglais, langue appliquée, langue préférée
  /// à rétablir.
  final int fallbacks;
  final CardLanguage? language;
  final CardLanguage? previousLanguage;
  final String name;
  final int qty;
  final String code;

  /// Decklist et Aperçu d'avant l'action.
  final String previousText;
  final PreviewState previous;

  @override
  List<Object?> get props => [
    kind,
    name,
    qty,
    code,
    previousText,
    previous,
    fallbacks,
    language,
    previousLanguage,
  ];
}
