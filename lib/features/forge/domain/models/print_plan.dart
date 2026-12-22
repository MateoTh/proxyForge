import 'package:equatable/equatable.dart';

import '../color_correction.dart';
import 'pdf_document.dart';
import 'print_settings.dart';

/// Repère du plan : millimètres, origine en haut à gauche, y vers le bas.
/// FT-011 convertit en points (× 72 / 25.4) et renverse y.
class PointMm extends Equatable {
  const PointMm(this.x, this.y);

  final double x;
  final double y;

  @override
  List<Object?> get props => [x, y];
}

class RectMm extends Equatable {
  const RectMm(this.x, this.y, this.width, this.height);

  final double x;
  final double y;
  final double width;
  final double height;

  double get right => x + width;

  double get bottom => y + height;

  RectMm inset(double d) => RectMm(x + d, y + d, width - 2 * d, height - 2 * d);

  @override
  List<Object?> get props => [x, y, width, height];
}

/// Un trait de coupe, toujours horizontal ou vertical, dans une marge.
class CutSegment extends Equatable {
  const CutSegment(this.from, this.to, {this.outward, this.dashed = false});

  final PointMm from;
  final PointMm to;

  /// Normale unitaire pointant **hors de la carte** que le trait longe
  /// (FT-052) : le rendu décale le tracé de ce côté pour qu'il tombe
  /// entièrement dans la chute. `null` = trait centré sur sa ligne (traits de
  /// marge FT-010, trait central de demi-feuille FT-016).
  final PointMm? outward;

  /// Trait milieu A3 / Tabloid en mode Presse (FT-058).
  final bool dashed;

  @override
  List<Object?> get props => [from, to, outward, dashed];
}

/// Coin d'une carte (FT-059), dans le repère du plan (y vers le bas).
enum CardCorner {
  topLeft(-1, -1),
  topRight(1, -1),
  bottomRight(1, 1),
  bottomLeft(-1, 1);

  const CardCorner(this.sx, this.sy);

  /// Côté du coin par rapport au centre de son arc : −1 gauche / haut, 1
  /// droite / bas.
  final int sx;
  final int sy;
}

/// Trait arrondi d'un coin de carte (FT-059) : quart de cercle de centre
/// [center] et de rayon [radius], du bord vertical au bord horizontal du
/// coin [corner]. Le rendu l'écarte vers l'extérieur (rayon augmenté), comme
/// les traits droits FT-052.
class CornerArc extends Equatable {
  const CornerArc(this.center, this.radius, this.corner);

  final PointMm center;
  final double radius;
  final CardCorner corner;

  @override
  List<Object?> get props => [center, radius, corner];
}

/// Dessin des traits aux cartes (FT-132, Q2) : placement par rapport au bord
/// fini, épaisseur du filet en mm (le liseré a la même), couleur. Les défauts
/// redonnent le rendu d'avant FT-132 (filet noir hors de la carte, liseré
/// blanc au-delà), à l'épaisseur près (0,1 mm au lieu de 0,25 pt).
class CornerMarkStyle extends Equatable {
  const CornerMarkStyle({
    this.placement = CardMarkPlacement.outside,
    this.widthMm = 0.1,
    this.color = CardMarkColor.black,
  });

  CornerMarkStyle.of(PrintSettings settings)
    : this(
        placement: settings.cardMarkPlacement,
        widthMm: settings.cardMarkWidth,
        color: settings.cardMarkColor,
      );

  final CardMarkPlacement placement;
  final double widthMm;
  final CardMarkColor color;

  @override
  List<Object?> get props => [placement, widthMm, color];
}

enum PageOrientation { portrait, landscape }

/// Feuille coupée en deux (FT-016) : `vertical` = moitiés côte à côte (trait
/// à `pageWidth / 2`), `horizontal` = moitiés empilées (trait à
/// `pageHeight / 2`).
enum SheetSplit { none, vertical, horizontal }

