import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

import '../domain/image_cache_naming.dart';
import '../domain/models/cache_stats.dart';
import '../domain/models/cached_image.dart';
import '../domain/models/card_face.dart';
import '../domain/models/deck_entry.dart';
import '../domain/models/scryfall_error.dart';
import '../domain/ports/cache_inspector.dart';
import '../domain/ports/image_cache.dart';
import 'scryfall_image_downloader.dart';
import 'scryfall_throttle.dart';

/// Cache disque permanent des PNG Scryfall (brief § 4), indexé par clé +
/// face. Un fichier vide compte pour un miss ; l'écriture passe par `.part`
/// puis renommage pour ne jamais laisser un `.png` tronqué.
class DiskImageCache implements ImageCache, CacheInspector {
  DiskImageCache({
    required this.directory,
    required http.Client client,
    Clock clock = DateTime.now,
    Delay delay = realDelay,
  }) : _downloader = ScryfallImageDownloader(
         client: client,
         clock: clock,
         delay: delay,
       );

  static const Duration timeout = ScryfallImageDownloader.timeout;

  final Directory directory;
  final ScryfallImageDownloader _downloader;

  @override
  Future<CachedImage> fetch(CardKey key, CardFace face) async {
    final file = File(p.join(directory.path, cacheFileName(key, face.side)));
    if (await file.exists() && await file.length() > 0) {
      return CachedImage(path: file.path, fromCache: true);
    }
    await directory.create(recursive: true);
    var bytes = await _downloader.download(face.imageUrl);
    // FT-082 : Gatherer sert du WebP ; la suite du pipeline attend du PNG.
    if (face.imageUrl.path.toLowerCase().endsWith('.webp')) {
      bytes = await toPng(bytes);
    }
    final part = File('${file.path}.part');
    try {
      await part.writeAsBytes(bytes, flush: true);
      await part.rename(file.path);
    } catch (_) {
      if (await part.exists()) await part.delete();
      rethrow;
    }
    return CachedImage(path: file.path, fromCache: false);
  }

  /// WebP → PNG (FT-082), hors du fil de l'interface. Image illisible :
  /// rejet, comme une réponse refusée.
  static Future<List<int>> toPng(List<int> webp) async {
    final png = await Isolate.run(() {
      final image = img.decodeWebP(Uint8List.fromList(webp));
      return image == null ? null : img.encodePng(image);
    });
    if (png == null) throw const ScryfallRejected(status: 415, details: null);
    return png;
  }

  @override
  Future<CacheStats?> stats() async {
    if (!await directory.exists()) {
      return CacheStats(path: directory.path, bytes: 0, imageCount: 0);
    }
    var bytes = 0;
    var count = 0;
    await for (final entity in directory.list(followLinks: false)) {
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
      if (entity is File) await entity.delete();
    }
  }
}
