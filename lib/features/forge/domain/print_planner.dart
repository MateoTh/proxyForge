import 'deck_copies.dart';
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

  /// Charnière du retournement (FT-055) : « bord long » et « bord court »
  /// désignent un bord **de la feuille**, et ce bord n'est pas sur le même axe
  /// selon l'orientation. Paysage : le grand côté est horizontal, donc bord
  /// long = charnière haut/bas ; portrait : l'inverse. Rend `null` sans
  /// recto-verso.
  static FlipHinge? hinge(PageOrientation orientation, Duplex duplex) {
    final landscape = orientation == PageOrientation.landscape;
    return switch (duplex) {
      Duplex.off => null,
      Duplex.longEdge => landscape ? FlipHinge.horizontal : FlipHinge.vertical,
      Duplex.shortEdge => landscape ? FlipHinge.vertical : FlipHinge.horizontal,
    };
  }

  /// [orientation] force le sens de la page ; sinon celle qui place le plus
  /// de cartes, portrait à égalité. Les papiers qui se coupent en deux (A3,
  /// Tabloid — FT-016) sont composés de deux demi-feuilles mises en page comme
  /// le petit papier : paysage = moitiés portrait côte à côte, portrait =
  /// moitiés paysage empilées ; égalité → paysage (côte à côte).
  static PageGrid grid(
    PaperSize paper,
    Bleed bleed, {
    PageOrientation? orientation,
  }) {
    final half = paper.half;
    final PageGrid portrait;
    final PageGrid landscape;
    if (half == null) {
      portrait = _grid(
        paper,
        bleed,
        PageOrientation.portrait,
        paper.widthMm,
        paper.heightMm,
      );
      landscape = _grid(
        paper,
        bleed,
        PageOrientation.landscape,
        paper.heightMm,
        paper.widthMm,
      );
    } else {
      portrait = _split(paper, half, bleed, PageOrientation.portrait);
      landscape = _split(paper, half, bleed, PageOrientation.landscape);
    }
    final best = switch (orientation) {
      PageOrientation.portrait => portrait,
      PageOrientation.landscape => landscape,
      null =>
        half == null
            ? (landscape.perPage > portrait.perPage ? landscape : portrait)
            : (portrait.perPage > landscape.perPage ? portrait : landscape),
    };
    if (best.perPage == 0) {
      throw ArgumentError('Aucune carte ne tient sur ${paper.label}');
    }
    return best;
  }

  /// Deux demi-feuilles [half] : côte à côte (feuille paysage, moitiés
  /// portrait) ou empilées (feuille portrait, moitiés paysage).
  static PageGrid _split(
    PaperSize paper,
    PaperSize half,
    Bleed bleed,
    PageOrientation orientation,
  ) {
    final sideBySide = orientation == PageOrientation.landscape;
    final block = sideBySide
        ? _grid(
            half,
            bleed,
            PageOrientation.portrait,
            half.widthMm,
            half.heightMm,
          )
        : _grid(
            half,
            bleed,
            PageOrientation.landscape,
            half.heightMm,
            half.widthMm,
          );
    return PageGrid(
      paper: paper,
      orientation: orientation,
      pageWidth: sideBySide ? paper.heightMm : paper.widthMm,
      pageHeight: sideBySide ? paper.widthMm : paper.heightMm,
      columns: sideBySide ? 2 * block.columns : block.columns,
      rows: sideBySide ? block.rows : 2 * block.rows,
      bleed: bleed.mm,
      tileWidth: block.tileWidth,
      tileHeight: block.tileHeight,
      originX: block.originX,
      originY: block.originY,
      split: sideBySide ? SheetSplit.vertical : SheetSplit.horizontal,
      blockColumns: block.columns,
      blockRows: block.rows,
    );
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
      blockColumns: columns,
      blockRows: rows,
    );
  }

  PrintPlan plan({
    required List<DeckEntry> entries,
    required Map<CardKey, ResolvedCard> resolved,
    required Map<(CardKey, FaceSide), String> images,
    required PrintSettings settings,
  }) {
    final g = grid(settings.paper, settings.bleed);

    // Exemplaires physiques, dans l'ordre de la decklist (règle du ZIP) ; les
    // jetons, emblèmes et donjons après les cartes (FT-021).
    final cards = <_Copy>[];
    final extras = <_Copy>[];
    for (final spec in mergedCopies(entries, resolved)) {
      final front = images[(spec.front, FaceSide.front)];
      if (front == null) continue;
      final card = resolved[spec.front]!;
      String? back;
      var backColor = card.borderColor;
      if (spec.back case final backKey?) {
        // FT-023 : un autre jeton au dos, avec sa propre couleur de bordure.
        back = images[(backKey, FaceSide.front)];
        backColor = resolved[backKey]!.borderColor;
      } else if (card.faces.any((f) => f.side == FaceSide.back)) {
        back = images[(spec.front, FaceSide.back)];
      }
      final target = card.kind.isExtra ? extras : cards;
      for (var i = 0; i < spec.qty; i++) {
        target.add(_Copy(front, back, card.borderColor, backColor));
      }
    }
    final copies = [...cards, ...extras];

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
        if (c.back != null) _Face(c.back!, c.backColor),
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

  /// Pages entrelacées recto, verso ; le verso est le miroir du recto par
  /// rapport à la charnière ([hinge]) : colonnes si la feuille se retourne par
  /// le côté, lignes si elle se retourne par le haut — et dans ce dernier cas
  /// chaque image de dos est tournée de 180° dans sa case (FT-056). Sans
  /// image de dos (FT-015), les exemplaires à verso sont regroupés en tête et une page
  /// verso n'est émise que pour les planches qui en portent au moins un ; les
  /// planches suivantes sont en simple face et portent alors leurs traits au
  /// recto. Rend les pages et le nombre de pages de la section recto-verso.
  (List<PrintPage>, int) _duplex(
    PageGrid g,
    List<_Copy> copies,
    List<CutSegment> marks,
    PrintSettings settings,
  ) {
    // FT-055 (annule FT-040) : l'axe suit la charnière physique, donc
    // l'orientation de la feuille et non le libellé long / court. Le miroir
    // porte sur la feuille entière : l'imprimante la retourne d'un bloc, pas
    // demi-feuille par demi-feuille (FT-016). FT-056 : par le haut, la vue
    // retournée est à l'envers du recto, donc les images de dos tournent.
    final flip = hinge(g.orientation, settings.duplex);
    final mirrorColumns = flip?.mirrorsColumns ?? false;
    final rotateBacks = flip?.rotatesBacks ?? false;
    final defaultBack = settings.backImagePath;
    final ordered = defaultBack != null
        ? copies
        : [
            ...copies.where((c) => c.back != null),
            ...copies.where((c) => c.back == null),
          ];
    final hasMarks = settings.cutMarks != CutMarks.none;
    final frontMarks = settings.cutMarks.onFront ? marks : const <CutSegment>[];
    final backMarks = settings.cutMarks.onBack ? marks : const <CutSegment>[];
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
            ? _Face(copy.back!, copy.backColor)
            : _Face(defaultBack, BorderColor.black);
        backs.add(
          _slot(
            g,
            mirrorColumns ? g.columns - 1 - c : c,
            mirrorColumns ? r : g.rows - 1 - r,
            back,
            upsideDown: rotateBacks,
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
              corners: settings.cutMarks.onFront,
            ),
          )
          ..add(
            _page(
              g,
              PageSide.back,
              backs,
              backMarks,
              corners: settings.cutMarks.onBack,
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

  PrintSlot _slot(
    PageGrid g,
    int column,
    int row,
    _Face face, {
    bool upsideDown = false,
  }) => PrintSlot(
    column: column,
    row: row,
    tile: g.tile(column, row),
    card: g.card(column, row),
    imagePath: face.path,
    bleedColor: face.color,
    upsideDown: upsideDown,
  );

  /// Traits aux bords de carte, du bord du bloc vers le bord de page ;
  /// à 0 mm de fond perdu, deux cartes voisines partagent un trait.
  /// Traits aux bords de carte, du bord du bloc vers le bord de sa
  /// demi-feuille (ou de la page) ; à 0 mm de fond perdu, deux cartes
  /// voisines partagent un trait. Feuille coupée en deux (FT-016) : un trait
  /// central sur toute la feuille, pour l'imprimeur.
  static List<CutSegment> _cutMarks(PageGrid g) {
    final w = g.pageWidth;
    final h = g.pageHeight;
    // (x, y, largeur, hauteur, première colonne, première ligne) par bloc.
    final blocks = switch (g.split) {
      SheetSplit.none => [(0.0, 0.0, w, h, 0, 0)],
      SheetSplit.vertical => [
        (0.0, 0.0, w / 2, h, 0, 0),
        (w / 2, 0.0, w / 2, h, g.blockColumns, 0),
      ],
      SheetSplit.horizontal => [
        (0.0, 0.0, w, h / 2, 0, 0),
        (0.0, h / 2, w, h / 2, 0, g.blockRows),
      ],
    };
    final segments = <CutSegment>[];
    for (final (bx, by, bw, bh, c0, r0) in blocks) {
      final xs = <double>[];
      for (var c = c0; c < c0 + g.blockColumns; c++) {
        final card = g.card(c, r0);
        _addUnique(xs, card.x);
        _addUnique(xs, card.right);
      }
      final ys = <double>[];
      for (var r = r0; r < r0 + g.blockRows; r++) {
        final card = g.card(c0, r);
        _addUnique(ys, card.y);
        _addUnique(ys, card.bottom);
      }
      final top = by + g.originY + g.bleed;
      final bottom = by + bh - g.originY - g.bleed;
      final left = bx + g.originX + g.bleed;
      final right = bx + bw - g.originX - g.bleed;
      segments.addAll([
        for (final x in xs) ...[
          CutSegment(PointMm(x, by), PointMm(x, top)),
          CutSegment(PointMm(x, bottom), PointMm(x, by + bh)),
        ],
        for (final y in ys) ...[
          CutSegment(PointMm(bx, y), PointMm(left, y)),
          CutSegment(PointMm(right, y), PointMm(bx + bw, y)),
        ],
      ]);
    }
    switch (g.split) {
      case SheetSplit.none:
        break;
      case SheetSplit.vertical:
        segments.add(CutSegment(PointMm(w / 2, 0), PointMm(w / 2, h)));
      case SheetSplit.horizontal:
        segments.add(CutSegment(PointMm(0, h / 2), PointMm(w, h / 2)));
    }
    return segments;
  }

  /// Longueur des traits de coin, sous le rayon des arrondisseurs d'angle
  /// courants (3 mm) : l'utilisateur arrondit ses coins, le trait disparaît.
  static const double cornerMarkLength = 2.5;

  /// Traits de coin (FT-013, pivot du 2026-09-09) : aux quatre coins de
  /// chaque carte, un trait horizontal et un vertical le long des bords,
  /// longs de 2,5 mm. Indépendants du fond perdu ; deux cartes contiguës
  /// (0 mm) partagent le trait de leur bord commun. Chacun porte la normale
  /// **extérieure** de son bord (FT-052) : le rendu s'en sert pour tracer le
  /// filet hors du format fini, là où la lame passe.
  static List<CutSegment> _cornerMarks(PageGrid g, List<PrintSlot> slots) {
    const l = cornerMarkLength;
    const up = PointMm(0, -1);
    const down = PointMm(0, 1);
    const left = PointMm(-1, 0);
    const right = PointMm(1, 0);
    final marks = <CutSegment>[];
    void add(double x1, double y1, double x2, double y2, PointMm outward) {
      final seg = CutSegment(
        PointMm(x1, y1),
        PointMm(x2, y2),
        outward: outward,
      );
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
      for (final (y, outward) in [(c.y, up), (c.bottom, down)]) {
        add(c.x, y, c.x + l, y, outward);
        add(c.right - l, y, c.right, y, outward);
      }
      for (final (x, outward) in [(c.x, left), (c.right, right)]) {
        add(x, c.y, x, c.y + l, outward);
        add(x, c.bottom - l, x, c.bottom, outward);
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
  const _Copy(this.front, this.back, this.color, this.backColor);

  final String front;
  final String? back;
  final BorderColor color;

  /// Couleur du fond perdu du dos : celle du jeton de dos (FT-023), sinon
  /// celle de la carte.
  final BorderColor backColor;
}

class _Face {
  const _Face(this.path, this.color);

  final String? path;
  final BorderColor color;
}
