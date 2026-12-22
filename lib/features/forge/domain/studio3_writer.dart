import 'dart:math' as math;
import 'dart:typed_data';

import 'file_name_slug.dart';
import 'game/card_format.dart';
import 'models/custom_layout.dart';
import 'models/print_plan.dart';
import 'models/print_settings.dart';
import 'print_planner.dart';

/// Gabarit `a4-standard-v5.studio3` de Silhouette Card Maker (licence MIT,
/// `assets/licenses/silhouette-card-maker-MIT.txt`), embarqué tel quel
/// (FT-137, Q9).
const String studio3TemplateAsset = 'assets/silhouette/a4-standard-v5.studio3';

/// Type MIME du fichier de coupe : Silhouette Studio n'en déclare pas.
const String studio3MimeType = 'application/octet-stream';

/// M7 : le fichier de coupe n'existe que pour une copie de Silhouette faite
/// pour l'A4 (paysage, celle du gabarit), avec des cartes de 63 × 88 mm.
bool exportsCutFile(
  CustomLayout layout, {
  CardFormat format = CardFormat.magic,
}) =>
    layout.kind == CutLayout.silhouette &&
    layout.paper == PaperSize.a4 &&
    layout.orientation == PageOrientation.landscape &&
    format.widthMm == 63 &&
    format.heightMm == 88;

/// Les traits de coupe des emplacements utilisables, sur la feuille paysage
/// (mm, origine en haut à gauche). Q11 : sans le décalage, qui ne cale que
/// l'impression.
List<RectMm> cutFileCards(
  CustomLayout layout, {
  CardFormat format = CardFormat.magic,
}) {
  final g = PrintPlanner.customGrid(
    layout,
    Bleed.none,
    format: format,
    withOffset: false,
  );
  return [for (final (c, r) in g.positions) g.card(c, r)];
}

/// Nom proposé à l'enregistrement : `<nom de la disposition>.studio3`.
String cutFileName(CustomLayout layout) {
  final name = slug(layout.name);
  return '${name.isEmpty ? 'disposition' : name}.studio3';
}

/// Gabarit `.studio3` illisible (structure inattendue). Message technique,
/// jamais affiché : l'interface dit H5.
class Studio3FormatException implements Exception {
  const Studio3FormatException(this.message);

  final String message;

  @override
  String toString() => 'Studio3FormatException: $message';
}

/// Écrit un fichier de coupe Silhouette Studio en partant d'un gabarit qui
/// porte déjà les repères et des formes de carte (FT-137 L3). Méthode prouvée
/// à l'ouverture dans Silhouette Studio (coffre, `notes/format-studio3.md`,
/// essais 1 à 3) :
///
/// - section 0 : les fiches de formes (1 233 octets) sont déplacées
///   (contour, translation de la matrice, centre ; les poignées des courbes
///   sont relatives), retirées ou copiées (identifiant et numéro de série
///   neufs) ; les tailles des blocs englobants et le compteur du calque
///   (formes + 1) suivent ;
/// - sections 5 et 6 : la coupe GPGL (masque XOR `0xA9`, 1/20 mm, couples
///   (y, x)) est réécrite, le tracé de la forme en haut à gauche reporté sur
///   chaque carte ; préambule (recherche des repères) et fin inchangés ;
/// - section 4 : taille de la section 5 ; en-tête : tailles des sections.
///
/// L'aperçu (section 2) reste celui du gabarit.
class Studio3Writer {
  Studio3Writer({math.Random? random})
    : _random = random ?? math.Random.secure();

  final math.Random _random;

  static const int _header = 1024;
  static const int _sizesFrom = 0x10;
  static const int _sizesTo = 0x3e8;
  static const int _record = 1233;
  static const int _mask = 0xA9;
  static const int _separator = 3;
  static const int _serialStep = 0x13;
  static const List<int> _marker = [1, 0xd0, 4, 0, 0, 0, 1];
  static final List<int> _name = [7, 0, 0, 0, ...'Polygon'.codeUnits];

