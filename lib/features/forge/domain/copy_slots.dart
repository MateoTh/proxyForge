import 'package:equatable/equatable.dart';

/// Un art et son nombre d'exemplaires (FT-122) : une ligne de decklist.
class CopyCount<T> extends Equatable {
  const CopyCount(this.art, this.qty);

  final T art;
  final int qty;

  @override
  List<Object?> get props => [art, qty];
}

/// Places des exemplaires d'une carte (FT-122) : l'art de chaque
/// exemplaire, dans l'ordre de l'éventail. Le total ne change jamais ; les
/// listes reçues ne sont jamais modifiées.
abstract final class CopySlots {
  /// `q1` fois l'art du groupe 1, puis `q2` fois celui du groupe 2…
  static List<T> initial<T>(List<CopyCount<T>> groups) => [
    for (final g in groups) ...List.filled(g.qty, g.art),
  ];

  /// La place [index] prend [art] ; les autres ne bougent pas. Hors bornes :
  /// inchangé.
  static List<T> assign<T>(List<T> slots, int index, T art) {
    if (index < 0 || index >= slots.length) return slots;
    return List.of(slots)..[index] = art;
  }

  /// Toutes les places prennent [art].
  static List<T> assignAll<T>(List<T> slots, T art) =>
      List.filled(slots.length, art);

  /// Les arts distincts, dans l'ordre de première apparition, avec leur
  /// nombre : les lignes de la carte.
  static List<CopyCount<T>> lines<T>(List<T> slots) {
    final counts = <T, int>{};
    for (final art in slots) {
      counts[art] = (counts[art] ?? 0) + 1;
    }
    return [for (final e in counts.entries) CopyCount(e.key, e.value)];
  }

  /// Les arts des autres exemplaires, différents de celui de la place
  /// [index] (« Déjà appliqués »). Hors bornes : aucun.
  static List<CopyCount<T>> others<T>(List<T> slots, int index) {
    if (index < 0 || index >= slots.length) return const [];
    final own = slots[index];
    return [
      for (final line in lines(slots))
        if (line.art != own) line,
    ];
  }

  /// Les places gardées si elles portent exactement les groupes ; un art
  /// renommé un pour un (même nombre, même rang d'apparition) garde ses
  /// places ; sinon les places sont recalculées depuis les groupes.
  static List<T> reconcile<T>(List<T> slots, List<CopyCount<T>> groups) {
    final want = {for (final g in groups) g.art: g.qty};
    final total = groups.fold(0, (sum, g) => sum + g.qty);
    if (slots.length != total) return initial(groups);
    final have = {for (final l in lines(slots)) l.art: l.qty};
    if (_sameCounts(have, want)) return slots;
    // Arts disparus (ordre d'apparition) et apparus (ordre des groupes).
    final gone = [
      for (final l in lines(slots))
        if (!want.containsKey(l.art)) l,
    ];
    final come = [
      for (final g in groups)
        if (!have.containsKey(g.art)) g,
    ];
    final kept = have.keys.where(want.containsKey);
    final keptMatch = kept.every((art) => have[art] == want[art]);
    if (!keptMatch || gone.length != come.length) return initial(groups);
    for (var i = 0; i < gone.length; i++) {
      if (gone[i].qty != come[i].qty) return initial(groups);
    }
    final rename = {
      for (var i = 0; i < gone.length; i++) gone[i].art: come[i].art,
    };
    return [for (final art in slots) rename[art] ?? art];
  }

  static bool _sameCounts<T>(Map<T, int> a, Map<T, int> b) =>
      a.length == b.length && a.entries.every((e) => b[e.key] == e.value);
}
