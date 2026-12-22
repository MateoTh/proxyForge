import 'dart:convert';

import '../../domain/color_correction.dart';
import '../../domain/models/print_plan.dart';
import '../../domain/models/print_settings.dart';
import '../../domain/ports/pdf_writer.dart';
import 'jpeg_flattener.dart';
import 'pdf_file.dart';

/// Cœur de l'écrivain PDF maison (FT-011), sans `dart:io` (EN-005 AC-4) :
/// partagé par [NativePdfWriter] (fichier, isolates, 4 en vol) et
/// `WebPdfWriter` (mémoire, fil principal, 1 en vol). Un objet image JPEG par
/// triplet (chemin, part de fond perdu, correction), traités par paquets de
/// [concurrency] et numérotés dans l'ordre des clés : la sortie ne dépend pas
/// de [concurrency]. Repère du plan en mm (origine haut-gauche) → points PDF
/// (origine bas-gauche). Rend le nombre de pages.
Future<int> writePdfDocument({
  required PrintPlan plan,
  required void Function(List<int> bytes) add,
  required FlattenFn flatten,
  int concurrency = 4,
  int quality = 92,
  PdfProgressCallback? onProgress,
}) => _PdfDocument(
  quality: quality,
  concurrency: concurrency,
  flatten: flatten,
).write(PdfFile(add)..header(), plan, onProgress);

class _PdfDocument {
  const _PdfDocument({
    required this.quality,
    required this.concurrency,
    required this.flatten,
  });

  final int quality;
  final int concurrency;
  final FlattenFn flatten;

  static const double _k = 72 / 25.4;
  static const double _labelSize = 9;

  Future<int> write(
    PdfFile pdf,
    PrintPlan plan,
    PdfProgressCallback? onProgress,
  ) async {
    final catalogId = pdf.reserve();
    final pagesId = pdf.reserve();
    final fontId = pdf.reserve();

    final imageIds = await _writeImages(pdf, plan, onProgress);

    final pageIds = <int>[];
    for (final page in plan.pages) {
      final contentId = pdf.reserve();
      pdf.stream(
        contentId,
        '',
        latin1.encode(_content(plan.grid, page, imageIds)),
      );
      final pageId = pdf.reserve();
      pageIds.add(pageId);
      final used = {
        for (final s in page.slots)
          if (s.imagePath != null) imageIds[(s.imagePath!, s.bleed, s.color)]!,
      };
      final xobjects = [for (final id in used) '/Im$id $id 0 R'].join(' ');
      pdf.object(
        pageId,
        '<< /Type /Page /Parent $pagesId 0 R '
        '/MediaBox [0 0 ${_n(plan.grid.pageWidth * _k)} '
        '${_n(plan.grid.pageHeight * _k)}] '
        '/Resources << /XObject << $xobjects >> '
        '/Font << /F1 $fontId 0 R >> >> '
        '/Contents $contentId 0 R >>',
      );
    }

    pdf.object(
      fontId,
      '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica '
      '/Encoding /WinAnsiEncoding >>',
    );
    pdf.object(
      pagesId,
      '<< /Type /Pages /Kids [${[for (final id in pageIds) '$id 0 R'].join(' ')}] '
      '/Count ${pageIds.length} >>',
    );
    pdf.object(catalogId, '<< /Type /Catalog /Pages $pagesId 0 R >>');
    pdf.trailer(catalogId);
    return pageIds.length;
  }