/// Grille d'une page : bloc de tuiles contiguës centré, ou deux blocs (un par
/// demi-feuille) quand le papier se coupe en deux. `columns` / `rows`
/// décrivent la grille entière ; `originX` / `originY` sont relatifs à la
/// demi-feuille (à la page sans coupe).
class PageGrid extends Equatable {
  const PageGrid({
    required this.paper,
    required this.orientation,
    required this.pageWidth,
    required this.pageHeight,
    required this.columns,
    required this.rows,
    required this.bleed,
    required this.tileWidth,
    required this.tileHeight,
    required this.originX,
    required this.originY,
    required this.blockColumns,
    required this.blockRows,
    this.split = SheetSplit.none,
    this.rowGap = 0,
    this.columnGap = 0,
    this.blanks = const {},
    this.custom = false,
  });

  final PaperSize paper;
  final PageOrientation orientation;
  final double pageWidth;
  final double pageHeight;
  final int columns;
  final int rows;

  /// Fond perdu en mm (chaque côté).
  final double bleed;
  final double tileWidth;
  final double tileHeight;
  final double originX;
  final double originY;
  final SheetSplit split;

  /// Grille d'une demi-feuille (= `columns` / `rows` sans coupe).
  final int blockColumns;
  final int blockRows;

  /// Espace entre deux bandes (FT-058 Presse). 0 = tuiles jointives (Massicot).
  /// Disposition perso (FT-137) : écart entre traits de coupe moins deux fonds
  /// perdus, **négatif** quand le fond perdu est coupé au milieu de l'écart.
  final double rowGap;

  /// Espace entre deux tuiles d'une même ligne (FT-137), comme [rowGap] ; 0
  /// pour les trois dispositions fixes.
  final double columnGap;

  /// Emplacements laissés vides d'une disposition perso (FT-137), en
  /// (colonne, ligne) ; vide pour les fixes.
  final Set<(int, int)> blanks;

  /// Grille d'une disposition perso (FT-137) : traits de coupe et repères se
  /// calculent sur les cartes réelles, fond perdu coupé, verso en miroir.
  final bool custom;

  /// Cartes par feuille (FT-137, Q6) : les emplacements vides ne comptent pas.
  int get perPage => columns * rows - blanks.length;

  /// Emplacements utilisables, dans l'ordre de lecture.
  List<(int, int)> get positions => [
    for (var r = 0; r < rows; r++)
      for (var c = 0; c < columns; c++)
        if (!blanks.contains((c, r))) (c, r),
  ];

  /// Découpe du fond perdu (FT-137, M4) : quand deux cartes sont plus
  /// proches que deux fonds perdus, chacun s'arrête au milieu de l'écart ; le
  /// pourtour reste entier. `null` : la tuile entière (toujours pour les
  /// fixes).
  RectMm? clip(int column, int row) {
    if (!custom || (columnGap >= 0 && rowGap >= 0)) return null;
    final t = tile(column, row);
    final k = card(column, row);
    var left = t.x;
    var right = t.right;
    var top = t.y;
    var bottom = t.bottom;
    if (columnGap < 0) {
      if (column > 0) left = (card(column - 1, row).right + k.x) / 2;
      if (column < columns - 1) right = (k.right + card(column + 1, row).x) / 2;
    }
    if (rowGap < 0) {
      if (row > 0) top = (card(column, row - 1).bottom + k.y) / 2;
      if (row < rows - 1) bottom = (k.bottom + card(column, row + 1).y) / 2;
    }
    return RectMm(left, top, right - left, bottom - top);
  }

