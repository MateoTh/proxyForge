import 'dart:io';

import 'package:path/path.dart' as p;

import '../domain/image_cache_naming.dart';
import '../domain/models/cache_stats.dart';
import '../domain/models/card_face.dart';
import '../domain/models/deck_entry.dart';
import '../domain/models/forge_settings.dart';
import '../domain/ports/cache_inspector.dart';
import '../domain/ports/upscale_cache.dart';

/// `<directory>/<version moteur>/<modèle>-x<facteur>/<clé>[-back].png` ; copie
/// `.part` puis renommage (jamais de PNG tronqué), fichier vide = absent
/// (FT-018). Le segment de version (FT-035) périme les images d'un binaire
/// remplacé.
class DiskUpscaleCache implements UpscaleCache, CacheInspector {
  const DiskUpscaleCache({required this.directory});

  final Directory directory;

  File _file(
    CardKey key,
    FaceSide side,
    String engine,
    String model,
    Scale scale,
  ) => File(
    p.join(
      directory.path,
      engine,
      '$model-x${scale.factor}',
      cacheFileName(key, side),
    ),
  );

  @override
  Future<String?> lookup(
    CardKey key,
    FaceSide side, {
    required String engine,
    required String model,
    required Scale scale,
  }) async {
    final file = _file(key, side, engine, model, scale);
    if (await file.exists() && await file.length() > 0) return file.path;
    return null;
  }

  @override
  Future<String> store(
    CardKey key,
    FaceSide side, {
    required String engine,
    required String model,
    required Scale scale,
    required String sourcePath,
  }) async {
    final file = _file(key, side, engine, model, scale);
    await file.parent.create(recursive: true);
    final part = File('${file.path}.part');
    try {
      await File(sourcePath).copy(part.path);
      await part.rename(file.path);
    } catch (_) {
      if (await part.exists()) await part.delete();
      rethrow;
    }
    return file.path;
  }

  @override
  Future<CacheStats?> stats() async {
    if (!await directory.exists()) {
      return CacheStats(path: directory.path, bytes: 0, imageCount: 0);
    }
    var bytes = 0;
    var count = 0;
    await for (final entity in directory.list(
      recursive: true,
      followLinks: false,
    )) {
      if (entity is File && entity.path.endsWith('.png')) {
        bytes += await entity.length();
        count++;
      }
    }
    return CacheStats(path: directory.path, bytes: bytes, imageCount: count);
  }

  @override
  Future<void> clear() async {
    if (!await directory.exists()) return;
    await for (final entity in directory.list(followLinks: false)) {
      await entity.delete(recursive: true);
    }
  }

  /// Supprime les images des versions de moteur autres que [engine] (FT-035),
  /// y compris l'ancienne arborescence FT-018 sans segment de version.
  /// No-op si le cache n'existe pas encore.
  Future<void> pruneExcept(String engine) async {
    if (!await directory.exists()) return;
    await for (final entity in directory.list(followLinks: false)) {
      if (p.basename(entity.path) != engine) {
        await entity.delete(recursive: true);
      }
    }
  }
}