  /// Convertit et écrit chaque image unique, fond perdu compris (FT-131) ;
  /// rend `(chemin, part de fond perdu, correction) → objet`.
  Future<Map<_ImageKey, int>> _writeImages(
    PdfFile pdf,
    PrintPlan plan,
    PdfProgressCallback? onProgress,
  ) async {
    final keys = <_ImageKey>[];
    for (final page in plan.pages) {
      for (final s in page.slots) {
        final path = s.imagePath;
        if (path == null) continue;
        final key = (path, s.bleed, s.color);
        if (!keys.contains(key)) keys.add(key);
      }
    }
    final ids = <_ImageKey, int>{};
    var done = 0;
    for (var i = 0; i < keys.length; i += concurrency) {
      final chunk = keys.sublist(i, (i + concurrency).clamp(0, keys.length));
      final flats = await Future.wait([
        for (final (path, bleed, color) in chunk)
          flatten(path, bleed, quality: quality, color: color),
      ]);
      for (var j = 0; j < chunk.length; j++) {
        final flat = flats[j];
        final id = pdf.reserve();
        ids[chunk[j]] = id;
        pdf.stream(
          id,
          '/Type /XObject /Subtype /Image /Width ${flat.width} '
          '/Height ${flat.height} /ColorSpace /DeviceRGB '
          '/BitsPerComponent 8 /Filter /DCTDecode',
          flat.bytes,
        );
        done++;
        onProgress?.call(done, keys.length);
      }
    }
    return ids;
  }

  String _content(PageGrid g, PrintPage page, Map<_ImageKey, int> ids) {
    final h = g.pageHeight;
    final b = StringBuffer();
    for (final s in page.slots) {
      final path = s.imagePath;
      if (path == null) continue;
      // FT-131 : l'image aplatie porte son fond perdu (prolongement de la
      // carte) ; elle couvre toute la tuile, sans aplat de couleur dessous.
      final id = ids[(path, s.bleed, s.color)]!;
      final t = s.tile;
      final w = _n(t.width * _k);
      final hgt = _n(t.height * _k);
      // FT-056 : un dos tête en bas est posé dans le même rectangle, ancré
      // au coin opposé avec des axes inversés (rotation de 180° dans sa case).
      final cm = s.upsideDown
          ? '-$w 0 0 -$hgt ${_n(t.right * _k)} ${_n((h - t.y) * _k)} cm'
          : '$w 0 0 $hgt ${_n(t.x * _k)} ${_n((h - t.bottom) * _k)} cm';
      b.writeln('q');
      // FT-137 (M4) : fond perdu coupé au milieu d'un écart trop petit.
      if (s.clip case final c?) {
        b.writeln(
          '${_n(c.x * _k)} ${_n((h - c.bottom) * _k)} '
          '${_n(c.width * _k)} ${_n(c.height * _k)} re W n',
        );
      }
      b
        ..writeln(cm)
        ..writeln('/Im$id Do')
        ..writeln('Q');
    }
    if (page.cutMarks.isNotEmpty) {
      _stroke(b, page.cutMarks, h, gray: 0, width: 0.25);
    }
    // FT-013 / FT-052 / FT-059 / FT-132 : traits aux cartes, droits puis arcs.
    if (page.cornerMarks.isNotEmpty) {
      _cornerLayers(page.cornerStyle, (gray, width, offset) {
        _stroke(
          b,
          page.cornerMarks,
          h,
          gray: gray,
          width: width,
          offsetPt: offset,
        );
      });
    }
    if (page.cornerArcs.isNotEmpty) {
      // FT-059 : même liseré et même décalage que les traits droits, pris
      // sur le rayon — l'arc suit le coin arrondi de la carte.
      _cornerLayers(page.cornerStyle, (gray, width, offset) {
        _arcs(
          b,
          page.cornerArcs,
          h,
          gray: gray,
          width: width,
          offsetPt: offset,
        );
      });
    }
    final label = page.label;
    if (label != null) {
      // Centré sous la première colonne (aucun trait vertical n'y passe),
      // à mi-hauteur de la marge basse.
      final first = g.card(0, 0);
      final centerPt = (first.x + first.width / 2) * _k;
      final widthPt = _labelSize * 0.52 * label.length;
      final baselinePt = (g.originY + g.bleed) / 2 * _k - _labelSize * 0.35;
      b
        ..writeln('BT')
        ..writeln('/F1 ${_n(_labelSize)} Tf')
        ..writeln('${_n(centerPt - widthPt / 2)} ${_n(baselinePt)} Td')
        ..writeln('(${_escape(label)}) Tj')
        ..writeln('ET');
    }
    // FT-066 : chaque pastille dans son espace, sans correction — les CMJN
    // purs n'engagent qu'une encre. Isolées dans q … Q : les textes qui
    // suivent restent noirs.
    if (page.swatches.isNotEmpty) b.writeln('q');
    for (final sw in page.swatches) {
      final v = sw.values.map((c) => c.toStringAsFixed(3)).join(' ');
      final op = switch (sw.space) {
        SwatchSpace.gray => 'g',
        SwatchSpace.cmyk => 'k',
        SwatchSpace.rgb => 'rg',
      };
      b
        ..writeln('$v $op')
        ..writeln(_rect(sw.rect, h))
        ..writeln('f');
    }
    if (page.swatches.isNotEmpty) b.writeln('Q');
    // FT-081 : repères Silhouette, noir plein ; isolés dans q … Q comme les
    // pastilles, pour ne rien changer à ce qui suit.
    if (page.registrationFills.isNotEmpty) {
      b
        ..writeln('q')
        ..writeln('0 g');
      for (final r in page.registrationFills) {
        b
          ..writeln(_rect(r, h))
          ..writeln('f');
      }
      b.writeln('Q');
    }
    for (final t in page.texts) {
      // FT-060 : même largeur approchée que l'étiquette « Verso ».
      final widthPt = t.size * 0.52 * t.text.length;
      final xPt = t.x * _k - (t.anchorEnd ? widthPt : 0);
      if (t.boxed) {
        // FT-068 : étiquette sur fond blanc, lisible sur la bordure noire.
        final pad = 0.6 * _k;
        final basePt = (h - t.y) * _k;
        b
          ..writeln('q')
          ..writeln('1 g')
          ..writeln(
            '${_n(xPt - pad)} ${_n(basePt - 0.25 * t.size - pad)} '
            '${_n(widthPt + 2 * pad)} ${_n(0.95 * t.size + 2 * pad)} re',
          )
          ..writeln('f')
          ..writeln('Q');
      }
      b
        ..writeln('BT')
        ..writeln('/F1 ${_n(t.size)} Tf')
        ..writeln('${_n(xPt)} ${_n((h - t.y) * _k)} Td')
        ..writeln('(${_winAnsi(t.text)}) Tj')
        ..writeln('ET');
    }
    return b.toString();
  }