  /// Grille de la page verso d'une disposition perso (FT-137, Q4) : le miroir
  /// de la page recto autour de la charnière [flip] — décalage changé de
  /// signe sur l'axe retourné, vides en miroir. Les fixes, centrées, sont
  /// leur propre miroir.
  PageGrid mirrored(FlipHinge flip) {
    if (!custom) return this;
    final columnsMirrored = flip.mirrorsColumns;
    final width = columns * tileWidth + (columns - 1) * columnGap;
    final height = rows * tileHeight + (rows - 1) * rowGap;
    return PageGrid(
      paper: paper,
      orientation: orientation,
      pageWidth: pageWidth,
      pageHeight: pageHeight,
      columns: columns,
      rows: rows,
      bleed: bleed,
      tileWidth: tileWidth,
      tileHeight: tileHeight,
      originX: columnsMirrored ? pageWidth - originX - width : originX,
      originY: columnsMirrored ? originY : pageHeight - originY - height,
      blockColumns: blockColumns,
      blockRows: blockRows,
      split: split,
      rowGap: rowGap,
      columnGap: columnGap,
      blanks: {
        for (final (c, r) in blanks)
          columnsMirrored ? (columns - 1 - c, r) : (c, rows - 1 - r),
      },
      custom: true,
    );
  }

  RectMm tile(int column, int row) {
    var x = originX + column * (tileWidth + columnGap);
    var y = originY + row * (tileHeight + rowGap);
    switch (split) {
      case SheetSplit.none:
        break;
      case SheetSplit.vertical:
        final half = column ~/ blockColumns;
        x =
            half * (pageWidth / 2) +
            originX +
            (column % blockColumns) * tileWidth;
      case SheetSplit.horizontal:
        final half = row ~/ blockRows;
        y =
            half * (pageHeight / 2) +
            originY +
            (row % blockRows) * (tileHeight + rowGap);
    }
    return RectMm(x, y, tileWidth, tileHeight);
  }

  RectMm card(int column, int row) => tile(column, row).inset(bleed);

  @override
  List<Object?> get props => [
    paper,
    orientation,
    pageWidth,
    pageHeight,
    columns,
    rows,
    bleed,
    tileWidth,
    tileHeight,
    originX,
    originY,
    split,
    blockColumns,
    blockRows,
    rowGap,
    columnGap,
    blanks,
    custom,
  ];
}

enum PageSide { front, back }

/// Un emplacement : sa tuile (fond perdu compris), sa carte, l'image à y
/// poser (`null` = vide : rien n'est dessiné) et le sens de l'image. Le fond
/// perdu prolonge l'image elle-même (FT-131), il n'a plus de couleur.
class PrintSlot extends Equatable {
  const PrintSlot({
    required this.column,
    required this.row,
    required this.tile,
    required this.card,
    required this.imagePath,
    this.upsideDown = false,
    this.color = ColorCorrection.neutral,
    this.clip,
  });

  final int column;
  final int row;
  final RectMm tile;
  final RectMm card;
  final String? imagePath;

  /// Part de fond perdu (FT-131 AC-4) : fond perdu / largeur de la carte,
  /// tirée de la géométrie (arrondie au 1/10 000 de mm pour que tous les
  /// emplacements d'une grille partagent la même valeur). 0 sans fond perdu.
  double get bleed {
    if (card.width <= 0) return 0;
    final mm = ((card.x - tile.x) * 10000).round() / 10000;
    return mm <= 0 ? 0 : mm / card.width;
  }

  /// Image tournée de 180° dans `card` (FT-056) : les dos d'une page verso
  /// quand la feuille se retourne par le haut (`FlipHinge.rotatesBacks`). La
  /// tuile de fond perdu, elle, ne tourne pas.
  final bool upsideDown;

  /// Couleur d'impression de l'image et de son fond perdu (FT-060).
  final ColorCorrection color;

  /// Découpe du fond perdu (FT-137, M4) : les rendus ne dessinent l'image
  /// prolongée que dans ce rectangle ; `null` : toute la tuile.
  final RectMm? clip;

  PrintSlot withColor(ColorCorrection color) => PrintSlot(
    column: column,
    row: row,
    tile: tile,
    card: card,
    imagePath: imagePath,
    upsideDown: upsideDown,
    color: color,
    clip: clip,
  );

  @override
  List<Object?> get props => [
    column,
    row,
    tile,
    card,
    imagePath,
    upsideDown,
    color,
    clip,
  ];
}

