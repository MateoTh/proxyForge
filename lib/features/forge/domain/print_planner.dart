import 'deck_quantities.dart';
import 'models/border_color.dart';
import 'models/card_face.dart';
import 'models/deck_entry.dart';
import 'models/print_plan.dart';
import 'models/print_settings.dart';
import 'models/resolved_card.dart';

/// Mise en page d'impression, pure (FT-010) : papier + fond perdu → grille
/// centrée (orientation qui place le plus de cartes, portrait à égalité) ;
/// decklist + cartes résolues + images + réglages → pages ordonnées, avec
/// pages verso en miroir en recto-verso, traits de coupe dans les marges.
/// Tout est en mm, origine en haut à gauche, y vers le bas.
class PrintPlanner {
  const PrintPlanner();

  /// Taille officielle d'une carte Magic (celle de Proxxied), en mm.
  static const double cardWidth = 63;
  static const double cardHeight = 88;

  /// Marge minimale de chaque côté : ce qui ne tient pas réduit la grille.
  static const double minMargin = 4;

  /// Libellé des pages verso.
  static const String backLabel = 'Verso';

  /// Tolérance de dédoublonnage des traits (deux bords de carte confondus).
  static const double _epsilon = 1e-6;

  /// [orientation] force le sens de la page (oracle Proxxied 4 × 4 en
  /// portrait) ; sinon celle qui place le plus de cartes, portrait à égalité.
  static PageGrid grid(
    PaperSize paper,
    Bleed bleed, {
    PageOrientation? orientation,
  }) {
    final portrait = _grid(
      paper,
      bleed,
      PageOrientation.portrait,
      paper.widthMm,
      paper.heightMm,
    );
    final landscape = _grid(
      paper,
      bleed,
      PageOrientation.landscape,
      paper.heightMm,
      paper.widthMm,
    );
    final best = switch (orientation) {
      PageOrientation.portrait => portrait,
      PageOrientation.landscape => landscape,
      null => landscape.perPage > portrait.perPage ? landscape : portrait,
    };
    if (best.perPage == 0) {
      throw ArgumentError('Aucune carte ne tient sur ${paper.label}');
    }
    return best;
  }

  static PageGrid _grid(
    PaperSize paper,
    Bleed bleed,
    PageOrientation orientation,
    double pageWidth,
    double pageHeight,
  ) {
    final tileWidth = cardWidth + 2 * bleed.mm;
    final tileHeight = cardHeight + 2 * bleed.mm;
    final columns = ((pageWidth - 2 * minMargin) / tileWidth).floor();
    final rows = ((pageHeight - 2 * minMargin) / tileHeight).floor();
    return PageGrid(
      paper: paper,
      orientation: orientation,
      pageWidth: pageWidth,
      pageHeight: pageHeight,
      columns: columns,
      rows: rows,
      bleed: bleed.mm,
      tileWidth: tileWidth,
      tileHeight: tileHeight,
      originX: (pageWidth - columns * tileWidth) / 2,
      originY: (pageHeight - rows * tileHeight) / 2,
    );
  }

  PrintPlan plan({
    required List<DeckEntry> entries,
    required Map<CardKey, ResolvedCard> resolved,
    required Map<(CardKey, FaceSide), String> images,
    required PrintSettings settings,
  }) {
    final g = grid(settings.paper, settings.bleed);

    // Exemplaires physiques, dans l'ordre de la decklist (règle du ZIP).
    final copies = <_Copy>[];
    for (final MapEntry(key: key, value: qty) in mergedQuantities(
      entries,
      resolved,
    ).entries) {
      final front = images[(key, FaceSide.front)];
      if (front == null) continue;
      final card = resolved[key]!;
      final hasBack = card.faces.any((f) => f.side == FaceSide.back);
      final back = hasBack ? images[(key, FaceSide.back)] : null;
      for (var i = 0; i < qty; i++) {
        copies.add(_Copy(front, back, card.borderColor));
      }
    }

    final marks = settings.cutMarks == CutMarks.none
        ? const <CutSegment>[]
        : _cutMarks(g);
    if (settings.duplex == Duplex.off) {
      return PrintPlan(
        grid: g,
        pages: _simplex(g, copies, marks, settings),
        cardCount: copies.length,
      );
    }
    final (pages, duplexPageCount) = _duplex(g, copies, marks, settings);
    return PrintPlan(
      grid: g,
      pages: pages,
      cardCount: copies.length,
      duplexPageCount: duplexPageCount,
    );
  }

