import 'package:equatable/equatable.dart';

import 'models/printing.dart';

/// FT-124 : une impression en pleine illustration — `full_art` (Magic),
/// sans bordure (Magic), « Enchantée » (Lorcana).
bool isFullArt(Printing p) => false;

/// FT-124 : une extension proposée par le filtre (« DSK · Duskmourn »).
class ArtFilterSet extends Equatable {
  const ArtFilterSet({
    required this.code,
    required this.name,
    required this.releasedAt,
  });

  final String code;
  final String name;
  final DateTime releasedAt;

  @override
  List<Object?> get props => [code, name, releasedAt];
}

/// FT-124 : les valeurs proposées par les filtres pour les impressions d'une
/// carte ; une liste de moins de deux valeurs est vide (filtre absent).
class ArtFilterOptions extends Equatable {
  const ArtFilterOptions({
    this.fullArt = false,
    this.sets = const [],
    this.artists = const [],
  });

  factory ArtFilterOptions.of(List<ArtworkVariant> variants) =>
      const ArtFilterOptions();

  /// Au moins une impression en pleine illustration.
  final bool fullArt;

  /// Extensions nommées, de la plus récente à la plus ancienne.
  final List<ArtFilterSet> sets;

  /// Artistes, par ordre alphabétique.
  final List<String> artists;

  @override
  List<Object?> get props => [fullArt, sets, artists];
}

/// FT-124 : filtres actifs sur « Impressions » (un ET des trois).
class ArtFilters extends Equatable {
  const ArtFilters({this.fullArt = false, this.set, this.artist});

  static const none = ArtFilters();

  final bool fullArt;

  /// Code d'extension, ou `null`.
  final String? set;

  /// Nom de l'artiste, ou `null`.
  final String? artist;

  /// Nombre de filtres actifs.
  int get active => 0;

  bool get isEmpty => active == 0;

  ArtFilters copyWith({
    bool? fullArt,
    Object? set = _unset,
    Object? artist = _unset,
  }) => ArtFilters(
    fullArt: fullArt ?? this.fullArt,
    set: set == _unset ? this.set : set as String?,
    artist: artist == _unset ? this.artist : artist as String?,
  );

  /// Les variantes qui passent les filtres, dans leur ordre.
  List<ArtworkVariant> apply(List<ArtworkVariant> variants) => variants;

  @override
  List<Object?> get props => [fullArt, set, artist];
}

const Object _unset = Object();
