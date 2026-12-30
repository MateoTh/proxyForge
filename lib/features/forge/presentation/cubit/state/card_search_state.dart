import 'dart:ui' show TextRange;

import 'package:equatable/equatable.dart';

import '../../../domain/models/card_suggestion.dart';
import 'decklist_input.dart';

/// Où en est la recherche d'une carte à l'accueil (FT-140).
enum CardSearchStatus {
  /// Moins de deux caractères : rien à montrer.
  idle,
  loading,

  /// La source a répondu ; sans carte, « Aucune carte ne correspond ».
  ready,

  /// Pas de réponse : « Réessayer ».
  failed,
}

/// Le champ de recherche de l'accueil et sa liste (FT-140).
class CardSearchState extends Equatable {
  const CardSearchState({
    this.query = '',
    this.open = false,
    this.status = CardSearchStatus.idle,
    this.cards = const [],
  });

  /// Cartes montrées au plus.
  static const int limit = 5;

  /// Le texte du champ, tel que tapé.
  final String query;

  /// La liste est montrée ; Échap ou un clic dehors la ferment sans toucher
  /// au texte.
  final bool open;
  final CardSearchStatus status;
  final List<CardSuggestion> cards;

  CardSearchState copyWith({
    String? query,
    bool? open,
    CardSearchStatus? status,
    List<CardSuggestion>? cards,
  }) => CardSearchState(
    query: query ?? this.query,
    open: open ?? this.open,
    status: status ?? this.status,
    cards: cards ?? this.cards,
  );

  @override
  List<Object?> get props => [query, open, status, cards];
}

/// La carte qui vient d'être ajoutée par la recherche (FT-140) : sa ligne
/// est mise en évidence et le message « Annuler » est montré. Toute autre
/// modification de la decklist l'efface.
class CardAdded extends Equatable {
  const CardAdded({
    required this.name,
    required this.added,
    required this.copies,
    required this.start,
    required this.end,
    required this.previous,
  });

  final String name;

  /// Vrai : nouvelle ligne ; faux : un exemplaire de plus.
  final bool added;

  /// Exemplaires dans le deck, après l'ajout.
  final int copies;

  /// La ligne, dans le texte de la decklist.
  final int start;
  final int end;

  TextRange get line => TextRange(start: start, end: end);

  /// La decklist d'avant, rendue par « Annuler ».
  final DecklistInput previous;

  @override
  List<Object?> get props => [name, added, copies, start, end, previous];
}