  /// [cards] : un rectangle par carte, de la taille des formes du gabarit.
  Uint8List write(Uint8List template, List<RectMm> cards) {
    if (cards.isEmpty) {
      throw ArgumentError.value(cards, 'cards', 'no card');
    }
    final sections = _sections(template);
    final s0 = sections[0];
    final records = _records(s0);
    final shapes = [
      for (final r in records)
        _shape(Uint8List.sublistView(s0, r, r + _record)),
    ];
    final model = shapes.indexed
        .reduce((a, b) => a.$2.left + a.$2.top <= b.$2.left + b.$2.top ? a : b)
        .$1;
    final mx = shapes[model].left;
    final my = shapes[model].top;
    for (final c in cards) {
      if ((c.width - shapes[model].width).abs() > 0.01 ||
          (c.height - shapes[model].height).abs() > 0.01) {
        throw ArgumentError.value(
          c,
          'cards',
          'size differs from the template shapes',
        );
      }
    }

    // Section 0.
    final first = records.first;
    final lastEnd = records.last + _record;
    final enclosing = _enclosing(s0, first, lastEnd);
    final layer = ByteData.sublistView(s0);
    if (layer.getInt32(enclosing.last + 5, Endian.little) !=
        records.length + 1) {
      throw const Studio3FormatException('layer counter not found');
    }
    var serial = shapes.map((s) => s.serial).reduce(math.max);
    // Chaque carte reprend la fiche libre la plus proche : les fiches gardées
    // bougent peu et restent dans l'ordre du gabarit (essais 1 et 2) ; les
    // cartes en trop prennent une copie de la fiche en haut à gauche, à la
    // fin (essai 3).
    final assigned = <int, RectMm>{};
    final extra = <RectMm>[];
    for (final card in cards) {
      int? best;
      var distance = double.infinity;
      for (final (k, shape) in shapes.indexed) {
        if (assigned.containsKey(k)) continue;
        final d = (shape.left - card.x).abs() + (shape.top - card.y).abs();
        if (d < distance) {
          distance = d;
          best = k;
        }
      }
      if (best == null) {
        extra.add(card);
      } else {
        assigned[best] = card;
      }
    }
    final body = BytesBuilder(copy: false);
    Uint8List moved(int from, RectMm card) {
      final record = Uint8List.fromList(
        s0.sublist(records[from], records[from] + _record),
      );
      final shape = shapes[from];
      _move(record, shape, card.x - shape.left, card.y - shape.top);
      return record;
    }

    for (var k = 0; k < records.length; k++) {
      if (assigned[k] case final card?) body.add(moved(k, card));
    }
    for (final card in extra) {
      final record = moved(model, card);
      serial += _serialStep;
      _renew(record, shapes[model], serial);
      body.add(record);
    }
    final delta = (cards.length - records.length) * _record;
    final head = Uint8List.fromList(s0.sublist(0, first));
    final h = ByteData.sublistView(head);
    for (final o in enclosing) {
      h.setUint32(
        o + 1,
        h.getUint32(o + 1, Endian.little) + delta,
        Endian.little,
      );
    }
    h.setInt32(enclosing.last + 5, cards.length + 1, Endian.little);
    sections[0] = Uint8List.fromList([
      ...head,
      ...body.takeBytes(),
      ...s0.sublist(lastEnd),
    ]);

    // Sections 5 et 6 : la coupe.
    if (sections.length < 7) {
      throw const Studio3FormatException('cut sections missing');
    }
    for (final i in [5, 6]) {
      sections[i] = _cut(sections[i], cards, mx, my);
    }
    final s4 = ByteData.sublistView(sections[4]);
    if (sections[4].length < 4 ||
        s4.getUint32(0, Endian.little) != _sizeOf(template, 5)) {
      throw const Studio3FormatException('unexpected section 4');
    }
    final s4Copy = Uint8List.fromList(sections[4]);
    ByteData.sublistView(s4Copy)
        .setUint32(0, sections[5].length, Endian.little);
    sections[4] = s4Copy;

    // En-tête.
    final out = Uint8List.fromList(template.sublist(0, _header));
    final o = ByteData.sublistView(out);
    for (final (i, s) in sections.indexed) {
      o.setUint64(_sizesFrom + 8 * i, s.length, Endian.little);
    }
    return Uint8List.fromList([...out, for (final s in sections) ...s]);
  }

