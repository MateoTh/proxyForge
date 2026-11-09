import 'dart:convert';
import 'dart:io';

import '../../domain/color_correction.dart';
import '../../domain/models/pdf_result.dart';
import '../../domain/models/print_plan.dart';
import '../../domain/ports/pdf_writer.dart';
import 'jpeg_flattener.dart';
import 'pdf_file.dart';

/// Écrivain PDF maison (FT-011) : un objet image JPEG par couple (chemin,
/// couleur de fond perdu), conversions en isolates ([concurrency] en vol),
/// pages écrites en flux dans `<pdf>.part` puis renommées. Repère du plan en
/// mm (origine haut-gauche) → points PDF (origine bas-gauche).
class NativePdfWriter implements PdfWriter {
  const NativePdfWriter({
    this.quality = 92,
    this.concurrency = 4,
    this.flatten = flattenToJpeg,
  });

  final int quality;
  final int concurrency;
  final FlattenFn flatten;

  static const double _k = 72 / 25.4;
  static const double _labelSize = 9;

  @override
  Future<PdfResult> write({
    required String pdfPath,
    required PrintPlan plan,
    PdfProgressCallback? onProgress,
  }) async {
    final file = File(pdfPath);
    await file.parent.create(recursive: true);
    final part = File('$pdfPath.part');
    final sink = part.openWrite();
    var closed = false;
    try {
      final pdf = PdfFile(sink)..header();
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
            if (s.imagePath != null)
              imageIds[(s.imagePath!, s.bleedColor.rgb, s.color)]!,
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

      await sink.flush();
      await sink.close();
      closed = true;
      if (await file.exists()) await file.delete();
      await part.rename(pdfPath);
      return PdfResult(
        path: pdfPath,
        pageCount: pageIds.length,
        bytes: await file.length(),
        duplexPages: plan.duplexPageCount,
      );
    } catch (_) {
      if (!closed) await sink.close();
      if (await part.exists()) await part.delete();
      rethrow;
    }
  }

  /// Convertit et écrit chaque image unique ; rend
  /// `(chemin, rgb, correction) → objet`.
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
        final key = (path, s.bleedColor.rgb, s.color);
        if (!keys.contains(key)) keys.add(key);
      }
    }
    final ids = <_ImageKey, int>{};
    var done = 0;
    for (var i = 0; i < keys.length; i += concurrency) {
      final chunk = keys.sublist(i, (i + concurrency).clamp(0, keys.length));
      final flats = await Future.wait([
        for (final (path, rgb, color) in chunk)
          flatten(path, rgb, quality: quality, color: color),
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
      if (g.bleed > 0) {
        // FT-060 : le fond perdu suit la correction de son image.
        final rgb = s.color.applyRgbInt(s.bleedColor.rgb);
        b
          ..writeln(
            '${_c((rgb >> 16) & 0xFF)} ${_c((rgb >> 8) & 0xFF)} '
            '${_c(rgb & 0xFF)} rg',
          )
          ..writeln(_rect(s.tile, h))
          ..writeln('f');
      }
      final id = ids[(path, s.bleedColor.rgb, s.color)]!;
      final w = _n(s.card.width * _k);
      final hgt = _n(s.card.height * _k);
      // FT-056 : un dos tête en bas est posé dans le même rectangle, ancré
      // au coin opposé avec des axes inversés (rotation de 180° dans sa case).
      final cm = s.upsideDown
          ? '-$w 0 0 -$hgt ${_n(s.card.right * _k)} ${_n((h - s.card.y) * _k)} cm'
          : '$w 0 0 $hgt ${_n(s.card.x * _k)} ${_n((h - s.card.bottom) * _k)} cm';
      b
        ..writeln('q')
        ..writeln(cm)
        ..writeln('/Im$id Do')
        ..writeln('Q');
    }
    if (page.cutMarks.isNotEmpty) {
      _stroke(b, page.cutMarks, h, gray: 0, width: 0.25);
    }
    if (page.cornerMarks.isNotEmpty) {
      // FT-013 : halo blanc puis noir, lisibles sur un fond perdu noir.
      // FT-052 : les deux bandes sont poussées **hors** du format fini, leur
      // bord intérieur sur le bord de la carte. Il reste donc du blanc sur
      // [0,25 ; 0,5] pt et du noir sur [0 ; 0,25] : un seul filet visible,
      // le blanc sur une bordure sombre, le noir sur une bordure claire, et
      // jamais d'encre sur la carte.
      _stroke(b, page.cornerMarks, h, gray: 1, width: 0.5, offsetPt: 0.25);
      _stroke(b, page.cornerMarks, h, gray: 0, width: 0.25, offsetPt: 0.125);
    }
    if (page.cornerArcs.isNotEmpty) {
      // FT-059 : même halo et même décalage que les traits droits, pris sur
      // le rayon — l'arc tombe juste hors du coin arrondi de la carte.
      _arcs(b, page.cornerArcs, h, gray: 1, width: 0.5, offsetPt: 0.25);
      _arcs(b, page.cornerArcs, h, gray: 0, width: 0.25, offsetPt: 0.125);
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

  /// [offsetPt] décale le tracé le long de `CutSegment.outward` (en points,
  /// donc indépendant du fond perdu) ; sans normale, le trait reste centré.
  void _stroke(
    StringBuffer b,
    List<CutSegment> segments,
    double h, {
    required int gray,
    required double width,
    double offsetPt = 0,
  }) {
    b
      ..writeln('$gray G')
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
    required int gray,
    required double width,
    required double offsetPt,
  }) {
    const kappa = 0.5523;
    b
      ..writeln('$gray G')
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

  static String _c(int channel) => (channel / 255).toStringAsFixed(3);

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

typedef _ImageKey = (String, int, ColorCorrection);
