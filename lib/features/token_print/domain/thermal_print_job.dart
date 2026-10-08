import 'dart:async';

import 'cat_printer_protocol.dart';
import 'models/print_event.dart';
import 'ports/printer_link.dart';

/// Envoi d'un ticket encodé, paquet par paquet (EN-002 AC-6) : pause
/// respectée et signalée, progression. La connexion reste ouverte : c'est
/// l'appelant qui la garde (FT-072, écart à EN-002). Cadence **provisoire**,
/// à régler sur l'appareil.
class ThermalPrintJob {
  const ThermalPrintJob({
    this.chunkDelay = defaultChunkDelay,
    this.pauseTimeout = const Duration(seconds: 15),
  });

  static const Duration defaultChunkDelay = Duration(milliseconds: 20);

  final Duration chunkDelay;
  final Duration pauseTimeout;

  /// Annuler l'abonnement arrête l'envoi au prochain paquet, y compris
  /// pendant une pause (FT-072) : aucune erreur n'est levée après coup.
  Stream<PrintEvent> run(List<int> bytes, PrinterConnection connection) {
    late final StreamController<PrintEvent> out;
    var cancelled = false;
    var lost = false;
    Completer<void>? resumed;
    StreamSubscription<List<int>>? sub;

    void wake([Object? error]) {
      final c = resumed;
      resumed = null;
      if (c == null || c.isCompleted) return;
      error == null ? c.complete() : c.completeError(error);
    }

    Future<void> send() async {
      try {
        final total = bytes.length;
        final step = connection.maxChunk < 1 ? 1 : connection.maxChunk;
        for (var sent = 0; sent < total;) {
          final pending = resumed;
          if (pending != null) {
            out.add(const PrintPaused());
            await pending.future.timeout(
              pauseTimeout,
              onTimeout: () => cancelled
                  ? null
                  : throw const PrinterFailure(PrinterFailureReason.stalled),
            );
            if (cancelled) return;
            out.add(const PrintResumed());
          }
          if (cancelled) return;
          if (lost) {
            throw const PrinterFailure(PrinterFailureReason.disconnected);
          }
          final end = sent + step < total ? sent + step : total;
          try {
            await connection.write(bytes.sublist(sent, end));
          } on PrinterFailure {
            rethrow;
          } catch (_) {
            throw const PrinterFailure(PrinterFailureReason.writeFailed);
          }
          if (cancelled) return;
          sent = end;
          out.add(PrintProgress(sent: sent, total: total));
          if (sent < total) await Future<void>.delayed(chunkDelay);
        }
        if (!cancelled) out.add(const PrintCompleted());
      } on Object catch (e, st) {
        if (!cancelled) out.addError(e, st);
      } finally {
        // Sans attendre : le futur d'annulation d'un flux broadcast vit hors
        // de la zone appelante.
        unawaited(sub?.cancel());
        if (!cancelled) unawaited(out.close());
      }
    }

    out = StreamController<PrintEvent>(
      onListen: () {
        sub = connection.notifications.listen((n) {
          switch (CatPrinterProtocol.flowSignal(n)) {
            case FlowSignal.pause:
              resumed ??= Completer<void>();
            case FlowSignal.resume:
              wake();
            case null:
              break;
          }
        });
        unawaited(
          connection.disconnected.then((_) {
            lost = true;
            wake(const PrinterFailure(PrinterFailureReason.disconnected));
          }),
        );
        unawaited(send());
      },
      onCancel: () {
        cancelled = true;
        wake();
      },
    );
    return out.stream;
  }
}
