import 'dart:async';

import 'cat_printer_protocol.dart';
import 'models/print_event.dart';
import 'ports/printer_link.dart';

/// Envoi d'un ticket encodé, paquet par paquet (EN-002 AC-6) : pause
/// respectée, progression, connexion toujours fermée. Cadence
/// **provisoire**, à régler sur l'appareil.
class ThermalPrintJob {
  const ThermalPrintJob({
    this.chunkDelay = defaultChunkDelay,
    this.pauseTimeout = const Duration(seconds: 15),
  });

  static const Duration defaultChunkDelay = Duration(milliseconds: 20);

  final Duration chunkDelay;
  final Duration pauseTimeout;

  Stream<PrintEvent> run(List<int> bytes, PrinterConnection connection) async* {
    var lost = false;
    Completer<void>? resumed;
    void wake([Object? error]) {
      final c = resumed;
      resumed = null;
      if (c == null || c.isCompleted) return;
      error == null ? c.complete() : c.completeError(error);
    }

    final sub = connection.notifications.listen((n) {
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
    try {
      final total = bytes.length;
      final step = connection.maxChunk < 1 ? 1 : connection.maxChunk;
      for (var sent = 0; sent < total;) {
        final pending = resumed;
        if (pending != null) {
          await pending.future.timeout(
            pauseTimeout,
            onTimeout: () =>
                throw const PrinterFailure(PrinterFailureReason.stalled),
          );
        }
        if (lost) throw const PrinterFailure(PrinterFailureReason.disconnected);
        final end = sent + step < total ? sent + step : total;
        try {
          await connection.write(bytes.sublist(sent, end));
        } on PrinterFailure {
          rethrow;
        } catch (_) {
          throw const PrinterFailure(PrinterFailureReason.writeFailed);
        }
        sent = end;
        yield PrintProgress(sent: sent, total: total);
        if (sent < total) await Future<void>.delayed(chunkDelay);
      }
      yield const PrintCompleted();
    } finally {
      // Sans attendre : le futur d'annulation d'un flux broadcast vit hors
      // de la zone appelante.
      unawaited(sub.cancel());
      await connection.close();
    }
  }
}
