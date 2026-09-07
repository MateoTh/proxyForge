import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../domain/models/card_identifier.dart';
import '../domain/models/scryfall_error.dart';
import '../domain/ports/scryfall_gateway.dart';
import 'scryfall_throttle.dart';

/// `/cards/collection` sur `api.scryfall.com` : User-Agent explicite,
/// ~100 ms entre requêtes, timeout 30 s, 3 tentatives sur réseau / 5xx /
/// timeout, aucune sur 4xx (brief § 2).
class HttpScryfallGateway implements ScryfallGateway {
  HttpScryfallGateway({
    required this.client,
    Clock clock = DateTime.now,
    Delay delay = realDelay,
  }) : _throttle = ScryfallThrottle(clock: clock, delay: delay),
       _delay = delay;

  static final Uri endpoint = Uri.parse(
    'https://api.scryfall.com/cards/collection',
  );
  static const String userAgent =
      'proxyforge/0.1 (usage perso, impression proxy)';
  static const Duration timeout = Duration(seconds: 30);
  static const Duration retryPause = Duration(milliseconds: 500);
  static const int maxAttempts = 3;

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

    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      await _throttle.wait();
      http.Response response;
      try {
        response = await client
            .post(
              endpoint,
              headers: const {
                'User-Agent': userAgent,
                'Accept': 'application/json',
                'Content-Type': 'application/json',
              },
              body: body,
            )
            .timeout(timeout);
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

      final status = response.statusCode;
      if (status >= 200 && status < 300) return _decode(response.body);
      if (status >= 500) {
        if (attempt == maxAttempts) throw _networkError();
        await _delay(retryPause);
        continue;
      }
      throw ScryfallRejected(status: status, details: _details(response.body));
    }
    throw _networkError();
  }

  static ScryfallNetworkError _networkError() => ScryfallNetworkError(
    attempts: maxAttempts,
    timeoutSeconds: timeout.inSeconds,
  );

  static Map<String, Object?> _encode(CardIdentifier id) => switch (id) {
    SetNumberIdentifier(:final set, :final number) => {
      'set': set,
      'collector_number': number,
    },
    NameIdentifier(:final name) => {'name': name},
  };

  static CardIdentifier? _decodeIdentifier(Object? raw) {
    if (raw is! Map) return null;
    final set = raw['set'];
    final number = raw['collector_number'];
    if (set is String && number is String) {
      return SetNumberIdentifier(set: set, number: number);
    }
    final name = raw['name'];
    if (name is String) return NameIdentifier(name: name);
    return null;
  }

  static CollectionResponse _decode(String body) {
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

  static String? _details(String body) {
    try {
      final json = jsonDecode(body);
      if (json is Map && json['details'] is String) {
        return json['details'] as String;
      }
    } on FormatException {
      // Corps non JSON : pas de détail.
    }
    return null;
  }
}