  /// Couches d'un trait aux cartes (FT-132, Q2), liseré d'abord puis filet,
  /// chacune passée à [draw] (gris, épaisseur, décalage vers l'extérieur, en
  /// points). Filet d'épaisseur w ; « Noir » : liseré blanc, « Blanc » :
  /// liseré noir, de même épaisseur ; « Gris » : gris 50 % sans liseré.
  /// « Dehors » (FT-052) : filet contre le bord fini, côté chute, liseré
  /// au-delà — rien sur la carte ; « Dedans » : le miroir, sur la carte ;
  /// « Les deux » : filet centré sur le bord, liseré des deux côtés.
  static void _cornerLayers(
    CornerMarkStyle style,
    void Function(num gray, double width, double offsetPt) draw,
  ) {
    final w = style.widthMm * _k;
    final side = switch (style.placement) {
      CardMarkPlacement.outside => 1,
      CardMarkPlacement.inside => -1,
      CardMarkPlacement.both => 0,
    };
    final (num core, num? halo) = switch (style.color) {
      CardMarkColor.black => (0, 1),
      CardMarkColor.white => (1, 0),
      CardMarkColor.gray => (0.5, null),
    };
    if (halo != null) draw(halo, side == 0 ? 3 * w : 2 * w, side * w);
    draw(core, w, side * w / 2);
  }

