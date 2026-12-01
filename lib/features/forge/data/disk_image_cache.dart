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
import 'http_scryfall_gateway.dart' show HttpScryfallGateway;
import 'scryfall_throttle.dart';

/// Cache disque permanent des PNG Scryfall (brief § 4), indexé par clé +
/// face. Un fichier vide compte pour un miss ; l'écriture passe par `.part`
/// puis renommage pour ne jamais laisser un `.png` tronqué.
class DiskImageCache implements ImageCache, CacheInspector {
  DiskImageCache({
    required this.directory,
    required this.client,
    Clock clock = DateTime.now,
    Delay delay = realDelay,
  }) : _throttle = ScryfallThrottle(clock: clock, delay: delay);

  static const Duration timeout = Duration(seconds: 60);
  static const Duration retryPause = Duration(milliseconds: 500);
  static const int maxAttempts = 3;

  final Directory directory;
  final http.Client client;
  final ScryfallThrottle _throttle;

  @override
  Future<CachedImage> fetch(CardKey key, CardFace face) async {
    final file = File(p.join(directory.path, cacheFileName(key, face.side)));
    if (await file.exists() && await file.length() > 0) {
      return CachedImage(path: file.path, fromCache: true);
    }
    await directory.create(recursive: true);
    var bytes = await _download(face.imageUrl);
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

  Future<List<int>> _download(Uri url) async {
    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      await _throttle.wait();
      http.Response response;
      try {
        response = await client
            .get(
              url,
              headers: const {
                'User-Agent': HttpScryfallGateway.userAgent,
                'Accept': 'image/png,*/*',
              },
            )
            .timeout(timeout);
      } on TimeoutException {
        if (attempt == maxAttempts) throw _networkError();
        await _throttle.pause(retryPause);
        continue;
      } on SocketException {
        if (attempt == maxAttempts) throw _networkError();
        await _throttle.pause(retryPause);
        continue;
      } on http.ClientException {
        if (attempt == maxAttempts) throw _networkError();
        await _throttle.pause(retryPause);
        continue;
      }
      final status = response.statusCode;
      if (status >= 200 && status < 300) return response.bodyBytes;
      if (status >= 500) {
        if (attempt == maxAttempts) throw _networkError();
        await _throttle.pause(retryPause);
        continue;
      }
      throw ScryfallRejected(status: status, details: null);
    }
    throw _networkError();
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

  static ScryfallNetworkError _networkError() => ScryfallNetworkError(
    attempts: maxAttempts,
    timeoutSeconds: timeout.inSeconds,
  );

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
