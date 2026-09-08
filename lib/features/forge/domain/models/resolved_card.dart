import 'package:equatable/equatable.dart';

import '../pipeline/forge_event.dart';
import 'card_face.dart';
import 'deck_entry.dart';

/// Carte unique résolue : nom canonique Scryfall + faces imprimables.
class ResolvedCard extends Equatable {
  const ResolvedCard({
    required this.key,
    required this.name,
    required this.faces,
    this.oracleId,
  });

  final CardKey key;
  final String name;
  final List<CardFace> faces;

  /// `oracle_id` Scryfall : identifie la carte à travers toutes ses
  /// impressions (FT-008). `null` si absent de la réponse.
  final String? oracleId;

  @override
  List<Object?> get props => [key, name, faces, oracleId];
}

class ResolveResult extends Equatable {
  const ResolveResult({required this.resolved, required this.notFound});

  final Map<CardKey, ResolvedCard> resolved;

  /// Introuvables sur Scryfall **ou** trouvées sans image (FT-003 AC-5).
  final List<NotFoundCard> notFound;

  @override
  List<Object?> get props => [resolved, notFound];
}
