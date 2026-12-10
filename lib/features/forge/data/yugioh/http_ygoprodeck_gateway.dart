import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/models/source_error.dart';
import '../magic/http_scryfall_gateway.dart' show HttpScryfallGateway;
import '../scryfall_throttle.dart';
import 'yugioh_card_mapper.dart';
import 'yugioh_gateway.dart';

/// `db.ygoprodeck.com` (FT-118 AC-4), l'API v7, sans clé : `cardinfo.php`
/// par lots de passcodes (`?id=a,b,c`, 100 par appel) ou de noms
/// (`?name=A|B|C`, 20 par appel ; `&language=fr` pour les noms français).
///
/// Leur limite est de 20 requêtes par seconde, blocage d'une heure au-delà :
/// une requête toutes les 120 ms au plus. Délai 30 s ; 3 tentatives sur
/// réseau, 5xx ou délai. Un 400 « No card matching » est une liste vide ;
/// tout autre 4xx est un refus, sans nouvelle tentative.
class HttpYgoprodeckGateway implements YugiohGateway {
  HttpYgoprodeckGateway({
    required this.client,
    Clock clock = DateTime.now,
    Delay delay = realDelay,
    bool sendUserAgent = true,
  }) : _throttle = ScryfallThrottle(clock: clock, delay: delay),
       _headers = sendUserAgent
           ? const {
               'User-Agent': HttpScryfallGateway.userAgent,
               'Accept': 'application/json',
             }
           : const {'Accept': 'application/json'};

  static const String host = 'db.ygoprodeck.com';
  static const String path = '/api/v7/cardinfo.php';
  static const Duration timeout = Duration(seconds: 30);
  static const Duration retryPause = Duration(milliseconds: 500);
  static const int maxAttempts = 3;
  static const int passcodesPerCall = 100;
  static const int namesPerCall = 20;

  final http.Client client;
  final ScryfallThrottle _throttle;
  final Map<String, String> _headers;

  @override
  Future<List<YugiohCard>> cardsByPasscode(List<String> passcodes) async => [
    for (final chunk in _chunks(passcodes, passcodesPerCall))
      ...await _cards({'id': chunk.join(',')}),
  ];

  @override
  Future<List<YugiohCard>> cardsByName(
    List<String> names, {
    bool french = false,
  }) async => [
    for (final chunk in _chunks(names, namesPerCall))
      ...await _cards({'name': chunk.join('|'), if (french) 'language': 'fr'}),
  ];

  static Iterable<List<String>> _chunks(List<String> all, int size) sync* {
    for (var i = 0; i < all.length; i += size) {
      yield all.sublist(i, i + size > all.length ? all.length : i + size);
    }
  }

  Future<List<YugiohCard>> _cards(Map<String, String> query) async {
    // `Uri.https` écrit les espaces en `+` ; l'API les veut en `%20`.
    final uri = Uri(
      scheme: 'https',
      host: host,
      path: path,
      query: query.entries
          .map((e) => '${e.key}=${Uri.encodeComponent(e.value)}')
          .join('&'),
    );
    final response = await _send(uri);
    final status = response.statusCode;
    if (status == 400 && _noMatch(response)) return const [];
    if (status >= 400) throw SourceRejected(status: status, details: null);
    return ygoprodeckCards(_decode(response));
  }

  /// Aucune carte : l'API répond 400 et « No card matching your query… ».
  static bool _noMatch(http.Response response) {
    final json = _decode(response);
    final error = json is Map ? json['error'] : null;
    return error is String && error.contains('No card matching');
  }

  static Object? _decode(http.Response response) {
    try {
      return jsonDecode(utf8.decode(response.bodyBytes, allowMalformed: true));
    } on FormatException {
      return null;
    }
  }

  /// Une requête avec débit, délai et reprise sur réseau / 5xx. Toute
  /// exception du client est une erreur de transport.
  Future<http.Response> _send(Uri uri) async {
    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      await _throttle.wait();
      http.Response response;
      try {
        response = await client.get(uri, headers: _headers).timeout(timeout);
      } on Object {
        if (attempt == maxAttempts) throw _networkError();
        await _throttle.pause(retryPause);
        continue;
      }
      if (response.statusCode >= 500) {
        if (attempt == maxAttempts) throw _networkError();
        await _throttle.pause(retryPause);
        continue;
      }
      return response;
    }
    throw _networkError();
  }

  static SourceNetworkError _networkError() => SourceNetworkError(
    attempts: maxAttempts,
    timeoutSeconds: timeout.inSeconds,
  );
}