  static List<int> _sizes(Uint8List b) {
    if (b.length < _header) {
      throw const Studio3FormatException('header too short');
    }
    final d = ByteData.sublistView(b);
    final sizes = [
      for (var o = _sizesFrom; o < _sizesTo; o += 8)
        d.getUint64(o, Endian.little),
    ];
    while (sizes.isNotEmpty && sizes.last == 0) {
      sizes.removeLast();
    }
    return sizes;
  }

  static int _sizeOf(Uint8List b, int section) => _sizes(b)[section];

  static List<Uint8List> _sections(Uint8List b) {
    final sizes = _sizes(b);
    if (sizes.length < 7 ||
        sizes.fold(0, (a, s) => a + s) + _header != b.length) {
      throw const Studio3FormatException('inconsistent section sizes');
    }
    final out = <Uint8List>[];
    var o = _header;
    for (final s in sizes) {
      out.add(Uint8List.sublistView(b, o, o + s));
      o += s;
    }
    return out;
  }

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

  /// Débuts des fiches, qui doivent se suivre.
  static List<int> _records(Uint8List s0) {
    final out = <int>[];
    var i = 0;
    while ((i = _find(s0, _marker, i, s0.length)) >= 0) {
      final end = i + _record;
      if (end <= s0.length && _find(s0, _name, i, end) >= 0) out.add(i);
      i++;
    }
    if (out.isEmpty) {
      throw const Studio3FormatException('no shape in the template');
    }
    for (var k = 1; k < out.length; k++) {
      if (out[k] != out[k - 1] + _record) {
        throw const Studio3FormatException('shapes not contiguous');
      }
    }
    return out;
  }

  /// Blocs `0x01` + taille u32 qui contiennent toutes les fiches, du plus
  /// large au plus profond (le calque, qui porte le compteur).
  static List<int> _enclosing(Uint8List s0, int first, int lastEnd) {
    final d = ByteData.sublistView(s0);
    final out = <int>[];
    for (var o = 13; o < first; o++) {
      if (s0[o] != 1 || o + 5 > s0.length) continue;
      final size = d.getUint32(o + 1, Endian.little);
      final end = o + 1 + size;
      if (end >= lastEnd && end <= s0.length && size > _record) out.add(o);
    }
    if (out.isEmpty) {
      throw const Studio3FormatException('layer not found');
    }
    return out;
  }

  static _Shape _shape(Uint8List record) {
    final d = ByteData.sublistView(record);
    final e = _find(record, _name, 0, record.length);
    for (var back = 20; back < 400 && e - back >= 65; back++) {
      final s = e - back;
      if (record[s] != 1) continue;
      final size = d.getUint32(s + 1, Endian.little);
      final parsed = _path(d, s + 5);
      if (parsed == null) continue;
      final (end, points) = parsed;
      if (end != s + 1 + size || points.length < 4) continue;
      if (record[e - 22] != 1 || d.getUint32(e + 15, Endian.little) != 32) {
        throw const Studio3FormatException('unexpected shape record');
      }
      final xs = [for (final p in points) d.getFloat32(p, Endian.little)];
      final ys = [for (final p in points) d.getFloat32(p + 4, Endian.little)];
      return _Shape(
        matrix: s - 65,
        points: points,
        left: xs.reduce(math.min),
        top: ys.reduce(math.min),
        width: xs.reduce(math.max) - xs.reduce(math.min),
        height: ys.reduce(math.max) - ys.reduce(math.min),
        name: e,
        serial: d.getUint64(e - 21, Endian.little),
      );
    }
    throw const Studio3FormatException('unreadable outline');
  }

