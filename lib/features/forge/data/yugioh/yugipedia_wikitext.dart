/// Un artwork listé dans la page Yugipedia d'une carte : son numéro et le
/// nom du fichier de son scan.
typedef YugipediaArtwork = ({int number, String file});

final RegExp _imageField = RegExp(r'^\|\s*image\s*=(.*)$');
final RegExp _comment = RegExp(r'<!--.*?-->', dotAll: true);
final RegExp _imageFile = RegExp(
  r'\.(png|jpe?g|webp|gif)$',
  caseSensitive: false,
);

/// Le nommage des scans de cartes de Yugipedia :
/// `<Nom>-<EXT>-<LANGUE>[-<Rareté>[-<Édition>…]].png`
/// (`DarkMagician-RA05-EN-UR-1E.png`). Une illustration seule
/// (`…-VG-artwork.png`), une image d'animé ou un logo ne le suivent pas.
final RegExp _scan = RegExp(
  r'^[^-]+-[A-Za-z0-9]+-[A-Z]{2}(-[^-]+)*\.(png|jpe?g)$',
);

/// Vrai pour le fichier d'un scan de carte.
bool isYugipediaScan(String file) =>
    _scan.hasMatch(file) && !file.toLowerCase().contains('artwork');

/// Les artworks d'une carte (FT-118 AC-10), lus dans le champ `image` du
/// gabarit `CardTable2` de sa page : une ligne `n; fichier.png; …` par
/// artwork, ou un seul fichier sur la ligne du champ (artwork 1). Les
/// commentaires HTML et les lignes sans scan sont ignorés.
List<YugipediaArtwork> yugipediaArtworks(String wikitext) {
  final lines = wikitext.replaceAll(_comment, '').split('\n');
  final start = lines.indexWhere((l) => _imageField.hasMatch(l.trim()));
  if (start < 0) return const [];
  final values = <String>[
    _imageField.firstMatch(lines[start].trim())!.group(1)!,
  ];
  for (final line in lines.skip(start + 1)) {
    final t = line.trim();
    if (t.startsWith('|') || t.startsWith('}}')) break;
    values.add(t);
  }
  final out = <YugipediaArtwork>[];
  for (final value in values) {
    final parts = value.split(';').map((p) => p.trim()).toList();
    if (parts.first.isEmpty) continue;
    final number = int.tryParse(parts.first);
    final file = number == null
        ? parts.first
        : (parts.length > 1 ? parts[1] : '');
    if (!_imageFile.hasMatch(file)) continue;
    out.add((number: number ?? 1, file: file));
  }
  return out;
}
