import 'package:equatable/equatable.dart';

import '../file_name_slug.dart';

/// Clé d'unicité d'une carte : `<set>-<numéro>` ou `name-<slug>` en repli.
/// Résolution, cache, upscale et ZIP raisonnent tous sur cette clé.
class CardKey extends Equatable {
  const CardKey(this.value);

  final String value;

  @override
  List<Object?> get props => [value];

  @override
  String toString() => value;
}

/// Une ligne de decklist reconnue.
class DeckEntry extends Equatable {
  const DeckEntry({
    required this.qty,
    required this.name,
    this.setCode,
    this.number,
  });

  final int qty;
  final String name;

  /// Code d'extension en minuscules, ou `null` pour une ligne simple.
  final String? setCode;

  /// Numéro de collection brut, jamais converti en entier (`122p`, `1052★`).
  final String? number;

  CardKey get key {
    final set = setCode;
    final num = number;
    if (set != null && num != null) return CardKey('$set-$num');
    return CardKey('name-${slug(name)}');
  }

  @override
  List<Object?> get props => [qty, name, setCode, number];
}
