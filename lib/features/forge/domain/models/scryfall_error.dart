import 'package:equatable/equatable.dart';

/// Erreurs remontées par le gateway Scryfall. Le pipeline les mappe en
/// `ForgeFailure` ; le résolveur ne les avale pas.
sealed class ScryfallError extends Equatable implements Exception {
  const ScryfallError();
}

/// Réseau, 5xx ou timeout, après épuisement des tentatives.
class ScryfallNetworkError extends ScryfallError {
  const ScryfallNetworkError({
    required this.attempts,
    required this.timeoutSeconds,
  });

  final int attempts;
  final int timeoutSeconds;

  @override
  List<Object?> get props => [attempts, timeoutSeconds];
}

/// 4xx : requête refusée, pas de reprise.
class ScryfallRejected extends ScryfallError {
  const ScryfallRejected({required this.status, required this.details});

  final int status;
  final String? details;

  @override
  List<Object?> get props => [status, details];
}
