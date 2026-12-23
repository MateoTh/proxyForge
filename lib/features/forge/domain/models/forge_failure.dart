import 'package:equatable/equatable.dart';

/// Cause d'échec bloquant du pipeline. La copy (titre, corps) vit en
/// présentation ; ici seulement les faits.
sealed class ForgeFailure extends Equatable {
  const ForgeFailure();

  /// « Réessayer » a-t-il un sens ?
  bool get retryable;
}

/// La source des cartes du jeu ne répond pas (EN-006 : Scryfall pour Magic,
/// valeurs par défaut).
class SourceUnreachable extends ForgeFailure {
  const SourceUnreachable({
    required this.attempts,
    required this.timeoutSeconds,
    this.source = 'Scryfall',
    this.host = 'api.scryfall.com',
  });

  final int attempts;
  final int timeoutSeconds;

  /// Nom affiché de la source (« Scryfall »).
  final String source;

  /// Hôte interrogé (« api.scryfall.com »).
  final String host;

  @override
  bool get retryable => true;

  @override
  List<Object?> get props => [attempts, timeoutSeconds, source, host];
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

/// L'image d'un art MPC Autofill n'est pas venue de Google (FT-138) : refus,
/// quota, fichier disparu ou panne. Les images déjà reçues sont gardées.
class MpcImageFailed extends ForgeFailure {
  const MpcImageFailed({required this.card, required this.creator});

  /// Nom de la face concernée.
  final String card;
  final String creator;

  @override
  bool get retryable => true;

  @override
  List<Object?> get props => [card, creator];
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
