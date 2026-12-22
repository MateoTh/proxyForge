import 'package:equatable/equatable.dart';

import 'mpc_image.dart';

/// Ordre des images de la section (FT-138, Q4).
enum MpcSort {
  /// L'ordre rendu par le catalogue : celui de ses sources.
  catalog,

  /// La plus fine d'abord : l'ordre de départ.
  resolution,

  /// Alphabétique.
  creator,
}

/// Filtres et tri de la section MPC Autofill (FT-138), indépendants de ceux
/// des impressions ; tout se joue sur les images déjà reçues.
class MpcFilters extends Equatable {
  const MpcFilters({
    this.minimumDpi,
    this.creator,
    this.withoutCustomArt = false,
    this.sort = MpcSort.resolution,
  });

  static const MpcFilters none = MpcFilters();

  /// Valeurs de « Définition minimale ».
  static const List<int> dpiChoices = [300, 600, 800, 1200];

  /// `null` : toutes les définitions.
  final int? minimumDpi;

  /// `null` : tous les créateurs.
  final String? creator;
  final bool withoutCustomArt;
  final MpcSort sort;

  /// Un filtre écarte-t-il des images ? Le tri n'en est pas un.
  bool get isActive =>
      minimumDpi != null || creator != null || withoutCustomArt;

  /// « Retirer les filtres » : le tri reste.
  MpcFilters get cleared => MpcFilters(sort: sort);

  MpcFilters withMinimumDpi(int? value) => MpcFilters(
    minimumDpi: value,
    creator: creator,
    withoutCustomArt: withoutCustomArt,
    sort: sort,
  );

  MpcFilters withCreator(String? value) => MpcFilters(
    minimumDpi: minimumDpi,
    creator: value,
    withoutCustomArt: withoutCustomArt,
    sort: sort,
  );

  MpcFilters withCustomArtHidden(bool value) => MpcFilters(
    minimumDpi: minimumDpi,
    creator: creator,
    withoutCustomArt: value,
    sort: sort,
  );

  MpcFilters withSort(MpcSort value) => MpcFilters(
    minimumDpi: minimumDpi,
    creator: creator,
    withoutCustomArt: withoutCustomArt,
    sort: value,
  );

  /// Les images gardées, triées ; à égalité, l'ordre du catalogue.
  List<MpcImage> apply(List<MpcImage> images) {
    final kept = [
      for (final (index, image) in images.indexed)
        if ((minimumDpi == null || image.dpi >= minimumDpi!) &&
            (creator == null || image.creator == creator) &&
            !(withoutCustomArt && image.isCustomArt))
          (index, image),
    ];
    int compare(MpcImage a, MpcImage b) => switch (sort) {
      MpcSort.catalog => 0,
      MpcSort.resolution => b.dpi.compareTo(a.dpi),
      MpcSort.creator => _byName(a.creator, b.creator),
    };
    kept.sort((a, b) {
      final order = compare(a.$2, b.$2);
      return order != 0 ? order : a.$1.compareTo(b.$1);
    });
    return [for (final (_, image) in kept) image];
  }

  /// Les créateurs de [images], par ordre alphabétique, et leur nombre
  /// d'images.
  static List<(String, int)> creatorsOf(List<MpcImage> images) {
    final counts = <String, int>{};
    for (final i in images) {
      counts.update(i.creator, (n) => n + 1, ifAbsent: () => 1);
    }
    return [
      for (final name in counts.keys.toList()..sort(_byName))
        (name, counts[name]!),
    ];
  }

  static int _byName(String a, String b) {
    final order = a.toLowerCase().compareTo(b.toLowerCase());
    return order != 0 ? order : a.compareTo(b);
  }

  @override
  List<Object?> get props => [minimumDpi, creator, withoutCustomArt, sort];
}
