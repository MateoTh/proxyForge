import 'package:equatable/equatable.dart';

import '../game/card_format.dart';
import '../print_planner.dart';
import '../silhouette_layout.dart';
import 'print_plan.dart';
import 'print_settings.dart';

/// Un emplacement de la grille : (colonne, ligne), à partir de 0.
typedef SlotPos = (int, int);

/// Disposition perso (FT-137) : une grille réglable faite pour un papier,
/// copiée d'une disposition existante (M2). Les écarts se mesurent **entre
/// les traits de coupe** (M4) ; le décalage va du centre de la grille de
/// traits de coupe au centre de la feuille. La taille des cartes vient du jeu
/// (Q7), le fond perdu du réglage d'Impression. Tout est en mm.
class CustomLayout extends Equatable {
  const CustomLayout({
    required this.id,
    required this.name,
    required this.kind,
    required this.paper,
    required this.orientation,
    required this.columns,
    required this.rows,
    required this.gapX,
    required this.gapY,
    this.offsetX = 0,
    this.offsetY = 0,
    this.blanks = const {},
  });

  /// Copie de la disposition fixe [layout] telle qu'elle se met en page sur
  /// [paper] avec [bleed] (Q2, Q3) : même orientation, mêmes colonnes ×
  /// lignes (totales en A3 et Tabloid), écarts qui redonnent ses traits de
  /// coupe — Massicot 2 × fond perdu, Presse la gouttière la plus large qui
  /// tient avec la marge de l'app, Silhouette 1,25 mm.
  factory CustomLayout.copyOf(
    CutLayout layout, {
    required PaperSize paper,
    required Bleed bleed,
    CardFormat format = CardFormat.magic,
    required String id,
    required String name,
  }) {
    final fixed = PrintPlanner.grid(
      paper,
      bleed,
      layout: layout,
      format: format,
    );
    final b = bleed.mm;
    final gap = layout == CutLayout.silhouette
        ? SilhouetteLayout.cardGap
        : 2 * b;
    var gapY = gap;
    if (layout == CutLayout.press && fixed.rows > 1) {
      final (_, height) = pageSizeOf(paper, fixed.orientation);
      final room =
          height -
          2 * PrintPlanner.minMargin -
          fixed.rows * format.heightMm -
          2 * b;
      gapY = floorToStep(room / (fixed.rows - 1));
    }
    return CustomLayout(
      id: id,
      name: name,
      kind: layout,
      paper: paper,
      orientation: fixed.orientation,
      columns: _clampCount(fixed.columns),
      rows: _clampCount(fixed.rows),
      gapX: clampGap(gap),
      gapY: clampGap(gapY),
    );
  }

  /// Bornes (D1) et pas de saisie (M5).
  static const int maxCount = 12;
  static const double maxGap = 50;
  static const double maxOffset = 50;
  static const double keyStep = 0.05;
  static const double buttonStep = 0.5;

  final String id;
  final String name;

  /// Type de découpe hérité de l'origine (Q5) : traits, repères, export.
  final CutLayout kind;

  /// Papier pour lequel elle est faite, qu'elle garde (M6).
  final PaperSize paper;
  final PageOrientation orientation;
  final int columns;
  final int rows;

  /// Écarts entre les traits de coupe de deux cartes voisines.
  final double gapX;
  final double gapY;

  /// Décalage de la grille ; pour une copie de Silhouette, un calage de
  /// l'impression seule (Q11).
  final double offsetX;
  final double offsetY;

  /// Emplacements laissés vides (D3), rangés par (colonne, ligne).
  final Set<SlotPos> blanks;

  /// Taille de la feuille dans son orientation, en mm.
  (double, double) get pageSize => pageSizeOf(paper, orientation);

  static (double, double) pageSizeOf(
    PaperSize paper,
    PageOrientation orientation,
  ) => orientation == PageOrientation.portrait
      ? (paper.widthMm, paper.heightMm)
      : (paper.heightMm, paper.widthMm);

  /// Emplacements utilisables, dans l'ordre de lecture.
  List<SlotPos> get positions => [
    for (var r = 0; r < rows; r++)
      for (var c = 0; c < columns; c++)
        if (!blanks.contains((c, r))) (c, r),
  ];

  /// Cartes par planche (Q6) : un emplacement vide ne compte pas.
  int get capacity => columns * rows - blanks.length;

  bool isBlank(SlotPos pos) => blanks.contains(pos);

