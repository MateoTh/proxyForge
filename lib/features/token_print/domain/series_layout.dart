import 'cat_printer_protocol.dart';
import 'ticket_series.dart';

/// Position des tickets dans une bande encodée (FT-072) : quel ticket est
/// en cours d'envoi après n octets — pour la progression « jeton k / n » et
/// la reprise après un échec.
class SeriesLayout {
  SeriesLayout(this.count, {this.ticketRows = 536}) {
    if (count < 1) throw ArgumentError.value(count, 'count', 'empty series');
  }

  final int count;
  final int ticketRows;

  /// Fin (exclue) des lignes du ticket [i].
  int rowEnd(int i) => (i + 1) * ticketRows + i * seriesGap;

  int get totalRows => rowEnd(count - 1);

  /// Ticket dont les lignes sont en cours d'envoi ; l'espace entre deux
  /// tickets appartient au suivant.
  int ticketAt(int sentBytes) {
    final rows =
        (sentBytes - CatPrinterProtocol.headerLength) ~/
        CatPrinterProtocol.rowFrameLength;
    for (var i = 0; i < count; i++) {
      if (rows < rowEnd(i)) return i;
    }
    return count - 1;
  }
}
