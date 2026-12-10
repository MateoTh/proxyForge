import 'package:equatable/equatable.dart';

import '../../domain/models/card_identifier.dart';

/// Réponse décodée de `/cards/collection`.
class CollectionResponse extends Equatable {
  const CollectionResponse({required this.cards, required this.notFound});

  /// Objets carte Scryfall (JSON décodé), dans l'ordre renvoyé — qui n'est
  /// **pas** aligné sur la requête dès qu'il y a des `notFound`.
  final List<Map<String, Object?>> cards;
  final List<CardIdentifier> notFound;

  @override
  List<Object?> get props => [cards, notFound];
}

/// Port : un appel `/cards/collection` (≤ 75 identifiants). Lève un
/// `SourceError` en cas d'échec.
abstract interface class ScryfallGateway {
  Future<CollectionResponse> collection(List<CardIdentifier> identifiers);
}