  /// Chaque face occupe un emplacement ; les traits (sauf `none`) vont sur
  /// toutes les pages : c'est l'unique face.
  List<PrintPage> _simplex(
    PageGrid g,
    List<_Copy> copies,
    List<CutSegment> marks,
    PrintSettings settings,
  ) {
    final faces = <_Face>[
      for (final c in copies) ...[
        _Face(c.front, c.color),
        if (c.back != null) _Face(c.back!, c.color),
      ],
    ];
    final corners = settings.cutMarks != CutMarks.none;
    return [
      for (final chunk in _chunks(faces, g.perPage))
        _page(
          g,
          PageSide.front,
          [
            for (var i = 0; i < chunk.length; i++)
              _slot(g, i % g.columns, i ~/ g.columns, chunk[i]),
          ],
          marks,
          corners: corners,
        ),
    ];
  }

  PrintPage _page(
    PageGrid g,
    PageSide side,
    List<PrintSlot> slots,
    List<CutSegment> marks, {
    required bool corners,
    String? label,
  }) => PrintPage(
    side: side,
    slots: slots,
    cutMarks: marks,
    cornerMarks: corners ? _cornerMarks(g, slots) : const [],
    label: label,
  );

  /// Pages entrelacées recto, verso ; le verso est le miroir du recto autour
  /// du bord de pliage. Sans image de dos (FT-015), les exemplaires à verso
  /// sont regroupés en tête et une page verso n'est émise que pour les
  /// planches qui en portent au moins un ; les planches suivantes sont en
  /// simple face et portent alors leurs traits au recto. Rend les pages et le
  /// nombre de pages de la section recto-verso.
  (List<PrintPage>, int) _duplex(
    PageGrid g,
    List<_Copy> copies,
    List<CutSegment> marks,
    PrintSettings settings,
  ) {
    final mirrorColumns = switch ((settings.duplex, g.orientation)) {
      (Duplex.longEdge, PageOrientation.portrait) => true,
      (Duplex.shortEdge, PageOrientation.landscape) => true,
      _ => false,
    };
    final defaultBack = settings.backImagePath;
    final ordered = defaultBack != null
        ? copies
        : [
            ...copies.where((c) => c.back != null),
            ...copies.where((c) => c.back == null),
          ];
    final hasMarks = settings.cutMarks != CutMarks.none;
    final frontMarks = settings.cutMarks == CutMarks.both
        ? marks
        : const <CutSegment>[];
    final duplexPages = <PrintPage>[];
    final simplexPages = <PrintPage>[];
    for (final chunk in _chunks(ordered, g.perPage)) {
      final fronts = <PrintSlot>[];
      final backs = <PrintSlot>[];
      var anyBack = false;
      for (var i = 0; i < chunk.length; i++) {
        final c = i % g.columns;
        final r = i ~/ g.columns;
        final copy = chunk[i];
        fronts.add(_slot(g, c, r, _Face(copy.front, copy.color)));
        if (copy.back != null || defaultBack != null) anyBack = true;
        final back = copy.back != null
            ? _Face(copy.back!, copy.color)
            : _Face(defaultBack, BorderColor.black);
        backs.add(
          _slot(
            g,
            mirrorColumns ? g.columns - 1 - c : c,
            mirrorColumns ? r : g.rows - 1 - r,
            back,
          ),
        );
      }
      if (anyBack) {
        duplexPages
          ..add(
            _page(
              g,
              PageSide.front,
              fronts,
              frontMarks,
              corners: settings.cutMarks == CutMarks.both,
            ),
          )
          ..add(
            _page(
              g,
              PageSide.back,
              backs,
              marks,
              corners: hasMarks,
              label: backLabel,
            ),
          );
      } else {
        // Planche en simple face : le recto est l'unique face à découper.
        simplexPages.add(
          _page(
            g,
            PageSide.front,
            fronts,
            hasMarks ? marks : const [],
            corners: hasMarks,
          ),
        );
      }
    }
    return ([...duplexPages, ...simplexPages], duplexPages.length);
  }

