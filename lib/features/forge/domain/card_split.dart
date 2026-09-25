import 'package:equatable/equatable.dart';

import 'models/deck_entry.dart';

/// Un groupe d'exemplaires d'une carte sur une impression (FT-065) : une
/// ligne de decklist.
class SplitGroup extends Equatable {
  const SplitGroup(this.key, this.qty);

  final CardKey key;
  final int qty;

  @override
  List<Object?> get props => [key, qty];
}

/// Résultat d'un déplacement : les groupes, et si la cible était déjà portée
/// par un autre groupe (fusion).
class SplitMove extends Equatable {
  const SplitMove(this.groups, {required this.merged});

  final List<SplitGroup> groups;
  final bool merged;

  @override
  List<Object?> get props => [groups, merged];
}

/// Répartition des exemplaires d'une carte entre impressions (FT-065). Le
/// total ne change jamais ; deux groupes ne portent jamais la même
/// impression.
abstract final class CardSplit {
  /// Déplace [count] exemplaires (borné à `[1, qté]`) de [from] vers [to] :
  /// fusion si [to] est déjà porté, sinon nouveau groupe juste après [from]
  /// — à sa place s'il se vide.
  static SplitMove move(
    List<SplitGroup> groups, {
    required CardKey from,
    required CardKey to,
    required int count,
  }) {
    final i = groups.indexWhere((g) => g.key == from);
    if (i < 0 || from == to) return SplitMove(groups, merged: false);
    final source = groups[i];
    final n = count.clamp(1, source.qty);
    final merged = groups.any((g) => g.key == to);
    final out = <SplitGroup>[];
    for (var j = 0; j < groups.length; j++) {
      final g = groups[j];
      if (j == i) {
        if (source.qty > n) out.add(SplitGroup(from, source.qty - n));
        if (!merged) out.add(SplitGroup(to, n));
      } else if (g.key == to) {
        out.add(SplitGroup(to, g.qty + n));
      } else {
        out.add(g);
      }
    }
    return SplitMove(out, merged: merged);
  }

  /// Tous les exemplaires sur [onto].
  static List<SplitGroup> regroup(
    List<SplitGroup> groups, {
    required CardKey onto,
  }) => [SplitGroup(onto, groups.fold(0, (sum, g) => sum + g.qty))];
}
