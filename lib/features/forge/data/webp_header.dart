/// Taille d'une image WebP lue dans ses premiers octets (FT-082) : de quoi
/// écarter une image Gatherer trop petite sans la télécharger. `null` si
/// l'en-tête n'est pas reconnu. Formats : `VP8 ` (avec perte), `VP8L` (sans
/// perte), `VP8X` (étendu).
(int, int)? webpSize(List<int> b) {
  if (b.length < 30) return null;
  String tag(int at) => String.fromCharCodes(b.sublist(at, at + 4));
  if (tag(0) != 'RIFF' || tag(8) != 'WEBP') return null;
  int le16(int at) => b[at] | b[at + 1] << 8;
  int le24(int at) => b[at] | b[at + 1] << 8 | b[at + 2] << 16;
  switch (tag(12)) {
    case 'VP8 ':
      // Trame clé : 3 octets d'étiquette, code de départ 9d 01 2a.
      if (b[23] != 0x9d || b[24] != 0x01 || b[25] != 0x2a) return null;
      return (le16(26) & 0x3fff, le16(28) & 0x3fff);
    case 'VP8L':
      if (b[20] != 0x2f) return null;
      final bits = b[21] | b[22] << 8 | b[23] << 16 | b[24] << 24;
      return ((bits & 0x3fff) + 1, ((bits >> 14) & 0x3fff) + 1);
    case 'VP8X':
      return (le24(24) + 1, le24(27) + 1);
  }
  return null;
}
