import 'package:equatable/equatable.dart';

/// Contenu de `update.json` (FT-115, FT-135) : version ignorée, mise à jour
/// lancée ([pending]) et nombre d'installations lancées pour elle
/// ([attempts]).
class UpdateRecord extends Equatable {
  const UpdateRecord({this.dismissed, this.pending, this.attempts = 0});

  final String? dismissed;
  final String? pending;
  final int attempts;

  UpdateRecord withDismissed(String version) =>
      UpdateRecord(dismissed: version, pending: pending, attempts: attempts);

  UpdateRecord withPending(String version, int attempts) =>
      UpdateRecord(dismissed: dismissed, pending: version, attempts: attempts);

  UpdateRecord withoutPending() => UpdateRecord(dismissed: dismissed);

  @override
  List<Object?> get props => [dismissed, pending, attempts];
}