/// Texte posé sur une page (FT-060, planche couleur) : ligne de base à
/// ([x], [y]) mm, corps [size] pt, Helvetica. [anchorEnd] : [x] est la fin
/// du texte (aligné à droite). [boxed] : posé sur un fond blanc (étiquette
/// imprimée sur une carte de la planche, FT-068).
class PageText extends Equatable {
  const PageText({
    required this.x,
    required this.y,
    required this.size,
    required this.text,
    this.anchorEnd = false,
    this.boxed = false,
  });

  final double x;
  final double y;
  final double size;
  final String text;
  final bool anchorEnd;
  final bool boxed;

  /// Largeur approchée en mm (Helvetica : ≈ 0,52 × corps par caractère),
  /// celle qu'utilise le writer.
  double get widthMm => size * 0.52 * text.length * 25.4 / 72;

  @override
  List<Object?> get props => [x, y, size, text, anchorEnd, boxed];
}

/// Espace de couleur d'une pastille (FT-066).
enum SwatchSpace { gray, cmyk, rgb }

/// Pastille pleine de la bande de contrôle (planche couleur A3, FT-066),
/// peinte telle quelle, sans correction : [values] dans l'ordre de [space]
/// (`gray` : 1 composante, 1 = blanc ; `cmyk` : 4 ; `rgb` : 3), de 0 à 1.
class PageSwatch extends Equatable {
  const PageSwatch({
    required this.rect,
    required this.space,
    required this.values,
  });

  final RectMm rect;
  final SwatchSpace space;
  final List<double> values;

  @override
  List<Object?> get props => [rect, space, values];
}

class PrintPage extends Equatable {
  const PrintPage({
    required this.side,
    required this.slots,
    required this.cutMarks,
    this.cornerMarks = const [],
    this.cornerArcs = const [],
    this.cornerStyle = const CornerMarkStyle(),
    this.label,
    this.texts = const [],
    this.swatches = const [],
    this.registrationFills = const [],
  });

  final PageSide side;
  final List<PrintSlot> slots;

  /// Traits dans les marges de la feuille (FT-010).
  final List<CutSegment> cutMarks;

  /// Traits courts aux coins de chaque carte, dans la gouttière de fond
  /// perdu (FT-013) ; dessinés au-dessus des images, avec un halo blanc.
  final List<CutSegment> cornerMarks;

  /// Arcs des traits arrondis (FT-059) ; leurs amorces droites sont dans
  /// [cornerMarks].
  final List<CornerArc> cornerArcs;

  /// Dessin de [cornerMarks] et [cornerArcs] (FT-132).
  final CornerMarkStyle cornerStyle;

  /// « Verso » sur les pages de dos, `null` sinon.
  final String? label;

  /// Textes libres (planche couleur, FT-060) ; sur un tirage, seulement le
  /// nom du gabarit Silhouette des rectos (FT-081).
  final List<PageText> texts;

  /// Bande de contrôle (planche couleur A3, FT-066) ; aucune sur un tirage.
  final List<PageSwatch> swatches;

  /// Repères Silhouette (FT-081) : rectangles noirs pleins, aux rectos de la
  /// découpe Silhouette seulement.
  final List<RectMm> registrationFills;

  PrintPage withSlots(List<PrintSlot> slots) => PrintPage(
    side: side,
    slots: slots,
    cutMarks: cutMarks,
    cornerMarks: cornerMarks,
    cornerArcs: cornerArcs,
    cornerStyle: cornerStyle,
    label: label,
    texts: texts,
    swatches: swatches,
    registrationFills: registrationFills,
  );

  @override
  List<Object?> get props => [
    side,
    slots,
    cutMarks,
    cornerMarks,
    cornerArcs,
    cornerStyle,
    label,
    texts,
    swatches,
    registrationFills,
  ];
}

/// Remplissage de la dernière feuille (FT-017) : de quoi conseiller
/// « ajoutez N cartes pour la remplir ».
class SheetFill extends Equatable {
  const SheetFill({
    required this.cards,
    required this.perSheet,
    required this.sheets,
    required this.free,
    required this.paper,
  });

  /// Exemplaires physiques placés.
  final int cards;