  PrintSlot _slot(PageGrid g, int column, int row, _Face face) => PrintSlot(
    column: column,
    row: row,
    tile: g.tile(column, row),
    card: g.card(column, row),
    imagePath: face.path,
    bleedColor: face.color,
  );

  /// Traits aux bords de carte, du bord du bloc vers le bord de page ;
  /// à 0 mm de fond perdu, deux cartes voisines partagent un trait.
  static List<CutSegment> _cutMarks(PageGrid g) {
    final xs = <double>[];
    for (var c = 0; c < g.columns; c++) {
      final card = g.card(c, 0);
      _addUnique(xs, card.x);
      _addUnique(xs, card.right);
    }
    final ys = <double>[];
    for (var r = 0; r < g.rows; r++) {
      final card = g.card(0, r);
      _addUnique(ys, card.y);
      _addUnique(ys, card.bottom);
    }
    final top = g.originY + g.bleed;
    final bottom = g.pageHeight - g.originY - g.bleed;
    final left = g.originX + g.bleed;
    final right = g.pageWidth - g.originX - g.bleed;
    return [
      for (final x in xs) ...[
        CutSegment(PointMm(x, 0), PointMm(x, top)),
        CutSegment(PointMm(x, bottom), PointMm(x, g.pageHeight)),
      ],
      for (final y in ys) ...[
        CutSegment(PointMm(0, y), PointMm(left, y)),
        CutSegment(PointMm(right, y), PointMm(g.pageWidth, y)),
      ],
    ];
  }

  /// Longueur des traits de coin, sous le rayon des arrondisseurs d'angle
  /// courants (3 mm) : l'utilisateur arrondit ses coins, le trait disparaît.
  static const double cornerMarkLength = 2.5;

  /// Traits de coin (FT-013, pivot du 2026-09-09) : aux quatre coins de
  /// chaque carte, un trait horizontal et un vertical **vers l'intérieur**,
  /// le long des bords. Indépendants du fond perdu ; deux cartes contiguës
  /// (0 mm) partagent le trait de leur bord commun.
  static List<CutSegment> _cornerMarks(PageGrid g, List<PrintSlot> slots) {
    const l = cornerMarkLength;
    final marks = <CutSegment>[];
    void add(double x1, double y1, double x2, double y2) {
      final seg = CutSegment(PointMm(x1, y1), PointMm(x2, y2));
      final dup = marks.any(
        (m) =>
            (m.from.x - seg.from.x).abs() < _epsilon &&
            (m.from.y - seg.from.y).abs() < _epsilon &&
            (m.to.x - seg.to.x).abs() < _epsilon &&
            (m.to.y - seg.to.y).abs() < _epsilon,
      );
      if (!dup) marks.add(seg);
    }

    for (final s in slots) {
      final c = s.card;
      for (final y in [c.y, c.bottom]) {
        add(c.x, y, c.x + l, y);
        add(c.right - l, y, c.right, y);
      }
      for (final x in [c.x, c.right]) {
        add(x, c.y, x, c.y + l);
        add(x, c.bottom - l, x, c.bottom);
      }
    }
    return marks;
  }

  static void _addUnique(List<double> values, double v) {
    if (values.any((u) => (u - v).abs() < _epsilon)) return;
    values.add(v);
  }

  static Iterable<List<T>> _chunks<T>(List<T> items, int size) sync* {
    for (var i = 0; i < items.length; i += size) {
      yield items.sublist(i, (i + size).clamp(0, items.length));
    }
  }
}

class _Copy {
  const _Copy(this.front, this.back, this.color);

  final String front;
  final String? back;
  final BorderColor color;
}

class _Face {
  const _Face(this.path, this.color);

  final String? path;
  final BorderColor color;
}
