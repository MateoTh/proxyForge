import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;

import '../../domain/models/cache_stats.dart';
import '../../domain/models/source_error.dart';
import '../../domain/ports/cache_inspector.dart';
import '../magic/http_scryfall_gateway.dart' show HttpScryfallGateway;
import '../scryfall_throttle.dart';

/// Magasin disque des images de `images.ygoprodeck.com` (FT-118 AC-6).
///
/// Leur règle : « only pull an image once and then store it locally », pas
/// de hotlink, blocage d'IP sinon. **Tout** octet de cet hôte passe donc par
/// ici, pour la forge, les vignettes de l'Aperçu, la vue grande carte et la
/// planche d'exemple :
///
/// - une URL présente dans le magasin n'est jamais redemandée, ni dans la
///   session, ni après un redémarrage, ni par un autre écran ;
/// - deux demandes simultanées de la même URL font une requête ;
/// - au plus une image toutes les 250 ms ;
/// - écriture par `.part` puis renommage ; un fichier vide compte pour
///   absent ;
/// - un 4xx n'est pas retenté dans la session ; l'URL n'est jamais modifiée.
///
/// « Vider le cache » ([clear]) vide aussi le magasin : c'est un geste de
/// l'utilisateur, et les images seront alors redemandées une fois.
class KeptImageStore implements CacheInspector {
  KeptImageStore({
    required this.directory,
    required this.client,
    Clock clock = DateTime.now,
    Delay delay = realDelay,
  }) : _throttle = ScryfallThrottle(
         minInterval: interval,
         clock: clock,
         delay: delay,
       );

  /// Le seul hôte gardé.
  static const String host = 'images.ygoprodeck.com';

  static const Duration interval = Duration(milliseconds: 250);
  static const Duration timeout = Duration(seconds: 60);
  static const Duration retryPause = Duration(milliseconds: 500);
  static const int maxAttempts = 3;

  static const Map<String, String> _headers = {
    'User-Agent': HttpScryfallGateway.userAgent,
    'Accept': 'image/jpeg,*/*',
  };

  /// Vrai pour une image que ce magasin garde.
  static bool keeps(Uri url) => url.host == host;

  final Directory directory;
  final http.Client client;
  final ScryfallThrottle _throttle;

  /// Téléchargements en cours, par URL.
  final Map<Uri, Future<File>> _pending = {};

  /// Refus (4xx) de la session, par URL.
  final Map<Uri, SourceRejected> _rejected = {};

  /// `images/cards_small/14558127.jpg` → `images_cards_small_14558127.jpg`.
  File _fileOf(Uri url) => File(
    p.join(
      directory.path,
      url.pathSegments.where((s) => s.isNotEmpty).join('_'),
    ),
  );

  /// Le fichier de [url], téléchargé s'il n'est pas déjà gardé. Lève un
  /// `SourceError`.
  Future<File> fetch(Uri url) {
    final pending = _pending[url];
    if (pending != null) return pending;
    final future = _fetch(url);
    _pending[url] = future;
    return future.whenComplete(() => _pending.remove(url));
  }

  /// Les octets de [url], lus dans le magasin.
  Future<Uint8List> bytes(Uri url) async => (await fetch(url)).readAsBytes();

  Future<File> _fetch(Uri url) async {
    final file = _fileOf(url);
    if (await file.exists() && await file.length() > 0) return file;
    final rejected = _rejected[url];
    if (rejected != null) throw rejected;
    final bytes = await _download(url);
    await directory.create(recursive: true);
    final part = File('${file.path}.part');
    try {
      await part.writeAsBytes(bytes, flush: true);
      await part.rename(file.path);
    } catch (_) {
      if (await part.exists()) await part.delete();
      rethrow;
    }
    return file;
  }

  Future<List<int>> _download(Uri url) async {
    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      await _throttle.wait();
      http.Response response;
      try {
        response = await client.get(url, headers: _headers).timeout(timeout);
      } on Object {
        if (attempt == maxAttempts) throw _networkError();
        await _throttle.pause(retryPause);
        continue;
      }
      final status = response.statusCode;
      if (status >= 200 && status < 300 && response.bodyBytes.isNotEmpty) {
        return response.bodyBytes;
      }
      if (status >= 400 && status < 500) {
        throw _rejected[url] = SourceRejected(status: status, details: null);
      }
      if (attempt == maxAttempts) throw _networkError();
      await _throttle.pause(retryPause);
    }
    throw _networkError();
  }

  static SourceNetworkError _networkError() => SourceNetworkError(
    attempts: maxAttempts,
    timeoutSeconds: timeout.inSeconds,
  );

  Stream<File> _kept() async* {
    if (!await directory.exists()) return;
    await for (final entity in directory.list(followLinks: false)) {
      if (entity is File) yield entity;
    }
  }

  @override
  Future<CacheStats?> stats() async {
    var bytes = 0;
    var count = 0;
    await for (final file in _kept()) {
      if (file.path.endsWith('.part')) continue;
      bytes += await file.length();
      count++;
    }
    return CacheStats(path: directory.path, bytes: bytes, imageCount: count);
  }

  @override
  Future<void> clear() async {
    for (final file in await _kept().toList()) {
      await file.delete();
    }
    _rejected.clear();
  }
}
