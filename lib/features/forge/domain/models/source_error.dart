import 'package:equatable/equatable.dart';

/// Erreurs remontées par la source des cartes d'un jeu (Scryfall pour Magic ;
/// EN-006). Le pipeline les mappe en
/// `ForgeFailure` ; le résolveur ne les avale pas.
sealed class SourceError extends Equatable implements Exception {
  const SourceError();
}

/// Réseau, 5xx ou timeout, après épuisement des tentatives.
class SourceNetworkError extends SourceError {
  const SourceNetworkError({
    required this.attempts,
    required this.timeoutSeconds,
  });

  final int attempts;
  final int timeoutSeconds;

  @override
  List<Object?> get props => [attempts, timeoutSeconds];
}

/// 4xx : requête refusée, pas de reprise.
class SourceRejected extends SourceError {
  const SourceRejected({required this.status, required this.details});

  final int status;
  final String? details;

  @override
  List<Object?> get props => [status, details];
}
