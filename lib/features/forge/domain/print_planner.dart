import 'dart:math' as math;

import 'color_correction.dart';
import 'deck_copies.dart';
import 'game/card_format.dart';
import 'models/card_face.dart';
import 'models/custom_layout.dart';
import 'models/deck_entry.dart';
import 'models/layout_check.dart';
import 'models/print_plan.dart';
import 'models/print_settings.dart';
import 'models/resolved_card.dart';
import 'printed_sides.dart';
import 'sheet_texts.dart';
import 'silhouette_layout.dart';
import '../../../l10n/fr/sheet_texts_fr.dart';

/// Mise en page d'impression, pure (FT-010) : papier + fond perdu → grille
/// centrée (orientation qui place le plus de cartes, portrait à égalité) ;
/// decklist + cartes résolues + images + réglages → pages ordonnées, avec
/// pages verso en miroir en recto-verso, traits de coupe dans les marges.
/// Tout est en mm, origine en haut à gauche, y vers le bas.
class PrintPlanner {
  const PrintPlanner({
    this.format = CardFormat.magic,
    this.texts = const SheetTextsFr(),
  });

  /// Taille des cartes du jeu (EN-006) ; Magic : 63 × 88 mm.
  final CardFormat format;

  /// Marge minimale de chaque côté : ce qui ne tient pas réduit la grille.
  static const double minMargin = 4;

  /// Zone imprimable d'une disposition perso (FT-137, Q12) : la marge de
  /// l'app, pour qu'aucune copie d'une fixe n'avertisse.
  static const double printableMargin = minMargin;

  /// Textes imprimés (FT-130, Q1) : français par défaut, ou la langue de
  /// l'app pour les planches couleur et de calibrage.
  final SheetTexts texts;

  /// Nom du fichier de la planche de calibrage (FT-057), écrasé à chaque
  /// génération : c'est un consommable d'atelier.
  static const String calibrationFileName = 'proxyforge-calibrage.pdf';

  /// Nom du fichier de la planche couleur (FT-060), écrasé à chaque appui.
  static const String colorSheetFileName = 'proxyforge-planche-couleur.pdf';

  /// Espaces de la grille 3 × 3 de la planche couleur (FT-061).
  static const double _sheetGapX = 3;
  static const double _sheetGapY = 1.5;