  /// Contour local : (fin, positions des points x, y en f32).
  static (int, List<int>)? _path(ByteData d, int o) {
    try {
      final last = d.getInt32(o, Endian.little);
      if (last < 0 || last > 64) return null;
      o += 4;
      final points = <int>[];
      for (var i = 0; i <= last; i++) {
        final size = d.getUint32(o, Endian.little);
        final count = d.getInt32(o + 5, Endian.little);
        if (count < 0 || count > 4096) return null;
        var q = o + 9;
        for (var k = 0; k <= count; k++) {
          points.add(q);
          q += 8;
          for (var h = 0; h < 2; h++) {
            final flag = d.getUint8(q);
            q += flag == 1 ? 9 : 1;
          }
        }
        if (q != o + size) return null;
        o = q;
      }
      return (o, points);
    } on RangeError {
      return null;
    }
  }

  static void _move(Uint8List record, _Shape shape, double dx, double dy) {
    final d = ByteData.sublistView(record);
    void add(int at, double v) =>
        d.setFloat32(at, d.getFloat32(at, Endian.little) + v, Endian.little);
    final t = shape.matrix;
    add(t + 8, dx);
    add(t + 20, dy);
    add(t + 36, dx);
    add(t + 40, dy);
    for (final p in shape.points) {
      add(p, dx);
      add(p + 4, dy);
    }
  }

  void _renew(Uint8List record, _Shape shape, int serial) {
    final e = shape.name;
    ByteData.sublistView(record).setUint64(e - 21, serial, Endian.little);
    const hex = '0123456789abcdef';
    for (var i = 0; i < 32; i++) {
      record[e + 19 + i] = hex.codeUnitAt(_random.nextInt(16));
    }
  }

  static Uint8List _cut(
    Uint8List section,
    List<RectMm> cards,
    double mx,
    double my,
  ) {
    final commands = String.fromCharCodes([for (final b in section) b ^ _mask])
        .split(String.fromCharCode(_separator));
    bool drawing(String c) => c.startsWith('BZ') || c.startsWith('E');
    final starts = [
      for (final (i, c) in commands.indexed)
        if (c.startsWith('BZ0,')) i,
    ];
    if (starts.isEmpty) {
      throw const Studio3FormatException('cut without path');
    }
    List<int> values(String c) =>
        c.substring(2).split(',').map(int.parse).toList();
    final i0 = starts.reduce((a, b) {
      final va = values(commands[a]);
      final vb = values(commands[b]);
      return va[1] + va[2] <= vb[1] + vb[2] ? a : b;
    });
    var j = i0 + 1;
    while (j < commands.length &&
        (commands[j].startsWith('BZ1,') || commands[j].startsWith('E'))) {
      j++;
    }
    final model = commands.sublist(i0, j);
    final last = commands.lastIndexWhere(drawing);
    final out = <String>[...commands.sublist(0, starts.first)];
    for (final card in cards) {
      final oy = ((card.y - my) * 20).round();
      final ox = ((card.x - mx) * 20).round();
      for (final c in model) {
        if (!c.startsWith('BZ')) {
          out.add(c);
          continue;
        }
        final v = values(c);
        out.add(
          'BZ${[v[0], for (var n = 0; n < 8; n++) v[n + 1] + (n.isEven ? oy : ox), ...v.skip(9)].join(',')}',
        );
      }
    }
    out.addAll(commands.sublist(last + 1));
    final text = out.join(String.fromCharCode(_separator));
    return Uint8List.fromList([for (final u in text.codeUnits) u ^ _mask]);
  }
}

class _Shape {
  const _Shape({
    required this.matrix,
    required this.points,
    required this.left,
    required this.top,
    required this.width,
    required this.height,
    required this.name,
    required this.serial,
  });

  /// Début de la matrice 3 × 3 (puis centre et demi-tailles), en f32.
  final int matrix;

  /// Positions des points du contour (x, puis y), en f32.
  final List<int> points;
  final double left;
  final double top;
  final double width;
  final double height;

  /// Position du nom « Polygon » : série à −21, identifiant à +19.
  final int name;
  final int serial;
}
