import 'file_name_slug.dart';

/// Nom d'un fichier du ZIP : `<Nom> [n]<suffixe verso>.png`, `[n]` omis si
/// quantité 1, suffixe **en fin de nom** (cf. `build_zip` du script).
String zipFileName({
  required String name,
  required int copyIndex,
  required int qty,
  required bool back,
  required String backSuffix,
}) {
  final tag = qty == 1 ? '' : ' [$copyIndex]';
  final suffix = back ? backSuffix : '';
  return '${slug(name)}$tag$suffix.png';
}
