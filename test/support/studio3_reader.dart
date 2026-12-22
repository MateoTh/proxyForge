// FT-137 L3 (AC-23) : lecteur `.studio3` des tests, portage des outils
// d'essai du coffre (`notes/essais-studio3/p.py` pour les formes, `g.py`
// pour la coupe). Indépendant de l'écrivain : il relit ce que l'écrivain a
// produit.
import 'dart:typed_data';

/// Une forme de la section 0 : son contour sur la page (mm), sa matrice, son
/// centre, son numéro de série et son identifiant.
class Studio3Shape {
  const Studio3Shape({
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
    required this.tx,
    required this.ty,
    required this.cx,
    required this.cy,
    required this.serial,
    required this.id,
    required this.points,
  });

  final double left;
  final double top;
  final double right;
  final double bottom;
  final double tx;
  final double ty;
  final double cx;
  final double cy;
  final int serial;
  final String id;
  final int points;

  double get width => right - left;
  double get height => bottom - top;
}

/// Une forme de la coupe GPGL, en 1/20 mm : premier axe = y de la page,
/// second axe = x (couples (y, x) de `g.py`).
class GpglShape {
  const GpglShape(this.minY, this.minX, this.maxY, this.maxX, this.commands);

  final int minY;
  final int minX;
  final int maxY;
  final int maxX;
  final int commands;
}

class Studio3File {
  Studio3File._(this.bytes, this.sectionSizes, this.sections);

  factory Studio3File.parse(Uint8List bytes) {
    final d = ByteData.sublistView(bytes);
    final sizes = <int>[];
    for (var o = 0x10; o < 0x3e8; o += 8) {
      sizes.add(d.getUint64(o, Endian.little));
    }
    while (sizes.isNotEmpty && sizes.last == 0) {
      sizes.removeLast();
    }
    final sections = <Uint8List>[];
    var o = 1024;
    for (final s in sizes) {
      sections.add(Uint8List.sublistView(bytes, o, o + s));
      o += s;
    }
    return Studio3File._(bytes, sizes, sections);
  }

  final Uint8List bytes;
  final List<int> sectionSizes;
  final List<Uint8List> sections;

  int get sectionsTotal => sectionSizes.fold(0, (a, b) => a + b);

  static const _record = 1233;
  static final _name = [7, 0, 0, 0, ...'Polygon'.codeUnits];
  static const _marker = [1, 0xd0, 4, 0, 0, 0, 1];

  static int _find(Uint8List b, List<int> pattern, int from, int to) {
    outer:
    for (var i = from; i + pattern.length <= to; i++) {
      for (var j = 0; j < pattern.length; j++) {
        if (b[i + j] != pattern[j]) continue outer;
      }
      return i;
    }
    return -1;
  }

  /// Débuts des fiches de formes dans la section 0.
  List<int> get recordOffsets {
    final s0 = sections[0];
    final out = <int>[];
    var i = 0;
    while (true) {
      i = _find(s0, _marker, i, s0.length);
      if (i < 0) break;
      final end = i + _record;
      if (end <= s0.length && _find(s0, _name, i, end) >= 0) out.add(i);
      i++;
    }
    return out;
  }

  List<Studio3Shape> get shapes => [for (final r in recordOffsets) _shape(r)];

  Studio3Shape _shape(int start) {
    final s0 = sections[0];
    final d = ByteData.sublistView(s0);
    final e = _find(s0, _name, start, start + _record);
    for (var back = 20; back < 400; back++) {
      final s = e - back;
      if (s0[s] != 1) continue;
      final size = d.getUint32(s + 1, Endian.little);
      final parsed = _path(d, s + 5);
      if (parsed == null) continue;
      final (end, xs, ys) = parsed;
      if (end != s + 1 + size || xs.length < 4) continue;
      final t = s - 65;
      double f(int off) => d.getFloat32(t + off, Endian.little);
      final idLength = d.getUint32(e + 15, Endian.little);
      return Studio3Shape(
        left: xs.reduce((a, b) => a < b ? a : b),
        right: xs.reduce((a, b) => a > b ? a : b),
        top: ys.reduce((a, b) => a < b ? a : b),
        bottom: ys.reduce((a, b) => a > b ? a : b),
        tx: f(8),
        ty: f(20),
        cx: f(36),
        cy: f(40),
        serial: d.getUint64(e - 21, Endian.little),
        id: String.fromCharCodes(s0, e + 19, e + 19 + idLength),
        points: xs.length,
      );
    }
    throw StateError('forme illisible à $start');
  }