  /// Places par feuille pour le papier et le fond perdu choisis.
  final int perSheet;

  /// Feuilles (une feuille recto-verso porte deux pages).
  final int sheets;

  /// Places libres sur la dernière feuille (0 : pleine, ou aucun plan).
  final int free;

  /// Libellé du papier (`A3`).
  final String paper;

  bool get complete => free == 0;

  @override
  List<Object?> get props => [cards, perSheet, sheets, free, paper];
}

class PrintPlan extends Equatable {
  const PrintPlan({
    required this.grid,
    required this.pages,
    required this.cardCount,
    this.duplexPageCount = 0,
  });

  final PageGrid grid;
  final List<PrintPage> pages;

  /// Exemplaires physiques placés (une DFC compte pour un).
  final int cardCount;

  /// Pages de la section recto-verso, en tête du document (FT-015) : les
  /// pages `1..duplexPageCount` s'impriment en recto-verso, les suivantes en
  /// simple face.
  final int duplexPageCount;

  int get pageCount => pages.length;

  /// Fichiers à écrire (FT-054) : le plan tel quel quand il ne porte qu'une
  /// section, sinon les planches recto-verso puis les planches simple face,
  /// dans deux documents. La frontière est celle posée par FT-015 : aucune
  /// page n'est recomposée, seulement répartie.
  List<PrintDocument> get documents {
    if (duplexPageCount == 0 || duplexPageCount == pages.length) {
      return [PrintDocument(kind: PdfDocumentKind.single, plan: this)];
    }
    return [
      PrintDocument(
        kind: PdfDocumentKind.duplex,
        plan: _part(pages.sublist(0, duplexPageCount), duplexPageCount),
      ),
      PrintDocument(
        kind: PdfDocumentKind.simplex,
        plan: _part(pages.sublist(duplexPageCount), 0),
      ),
    ];
  }

  /// Plan d'un document : même grille, ses pages, et ses propres exemplaires
  /// (une page recto porte un emplacement par exemplaire).
  PrintPlan _part(List<PrintPage> part, int duplexPages) => PrintPlan(
    grid: grid,
    pages: part,
    cardCount: part
        .where((p) => p.side == PageSide.front)
        .fold(0, (n, p) => n + p.slots.length),
    duplexPageCount: duplexPages,
  );

  /// Nombre d'images distinctes à convertir : un triplet (fichier, part de
  /// fond perdu — FT-131, correction — FT-060) par objet image du PDF
  /// (FT-011).
  /// Sert à annoncer une progression continue quand un run écrit deux
  /// fichiers.
  int get uniqueImageCount {
    final keys = <(String, double, ColorCorrection)>{};
    for (final page in pages) {
      for (final slot in page.slots) {
        final path = slot.imagePath;
        if (path != null) keys.add((path, slot.bleed, slot.color));
      }
    }
    return keys.length;
  }

  /// Remplissage de la dernière feuille : la dernière page **recto** porte
  /// les emplacements de la dernière feuille (FT-017).
  SheetFill get fill {
    final sheets = duplexPageCount ~/ 2 + (pages.length - duplexPageCount);
    final lastFront = pages.lastWhere(
      (p) => p.side == PageSide.front,
      orElse: () =>
          const PrintPage(side: PageSide.front, slots: [], cutMarks: []),
    );
    return SheetFill(
      cards: cardCount,
      perSheet: grid.perPage,
      sheets: sheets,
      free: pages.isEmpty ? 0 : grid.perPage - lastFront.slots.length,
      paper: grid.paper.label,
    );
  }

  @override
  List<Object?> get props => [grid, pages, cardCount, duplexPageCount];
}

/// Un fichier PDF à écrire (FT-054) : sa nature — qui donne le suffixe de son
/// nom — et le plan de ses seules pages.
class PrintDocument extends Equatable {
  const PrintDocument({required this.kind, required this.plan});

  final PdfDocumentKind kind;
  final PrintPlan plan;

  @override
  List<Object?> get props => [kind, plan];
}
