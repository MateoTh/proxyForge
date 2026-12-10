import 'dart:async';

import 'package:http/http.dart' as http;

import '../../domain/models/source_error.dart';
import '../scryfall_throttle.dart';

/// Politique réseau des index Lorcana (FT-116), celle de
/// `HttpTcgdexGateway` avec un délai plus long (un index pèse plusieurs
/// Mo) : 60 s, 3 tentatives sur réseau / 5xx / délai, aucune sur 4xx. Pas de
/// débit à tenir : un fichier par langue et par session.
const Duration lorcanaTimeout = Duration(seconds: 60);
const Duration lorcanaRetryPause = Duration(milliseconds: 500);
const int lorcanaMaxAttempts = 3;

const SourceNetworkError _networkError = SourceNetworkError(
  attempts: lorcanaMaxAttempts,
  timeoutSeconds: 60,
);

/// Les octets de [uri]. Lève `SourceNetworkError` après trois échecs,
/// `SourceRejected` sur 4xx. Toute exception du client est une erreur de
/// transport (le client navigateur lève ce qu'il veut).
Future<List<int>> lorcanaGet(
  http.Client client,
  Uri uri, {
  required Map<String, String> headers,
  required Delay delay,
}) async {
  for (var attempt = 1; attempt <= lorcanaMaxAttempts; attempt++) {
    http.Response? response;
    try {
      response = await client
          .get(uri, headers: headers)
          .timeout(lorcanaTimeout);
    } on Object {
      response = null;
    }
    if (response != null && response.statusCode < 500) {
      if (response.statusCode >= 400) {
        throw SourceRejected(status: response.statusCode, details: null);
      }
      return response.bodyBytes;
    }
    if (attempt < lorcanaMaxAttempts) await delay(lorcanaRetryPause);
  }
  throw _networkError;
}

/// Mémo de session : une réponse est gardée, un échec ne l'est pas.
Future<T> lorcanaMemo<K, T>(
  Map<K, Future<T>> memo,
  K key,
  Future<T> Function() request,
) {
  final known = memo[key];
  if (known != null) return known;
  final future = request();
  memo[key] = future;
  future.then<void>(
    (_) {},
    onError: (Object _) {
      if (identical(memo[key], future)) memo.remove(key);
    },
  );
  return future;
}
