import 'package:equatable/equatable.dart';

import '../../../domain/models/card_face.dart';
import '../../../domain/mpc/mpc_filters.dart';
import '../../../domain/mpc/mpc_image.dart';

/// Où en est la recherche de la carte ouverte dans le catalogue (FT-138).
enum MpcLoad {
  idle,
  loading,
  ready,

  /// Pas de réponse : « Réessayer ».
  failed,

  /// Refus : plus aucune requête avant la prochaine ouverture de l'app.
  refused,
}

/// La section « MPC Autofill » de la carte ouverte (FT-138). Elle ne cherche
/// qu'à son ouverture, et repart repliée pour chaque carte.
class MpcSection extends Equatable {
  const MpcSection({
    this.open = false,
    this.load = MpcLoad.idle,
    this.results = const {},
    this.face = FaceSide.front,
    this.filters = MpcFilters.none,
    this.limit = page,
  });

  /// Vignettes montrées, puis ajoutées par « Afficher plus ».
  static const int page = 30;

  final bool open;
  final MpcLoad load;

  /// Les images reçues, par nom de face.
  final Map<String, List<MpcImage>> results;

  /// La face dont les images sont montrées (carte à deux faces).
  final FaceSide face;
  final MpcFilters filters;

  /// Nombre de vignettes montrées au plus.
  final int limit;

  MpcSection copyWith({
    bool? open,
    MpcLoad? load,
    Map<String, List<MpcImage>>? results,
    FaceSide? face,
    MpcFilters? filters,
    int? limit,
  }) => MpcSection(
    open: open ?? this.open,
    load: load ?? this.load,
    results: results ?? this.results,
    face: face ?? this.face,
    filters: filters ?? this.filters,
    limit: limit ?? this.limit,
  );

  @override
  List<Object?> get props => [open, load, results, face, filters, limit];
}
