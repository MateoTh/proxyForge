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

/// Provisoire (FT-002, registre des dettes) : le pipeline réel n'est pas
/// encore câblé. Supprimé à FT-007.
class PipelineUnavailable extends ForgeFailure {
  const PipelineUnavailable();

  @override
  bool get retryable => false;

  @override
  List<Object?> get props => const [];
}
