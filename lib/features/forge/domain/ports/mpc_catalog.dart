import 'package:equatable/equatable.dart';

import '../mpc/mpc_image.dart';

/// Ce que la section demande au catalogue (FT-138) : le nom de la carte, ou
/// ceux de ses deux faces, dans une même recherche.
class MpcQuery extends Equatable {
  const MpcQuery({required this.names, this.token = false});

  final List<String> names;

  /// Jeton, emblème, donjon ou carte d'aide : rangés à part au catalogue.
  final bool token;

  @override
  List<Object?> get props => [names, token];
}

/// Le catalogue n'a pas répondu, ou refuse de répondre.
class MpcCatalogError implements Exception {
  const MpcCatalogError({required this.refused});

  /// Refus (403, 429) : plus aucune requête jusqu'à la prochaine ouverture de
  /// l'app. Sinon une panne : « Réessayer » a un sens.
  final bool refused;

  @override
  String toString() => 'MpcCatalogError(refused: $refused)';
}

/// La recherche a été abandonnée par [MpcCatalog.abandon].
class MpcSearchAbandoned implements Exception {
  const MpcSearchAbandoned();
}

/// Port : le catalogue communautaire MPC Autofill (FT-138). Le serveur est
/// celui d'un bénévole : une recherche part d'un geste de l'utilisateur, et
/// jamais deux fois pour la même carte dans la séance.
abstract interface class MpcCatalog {
  /// Les images de chaque nom de [query], dans l'ordre du catalogue ; liste
  /// vide s'il n'a rien. Lève [MpcCatalogError] ou [MpcSearchAbandoned].
  Future<Map<String, List<MpcImage>>> search(MpcQuery query);

  /// Le panneau se ferme : ce qui n'est pas parti ne part pas ; ce qui est
  /// reçu est gardé.
  void abandon();
}
