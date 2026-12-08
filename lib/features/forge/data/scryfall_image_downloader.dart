import 'dart:async';

import 'package:http/http.dart' as http;

import '../domain/models/scryfall_error.dart';
import 'http_scryfall_gateway.dart' show HttpScryfallGateway;
import 'scryfall_throttle.dart';

/// Téléchargement d'une image Scryfall (brief § 4), partagé par le cache
/// disque et le cache web (EN-005 AC-4) : débit `ScryfallThrottle`,
/// 3 tentatives, reprise sur 5xx, délai et erreur de transport ; rejet sans
/// reprise d'un 4xx.
///
/// Une erreur de transport est reconnue sans le type `SocketException`
/// (`dart:io`) : `http.ClientException`, délai dépassé, ou toute autre
/// exception du client (le client navigateur lève ce qu'il veut).
class ScryfallImageDownloader {
  ScryfallImageDownloader({
    required this.client,
    Clock clock = DateTime.now,
    Delay delay = realDelay,
    this.sendUserAgent = true,
  }) : _throttle = ScryfallThrottle(clock: clock, delay: delay);

  static const Duration timeout = Duration(seconds: 60);
  static const Duration retryPause = Duration(milliseconds: 500);
  static const int maxAttempts = 3;

  final http.Client client;

  /// EN-005 : `false` sur le web, qui refuse cet en-tête.
  final bool sendUserAgent;
  final ScryfallThrottle _throttle;

  Map<String, String> get _headers => sendUserAgent
      ? const {
          'User-Agent': HttpScryfallGateway.userAgent,
          'Accept': 'image/png,*/*',
        }
      : const {'Accept': 'image/png,*/*'};

  Future<List<int>> download(Uri url) async {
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

  static ScryfallNetworkError _networkError() => ScryfallNetworkError(
    attempts: maxAttempts,
    timeoutSeconds: timeout.inSeconds,
  );
}
