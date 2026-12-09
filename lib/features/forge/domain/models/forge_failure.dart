import 'package:equatable/equatable.dart';

/// Cause d'échec bloquant du pipeline. La copy (titre, corps) vit en
/// présentation ; ici seulement les faits.
sealed class ForgeFailure extends Equatable {
  const ForgeFailure();

  /// « Réessayer » a-t-il un sens ?
  bool get retryable;
}

class ScryfallUnreachable extends ForgeFailure {
  const ScryfallUnreachable({
    required this.attempts,
    required this.timeoutSeconds,
  });

  final int attempts;
  final int timeoutSeconds;

  @override
  bool get retryable => true;

  @override
  List<Object?> get props => [attempts, timeoutSeconds];
}

class NoCardRecognized extends ForgeFailure {
  const NoCardRecognized({required this.lineCount});

  /// Lignes lues (hors vides et commentaires).
  final int lineCount;

  @override
  bool get retryable => false;

  @override
  List<Object?> get props => [lineCount];
}

/// Un fichier de sortie n'a pas pu être écrit (disque plein, dossier verrouillé…).
class OutputWriteFailed extends ForgeFailure {
  const OutputWriteFailed({required this.path, required this.reason});

  final String path;
  final String reason;

  @override
  bool get retryable => true;

  @override
  List<Object?> get props => [path, reason];
}
