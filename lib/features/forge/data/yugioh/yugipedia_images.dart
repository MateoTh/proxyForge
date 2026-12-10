import 'dart:async';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;

import '../../domain/models/source_error.dart';
import '../scryfall_throttle.dart';
import '../web/virtual_files.dart';
import 'http_yugipedia_gateway.dart';

/// Les images de `img.yugipedia.com` d'une visite du web (FT-118 AC-10),
/// dans `/cache/yugipedia/`.
///
/// Yugipedia ne sert que l'image d'origine (0,6 à 1,3 Mo) : la même sert à
/// la vignette, à la vue grande carte et à l'impression. Elle est donc
/// téléchargée **une fois par visite**, ici, et les vignettes la lisent
/// depuis ce cache, jamais par son URL. Deux demandes simultanées font une
/// requête ; un refus (4xx) n'est pas retenté dans la visite.
///
/// Le débit ([throttle]) est celui de l'API : une requête toutes les
/// 1 100 ms, API et images confondues. Aucun en-tête propre : un en-tête
/// hors liste ferait échouer le contrôle CORS de l'hôte d'images.
class YugipediaImages {
  YugipediaImages({
    required this.files,
    required this.client,
    ScryfallThrottle? throttle,
  }) : _throttle =
           throttle ??
           ScryfallThrottle(minInterval: HttpYugipediaGateway.interval);

  static const String host = 'img.yugipedia.com';
  static const String directory = '/cache/yugipedia';
  static const Duration timeout = Duration(seconds: 60);
  static const Duration retryPause = Duration(milliseconds: 500);
  static const int maxAttempts = 3;

  /// Vrai pour une image gardée ici.
  static bool keeps(Uri url) => url.host == host;

  final VirtualFiles files;
  final http.Client client;
  final ScryfallThrottle _throttle;

  final Map<Uri, Future<String>> _pending = {};
  final Map<Uri, SourceRejected> _rejected = {};

  static String _pathOf(Uri url) => p.posix.join(
    directory,
    url.pathSegments.where((s) => s.isNotEmpty).join('_'),
  );

  /// Le chemin virtuel de l'image [url], téléchargée si elle ne l'a pas
  /// encore été dans la visite. Lève un `SourceError`.
  Future<String> path(Uri url) {
    final pending = _pending[url];
    if (pending != null) return pending;
    final future = _fetch(url);
    _pending[url] = future;
    return future.whenComplete(() => _pending.remove(url));
  }

  /// Vrai si [url] a déjà été téléchargée dans la visite.
  bool has(Uri url) {
    final path = _pathOf(url);
    return files.exists(path) && files.length(path) > 0;
  }

  /// Les octets de l'image [url].
  Future<Uint8List> bytes(Uri url) async => files.read(await path(url));

  /// Chemins des images gardées.
  List<String> get kept => files.list(directory);

  /// Oublie les images de la visite (« Vider le cache »).
  Future<void> clear() async {
    for (final f in kept) {
      await files.delete(f);
    }
    _rejected.clear();
  }

  Future<String> _fetch(Uri url) async {
    final path = _pathOf(url);
    if (has(url)) return path;
    final rejected = _rejected[url];
    if (rejected != null) throw rejected;
    await files.write(path, await _download(url));
    return path;
  }

  Future<List<int>> _download(Uri url) async {
    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      await _throttle.wait();
      http.Response response;
      try {
        response = await client.get(url).timeout(timeout);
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
}
