import 'dart:math' as math;

import '../../../../l10n/app_strings.dart';

import 'package:flutter/material.dart';

import '../../domain/models/print_plan.dart';
import '../../domain/models/print_settings.dart';
import '../../domain/print_planner.dart';
import '../../domain/silhouette_layout.dart';
import '../forge_keys.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_text.dart';
import 'card_format_scope.dart';
import 'layouts/layout_sheet.dart' show paintHatch;

/// Barre CMJN de la planche (`refs/maquette`, page 1, F) : douze carrés.
/// FT-091, liste B : des encres d'imprimeur, un support physique — les mêmes
/// dans les deux thèmes, donc pas des tokens.
const List<Color> sheetCmykColors = [
  Color(0xFF00A0DC),
  Color(0xFFE2007A),
  Color(0xFFFFE600),
  Color(0xFF111111),
  Color(0xFF7FCFEE),
  Color(0xFFF07FBC),
  Color(0xFFFFF27F),
  Color(0xFF888888),
  Color(0xFF2B3990),
  Color(0xFFED1C24),
  Color(0xFF00A651),
  Color(0xFFBBBBBB),
];

/// Taille à l'écran d'une feuille [pageWidth] × [pageHeight] (mm) : la plus
/// grande qui tient dans [maxWidth] × [maxHeight], proportions gardées.
Size sheetBoxSize(
  double pageWidth,
  double pageHeight, {
  double maxWidth = 416,
  double maxHeight = 450,
}) {
  final scale = math.min(maxWidth / pageWidth, maxHeight / pageHeight);
  return Size(pageWidth * scale, pageHeight * scale);
}

/// Trait de coupe : part de ([x], [y]), long de [length], vers le bas
/// ([vertical]) ou vers la droite. En mm.
class SheetMark {
  const SheetMark({
    required this.x,
    required this.y,
    required this.length,
    required this.vertical,
  });

  final double x;
  final double y;
  final double length;
  final bool vertical;
}

/// Ce que la planche vide dessine, en millimètres : le motif de la charte
/// (page 1, F) posé sur la grille réelle du planificateur.
class SheetDrawing {
  const SheetDrawing({
    required this.pageWidth,
    required this.pageHeight,
    required this.columns,
    required this.cells,
    required this.frames,
    required this.cutMarks,
    required this.targets,
    required this.registration,
    required this.cmyk,
    this.blanks = const [],
  });

  /// Longueur d'un trait de coupe et distance à la grille.
  static const double markLength = 5;
  static const double markGap = 1.5;

  /// Distance du cadre en tirets aux tuiles (Massicot).
  static const double frameGap = 1;

  /// Diamètre d'une mire.
  static const double targetSize = 6;

  /// Côté d'un carré CMJN et distance au bas de la feuille.
  static const double cmykSize = 4;
  static const double cmykBottom = 4;

  final double pageWidth;
  final double pageHeight;
  final int columns;

  /// Tuiles (carte + fond perdu) des emplacements utilisables, rangée par
  /// rangée.
  final List<RectMm> cells;

  /// FT-137 (ED8) : emplacements laissés vides d'une perso — la carte et son
  /// numéro (ordre de lecture) ; rien n'y est imprimé.
  final List<({RectMm rect, int number})> blanks;

  /// Cadres en tirets : un par bloc de grille en Massicot.
  final List<RectMm> frames;
  final List<SheetMark> cutMarks;

  /// Mires : centre et diamètre.
  final List<({double x, double y, double size})> targets;

  /// Repères machine de Silhouette : rectangles pleins (FT-081).
  final List<RectMm> registration;
  final List<RectMm> cmyk;

  RectMm cell(int column, int row) => cells[row * columns + column];

