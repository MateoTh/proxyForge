import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../../token_print/domain/ports/token_search_gateway.dart';
import '../../domain/models/card_identifier.dart';
import '../../domain/models/card_language.dart';
import '../../domain/models/printing.dart';
import '../../domain/models/source_error.dart';
import 'localized_card_gateway.dart';
import '../../domain/ports/printings_gateway.dart';
import 'scryfall_gateway.dart';
import '../scryfall_throttle.dart';
import 'scryfall_printing.dart';

/// `api.scryfall.com` : User-Agent explicite, ~100 ms entre requêtes,
/// timeout 30 s, 3 tentatives sur réseau / 5xx / timeout, aucune sur 4xx
/// (brief § 2). Trois usages : `/cards/collection` (résolution, FT-003),
/// `/cards/search?unique=prints` (impressions, FT-008) et
/// `/cards/search?unique=art` (jetons à imprimer, EN-002) et
/// `/cards/{set}/{num}/{lang}` (impression localisée, FT-079).
class HttpScryfallGateway
    implements
        ScryfallGateway,
        PrintingsGateway,
        TokenSearchGateway,
        LocalizedCardGateway {
  HttpScryfallGateway({
    required this.client,
    Clock clock = DateTime.now,
    Delay delay = realDelay,
    bool sendUserAgent = true,
  }) : _throttle = ScryfallThrottle(clock: clock, delay: delay),
       _delay = delay,
       // EN-005 : un navigateur refuse l'en-tête User-Agent et envoie le sien.
       _headers = sendUserAgent
           ? const {'User-Agent': userAgent, 'Accept': 'application/json'}
           : const {'Accept': 'application/json'};

  static final Uri collectionEndpoint = Uri.parse(
    'https://api.scryfall.com/cards/collection',
  );
  static final Uri searchEndpoint = Uri.parse(
    'https://api.scryfall.com/cards/search',
  );
  static const String userAgent =
      'proxyforge/0.1 (usage perso, impression proxy)';
  static const Duration timeout = Duration(seconds: 30);
  static const Duration retryPause = Duration(milliseconds: 500);
  static const int maxAttempts = 3;

  final Map<String, String> _headers;

  final http.Client client;
  final ScryfallThrottle _throttle;
  final Delay _delay;

  @override
  Future<CollectionResponse> collection(
    List<CardIdentifier> identifiers,
  ) async {
    final body = jsonEncode({
      'identifiers': [for (final id in identifiers) _encode(id)],
    });
    final response = await _send(
      () => client.post(
        collectionEndpoint,
        headers: {..._headers, 'Content-Type': 'application/json'},
        body: body,
      ),
    );
    if (response.statusCode >= 400) throw _rejected(response);
    return _decodeCollection(response.body);
  }

  @override
  Future<List<Printing>> printings(
    String identity, {
    bool multilingual = true,
  }) => _searchPrintings({
    'q': 'oracleid:$identity',
    'unique': 'prints',
    'order': 'released',
    'dir': 'asc',
    if (multilingual) 'include_multilingual': 'true',
  });

  @override
  Future<List<Printing>> printLanguages(String set, String number) async {
    final all = await _searchPrintings({
      'q': 'set:${set.toLowerCase()} cn:$number lang:any',
      'unique': 'prints',
      'include_multilingual': 'true',
    });
    // `cn:122p` rend aussi `122s` : on garde le numéro exact.
    return [
      for (final p in all)
        if (p.number == number && p.set == set.toLowerCase()) p,
    ];
  }

  @override
  Future<List<Printing>> printingsIn(String identity, CardLanguage language) =>
      _searchPrintings({
        'q': 'oracleid:$identity lang:${language.code}',
        'unique': 'prints',
        'order': 'released',
        'dir': 'desc',
      }, firstPageOnly: true);

  /// `/cards/search` paginé ; 404 `not_found` → ce qui a déjà été lu.
  Future<List<Printing>> _searchPrintings(
    Map<String, String> query, {
    bool firstPageOnly = false,
  }) async {
    var next = searchEndpoint.replace(queryParameters: query);
    final all = <Printing>[];
    while (true) {
      final response = await _send(() => client.get(next, headers: _headers));
      if (response.statusCode == 404 && _code(response.body) == 'not_found') {
        return all;
      }
      if (response.statusCode >= 400) throw _rejected(response);
      final json = jsonDecode(response.body) as Map<String, Object?>;
      final data = json['data'];
      if (data is List) {
        for (final c in data) {
          if (c is Map) {
            final p = ScryfallPrinting.fromJson(c.cast<String, Object?>());
            if (p != null) all.add(p);
          }
        }
      }
      final more = json['has_more'] == true;
      final nextPage = json['next_page'];
      if (firstPageOnly || !more || nextPage is! String) return all;
      next = Uri.parse(nextPage);
    }
  }

  @override
  Future<Map<String, Object?>?> localized(
    String set,
    String number,
    String lang,
  ) async {
    final uri = Uri.https('api.scryfall.com', '/cards/$set/$number/$lang');
    final response = await _send(() => client.get(uri, headers: _headers));
    if (response.statusCode == 404) return null;
    if (response.statusCode >= 400) throw _rejected(response);
    final json = jsonDecode(response.body);
    return json is Map ? json.cast<String, Object?>() : null;
  }

  /// Première page seule (≤ 175 illustrations) : assez pour choisir.
  @override
  Future<List<Map<String, Object?>>> searchTokens(
    String name, {
    List<String>? words,
  }) async {
    String quoted(String w) => 'name:"${w.replaceAll('"', '').trim()}"';
    final names = words == null ? quoted(name) : words.map(quoted).join(' ');
    final uri = searchEndpoint.replace(
      queryParameters: {
        'q': '(t:token or t:emblem) $names',
        'unique': 'art',
        'order': 'released',
        'dir': 'desc',
      },
    );
    final response = await _send(() => client.get(uri, headers: _headers));
    if (response.statusCode == 404 && _code(response.body) == 'not_found') {
      return const [];
    }
    if (response.statusCode >= 400) throw _rejected(response);
    final data = (jsonDecode(response.body) as Map<String, Object?>)['data'];
    return [
      if (data is List)
        for (final c in data)
          if (c is Map) c.cast<String, Object?>(),
    ];
  }

  /// Une requête avec throttle, timeout et reprise sur réseau / 5xx. Rend
  /// toute réponse < 500 (les 4xx sont décidés par l'appelant).
  Future<http.Response> _send(Future<http.Response> Function() request) async {
    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      await _throttle.wait();
      http.Response response;
      try {
        response = await request().timeout(timeout);
      } on TimeoutException {
        if (attempt == maxAttempts) throw _networkError();
        await _delay(retryPause);
        continue;
      } on SocketException {
        if (attempt == maxAttempts) throw _networkError();
        await _delay(retryPause);
        continue;
      } on http.ClientException {
        if (attempt == maxAttempts) throw _networkError();
        await _delay(retryPause);
        continue;
      }
      if (response.statusCode >= 500) {
        if (attempt == maxAttempts) throw _networkError();
        await _delay(retryPause);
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

  static SourceRejected _rejected(http.Response response) => SourceRejected(
    status: response.statusCode,
    details: _details(response.body),
  );

  static Map<String, Object?> _encode(CardIdentifier id) => switch (id) {
    SetNumberIdentifier(:final set, :final number) => {
      'set': set,
      'collector_number': number,
    },
    // `/cards/collection` ne trouve pas une carte double face sous son nom
    // complet (`Fire // Ice`, `Delver of Secrets // Insectile Aberration`) :
    // seulement sous celui du recto. La réponse porte le nom complet.
    NameIdentifier(:final name) => {'name': frontFaceName(name)},
    IdIdentifier(:final id) => {'id': id},
  };

  /// Le nom du recto : ce qui précède le premier `//`.
  static String frontFaceName(String name) {
    final i = name.indexOf('//');
    return i <= 0 ? name : name.substring(0, i).trim();
  }

  static CardIdentifier? _decodeIdentifier(Object? raw) {
    if (raw is! Map) return null;
    final set = raw['set'];
    final number = raw['collector_number'];
    if (set is String && number is String) {
      return SetNumberIdentifier(set: set, number: number);
    }
    final id = raw['id'];
    if (id is String) return IdIdentifier(id);
    final name = raw['name'];
    if (name is String) return NameIdentifier(name: name);
    return null;
  }

  static CollectionResponse _decodeCollection(String body) {
    final json = jsonDecode(body) as Map<String, Object?>;
    final data = json['data'];
    final notFound = json['not_found'];
    return CollectionResponse(
      cards: [
        if (data is List)
          for (final c in data)
            if (c is Map) c.cast<String, Object?>(),
      ],
      notFound: [
        if (notFound is List)
          for (final id in notFound) ?_decodeIdentifier(id),
      ],
    );
  }

  static Map<String, Object?>? _errorJson(String body) {
    try {
      final json = jsonDecode(body);
      if (json is Map) return json.cast<String, Object?>();
    } on FormatException {
      // Corps non JSON.
    }
    return null;
  }

  static String? _details(String body) {
    final d = _errorJson(body)?['details'];
    return d is String ? d : null;
  }

  static String? _code(String body) {
    final c = _errorJson(body)?['code'];
    return c is String ? c : null;
  }
}