  /// Planche A3 (FT-066) : un peu plus d'air entre les lignes pour le
  /// libellé de chaque case, et entre les pastilles de la bande.
  static const double _largeSheetGapY = 3.5;
  static const double _swatchGap = 1;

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
    CutLayout layout = CutLayout.guillotine,
    CardFormat format = CardFormat.magic,
  }) {
    if (layout == CutLayout.press) {
      return _pressGrid(paper, bleed, format);
    }
    if (layout == CutLayout.silhouette) {
      return _silhouetteGrid(paper, format);
    }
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
        format,
      );
      landscape = _grid(
        paper,
        bleed,
        PageOrientation.landscape,
        paper.heightMm,
        paper.widthMm,
        format,
      );
    } else {
      portrait = _split(paper, half, bleed, PageOrientation.portrait, format);
      landscape = _split(paper, half, bleed, PageOrientation.landscape, format);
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
    CardFormat format,
  ) {
    final sideBySide = orientation == PageOrientation.landscape;
    final block = sideBySide
        ? _grid(
            half,
            bleed,
            PageOrientation.portrait,
            half.widthMm,
            half.heightMm,
            format,
          )
        : _grid(
            half,
            bleed,
            PageOrientation.landscape,
            half.heightMm,
            half.widthMm,
            format,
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
    CardFormat format,
  ) {
    final tileWidth = format.widthMm + 2 * bleed.mm;
    final tileHeight = format.heightMm + 2 * bleed.mm;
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

  /// FT-058 : 4 × 2 paysage sur le petit papier (A4 / Letter), cartes
  /// debout, gouttière maximale entre les deux bandes ; A3 / Tabloid =
  /// deux de ces feuilles empilées.
  static const double pressGuideMm = 10;

  static PageGrid _pressGrid(PaperSize paper, Bleed bleed, CardFormat format) {
    final half = paper.half;
    final block = _pressBlock(half ?? paper, bleed, format);
    if (half == null) return block;
    return PageGrid(
      paper: paper,
      orientation: PageOrientation.portrait,
      pageWidth: block.pageWidth,
      pageHeight: block.pageHeight * 2,
      columns: block.columns,
      rows: block.rows * 2,
      bleed: block.bleed,
      tileWidth: block.tileWidth,
      tileHeight: block.tileHeight,
      originX: block.originX,
      originY: block.originY,
      split: SheetSplit.horizontal,
      blockColumns: block.columns,
      blockRows: block.rows,
      rowGap: block.rowGap,
    );
  }

  static PageGrid _pressBlock(PaperSize paper, Bleed bleed, CardFormat format) {
    final tileWidth = format.widthMm + 2 * bleed.mm;
    final tileHeight = format.heightMm + 2 * bleed.mm;
    final pageWidth = paper.heightMm;
    final pageHeight = paper.widthMm;
    return PageGrid(
      paper: paper,
      orientation: PageOrientation.landscape,
      pageWidth: pageWidth,
      pageHeight: pageHeight,
      columns: 4,
      rows: 2,
      bleed: bleed.mm,
      tileWidth: tileWidth,
      tileHeight: tileHeight,
      originX: (pageWidth - 4 * tileWidth) / 2,
      originY: minMargin,
      blockColumns: 4,
      blockRows: 2,
      rowGap: pageHeight - 2 * tileHeight - 2 * minMargin,
    );
  }

  /// FT-081 : 4 × 2 paysage sur le petit papier (A4 / Letter), centré sur
  /// les deux axes, cartes à 1,25 mm (cotes SCM) — le fond perdu réglé est
  /// ignoré. A3 / Tabloid = deux de ces feuilles empilées, que l'imprimeur
  /// sépare (FT-016).
  static PageGrid _silhouetteGrid(PaperSize paper, CardFormat format) {
    final half = paper.half;
    final block = _silhouetteBlock(half ?? paper, format);
    if (half == null) return block;
    return PageGrid(
      paper: paper,
      orientation: PageOrientation.portrait,
      pageWidth: block.pageWidth,
      pageHeight: block.pageHeight * 2,
      columns: block.columns,
      rows: block.rows * 2,
      bleed: block.bleed,
      tileWidth: block.tileWidth,
      tileHeight: block.tileHeight,
      originX: block.originX,
      originY: block.originY,
      split: SheetSplit.horizontal,
      blockColumns: block.columns,
      blockRows: block.rows,
    );
  }

  static PageGrid _silhouetteBlock(PaperSize paper, CardFormat format) {
    const bleed = SilhouetteLayout.bleed;
    final tileWidth = format.widthMm + 2 * bleed;
    final tileHeight = format.heightMm + 2 * bleed;
    const columns = SilhouetteLayout.columns;
    const rows = SilhouetteLayout.rows;
    final pageWidth = paper.heightMm;
    final pageHeight = paper.widthMm;
    return PageGrid(
      paper: paper,
      orientation: PageOrientation.landscape,
      pageWidth: pageWidth,
      pageHeight: pageHeight,
      columns: columns,
      rows: rows,
      bleed: bleed,
      tileWidth: tileWidth,
      tileHeight: tileHeight,
      originX: (pageWidth - columns * tileWidth) / 2,
      originY: (pageHeight - rows * tileHeight) / 2,
      blockColumns: columns,
      blockRows: rows,
    );
  }

  /// Grille d'une disposition perso (FT-137) : une seule grille sur la
  /// feuille entière (Q3), centrée sur ses traits de coupe puis décalée ;
  /// [withOffset] à `false` donne la grille centrée (fichier de coupe d'une
  /// copie de Silhouette, Q11).
  static PageGrid customGrid(
    CustomLayout layout,
    Bleed bleed, {
    CardFormat format = CardFormat.magic,
    bool withOffset = true,
  }) {
    final b = bleed.mm;
    final w = format.widthMm;
    final h = format.heightMm;
    final (pageWidth, pageHeight) = layout.pageSize;
    final cutWidth = layout.columns * w + (layout.columns - 1) * layout.gapX;
    final cutHeight = layout.rows * h + (layout.rows - 1) * layout.gapY;
    final x0 = (pageWidth - cutWidth) / 2 + (withOffset ? layout.offsetX : 0);
    final y0 = (pageHeight - cutHeight) / 2 + (withOffset ? layout.offsetY : 0);
    return PageGrid(
      paper: layout.paper,
      orientation: layout.orientation,
      pageWidth: pageWidth,
      pageHeight: pageHeight,
      columns: layout.columns,
      rows: layout.rows,
      bleed: b,
      tileWidth: w + 2 * b,
      tileHeight: h + 2 * b,
      originX: x0 - b,
      originY: y0 - b,
      blockColumns: layout.columns,
      blockRows: layout.rows,
      columnGap: layout.gapX - 2 * b,
      rowGap: layout.gapY - 2 * b,
      blanks: layout.blanks,
      custom: true,
    );
  }

  /// Grille des réglages : la perso choisie (FT-137), sinon la fixe.
  static PageGrid gridFor(
    PrintSettings print, {
    CardFormat format = CardFormat.magic,
  }) {
    final layout = print.activeLayout;
    if (layout != null) {
      return customGrid(layout, print.bleed, format: format);
    }
    return grid(
      print.paper,
      print.bleed,
      layout: print.cutLayout,
      format: format,
    );
  }

  /// Contrôles d'une perso (FT-137 AC-3), fond perdu compris : la feuille et,
  /// pour une copie de Silhouette, la zone des repères (10 mm des bords, puis
  /// les cinq repères, D5) sont des erreurs ; la zone imprimable (Q12), un
  /// avertissement.
  static LayoutCheck check(
    CustomLayout layout,
    Bleed bleed, {
    CardFormat format = CardFormat.magic,
  }) {
    final b = bleed.mm;
    final g = customGrid(layout, bleed, format: format);
    final width =
        layout.columns * format.widthMm +
        (layout.columns - 1) * layout.gapX +
        2 * b;
    final height =
        layout.rows * format.heightMm + (layout.rows - 1) * layout.gapY + 2 * b;
    final left = g.originX;
    final top = g.originY;
    final right = left + width;
    final bottom = top + height;
    Overflow inside(double margin) => Overflow(
      left: _ceilStep(margin - left),
      top: _ceilStep(margin - top),
      right: _ceilStep(right - (g.pageWidth - margin)),
      bottom: _ceilStep(bottom - (g.pageHeight - margin)),
    );
    var marks = const Overflow();
    if (layout.kind == CutLayout.silhouette) {
      marks = inside(SilhouetteLayout.inset);
      if (!marks.any) {
        // D5 : dans la zone, mais pas sur les repères. Chaque repère touché
        // compte sur le côté le plus court à dégager.
        var l = 0.0, t = 0.0, r = 0.0, bo = 0.0;
        for (final m in SilhouetteLayout.registrationFills(
          layout.paper,
          width: g.pageWidth,
          height: g.pageHeight,
        )) {
          final dx = math.min(right - m.x, m.right - left);
          final dy = math.min(bottom - m.y, m.bottom - top);
          if (dx <= _epsilon || dy <= _epsilon) continue;
          final cx = m.x + m.width / 2;
          final cy = m.y + m.height / 2;
          if (dx <= dy) {
            if (cx < (left + right) / 2) {
              l = math.max(l, m.right - left);
            } else {
              r = math.max(r, right - m.x);
            }
          } else if (cy < (top + bottom) / 2) {
            t = math.max(t, m.bottom - top);
          } else {
            bo = math.max(bo, bottom - m.y);
          }
        }
        marks = Overflow(
          left: _ceilStep(l),
          top: _ceilStep(t),
          right: _ceilStep(r),
          bottom: _ceilStep(bo),
        );
      }
    }
    return LayoutCheck(
      gridWidth: width,
      gridHeight: height,
      sheet: inside(0),
      printable: inside(printableMargin),
      marks: marks,
    );
  }

  /// Dépassement arrondi au 0,05 mm supérieur ; 0 sans dépassement.
  static double _ceilStep(double mm) =>
      mm <= _epsilon ? 0 : ((mm - _epsilon) * 20).ceil() / 20;

  PrintPlan plan({
    required List<DeckEntry> entries,
    required Map<CardKey, ResolvedCard> resolved,
    required Map<(CardKey, FaceSide), String> images,
    required PrintSettings settings,
  }) {
    final g = gridFor(settings, format: format);
    final custom = settings.activeLayout?.name;

    // Exemplaires physiques, dans l'ordre de la decklist (FT-006) ; les
    // jetons, emblèmes et donjons après les cartes (FT-021).
    final cards = <_Copy>[];
    final extras = <_Copy>[];
    final exceptions = sidesExceptions(entries, resolved);
    for (final spec in mergedCopies(entries, resolved)) {
      var front = images[(spec.front, FaceSide.front)];
      final card = resolved[spec.front]!;
      String? back;
      if (spec.back case final backKey?) {
        // FT-023 : un autre jeton au dos — deux jetons choisis, hors
        // « Cartes à deux côtés » (FT-132, Q3.1).
        back = images[(backKey, FaceSide.front)];
      } else if (card.faces.any((f) => f.side == FaceSide.back)) {
        // FT-132 (Q3) : carte à deux faces de jeu, de la source ou d'un
        // design perso à verso. « Avant » / « Arrière » n'impriment que
        // cette face, comme une carte à une face (dos choisi au verso).
        final backFace = images[(spec.front, FaceSide.back)];
        // FT-139 : l'exception de la carte passe avant le réglage du deck.
        switch (exceptions[spec.front] ?? settings.twoSided) {
          case TwoSidedPrint.both:
            back = backFace;
          case TwoSidedPrint.front:
            break;
          case TwoSidedPrint.back:
            front = backFace ?? front;
        }
      }
      // FT-139 (Q7) : seule la face imprimée est téléchargée.
      if (front == null) continue;
      final target = card.kind.isExtra ? extras : cards;
      for (var i = 0; i < spec.qty; i++) {
        target.add(_Copy(front, back));
      }
    }
    final copies = [...cards, ...extras];

    final silhouette = settings.cutLayout == CutLayout.silhouette;
    final marks = _frontMarks(g, settings);
    // FT-081 : en Silhouette, la machine découpe — ni traits aux cartes ni
    // repères d'angle FT-057, qui brouilleraient le capteur. FT-132 (E2) : les
    // traits aux cartes ne dépendent plus des traits de coupe.
    final corners = silhouette ? CardMarks.none : settings.cardMarks;
    final markings = _Markings(
      marks,
      corners,
      registration: !silhouette,
      length: settings.cardMarkLength,
      style: CornerMarkStyle.of(settings),
    );
    final color = settings.colorCorrection;
    if (settings.duplex == Duplex.off) {
      final pages = _simplex(g, copies, markings);
      return PrintPlan(
        grid: g,
        pages: _colored(
          silhouette ? _silhouette(g, pages, null, custom: custom) : pages,
          color,
        ),
        cardCount: copies.length,
      );
    }
    final (pages, duplexPageCount) = _duplex(g, copies, markings, settings);
    return PrintPlan(
      grid: g,
      pages: _colored(
        silhouette ? _silhouette(g, pages, null, custom: custom) : pages,
        color,
      ),
      cardCount: copies.length,
      duplexPageCount: duplexPageCount,
    );
  }

  /// Traits des rectos : ceux de la découpe, ou rien sans traits ; en
  /// Silhouette, seulement les amorces du milieu (FT-081), quel que soit le
  /// réglage — elles servent à l'imprimeur, pas à la machine.
  static List<CutSegment> _frontMarks(PageGrid g, PrintSettings settings) =>
      switch (settings.cutLayout) {
        CutLayout.silhouette => _silhouetteTicks(g),
        _ when settings.cutMarks == CutMarks.none => const [],
        CutLayout.press => g.custom ? _customPressGuides(g) : _pressCutMarks(g),
        CutLayout.guillotine => g.custom ? _customCutMarks(g) : _cutMarks(g),
      };

  /// Massicot perso (FT-137, Q5) : un trait de marge par trait de coupe, du
  /// bord de la feuille aux cartes extrêmes (et non plus symétriques).
  static List<CutSegment> _customCutMarks(PageGrid g) {
    final xs = <double>[];
    for (var c = 0; c < g.columns; c++) {
      _addUnique(xs, g.card(c, 0).x);
      _addUnique(xs, g.card(c, 0).right);
    }
    final ys = <double>[];
    for (var r = 0; r < g.rows; r++) {
      _addUnique(ys, g.card(0, r).y);
      _addUnique(ys, g.card(0, r).bottom);
    }
    final top = g.card(0, 0).y;
    final bottom = g.card(0, g.rows - 1).bottom;
    final left = g.card(0, 0).x;
    final right = g.card(g.columns - 1, 0).right;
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

  /// Presse perso (FT-137, Q5) : dans chaque gouttière d'au moins deux fois
  /// [pressGuideMm] entre deux lignes, les deux guides pleine largeur à
  /// [pressGuideMm] des cartes ; rien dans une gouttière plus étroite.
  static List<CutSegment> _customPressGuides(PageGrid g) {
    final ys = <double>[];
    for (var r = 0; r < g.rows - 1; r++) {
      final above = g.card(0, r).bottom;
      final below = g.card(0, r + 1).y;
      if (below - above < 2 * pressGuideMm - _epsilon) continue;
      _addUnique(ys, above + pressGuideMm);
      _addUnique(ys, below - pressGuideMm);
    }
    return [
      for (final y in ys) CutSegment(PointMm(0, y), PointMm(g.pageWidth, y)),
    ];
  }

  /// FT-081 : sur une feuille coupée en deux, deux amorces de 5 mm sur la
  /// ligne de coupe, aux bords — un trait plein resterait au bord de l'A4 si
  /// la coupe déviait, près des repères.
  static List<CutSegment> _silhouetteTicks(PageGrid g) {
    if (g.split != SheetSplit.horizontal) return const [];
    final y = g.pageHeight / 2;
    const t = SilhouetteLayout.tickLength;
    return [
      CutSegment(PointMm(0, y), PointMm(t, y)),
      CutSegment(PointMm(g.pageWidth - t, y), PointMm(g.pageWidth, y)),
    ];
  }

  /// FT-081 : chaque recto reçoit, par (demi-)feuille, les repères
  /// Silhouette et le nom du gabarit ; [what] suit le nom (`feuille <n>` sur
  /// un tirage, `calibrage` sur la planche). Les versos ne portent rien.
  ///
  /// FT-137 (P1) : une perso [custom] nomme sa disposition, dont le fichier
  /// de coupe s'exporte, au lieu du gabarit SCM qui ne coupe plus ses
  /// positions.
  List<PrintPage> _silhouette(
    PageGrid g,
    List<PrintPage> pages,
    String? what, {
    String? custom,
  }) {
    var sheet = 0;
    return [
      for (final page in pages)
        if (page.side == PageSide.back)
          page
        else
          _withSilhouette(
            g,
            page,
            what ?? texts.silhouetteSheet(++sheet),
            custom,
          ),
    ];
  }

  PrintPage _withSilhouette(
    PageGrid g,
    PrintPage page,
    String what,
    String? custom,
  ) {
    final split = g.split == SheetSplit.horizontal;
    final h = split ? g.pageHeight / 2 : g.pageHeight;
    final template = SilhouetteLayout.templateName(g.paper);
    String label(String suffix) => custom == null
        ? texts.silhouetteTemplate(template, what, suffix)
        : texts.silhouetteCutFile(custom, what, suffix);
    final halves = split
        ? [(0.0, texts.halfTop), (h, texts.halfBottom)]
        : [(0.0, '')];
    return PrintPage(
      side: page.side,
      slots: page.slots,
      cutMarks: page.cutMarks,
      cornerMarks: page.cornerMarks,
      cornerArcs: page.cornerArcs,
      label: page.label,
      texts: [
        for (final (dy, suffix) in halves)
          _centered(label(suffix), g.pageWidth / 2, dy + h - 7),
      ],
      swatches: page.swatches,
      registrationFills: [
        for (final (dy, _) in halves)
          ...SilhouetteLayout.registrationFills(
            g.paper,
            width: g.pageWidth,
            height: h,
            dy: dy,
          ),
      ],
    );
  }

  /// Texte de 7 pt centré sur [cx] (largeur approchée du writer).
  static PageText _centered(String text, double cx, double y) {
    final width = PageText(x: 0, y: 0, size: 7, text: text).widthMm;
    return PageText(x: cx - width / 2, y: y, size: 7, text: text);
  }

  /// FT-060 : chaque case avec image (carte, jeton, dos) porte la couleur
  /// d'impression réglée ; Neutre laisse les pages telles quelles.
  static List<PrintPage> _colored(
    List<PrintPage> pages,
    ColorCorrection color,
  ) {
    if (color.isNeutral) return pages;
    return [
      for (final page in pages)
        page.withSlots([
          for (final s in page.slots)
            s.imagePath == null ? s : s.withColor(color),
        ]),
    ];
  }

  /// Planche couleur (FT-060, grille 3 × 3 depuis FT-061) : **une** page
  /// portrait au format du papier réglé, la carte d'exemple 9 fois en taille
  /// réelle — l'upscale en lignes ([rows] : `Sans`, `×2`, `×4`), la couleur
  /// en colonnes (`Neutre`, `Lumineux`, `Vif`, ou `Actuel` en Personnalisé).
  /// Chaque case combine sa ligne et sa colonne. On l'imprime, on la
  /// plastifie, on compare, puis on choisit. Ni fond perdu ni trait.
  PrintPlan colorSheetPlan(
    PrintSettings settings, {
    required List<ColorSheetRow> rows,
    required String title,
    required String model,
  }) {
    final paper = settings.paper;
    // FT-066 : les grands papiers (ceux qui se coupent en deux) portent la
    // grille tons × vibrance et la bande de contrôle.
    if (paper.half != null) {
      return _largeColorSheet(paper, rows: rows, title: title, model: model);
    }
    final w = paper.widthMm < paper.heightMm ? paper.widthMm : paper.heightMm;
    final h = paper.widthMm < paper.heightMm ? paper.heightMm : paper.widthMm;
    final custom = settings.colorPreset == ColorPreset.custom;
    final columns = <(String, ColorCorrection)>[
      (this.texts.columnNeutral, ColorCorrection.neutral),
      (this.texts.columnBright, ColorPreset.bright.fixed!),
      custom
          ? (this.texts.columnCurrent, settings.colorCorrection)
          : (this.texts.columnVivid, ColorPreset.vivid.fixed!),
    ];
    final n = columns.length;
    final m = rows.length;
    final blockW = n * format.widthMm + (n - 1) * _sheetGapX;
    final blockH = m * format.heightMm + (m - 1) * _sheetGapY;
    final x0 = (w - blockW) / 2;
    // Un peu plus de place en haut, pour l'en-tête et les colonnes.
    final y0 = (h - blockH) / 2 + 2;
    final slots = <PrintSlot>[];
    final texts = <PageText>[
      PageText(
        x: x0,
        y: y0 - 6,
        size: 9,
        text: this.texts.colorSheetHeader(title),
      ),
    ];
    for (var c = 0; c < n; c++) {
      final (name, color) = columns[c];
      texts.add(
        PageText(
          x: x0 + c * (format.widthMm + _sheetGapX),
          y: y0 - 1.5,
          size: 8,
          text: this.texts.columnHeader(name, color),
        ),
      );
    }
    for (var r = 0; r < m; r++) {
      final row = rows[r];
      final y = y0 + r * (format.heightMm + _sheetGapY);
      texts.add(
        PageText(
          x: x0 - 1.5,
          y: y + format.heightMm / 2,
          size: 7,
          text: this.texts.rowLabel(row.label),
          anchorEnd: true,
        ),
      );
      if (row.missing case final reason?) {
        texts.add(
          PageText(
            x: x0 + 4,
            y: y + format.heightMm / 2,
            size: 8,
            text: this.texts.missingRow(row.label, reason),
          ),
        );
      }
      for (var c = 0; c < n; c++) {
        final rect = RectMm(
          x0 + c * (format.widthMm + _sheetGapX),
          y,
          format.widthMm,
          format.heightMm,
        );
        slots.add(
          PrintSlot(
            column: c,
            row: r,
            tile: rect,
            card: rect,
            imagePath: row.imagePath,
            color: columns[c].$2,
          ),
        );
        if (row.imagePath != null) {
          final (name, color) = columns[c];
          texts.add(
            _cardLabel(
              rect,
              '${_upscaleName(row)} · $name · ${_values(color)}',
            ),
          );
        }
      }
    }
    texts.add(
      PageText(
        x: x0,
        y: y0 + blockH + 5,
        size: 7,
        text: this.texts.smallFooter(paper.label, model),
      ),
    );
    return PrintPlan(
      grid: PageGrid(
        paper: paper,
        orientation: PageOrientation.portrait,
        pageWidth: w,
        pageHeight: h,
        columns: n,
        rows: m,
        bleed: 0,
        tileWidth: format.widthMm,
        tileHeight: format.heightMm,
        originX: x0,
        originY: y0,
        blockColumns: n,
        blockRows: m,
      ),
      pages: [
        PrintPage(
          side: PageSide.front,
          slots: slots,
          cutMarks: const [],
          texts: texts,
        ),
      ],
      cardCount: slots.where((s) => s.imagePath != null).length,
    );
  }

  /// Étiquette d'une case (FT-068) : sur la carte, centrée dans sa bordure
  /// basse, pour que la carte coupée garde ses valeurs.
  static PageText _cardLabel(RectMm card, String text) {
    final probe = PageText(x: 0, y: 0, size: 5, text: text);
    return PageText(
      x: card.x + (card.width - probe.widthMm) / 2,
      y: card.bottom - 1.5,
      size: 5,
      text: text,
      boxed: true,
    );
  }

  /// `Sans upscale`, `×2`, `×2 · illustration 30 %` (FT-063)…
  String _upscaleName(ColorSheetRow row) => row.label == 'Sans'
      ? texts.noUpscaleName
      : row.illustration < 100
      ? texts.illustrationName(row.label, row.illustration)
      : row.label;

  /// `Tons +15 · Vibrance +40 %`.
  String _values(ColorCorrection c) => texts.cardValues(c);

  /// Planche couleur des grands papiers (FT-066, A3 / Tabloid) : **une**
  /// page portrait, la carte d'exemple 16 fois en taille réelle, à l'upscale
  /// le plus fort disponible ([rows] : la dernière ligne qui a une image). Les
  /// tons moyens en lignes (0 → 30), la vibrance en colonnes (0 → 60 %),
  /// chaque case titrée de ses valeurs, à reporter dans Personnalisé. Sous la
  /// grille, une bande de contrôle pour l'imprimeur : gris de 0 à 100 %
  /// d'encre, CMJN purs, RVB.
  PrintPlan _largeColorSheet(
    PaperSize paper, {
    required List<ColorSheetRow> rows,
    required String title,
    required String model,
  }) {
    const n = 4;
    const m = 4;
    final w = paper.widthMm;
    final h = paper.heightMm;
    final best = rows.lastWhere(
      (r) => r.imagePath != null,
      orElse: () => const ColorSheetRow('Sans'),
    );
    final upscale = _upscaleName(best);
    final footerUpscale = best.imagePath == null || best.label == 'Sans'
        ? this.texts.footerNoUpscale
        : this.texts.footerUpscale(best.label, model);
    final blockW = n * format.widthMm + (n - 1) * _sheetGapX;
    final blockH = m * format.heightMm + (m - 1) * _largeSheetGapY;
    // De la hauteur de l'en-tête (au-dessus de la grille) au pied (dessous).
    const above = 12.2;
    const below = 27;
    final x0 = (w - blockW) / 2;
    final y0 = (h - (above + blockH + below)) / 2 + above;
    final gridBottom = y0 + blockH;
    final slots = <PrintSlot>[];
    final texts = <PageText>[
      PageText(x: x0, y: y0 - 9, size: 9, text: this.texts.largeHeader(title)),
    ];
    for (var c = 0; c < n; c++) {
      texts.add(
        PageText(
          x: x0 + c * (format.widthMm + _sheetGapX),
          y: y0 - 2.5,
          size: 8,
          text: this.texts.vibranceColumn(20 * c),
        ),
      );
    }
    for (var r = 0; r < m; r++) {
      final y = y0 + r * (format.heightMm + _largeSheetGapY);
      texts.add(
        PageText(
          x: x0 - 1.5,
          y: y + format.heightMm / 2,
          size: 7,
          text: r == 0 ? '0' : '+${10 * r}',
          anchorEnd: true,
        ),
      );
      for (var c = 0; c < n; c++) {
        final color = ColorCorrection(midtones: 10 * r, vibrance: 20 * c);
        final rect = RectMm(
          x0 + c * (format.widthMm + _sheetGapX),
          y,
          format.widthMm,
          format.heightMm,
        );
        slots.add(
          PrintSlot(
            column: c,
            row: r,
            tile: rect,
            card: rect,
            imagePath: best.imagePath,
            color: color,
          ),
        );
        if (best.imagePath != null) {
          texts.add(_cardLabel(rect, '$upscale · ${_values(color)}'));
        }
      }
    }
    texts.add(
      PageText(x: x0, y: gridBottom + 8, size: 6, text: this.texts.stripTitle),
    );
    final letters = this.texts.swatchLetters;
    final patches = <(String, SwatchSpace, List<double>)>[
      for (var i = 0; i <= 10; i++)
        ('${10 * i}', SwatchSpace.gray, [1 - i / 10]),
      (letters[0], SwatchSpace.cmyk, [1, 0, 0, 0]),
      (letters[1], SwatchSpace.cmyk, [0, 1, 0, 0]),
      (letters[2], SwatchSpace.cmyk, [0, 0, 1, 0]),
      (letters[3], SwatchSpace.cmyk, [0, 0, 0, 1]),
      (letters[4], SwatchSpace.rgb, [1, 0, 0]),
      (letters[5], SwatchSpace.rgb, [0, 1, 0]),
      (letters[6], SwatchSpace.rgb, [0, 0, 1]),
    ];
    final patchW =
        (blockW - (patches.length - 1) * _swatchGap) / patches.length;
    final swatches = <PageSwatch>[];
    for (var i = 0; i < patches.length; i++) {
      final (label, space, values) = patches[i];
      final x = x0 + i * (patchW + _swatchGap);
      swatches.add(
        PageSwatch(
          rect: RectMm(x, gridBottom + 13, patchW, 8),
          space: space,
          values: values,
        ),
      );
      texts.add(
        PageText(x: x + 0.5, y: gridBottom + 11.5, size: 5, text: label),
      );
    }
    texts.add(
      PageText(
        x: x0,
        y: gridBottom + below,
        size: 7,
        text: this.texts.largeFooter(paper.label, footerUpscale),
      ),
    );
    return PrintPlan(
      grid: PageGrid(
        paper: paper,
        orientation: PageOrientation.portrait,
        pageWidth: w,
        pageHeight: h,
        columns: n,
        rows: m,
        bleed: 0,
        tileWidth: format.widthMm,
        tileHeight: format.heightMm,
        originX: x0,
        originY: y0,
        blockColumns: n,
        blockRows: m,
      ),
      pages: [
        PrintPage(
          side: PageSide.front,
          slots: slots,
          cutMarks: const [],
          texts: texts,
          swatches: swatches,
        ),
      ],
      cardCount: slots.where((s) => s.imagePath != null).length,
    );
  }

  /// Planche de calibrage (FT-057) : **une** feuille recto-verso aux cotes et
  /// aux traits exacts du projet, sans aucune carte. L'imprimeur l'imprime
  /// d'abord, découpe un angle le long des repères et cale sa machine ; sans
  /// image, elle ne coûte que les filets.
  ///
  /// Toujours deux pages, même sans recto-verso au projet : c'est la machine
  /// qu'elle cale, pas le tirage — on doit pouvoir caler avant d'activer le
  /// recto-verso. Les emplacements sont vides (`imagePath == null`) : le PDF
  /// (FT-011) et les vignettes (FT-046) ne dessinent alors ni image ni fond
  /// perdu.
  PrintPlan calibrationPlan(PrintSettings settings) {
    final g = gridFor(settings, format: format);
    // FT-137 (D6) : les emplacements vides d'une perso restent vides.
    final slots = [
      for (final (c, r) in g.positions) _slot(g, c, r, const _Face(null)),
    ];
    if (settings.cutLayout == CutLayout.silhouette) {
      // FT-081 : la machine découpe les cartes ; le contour imprimé de chaque
      // carte, au recto et au verso, montre l'écart de coupe et le décalage
      // du verso. Les contours sont symétriques : mêmes traits des deux côtés.
      final outlines = _outlines(slots);
      return PrintPlan(
        grid: g,
        pages: _silhouette(
          g,
          [
            _page(
              g,
              PageSide.front,
              slots,
              _Markings([...outlines, ..._silhouetteTicks(g)], CardMarks.none),
            ),
            _page(
              g,
              PageSide.back,
              slots,
              _Markings(outlines, CardMarks.none),
              label: texts.backLabel,
            ),
          ],
          texts.silhouetteCalibration,
          custom: settings.activeLayout?.name,
        ),
        cardCount: 0,
        duplexPageCount: 2,
      );
    }
    // FT-081 : seule feuille à porter des traits au verso — les repères
    // d'angle, pour mesurer le décalage.
    return PrintPlan(
      grid: g,
      pages: [
        _page(
          g,
          PageSide.front,
          slots,
          _Markings(
            _frontMarks(g, settings),
            settings.cardMarks,
            registration: true,
            length: settings.cardMarkLength,
            style: CornerMarkStyle.of(settings),
          ),
        ),
        _page(
          g,
          PageSide.back,
          slots,
          const _Markings([], CardMarks.none, registration: true),
          label: texts.backLabel,
        ),
      ],
      cardCount: 0,
      duplexPageCount: 2,
    );
  }

  /// Contour de chaque carte (FT-081, planche de calibrage Silhouette).
  static List<CutSegment> _outlines(List<PrintSlot> slots) {
    final segments = <CutSegment>[];
    for (final s in slots) {
      final c = s.card;
      for (final segment in [
        CutSegment(PointMm(c.x, c.y), PointMm(c.right, c.y)),
        CutSegment(PointMm(c.x, c.bottom), PointMm(c.right, c.bottom)),
        CutSegment(PointMm(c.x, c.y), PointMm(c.x, c.bottom)),
        CutSegment(PointMm(c.right, c.y), PointMm(c.right, c.bottom)),
      ]) {
        _addUniqueSegment(segments, segment);
      }
    }
    return segments;
  }

  /// Chaque face occupe un emplacement ; les traits (sauf `none`) vont sur
  /// toutes les pages : c'est l'unique face.
  List<PrintPage> _simplex(PageGrid g, List<_Copy> copies, _Markings markings) {
    final faces = <_Face>[
      for (final c in copies) ...[
        _Face(c.front),
        if (c.back != null) _Face(c.back!),
      ],
    ];
    // FT-137 : la i-ème face va dans le i-ème emplacement utilisable.
    final positions = g.positions;
    return [
      for (final chunk in _chunks(faces, g.perPage))
        _page(g, PageSide.front, [
          for (var i = 0; i < chunk.length; i++)
            _slot(g, positions[i].$1, positions[i].$2, chunk[i]),
        ], markings),
    ];
  }

  PrintPage _page(
    PageGrid g,
    PageSide side,
    List<PrintSlot> slots,
    _Markings markings, {
    String? label,
  }) => PrintPage(
    side: side,
    slots: slots,
    cutMarks: markings.registration
        ? _withRegistration(g, markings.marks)
        : markings.marks,
    cornerMarks: switch (markings.corners) {
      CardMarks.none => const [],
      CardMarks.straight => _cornerMarks(slots, markings.length),
      CardMarks.rounded => _roundedTails(
        slots,
        format.cornerRadiusMm,
        markings.length,
      ),
    },
    cornerArcs: markings.corners == CardMarks.rounded
        ? _roundedArcs(slots, format.cornerRadiusMm)
        : const [],
    cornerStyle: markings.style,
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
    _Markings markings,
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
    // FT-081 : jamais de trait au verso d'une feuille de cartes.
    const blank = _Markings([], CardMarks.none);
    // FT-137 (Q4) : la page verso d'une perso est le miroir de son recto,
    // décalage compris ; une fixe est son propre miroir.
    final backGrid = flip == null ? g : g.mirrored(flip);
    final positions = g.positions;
    final duplexPages = <PrintPage>[];
    final simplexPages = <PrintPage>[];
    for (final chunk in _chunks(ordered, g.perPage)) {
      final fronts = <PrintSlot>[];
      final backs = <PrintSlot>[];
      var anyBack = false;
      for (var i = 0; i < chunk.length; i++) {
        final (c, r) = positions[i];
        final copy = chunk[i];
        fronts.add(_slot(g, c, r, _Face(copy.front)));
        if (copy.back != null || defaultBack != null) anyBack = true;
        final back = _Face(copy.back ?? defaultBack);
        backs.add(
          _slot(
            backGrid,
            mirrorColumns ? g.columns - 1 - c : c,
            mirrorColumns ? r : g.rows - 1 - r,
            back,
            upsideDown: rotateBacks,
          ),
        );
      }
      if (anyBack) {
        duplexPages
          ..add(_page(g, PageSide.front, fronts, markings))
          ..add(_page(g, PageSide.back, backs, blank, label: texts.backLabel));
      } else {
        // Planche en simple face : le recto est l'unique face à découper.
        simplexPages.add(_page(g, PageSide.front, fronts, markings));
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
    upsideDown: upsideDown,
    clip: g.clip(column, row),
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

  /// FT-058 : calage à 10 mm du bord de carte, dans la gouttière ; milieu
  /// de feuille en pointillés. Pas de filets de colonne dans les marges.
  static List<CutSegment> _pressCutMarks(PageGrid g) {
    final ys = <double>[];
    void addY(double y) {
      if (ys.any((e) => (e - y).abs() < _epsilon)) return;
      ys.add(y);
    }

    final blocks = g.split == SheetSplit.horizontal ? 2 : 1;
    for (var block = 0; block < blocks; block++) {
      final r0 = block * g.blockRows;
      addY(g.card(0, r0).bottom + pressGuideMm);
      addY(g.card(0, r0 + g.blockRows - 1).y - pressGuideMm);
    }
    final segments = [
      for (final y in ys) CutSegment(PointMm(0, y), PointMm(g.pageWidth, y)),
    ];
    switch (g.split) {
      case SheetSplit.none:
        break;
      case SheetSplit.vertical:
        segments.add(
          CutSegment(
            PointMm(g.pageWidth / 2, 0),
            PointMm(g.pageWidth / 2, g.pageHeight),
            dashed: true,
          ),
        );
      case SheetSplit.horizontal:
        segments.add(
          CutSegment(
            PointMm(0, g.pageHeight / 2),
            PointMm(g.pageWidth, g.pageHeight / 2),
            dashed: true,
          ),
        );
    }
    return segments;
  }

  /// Repères de calage aux quatre angles de la **feuille** (FT-057) : à
  /// chaque coin extrême de la grille, le trait de marge vertical et le trait
  /// horizontal qui s'y croisent — un L dont le sommet est le coin de la carte
  /// extrême et dont les branches courent jusqu'aux bords de la feuille.
  ///
  /// L'imprimeur découpe un de ces angles et regarde de combien le verso
  /// tombe à côté du recto : la mesure suppose de voir le **même** repère des
  /// deux côtés, d'où leur présence sur les deux faces de la planche de
  /// calibrage. Depuis FT-081, les feuilles de cartes ne les portent qu'au
  /// recto, quel que soit le réglage `CutMarks`, et jamais en Silhouette. Ce
  /// sont exactement huit des traits de marge déjà produits par [_cutMarks] :
  /// aucune géométrie nouvelle.
  static List<CutSegment> registrationMarks(PageGrid g) {
    final w = g.pageWidth;
    final h = g.pageHeight;
    final marks = <CutSegment>[];
    for (final (column, row) in [
      (0, 0),
      (g.columns - 1, 0),
      (0, g.rows - 1),
      (g.columns - 1, g.rows - 1),
    ]) {
      final card = g.card(column, row);
      final onLeft = column == 0;
      final onTop = row == 0;
      final x = onLeft ? card.x : card.right;
      final y = onTop ? card.y : card.bottom;
      marks
        ..add(
          onTop
              ? CutSegment(PointMm(x, 0), PointMm(x, y))
              : CutSegment(PointMm(x, y), PointMm(x, h)),
        )
        ..add(
          onLeft
              ? CutSegment(PointMm(0, y), PointMm(x, y))
              : CutSegment(PointMm(x, y), PointMm(w, y)),
        );
    }
    return marks;
  }

  /// Les repères d'angle ajoutés aux traits d'une page, sans doublon : une
  /// page qui porte déjà le jeu complet les contient (FT-057).
  static List<CutSegment> _withRegistration(
    PageGrid g,
    List<CutSegment> marks,
  ) => [...marks, ...registrationMarks(g).where((m) => !marks.contains(m))];

  /// Longueur des traits de coin par défaut, sous le rayon des arrondisseurs
  /// d'angle courants (3 mm) : l'utilisateur arrondit ses coins, le trait
  /// disparaît. FT-132 : réglable de 1 à 6 mm (`cardMarkLength`).
  static const double cornerMarkLength = 2.5;

  /// Traits de coin (FT-013, pivot du 2026-09-09) : aux quatre coins de
  /// chaque carte, un trait horizontal et un vertical le long des bords,
  /// longs de [length] (FT-132). Indépendants du fond perdu ; deux cartes contiguës
  /// (0 mm) partagent le trait de leur bord commun. Chacun porte la normale
  /// **extérieure** de son bord (FT-052) : le rendu s'en sert pour tracer le
  /// filet hors du format fini, là où la lame passe.
  static List<CutSegment> _cornerMarks(List<PrintSlot> slots, double length) {
    final l = length;
    const up = PointMm(0, -1);
    const down = PointMm(0, 1);
    const left = PointMm(-1, 0);
    const right = PointMm(1, 0);
    final marks = <CutSegment>[];
    void add(double x1, double y1, double x2, double y2, PointMm outward) =>
        _addUniqueSegment(
          marks,
          CutSegment(PointMm(x1, y1), PointMm(x2, y2), outward: outward),
        );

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

  // Rayon du coin (FT-059) : `format.cornerRadiusMm` ; Magic : 2,7 mm,
  // mesuré sur un PNG Scryfall (31,5 px à 11,81 px/mm ≈ 2,67 mm).

  /// Amorces droites qui prolongent l'arc le long des deux bords (FT-059) :
  /// elles montrent où l'arrondi commence. Longueur d'avant FT-132, relue
  /// pour les réglages « Arrondis » déjà enregistrés (Q2.1).
  static const double roundedTailLength = 1.5;

  /// Sommet du rectangle de la carte au coin [corner].
  static PointMm _vertex(RectMm c, CardCorner corner) =>
      PointMm(corner.sx < 0 ? c.x : c.right, corner.sy < 0 ? c.y : c.bottom);

  /// Centre de l'arc du coin [corner], à [radius] des deux bords.
  static PointMm _arcCenter(RectMm c, CardCorner corner, double radius) {
    final v = _vertex(c, corner);
    return PointMm(v.x - corner.sx * radius, v.y - corner.sy * radius);
  }

  /// Arcs des traits arrondis (FT-059) : un par coin de chaque carte. Deux
  /// cartes contiguës n'en partagent aucun (quadrants opposés).
  static List<CornerArc> _roundedArcs(List<PrintSlot> slots, double radius) => [
    for (final s in slots)
      for (final corner in CardCorner.values)
        CornerArc(_arcCenter(s.card, corner, radius), radius, corner),
  ];

  /// Amorces des traits arrondis (FT-059) : à chaque coin, un trait de
  /// [length] le long de chaque bord, depuis le point où l'arc
  /// rejoint le bord. Normale extérieure et dédoublonnage comme FT-013.
  static List<CutSegment> _roundedTails(
    List<PrintSlot> slots,
    double radius,
    double length,
  ) {
    final t = length;
    final marks = <CutSegment>[];
    for (final s in slots) {
      for (final corner in CardCorner.values) {
        final v = _vertex(s.card, corner);
        final c = _arcCenter(s.card, corner, radius);
        _addUniqueSegment(
          marks,
          CutSegment(
            PointMm(v.x, c.y),
            PointMm(v.x, c.y - corner.sy * t),
            outward: PointMm(corner.sx.toDouble(), 0),
          ),
        );
        _addUniqueSegment(
          marks,
          CutSegment(
            PointMm(c.x, v.y),
            PointMm(c.x - corner.sx * t, v.y),
            outward: PointMm(0, corner.sy.toDouble()),
          ),
        );
      }
    }
    return marks;
  }

  /// Ajoute [seg] sauf s'il a déjà les mêmes extrémités : deux cartes
  /// contiguës (0 mm) partagent le trait de leur bord commun.
  static void _addUniqueSegment(List<CutSegment> marks, CutSegment seg) {
    final dup = marks.any(
      (m) =>
          (m.from.x - seg.from.x).abs() < _epsilon &&
          (m.from.y - seg.from.y).abs() < _epsilon &&
          (m.to.x - seg.to.x).abs() < _epsilon &&
          (m.to.y - seg.to.y).abs() < _epsilon,
    );
    if (!dup) marks.add(seg);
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
  const _Copy(this.front, this.back);

  final String front;
  final String? back;
}

class _Face {
  const _Face(this.path);

  final String? path;
}

/// Ligne de la planche couleur (FT-061) : son libellé (`Sans`, `×2`, `×4`),
/// l'image de la carte à ce niveau d'upscale, ou la raison de son absence
/// (`désactivé`, `indisponible`, `impossible`) — la ligne reste alors vide.
class ColorSheetRow {
  const ColorSheetRow(
    this.label, {
    this.imagePath,
    this.missing,
    this.illustration = 100,
  });

  final String label;
  final String? imagePath;
  final String? missing;

  /// Upscale de l'illustration de l'image (FT-063) : 100 = toute la carte.
  final int illustration;
}

/// Ce qu'une page porte en plus de ses images : traits de marge, traits aux
/// cartes, et repères d'angle FT-057 ([registration]).
class _Markings {
  const _Markings(
    this.marks,
    this.corners, {
    this.registration = false,
    this.length = PrintPlanner.cornerMarkLength,
    this.style = const CornerMarkStyle(),
  });

  final List<CutSegment> marks;
  final CardMarks corners;
  final bool registration;

  /// Longueur des traits droits ou des amorces des arrondis (FT-132).
  final double length;
  final CornerMarkStyle style;
}
