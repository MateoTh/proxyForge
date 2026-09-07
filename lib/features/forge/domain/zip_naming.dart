import 'file_name_slug.dart';

/// Noms réservés Windows (insensibles à la casse).
final RegExp _reserved = RegExp(
  r'^(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])$',
  caseSensitive: false,
);

/// Assainissement strict, appliqué sur tous les OS (le ZIP voyage) :
/// `slug` (FT-001), puis points / espaces finaux retirés, noms réservés
/// Windows préfixés `_`.
String sanitizeZipName(String text) {
  var s = slug(text);
  s = s.replaceAll(RegExp(r'[. ]+$'), '');
  if (_reserved.hasMatch(s)) s = '_$s';
  return s;
}

/// Nom d'un fichier du ZIP : `<Nom>[ qualifier] [n]<suffixe verso>.png`,
/// `[n]` omis si quantité 1, suffixe **en fin de nom** (cf. `build_zip` du
/// script). [qualifier] désambiguïse les homonymes (` (2ED 162)`).
String zipFileName({
  required String name,
  required int copyIndex,
  required int qty,
  required bool back,
  required String backSuffix,
  String qualifier = '',
}) {
  final q = qualifier.isEmpty ? '' : ' $qualifier';
  final tag = qty == 1 ? '' : ' [$copyIndex]';
  final suffix = back ? backSuffix : '';
  return '${sanitizeZipName(name)}$q$tag$suffix.png';
}
