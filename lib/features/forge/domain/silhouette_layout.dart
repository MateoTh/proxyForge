import 'models/print_plan.dart';
import 'models/print_settings.dart';

/// Cotes de Silhouette Card Maker (FT-081) : `SPECIFICATION.md`,
/// `assets/layouts.json` et `page_manager.py` (`generate_layout`,
/// `generate_reg_mark`) au commit `0da09b7` du 2026-10-12. Les gabarits
/// `.studio3` de SCM découpent ces positions ; elles ne se recalculent pas.
///
/// Tout est en mm, sur une (demi-)feuille **paysage**, origine en haut à
/// gauche, y vers le bas.
abstract final class SilhouetteLayout {
  /// Écart entre deux cartes (`CARD_DISTANCE`).
  static const double cardGap = 1.25;

  /// Fond perdu : la moitié de l'écart, les tuiles sont jointives.
  static const double bleed = cardGap / 2;

  /// Distance du bord de la feuille au coin des repères.
  static const double inset = 10;

  /// Épaisseur des traits des repères.
  static const double thickness = 1;

  /// Côté du carré plein (motif à 3 repères), hors contour.
  static const double squareSize = 5;

  /// Longueur des amorces du milieu d'une feuille coupée en deux.
  static const double tickLength = 5;

  /// Grille d'une (demi-)feuille : 4 × 2, cartes debout.
  static const int columns = 4;
  static const int rows = 2;

  /// Petit papier d'une (demi-)feuille : A3 → A4, Tabloid → Letter.
  static PaperSize sheet(PaperSize paper) => paper.half ?? paper;

  /// Gabarit SCM à ouvrir dans Silhouette Studio, celui de la demi-feuille
  /// pour les papiers coupés en deux.
  static String templateName(PaperSize paper) => switch (sheet(paper)) {
    PaperSize.letter => 'letter-standard-v6.studio3',
    _ => 'a4-standard-v5.studio3',
  };

  /// Longueur des branches des L (`registration.length` de la mise en page).
  static double markLength(PaperSize paper) => switch (sheet(paper)) {
    PaperSize.letter => 8.04,
    _ => 9.4,
  };

  /// Les 5 rectangles pleins du motif à 3 repères d'une (demi-)feuille
  /// [width] × [height] décalée de [dy] : carré en haut à gauche, L en bas à
  /// gauche et en haut à droite. SCM trace des traits de [thickness] mm aux
  /// extrémités « projecting » (matplotlib) : chaque branche déborde de
  /// e / 2 au départ, le carré de e / 2 tout autour. Le texte de la spec SCM
  /// dit « centre du carré à 10 mm » ; son code pose le **coin** à 10 mm —
  /// le code prime.
  static List<RectMm> registrationFills(
    PaperSize paper, {
    required double width,
    required double height,
    double dy = 0,
  }) {
    const i = inset;
    const e = thickness;
    final l = markLength(paper);
    return [
      RectMm(i - e / 2, i - e / 2 + dy, squareSize + e, squareSize + e),
      RectMm(i - e / 2, height - i - e / 2 + dy, l + e / 2, e),
      RectMm(i - e / 2, height - i - l + dy, e, l + e / 2),
      RectMm(width - i - l, i - e / 2 + dy, l + e / 2, e),
      RectMm(width - i - e / 2, i - e / 2 + dy, e, l + e / 2),
    ];
  }
}