  factory SheetDrawing.of(PageGrid g, CutLayout layout) {
    final cells = [for (final (c, r) in g.positions) g.tile(c, r)];
    final blanks = [
      for (var r = 0; r < g.rows; r++)
        for (var c = 0; c < g.columns; c++)
          if (g.blanks.contains((c, r)))
            (rect: g.card(c, r), number: r * g.columns + c + 1),
    ];

    // Blocs : la grille entière, ou ses deux demi-feuilles (FT-016).
    final blocks = <List<(int, int)>>[
      for (var half = 0; half < (g.split == SheetSplit.none ? 1 : 2); half++)
        [
          for (var r = 0; r < g.rows; r++)
            for (var c = 0; c < g.columns; c++)
              if (switch (g.split) {
                SheetSplit.none => true,
                SheetSplit.vertical => c ~/ g.blockColumns == half,
                SheetSplit.horizontal => r ~/ g.blockRows == half,
              })
                (c, r),
        ],
    ];

    final frames = <RectMm>[];
    final marks = <SheetMark>[];
    var left = double.infinity;
    var right = double.negativeInfinity;
    for (final block in blocks) {
      final tiles = [for (final (c, r) in block) g.tile(c, r)];
      final bounds = _bounds(tiles);
      left = math.min(left, bounds.x);
      right = math.max(right, bounds.right);
      if (layout == CutLayout.guillotine) {
        frames.add(bounds.inset(-frameGap));
      }
      if (layout == CutLayout.silhouette) continue;
      // Bords des cartes (tuile moins le fond perdu), sans doublon.
      final cards = [for (final (c, r) in block) g.card(c, r)];
      final xs = _distinct([
        for (final k in cards) ...[k.x, k.right],
      ]);
      final ys = _distinct([
        for (final k in cards) ...[k.y, k.bottom],
      ]);
      for (final x in xs) {
        marks
          ..add(
            SheetMark(
              x: x,
              y: bounds.y - markGap - markLength,
              length: markLength,
              vertical: true,
            ),
          )
          ..add(
            SheetMark(
              x: x,
              y: bounds.bottom + markGap,
              length: markLength,
              vertical: true,
            ),
          );
      }
      for (final y in ys) {
        marks
          ..add(
            SheetMark(
              x: bounds.x - markGap - markLength,
              y: y,
              length: markLength,
              vertical: false,
            ),
          )
          ..add(
            SheetMark(
              x: bounds.right + markGap,
              y: y,
              length: markLength,
              vertical: false,
            ),
          );
      }
    }

    final targets = <({double x, double y, double size})>[];
    if (layout != CutLayout.silhouette) {
      for (final (from, to) in [(0.0, left), (right, g.pageWidth)]) {
        targets.add((
          x: (from + to) / 2,
          y: g.pageHeight / 2,
          size: math.min(targetSize, math.max(0, to - from)),
        ));
      }
    }

    final halves = g.split == SheetSplit.horizontal ? 2 : 1;
    final registration = layout == CutLayout.silhouette
        ? [
            for (var half = 0; half < halves; half++)
              ...SilhouetteLayout.registrationFills(
                g.paper,
                width: g.pageWidth,
                height: g.pageHeight / halves,
                dy: half * g.pageHeight / halves,
              ),
          ]
        : const <RectMm>[];

    return SheetDrawing(
      pageWidth: g.pageWidth,
      pageHeight: g.pageHeight,
      columns: g.columns,
      cells: cells,
      frames: frames,
      cutMarks: marks,
      targets: targets,
      registration: registration,
      cmyk: _cmyk(g, cells),
      blanks: blanks,
    );
  }

  /// La barre CMJN, centrée en largeur : à [cmykBottom] du bas de la feuille
  /// si la marge le permet, sinon dans l'espace libre entre deux bandes de
  /// cartes (Presse) ; nulle part si aucune place n'est libre — la barre ne
  /// recouvre jamais une carte.
  static List<RectMm> _cmyk(PageGrid g, List<RectMm> cells) {
    const room = cmykSize + 2;
    final bottoms = _distinct([for (final c in cells) c.bottom]);
    final tops = _distinct([for (final c in cells) c.y]);
    double? y;
    if (g.pageHeight - bottoms.last >= cmykBottom + cmykSize + 1) {
      y = g.pageHeight - cmykBottom - cmykSize;
    } else {
      // Espaces entre rangées, du plus proche du milieu au plus lointain.
      final gaps =
          [
            for (var i = 0; i + 1 < tops.length; i++)
              if (tops[i + 1] - bottoms[i] >= room)
                (bottoms[i] + tops[i + 1] - cmykSize) / 2,
          ]..sort(
            (a, b) => (a - g.pageHeight / 2).abs().compareTo(
              (b - g.pageHeight / 2).abs(),
            ),
          );
      y = gaps.firstOrNull;
    }
    if (y == null) return const [];
    final left = (g.pageWidth - sheetCmykColors.length * cmykSize) / 2;
    return [
      for (var i = 0; i < sheetCmykColors.length; i++)
        RectMm(left + i * cmykSize, y, cmykSize, cmykSize),
    ];
  }

