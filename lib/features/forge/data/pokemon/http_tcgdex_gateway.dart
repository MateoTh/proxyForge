import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/models/source_error.dart';
import '../card_search_http.dart';
import '../magic/http_scryfall_gateway.dart' show HttpScryfallGateway;
import '../scryfall_throttle.dart';
import 'tcgdex_gateway.dart';

/// `api.tcgdex.net` (FT-112) : même politique que Scryfall — une requête
/// toutes les 120 ms, délai 30 s, 3 tentatives sur réseau / 5xx / délai,
/// aucune sur 4xx ; 404 → `null` ou `[]`. Pas de clé. Sur le web, pas
/// d'en-tête User-Agent (EN-005).
class HttpTcgdexGateway implements TcgdexGateway, TcgdexListGateway {
  HttpTcgdexGateway({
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

  static const String host = 'api.tcgdex.net';
  static final Uri base = Uri.https(host, '/v2/');
  static final Uri graphqlEndpoint = Uri.https(host, '/v2/graphql');
  static const Duration timeout = Duration(seconds: 30);
  static const Duration retryPause = Duration(milliseconds: 500);
  static const int maxAttempts = 3;

  /// Les champs dont la source a besoin, pour l'identité (PV, attaques,
  /// talents), l'image et l'extension.
  static const String _namedQuery =
      r'query($n:String!){cards(filters:{name:$n}){'
      r'id localId name hp category energyType illustrator image '
      r'set{id name} attacks{name} abilities{name}}}';

  final http.Client client;
  final ScryfallThrottle _throttle;
  final Map<String, String> _headers;

  Uri _uri(List<String> path, [Map<String, String>? query]) =>
      base.replace(pathSegments: ['v2', ...path], queryParameters: query);

  @override
  Future<List<String>> setIdsForCode(String code) async {
    final json = await _get(
      _uri(['en', 'sets'], {'abbreviation.official': 'eq:$code'}),
    );
    return [
      if (json is List)
        for (final s in json)
          if (s is Map && s['id'] is String) s['id'] as String,
    ];
  }

  @override
  Future<Map<String, Object?>?> set(String id) async =>
      _map(await _get(_uri(['en', 'sets', id])));

  @override
  Future<Map<String, Object?>?> card(
    String lang,
    String setId,
    String number,
  ) async => _map(await _get(_uri([lang, 'sets', setId, number])));

  @override
  Future<List<Map<String, Object?>>> cardsNamed(String name) async {
    final body = jsonEncode({
      'query': _namedQuery,
      'variables': {'n': name},
    });
    final response = await _send(
      () => client.post(
        graphqlEndpoint,
        headers: {..._headers, 'Content-Type': 'application/json'},
        body: body,
      ),
    );
    if (response.statusCode >= 400) throw _rejected(response);
    final json = _decode(response.body);
    final data = json is Map ? json['data'] : null;
    final cards = data is Map ? data['cards'] : null;
    return [
      if (cards is List)
        for (final c in cards)
          if (c is Map) c.cast<String, Object?>(),
    ];
  }

  @override
  Future<List<Map<String, Object?>>> cardList(String lang) async =>
      _maps(await _once(http.Request('GET', _uri([lang, 'cards']))));

  @override
  Future<List<Map<String, Object?>>> setList() async {
    final json = await _once(
      http.Request('POST', graphqlEndpoint)
        ..headers['Content-Type'] = 'application/json'
        ..body = jsonEncode({'query': '{sets{id name releaseDate serie{id}}}'}),
    );
    return switch (json) {
      {'data': {'sets': final Object sets}} => _maps(sets),
      _ => const [],
    };
  }

  Future<Object?> _once(http.Request request) async {
    await _throttle.wait();
    final response = await sendOnce(client, request..headers.addAll(_headers));
    if (response.statusCode >= 400) throw _rejected(response);
    return searchJson(response);
  }

  static List<Map<String, Object?>> _maps(Object? list) => [
    if (list is List)
      for (final m in list)
        if (m is Map) m.cast<String, Object?>(),
  ];

  static Map<String, Object?>? _map(Object? json) =>
      json is Map ? json.cast<String, Object?>() : null;

  /// `null` sur 404.
  Future<Object?> _get(Uri uri) async {
    final response = await _send(() => client.get(uri, headers: _headers));
    if (response.statusCode == 404) return null;
    if (response.statusCode >= 400) throw _rejected(response);
    return _decode(response.body);
  }

  static Object? _decode(String body) {
    try {
      return jsonDecode(body);
    } on FormatException {
      throw const SourceRejected(status: 200, details: 'réponse illisible');
    }
  }

  /// Une requête avec throttle, délai et reprise sur réseau / 5xx. Toute
  /// exception du client est une erreur de transport (le client navigateur
  /// lève ce qu'il veut).
  Future<http.Response> _send(Future<http.Response> Function() request) async {
    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      await _throttle.wait();
      http.Response response;
      try {
        response = await request().timeout(timeout);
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

  static SourceRejected _rejected(http.Response response) =>
      SourceRejected(status: response.statusCode, details: null);
}