  static (int, List<double>, List<double>)? _path(ByteData d, int o) {
    try {
      final last = d.getInt32(o, Endian.little);
      if (last < 0 || last > 64) return null;
      o += 4;
      final xs = <double>[];
      final ys = <double>[];
      for (var i = 0; i <= last; i++) {
        final size = d.getUint32(o, Endian.little);
        final lp = d.getInt32(o + 5, Endian.little);
        if (lp < 0 || lp > 4096) return null;
        var q = o + 9;
        for (var k = 0; k <= lp; k++) {
          xs.add(d.getFloat32(q, Endian.little));
          ys.add(d.getFloat32(q + 4, Endian.little));
          q += 8;
          for (var h = 0; h < 2; h++) {
            final flag = d.getUint8(q);
            q += 1;
            if (flag == 1) q += 8;
          }
        }
        if (q != o + size) return null;
        o = q;
      }
      return (o, xs, ys);
    } on RangeError {
      return null;
    }
  }

  /// Compteur du bloc du calque : l'entier i32 en tête du bloc le plus
  /// profond qui contient toutes les fiches (nombre de formes + 1).
  int get layerCounter {
    final s0 = sections[0];
    final d = ByteData.sublistView(s0);
    final r = recordOffsets;
    final lastEnd = r.last + _record;
    int? innermost;
    for (var o = 13; o < r.first; o++) {
      if (s0[o] != 1) continue;
      final size = d.getUint32(o + 1, Endian.little);
      final end = o + 1 + size;
      if (end >= lastEnd && end <= s0.length && size > _record) innermost = o;
    }
    return d.getInt32(innermost! + 5, Endian.little);
  }

  /// Commandes GPGL d'une section de coupe (5 ou 6), démasquées.
  List<String> commands(int section) =>
      String.fromCharCodes([for (final b in sections[section]) b ^ 0xA9])
          .split('\x03');

  /// Formes de la coupe : une par `BZ0` (ou `M`) suivie de tracés.
  List<GpglShape> cutShapes(int section) {
    final out = <GpglShape>[];
    var cur = (0, 0);
    List<(int, int)>? pts;
    var count = 0;
    void close() {
      if (pts != null && pts!.length > 1) {
        out.add(
          GpglShape(
            pts!.map((p) => p.$1).reduce((a, b) => a < b ? a : b),
            pts!.map((p) => p.$2).reduce((a, b) => a < b ? a : b),
            pts!.map((p) => p.$1).reduce((a, b) => a > b ? a : b),
            pts!.map((p) => p.$2).reduce((a, b) => a > b ? a : b),
            count,
          ),
        );
      }
      pts = null;
      count = 0;
    }

    for (final c in commands(section)) {
      if (c.startsWith('BZ')) {
        final v = c.substring(2).split(',').map(int.parse).toList();
        if (v[0] == 0) {
          close();
          pts = [(v[1], v[2])];
        }
        pts ??= [cur];
        pts!.add((v[7], v[8]));
        cur = (v[7], v[8]);
        count++;
      } else if (c.startsWith('E')) {
        final v = c.substring(1).split(',').map(int.parse).toList();
        cur = (cur.$1 + v[0], cur.$2 + v[1]);
        (pts ??= [cur]).add(cur);
        count++;
      } else if (c.startsWith('M')) {
        close();
        final v = c.substring(1).split(',').map(int.parse).toList();
        cur = (v[0], v[1]);
        pts = [cur];
      }
    }
    close();
    return out;
  }

  /// Taille de la section 5 inscrite en tête de la section 4.
  int get section4Head =>
      ByteData.sublistView(sections[4]).getUint32(0, Endian.little);
}
