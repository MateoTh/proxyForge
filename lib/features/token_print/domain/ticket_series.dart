import 'models/mono_bitmap.dart';

/// Espace entre deux tickets d'une série, en points (3 mm).
const int seriesGap = 24;

/// Plusieurs tickets en une seule bande (EN-003 AC-5) : [seriesGap] points
/// entre deux, un pointillé de 2 points au milieu pour couper. Un seul
/// ticket est rendu tel quel.
MonoBitmap stackTickets(List<MonoBitmap> tickets) {
  if (tickets.isEmpty) throw ArgumentError.value(tickets, 'tickets', 'empty');
  final width = tickets.first.width;
  if (tickets.any((t) => t.width != width)) {
    throw ArgumentError.value(tickets, 'tickets', 'widths differ');
  }
  if (tickets.length == 1) return tickets.single;
  final height =
      tickets.fold(0, (h, t) => h + t.height) +
      (tickets.length - 1) * seriesGap;
  final strip = MonoBitmap(width, height);
  var y = 0;
  for (var i = 0; i < tickets.length; i++) {
    final t = tickets[i];
    strip.pixels.setRange(y * width, (y + t.height) * width, t.pixels);
    y += t.height;
    if (i == tickets.length - 1) break;
    for (final row in [y + seriesGap ~/ 2 - 1, y + seriesGap ~/ 2]) {
      for (var x = 0; x < width; x++) {
        if ((x ~/ 8).isEven) strip.set(x, row, true);
      }
    }
    y += seriesGap;
  }
  return strip;
}