  static RectMm _bounds(List<RectMm> rects) {
    var x = double.infinity;
    var y = double.infinity;
    var r = double.negativeInfinity;
    var b = double.negativeInfinity;
    for (final rect in rects) {
      x = math.min(x, rect.x);
      y = math.min(y, rect.y);
      r = math.max(r, rect.right);
      b = math.max(b, rect.bottom);
    }
    return RectMm(x, y, r - x, b - y);
  }

  static List<double> _distinct(List<double> values) {
    final sorted = [...values]..sort();
    final out = <double>[];
    for (final v in sorted) {
      if (out.isEmpty || (v - out.last).abs() > 1e-6) out.add(v);
    }
    return out;
  }
}

/// La planche : la feuille des réglages en cours, vide (charte, règle 3 :
/// « une planche seulement là où elle montre quelque chose de vrai »).
/// [label] pose une étiquette au centre. Aucune cellule n'est jamais pleine :
/// la cellule orange de la maquette (R1) a été retirée à la demande de Matéo
/// (2026-12-09).
class SheetView extends StatelessWidget {
  const SheetView({
    super.key,
    required this.print,
    this.label,
    this.maxWidth = 416,
    this.maxHeight = 450,
  });

  final PrintSettings print;
  final String? label;
  final double maxWidth;
  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final grid = PrintPlanner.gridFor(
      print,
      // FT-118 : la carte du jeu.
      format: CardFormatScope.of(context),
    );
    final label = this.label;
    return Stack(
      alignment: Alignment.center,
      children: [
        CustomPaint(
          key: ForgeKeys.sheet,
          size: sheetBoxSize(
            grid.pageWidth,
            grid.pageHeight,
            maxWidth: maxWidth,
            maxHeight: maxHeight,
          ),
          painter: SheetPainter(
            drawing: SheetDrawing.of(grid, print.cutLayout),
            paper: c.paper,
            ink: c.ink,
            line: c.pln,
            emptyLabel: AppStrings.of(context).emptySlot,
          ),
        ),
        if (label != null)
          Container(
            key: ForgeKeys.sheetLabel,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            color: c.paper,
            child: Text(
              label,
              style: ForgeText.display(
                ForgeSize.title,
                color: c.ink,
              ).copyWith(height: 1),
            ),
          ),
      ],
    );
  }
}

/// FT-137 (ED8) : les cartes d'une planche, dans l'ordre de lecture, les
/// emplacements vides sautés.
List<RectMm> sheetCardRects(PageGrid g) => [
  for (final (c, r) in g.positions) g.card(c, r),
];

class SheetPainter extends CustomPainter {
  const SheetPainter({
    required this.drawing,
    required this.paper,
    required this.ink,
    required this.line,
    this.emptyLabel = '',
  });

  final SheetDrawing drawing;
  final Color paper;
  final Color ink;

  /// FT-137 (ED8) : mention d'un emplacement vide (« vide »).
  final String emptyLabel;

  /// Textes d'un emplacement vide : son numéro et la mention.
  List<(String, String)> get blankTexts => [
    for (final b in drawing.blanks) ('${b.number}', emptyLabel),
  ];

