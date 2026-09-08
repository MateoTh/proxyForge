/// Couleur de bordure d'une impression (`border_color` Scryfall), utilisée
/// comme couleur de fond perdu sous l'image (FT-010 AC-6). `borderless`,
/// absent ou inconnu → noir : la bande la moins visible sous pochette.
enum BorderColor {
  black(0x000000),
  white(0xFFFFFF),
  silver(0xC0C0C0),
  gold(0xD4AF37);

  const BorderColor(this.rgb);

  /// `0xRRGGBB`.
  final int rgb;

  static BorderColor fromScryfall(String? value) => switch (value) {
    'white' => white,
    'silver' => silver,
    'gold' => gold,
    _ => black,
  };
}
