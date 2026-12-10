import 'package:equatable/equatable.dart';

/// Taille physique d'une carte d'un jeu, en mm (EN-006). Elle pilote la
/// planche, les repères de coupe, le cadrage des designs et les vignettes.
class CardFormat extends Equatable {
  const CardFormat({
    required this.widthMm,
    required this.heightMm,
    required this.cornerRadiusMm,
  });

  /// Taille officielle d'une carte Magic (celle de Proxxied) ; l'arrondi est
  /// mesuré sur les images Scryfall.
  static const magic = CardFormat(
    widthMm: 63,
    heightMm: 88,
    cornerRadiusMm: 2.7,
  );

  /// Taille officielle d'une carte Pokémon (FT-112) ; l'arrondi est mesuré
  /// sur les images TCGdex (24 px sur 600, 2,5 mm).
  static const pokemon = CardFormat(
    widthMm: 63,
    heightMm: 88,
    cornerRadiusMm: 2.5,
  );

  /// EN-007 : les formats des jeux à venir. Les arrondis viennent des
  /// cadrages (`refs/multi-jeux/CADRAGE-*.md`) ; la FT de chaque jeu les
  /// mesure sur ses images.
  static const lorcana = CardFormat(
    widthMm: 63,
    heightMm: 88,
    cornerRadiusMm: 3,
  );
  static const onePiece = CardFormat(
    widthMm: 63,
    heightMm: 88,
    cornerRadiusMm: 2.5,
  );

  /// Yu-Gi-Oh! est plus petite que les autres : 59 × 86 mm.
  static const yugioh = CardFormat(
    widthMm: 59,
    heightMm: 86,
    cornerRadiusMm: 1,
  );
  static const riftbound = CardFormat(
    widthMm: 63,
    heightMm: 88,
    cornerRadiusMm: 2.5,
  );

  final double widthMm;
  final double heightMm;
  final double cornerRadiusMm;

  /// Largeur sur hauteur.
  double get aspectRatio => widthMm / heightMm;

  /// « 63 × 88 mm » ; une décimale s'écrit avec une virgule.
  String get label => '${_mm(widthMm)} × ${_mm(heightMm)} mm';

  static String _mm(double v) => v == v.roundToDouble()
      ? v.toInt().toString()
      : v.toString().replaceAll('.', ',');

  @override
  List<Object?> get props => [widthMm, heightMm, cornerRadiusMm];
}
