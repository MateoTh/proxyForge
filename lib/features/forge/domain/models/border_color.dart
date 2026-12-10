/// Couleur de bordure d'une impression (Magic : `border_color` Scryfall,
/// lue par `ScryfallCardMapper.borderColorOf`), utilisée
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
}
