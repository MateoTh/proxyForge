/// Jointure d'un fichier dans le dossier de sortie, **sans `dart:io`** : le
/// domaine reste pur et testable partout. Le séparateur est celui que le
/// dossier utilise déjà (`\` sous Windows, `/` sinon) ; un dossier déjà
/// terminé par ce séparateur n'en reçoit pas un second.
///
/// Extrait de `ForgeOrchestrator` (FT-011) pour être partagé avec le Cubit,
/// qui écrit lui-même la planche de calibrage (FT-057).
String joinOutputPath(String dir, String file) {
  final separator = dir.contains(r'\') && !dir.contains('/') ? r'\' : '/';
  return dir.endsWith(separator) ? '$dir$file' : '$dir$separator$file';
}