  /// Liseré intérieur de la feuille.
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / drawing.pageWidth;
    Rect px(RectMm r) =>
        Rect.fromLTWH(r.x * k, r.y * k, r.width * k, r.height * k);
    double snap(double v) => v.floorToDouble() + .5;

    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, Paint()..color = paper);

    final dashes = Paint()
      ..color = ink.withValues(alpha: .38)
      ..strokeWidth = 1;
    final solid = Paint()
      ..color = ink
      ..strokeWidth = 1;
    final fill = Paint()..color = ink;

    for (final cell in drawing.cells) {
      _dashedRect(canvas, px(cell).deflate(2), dashes);
    }
    for (final frame in drawing.frames) {
      _dashedRect(canvas, px(frame), dashes);
    }
    for (final m in drawing.cutMarks) {
      final a = Offset(m.x * k, m.y * k);
      if (m.vertical) {
        final x = snap(a.dx);
        canvas.drawLine(Offset(x, a.dy), Offset(x, a.dy + m.length * k), solid);
      } else {
        final y = snap(a.dy);
        canvas.drawLine(Offset(a.dx, y), Offset(a.dx + m.length * k, y), solid);
      }
    }
    for (final t in drawing.targets) {
      if (t.size < 2) continue;
      final center = Offset(snap(t.x * k), snap(t.y * k));
      final r = t.size * k / 2;
      canvas.drawCircle(
        center,
        r * .6,
        Paint()
          ..color = ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
      canvas.drawLine(center.translate(-r, 0), center.translate(r, 0), solid);
      canvas.drawLine(center.translate(0, -r), center.translate(0, r), solid);
    }
    for (final r in drawing.registration) {
      canvas.drawRect(px(r), fill);
    }
    for (var i = 0; i < drawing.cmyk.length; i++) {
      canvas.drawRect(px(drawing.cmyk[i]), Paint()..color = sheetCmykColors[i]);
    }
    // FT-137 (ED8) : l'emplacement vide, hachuré, son numéro et « vide ».
    for (final b in drawing.blanks) {
      final rect = px(b.rect);
      _dashedRect(canvas, rect.deflate(2), dashes);
      paintHatch(canvas, rect.deflate(3), ink.withValues(alpha: .18));
      _label(canvas, rect, '${b.number}', emptyLabel);
    }

    canvas.drawRect(
      (Offset.zero & size).deflate(.5),
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    canvas.restore();
  }

  void _label(Canvas canvas, Rect rect, String number, String label) {
    final painter = TextPainter(
      text: TextSpan(
        children: [
          TextSpan(
            text: '$number\n',
            style: ForgeText.mono(
              ForgeSize.caption,
              color: ink.withValues(alpha: .6),
            ),
          ),
          TextSpan(
            text: label,
            style: ForgeText.ui(
              ForgeSize.caption,
              color: ink,
              weight: FontWeight.w700,
            ),
          ),
        ],
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: rect.width);
    painter.paint(
      canvas,
      rect.center - Offset(painter.width / 2, painter.height / 2),
    );
    painter.dispose();
  }

  /// Contour en tirets de 1 px (3 pleins, 3 vides), calé sur le pixel.
  static void _dashedRect(Canvas canvas, Rect rect, Paint paint) {
    final l = rect.left.floorToDouble() + .5;
    final t = rect.top.floorToDouble() + .5;
    final r = rect.right.floorToDouble() - .5;
    final b = rect.bottom.floorToDouble() - .5;
    if (r <= l || b <= t) return;
    _dashedLine(canvas, Offset(l, t), Offset(r, t), paint);
    _dashedLine(canvas, Offset(l, b), Offset(r, b), paint);
    _dashedLine(canvas, Offset(l, t), Offset(l, b), paint);
    _dashedLine(canvas, Offset(r, t), Offset(r, b), paint);
  }

  static void _dashedLine(Canvas canvas, Offset a, Offset b, Paint paint) {
    const dash = 3.0;
    const gap = 3.0;
    final length = (b - a).distance;
    final step = (b - a) / length;
    for (var d = 0.0; d < length; d += dash + gap) {
      canvas.drawLine(
        a + step * d,
        a + step * math.min(d + dash, length),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(SheetPainter old) =>
      old.drawing != drawing ||
      old.paper != paper ||
      old.ink != ink ||
      old.line != line ||
      old.emptyLabel != emptyLabel;
}