  /// [offsetPt] décale le tracé le long de `CutSegment.outward` (en points,
  /// donc indépendant du fond perdu) ; sans normale, le trait reste centré.
  void _stroke(
    StringBuffer b,
    List<CutSegment> segments,
    double h, {
    required num gray,
    required double width,
    double offsetPt = 0,
  }) {
    b
      ..writeln('${_gray(gray)} G')
      ..writeln('${_n(width)} w');
    for (final seg in segments) {
      final n = seg.outward;
      final dx = n == null ? 0.0 : n.x * offsetPt;
      // Le repère PDF a son y vers le haut : la normale, exprimée dans le
      // repère du plan (y vers le bas), s'y inverse.
      final dy = n == null ? 0.0 : -n.y * offsetPt;
      if (seg.dashed) b.writeln('[3 2] 0 d');
      b
        ..writeln(
          '${_n(seg.from.x * _k + dx)} ${_n((h - seg.from.y) * _k + dy)} m',
        )
        ..writeln('${_n(seg.to.x * _k + dx)} ${_n((h - seg.to.y) * _k + dy)} l')
        ..writeln('S');
      if (seg.dashed) b.writeln('[] 0 d');
    }
  }

  /// Quart de cercle par une Bézier cubique (écart au cercle < 0,03 %), du
  /// bord vertical au bord horizontal du coin ; [offsetPt] agrandit le rayon.
  void _arcs(
    StringBuffer b,
    List<CornerArc> arcs,
    double h, {
    required num gray,
    required double width,
    required double offsetPt,
  }) {
    const kappa = 0.5523;
    b
      ..writeln('${_gray(gray)} G')
      ..writeln('${_n(width)} w');
    for (final a in arcs) {
      final r = a.radius * _k + offsetPt;
      final cx = a.center.x * _k;
      final cy = (h - a.center.y) * _k;
      final sx = a.corner.sx;
      // y du plan vers le bas, y du PDF vers le haut.
      final sy = -a.corner.sy;
      b
        ..writeln('${_n(cx + sx * r)} ${_n(cy)} m')
        ..writeln(
          '${_n(cx + sx * r)} ${_n(cy + sy * kappa * r)} '
          '${_n(cx + sx * kappa * r)} ${_n(cy + sy * r)} '
          '${_n(cx)} ${_n(cy + sy * r)} c',
        )
        ..writeln('S');
    }
  }

  String _rect(RectMm r, double pageHeight) =>
      '${_n(r.x * _k)} ${_n((pageHeight - r.bottom) * _k)} '
      '${_n(r.width * _k)} ${_n(r.height * _k)} re';

  static String _n(double v) => v.toStringAsFixed(3);

  /// Niveau de gris : « 0 », « 1 » comme avant FT-132, « 0.5 » pour le gris.
  static String _gray(num g) => g == g.roundToDouble() ? '${g.toInt()}' : '$g';

  static String _escape(String s) =>
      s.replaceAll(r'\', r'\\').replaceAll('(', r'\(').replaceAll(')', r'\)');

  /// Codes WinAnsi (cp1252) hors Latin-1, en échappement octal : la police est
  /// déclarée `/WinAnsiEncoding` et le flux s'écrit en Latin-1.
  static const Map<int, String> _cp1252 = {
    0x20AC: r'\200',
    0x2026: r'\205',
    0x2018: r'\221',
    0x2019: r'\222',
    0x201C: r'\223',
    0x201D: r'\224',
    0x2022: r'\225',
    0x2013: r'\226',
    0x2014: r'\227',
  };

  /// Chaîne PDF en WinAnsi (FT-060) : Latin-1 tel quel, extensions cp1252 en
  /// octal, tout autre caractère → `?` (jamais d'exception d'encodage).
  static String _winAnsi(String s) {
    final b = StringBuffer();
    for (final rune in s.runes) {
      switch (rune) {
        case 0x5C:
          b.write(r'\\');
        case 0x28:
          b.write(r'\(');
        case 0x29:
          b.write(r'\)');
        case < 0x80 || (>= 0xA0 && <= 0xFF):
          b.writeCharCode(rune);
        default:
          b.write(_cp1252[rune] ?? '?');
      }
    }
    return b.toString();
  }
}

typedef _ImageKey = (String, double, ColorCorrection);
