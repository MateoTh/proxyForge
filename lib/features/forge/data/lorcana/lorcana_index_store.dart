import 'dart:convert';
import 'dart:io';

/// Port : l'index LorcanaJSON d'une langue (`allCards.json`, tel que
/// téléchargé), gardé d'un lancement à l'autre (FT-116). Hors du cache
/// d'images : ni compté dans sa taille, ni vidé avec lui.
abstract interface class LorcanaIndexStore {
  /// `null` si rien n'est gardé pour [lang] (ou si la lecture échoue).
  Future<String?> read(String lang);

  Future<void> write(String lang, String json);
}

/// Un fichier par langue, `allCards_<lang>.json`, dans [directory].
class DiskLorcanaIndexStore implements LorcanaIndexStore {
  DiskLorcanaIndexStore(this.directory);

  final Directory directory;

  File _file(String lang) =>
      File('${directory.path}${Platform.pathSeparator}allCards_$lang.json');

  @override
  Future<String?> read(String lang) async {
    try {
      final file = _file(lang);
      if (!await file.exists()) return null;
      return await file.readAsString(encoding: utf8);
    } on Object {
      return null;
    }
  }

  /// Écrit à côté puis renomme : un fichier coupé en route ne remplace pas
  /// le bon.
  @override
  Future<void> write(String lang, String json) async {
    await directory.create(recursive: true);
    final target = _file(lang);
    final partial = File('${target.path}.part');
    await partial.writeAsString(json, encoding: utf8, flush: true);
    await partial.rename(target.path);
  }
}
