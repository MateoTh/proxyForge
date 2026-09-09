import 'package:equatable/equatable.dart';

import 'deck_entry.dart';

/// Identifiant envoyé à `/cards/collection` (brief § 2).
sealed class CardIdentifier extends Equatable {
  const CardIdentifier();
}

class SetNumberIdentifier extends CardIdentifier {
  const SetNumberIdentifier({required this.set, required this.number});

  /// Minuscules.
  final String set;
  final String number;

  @override
  List<Object?> get props => [set, number];
}

/// Identifiant Scryfall exact (`/cards/:id`) — parties liées (FT-020).
class IdIdentifier extends CardIdentifier {
  const IdIdentifier(this.id);

  final String id;

  @override
  List<Object?> get props => [id];
}

class NameIdentifier extends CardIdentifier {
  const NameIdentifier({required this.name});

  final String name;

  @override
  List<Object?> get props => [name];
}

extension DeckEntryIdentifier on DeckEntry {
  CardIdentifier get identifier {
    final set = setCode;
    final num = number;
    if (set != null && num != null) {
      return SetNumberIdentifier(set: set.toLowerCase(), number: num);
    }
    return NameIdentifier(name: name);
  }
}
