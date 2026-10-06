import 'dart:typed_data';

/// Étire la luminance du 1er au 99e centile ([clip]) vers 0–255 avant le
/// tramage (EN-003 AC-4) : une illustration terne ou sombre garde du
/// détail sur le papier thermique. Image uniforme rendue telle quelle.
Uint8List autoLevels(Uint8List luma, {double clip = 0.01}) {
  if (luma.isEmpty) return Uint8List(0);
  final histogram = List<int>.filled(256, 0);
  for (final v in luma) {
    histogram[v]++;
  }
  final cut = (luma.length * clip).floor();
  int level(Iterable<int> order) {
    var seen = 0;
    for (final v in order) {
      seen += histogram[v];
      if (seen > cut) return v;
    }
    return order.last;
  }

  final lo = level([for (var v = 0; v < 256; v++) v]);
  final hi = level([for (var v = 255; v >= 0; v--) v]);
  if (hi <= lo) return Uint8List.fromList(luma);
  final span = hi - lo;
  return Uint8List.fromList([
    for (final v in luma) ((v - lo) * 255 / span).round().clamp(0, 255),
  ]);
}