  /// Numéro affiché d'un emplacement, dans l'ordre de lecture (supposition 6).
  int slotNumber(SlotPos pos) => pos.$2 * columns + pos.$1 + 1;

  /// Arrondi au 0,05 mm le plus proche (D2), en nombre entier de pas pour
  /// éviter `0.15000000000000002`.
  static double snap(double mm) => (mm * 20).round() / 20;

  /// Arrondi au 0,05 mm inférieur, tolérant aux erreurs binaires (29,9 et
  /// non 29,85).
  static double floorToStep(double mm) => (mm * 20 + 1e-6).floor() / 20;

  static double clampGap(double mm) => snap(mm.clamp(0, maxGap).toDouble());

  static double clampOffset(double mm) =>
      snap(mm.clamp(-maxOffset, maxOffset).toDouble());

  static int _clampCount(int n) => n.clamp(1, maxCount);

  /// [base], sinon « [base] 2 », « [base] 3 »… (D4), casse ignorée.
  static String uniqueName(String base, Iterable<String> taken) {
    final used = {for (final t in taken) t.trim().toLowerCase()};
    if (!used.contains(base.trim().toLowerCase())) return base;
    for (var n = 2; ; n++) {
      final candidate = '$base $n';
      if (!used.contains(candidate.toLowerCase())) return candidate;
    }
  }

  CustomLayout withName(String name) => _copy(name: name);

  CustomLayout withColumns(int n) => _copy(columns: _clampCount(n));

  CustomLayout withRows(int n) => _copy(rows: _clampCount(n));

  CustomLayout withGapX(double mm) => _copy(gapX: clampGap(mm));

  CustomLayout withGapY(double mm) => _copy(gapY: clampGap(mm));

  CustomLayout withOffsetX(double mm) => _copy(offsetX: clampOffset(mm));

  CustomLayout withOffsetY(double mm) => _copy(offsetY: clampOffset(mm));

  /// D8 : orientation verrouillée pour une copie de Silhouette ; colonnes et
  /// lignes gardées.
  CustomLayout withOrientation(PageOrientation orientation) =>
      kind == CutLayout.silhouette ? this : _copy(orientation: orientation);

  CustomLayout recentred() => _copy(offsetX: 0, offsetY: 0);

  /// Vide ou remplit un emplacement ; le dernier utilisable ne se vide pas.
  CustomLayout toggleBlank(SlotPos pos) {
    final (c, r) = pos;
    if (c < 0 || r < 0 || c >= columns || r >= rows) return this;
    if (blanks.contains(pos)) return _copy(blanks: {...blanks}..remove(pos));
    if (capacity <= 1) return this;
    return _copy(blanks: {...blanks, pos});
  }

  CustomLayout filled() => _copy(blanks: const {});

  /// Même disposition sous un autre identifiant et un autre nom ; [paper]
  /// la refait pour un autre papier (supposition 10 : dupliquer une perso
  /// grisée la copie pour le papier en cours).
  CustomLayout duplicate({
    required String id,
    required String name,
    PaperSize? paper,
  }) => _copy(id: id, name: name, paper: paper);

  CustomLayout _copy({
    String? id,
    String? name,
    PaperSize? paper,
    PageOrientation? orientation,
    int? columns,
    int? rows,
    double? gapX,
    double? gapY,
    double? offsetX,
    double? offsetY,
    Set<SlotPos>? blanks,
  }) {
    final c = columns ?? this.columns;
    final r = rows ?? this.rows;
    // D3 : un vide qui n'existe plus disparaît ; jamais de grille sans
    // emplacement utilisable.
    var kept = {
      for (final (bc, br) in blanks ?? this.blanks)
        if (bc < c && br < r) (bc, br),
    };
    if (kept.length >= c * r) kept = const {};
    return CustomLayout(
      id: id ?? this.id,
      name: name ?? this.name,
      kind: kind,
      paper: paper ?? this.paper,
      orientation: orientation ?? this.orientation,
      columns: c,
      rows: r,
      gapX: gapX ?? this.gapX,
      gapY: gapY ?? this.gapY,
      offsetX: offsetX ?? this.offsetX,
      offsetY: offsetY ?? this.offsetY,
      blanks: kept,
    );
  }

  @override
  List<Object?> get props => [
    id,
    name,
    kind,
    paper,
    orientation,
    columns,
    rows,
    gapX,
    gapY,
    offsetX,
    offsetY,
    blanks,
  ];
}
