/// Couleur de bordure d'une impression, utilisée comme couleur de fond
/// perdu sous l'image (FT-010 AC-6). Magic : `border_color` Scryfall, lue
/// par `ScryfallCardMapper.borderColorOf` ; `borderless`, absent ou inconnu
/// → noir, la bande la moins visible sous pochette. Pokémon (FT-112) : lue
/// sur le bord de l'image téléchargée ([nearest]).
enum BorderColor {
  black(0x000000),
  white(0xFFFFFF),
  silver(0xC0C0C0),
  gold(0xD4AF37),

  /// Bordure jaune des cartes Pokémon d'avant Écarlate et Violet (FT-112).
  yellow(0xF4D23C),

  /// Gris-bleu du cadre des cartes Yu-Gi-Oh! (FT-118), posé par le jeu ;
  /// hors de [cardBorders] : [nearest] ne le propose que si on le demande.
  slate(0x5C617C);

  const BorderColor(this.rgb);

  /// `0xRRGGBB`.
  final int rgb;

  /// Les bordures que [nearest] propose par défaut : celles de Magic et de
  /// Pokémon.
  static const List<BorderColor> cardBorders = [
    black,
    white,
    silver,
    gold,
    yellow,
  ];

  /// La couleur de [palette] la plus proche de [rgb] (`0xRRGGBB`), en
  /// distance euclidienne pondérée (« redmean »), assez juste pour séparer
  /// l'argent du blanc et l'or du jaune.
  static BorderColor nearest(
    int rgb, {
    List<BorderColor> palette = cardBorders,
  }) {
    BorderColor? best;
    var bestDistance = double.infinity;
    for (final c in palette) {
      final d = _distance(rgb, c.rgb);
      if (d < bestDistance) {
        bestDistance = d;
        best = c;
      }
    }
    return best!;
  }

  static double _distance(int a, int b) {
    final r1 = (a >> 16) & 0xFF, g1 = (a >> 8) & 0xFF, b1 = a & 0xFF;
    final r2 = (b >> 16) & 0xFF, g2 = (b >> 8) & 0xFF, b2 = b & 0xFF;
    final rMean = (r1 + r2) / 2;
    final dr = r1 - r2, dg = g1 - g2, db = b1 - b2;
    return (2 + rMean / 256) * dr * dr +
        4 * dg * dg +
        (2 + (255 - rMean) / 256) * db * db;
  }
}
