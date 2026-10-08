import 'package:equatable/equatable.dart';

/// Avancement d'un envoi à l'imprimante (EN-002 AC-6).
sealed class PrintEvent extends Equatable {
  const PrintEvent();
}

class PrintProgress extends PrintEvent {
  const PrintProgress({required this.sent, required this.total});

  final int sent;
  final int total;

  double get fraction => total == 0 ? 1 : sent / total;

  @override
  List<Object?> get props => [sent, total];
}

/// L'imprimante a demandé une pause (`AE 10`, FT-072).
class PrintPaused extends PrintEvent {
  const PrintPaused();

  @override
  List<Object?> get props => const [];
}

/// L'imprimante a repris (`AE 00`, FT-072).
class PrintResumed extends PrintEvent {
  const PrintResumed();

  @override
  List<Object?> get props => const [];
}

/// Tous les octets sont partis.
class PrintCompleted extends PrintEvent {
  const PrintCompleted();

  @override
  List<Object?> get props => const [];
}

enum PrinterFailureReason {
  /// La connexion n'a pas pu s'établir (ou le service attendu manque).
  connectFailed,
  disconnected,
  writeFailed,

  /// L'imprimante a demandé une pause et n'a jamais repris.
  stalled,
}

class PrinterFailure extends Equatable implements Exception {
  const PrinterFailure(this.reason);

  final PrinterFailureReason reason;

  @override
  List<Object?> get props => [reason];
}
