import 'dart:typed_data';

import 'package:path/path.dart' as p;

/// Stockage durable du navigateur (EN-005 : IndexedDB) pour les fichiers de
/// `/support/`. Les clés sont les chemins complets.
abstract interface class PersistentBlobs {
  Future<Map<String, Uint8List>> loadAll();

  Future<void> put(String key, Uint8List bytes);

  Future<void> remove(String key);
}

/// Lecture d'un fichier virtuel absent.
class VirtualFileNotFound implements Exception {
  const VirtualFileNotFound(this.path);

  final String path;

  @override
  String toString() => 'VirtualFileNotFound: $path';
}

/// Système de fichiers en mémoire du web (EN-005 AC-3) : les ports gardent
/// leurs chemins, seuls les adaptateurs changent. Trois zones :
///
/// - `/support/` : réglages, Mes designs, images choisies — recopiés dans
///   [PersistentBlobs] et rechargés par [open] ;
/// - `/cache/` : images Scryfall, dos intégrés — le temps de la visite ;
/// - `/out/` : sorties, vidées à chaque run — le temps de la visite.
///
/// Chemins POSIX absolus, normalisés avec `p.posix` (dans un navigateur,
/// `package:path` est en style URL).
class VirtualFiles {
  VirtualFiles._(this._blobs);

  static const String support = '/support';
  static const String cache = '/cache';
  static const String out = '/out';
  static const List<String> _zones = [support, cache, out];

  final PersistentBlobs _blobs;
  final Map<String, Uint8List> _files = {};

  /// Recharge `/support/` depuis [blobs] ; les autres zones partent vides.
  static Future<VirtualFiles> open(PersistentBlobs blobs) async {
    final files = VirtualFiles._(blobs);
    for (final MapEntry(:key, :value) in (await blobs.loadAll()).entries) {
      final path = _normalizeOrNull(key);
      if (path != null && _isUnder(path, support)) files._files[path] = value;
    }
    return files;
  }

  /// Rend **l'instance stockée** : `MemoryImage` compare ses octets par
  /// identité, une copie redécoderait l'image à chaque build.
  Uint8List read(String path) {
    final key = _normalize(path);
    final bytes = _files[key];
    if (bytes == null) throw VirtualFileNotFound(key);
    return bytes;
  }

  /// Écrit en mémoire, puis dans [PersistentBlobs] sous `/support/`. Un échec
  /// de la persistance ne perd pas le fichier pour la visite : il est
  /// remonté par le `Future`.
  Future<void> write(String path, List<int> bytes) async {
    final key = _normalize(path);
    final data = bytes is Uint8List ? bytes : Uint8List.fromList(bytes);
    _files[key] = data;
    if (_isUnder(key, support)) await _blobs.put(key, data);
  }

  bool exists(String path) => _files.containsKey(_normalize(path));

  int length(String path) => read(path).length;

  Future<void> delete(String path) async {
    final key = _normalize(path);
    if (_files.remove(key) != null && _isUnder(key, support)) {
      await _blobs.remove(key);
    }
  }

  /// Chemins des fichiers sous [dir] (à toute profondeur), triés.
  List<String> list(String dir) {
    final root = _normalize(dir);
    return [
      for (final path in _files.keys)
        if (_isUnder(path, root)) path,
    ]..sort();
  }

  Future<void> deleteUnder(String dir) async {
    for (final path in list(dir)) {
      await delete(path);
    }
  }

  static String _normalize(String path) {
    final normalized = _normalizeOrNull(path);
    if (normalized == null) {
      throw ArgumentError.value(path, 'path', 'hors de /support, /cache, /out');
    }
    return normalized;
  }

  static String? _normalizeOrNull(String path) {
    if (!path.startsWith('/')) return null;
    final normalized = p.posix.normalize(path);
    for (final zone in _zones) {
      if (normalized == zone || _isUnder(normalized, zone)) return normalized;
    }
    return null;
  }

  static bool _isUnder(String path, String dir) => p.posix.isWithin(dir, path);
}
