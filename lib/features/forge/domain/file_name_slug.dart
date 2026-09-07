/// Caractères interdits dans un nom de fichier (cf. `SANITIZE` du script) :
/// `<>:"/\|?*` et les caractères de contrôle.
final RegExp _forbidden = RegExp(r'[<>:"/\\|?*\x00-\x1f]');

/// Assainit un texte pour servir de clé ou de nom de fichier : retire les
/// caractères interdits, trim, réduit les doubles espaces (une passe, comme
/// le script). Le durcissement Windows (noms réservés, point final) n'est
/// pas ici : FT-005.
String slug(String text) =>
    text.replaceAll(_forbidden, '').trim().replaceAll('  ', ' ');
