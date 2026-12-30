import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../domain/models/card_language.dart';
import '../domain/models/card_suggestion.dart';
import '../domain/models/source_error.dart';
import '../domain/name_prefix.dart';
import 'scryfall_throttle.dart';

/// Sans rien recevoir pendant ce temps, la source est en panne (FT-140 Q7).
const Duration searchTimeout = Duration(seconds: 8);

/// Après un 429, plus aucune recherche pendant ce temps.
const Duration searchPause = Duration(seconds: 30);

/// Politique réseau de la recherche (FT-140 Q7) : une seule tentative, pour
/// proposer vite « Réessayer » ; après un 429, rien ne part pendant 30 s.
/// Rend toute réponse sous 500, sauf 429.
class CardSearchHttp {
  CardSearchHttp({
    required this.client,
    required this.throttle,
    required this.headers,
    this.clock = DateTime.now,
  });

  final http.Client client;
  final ScryfallThrottle throttle;
  final Map<String, String> headers;
  final Clock clock;

  DateTime? _pausedUntil;

  static const SourceRejected _tooMany = SourceRejected(
    status: 429,
    details: null,
  );

  Future<http.Response> get(Uri uri) async {
    if (_paused) throw _tooMany;
    await throttle.wait();
    // Une demande qui attendait son tour pendant le refus d'une autre.
    if (_paused) throw _tooMany;
    final response = await sendOnce(
      client,
      http.Request('GET', uri)..headers.addAll(headers),
    );
    if (response.statusCode == 429) {
      _pausedUntil = clock().add(searchPause);
      throw _tooMany;
    }
    return response;
  }

  bool get _paused {
    final until = _pausedUntil;
    return until != null && clock().isBefore(until);
  }
}

/// Envoie [request] une seule fois. Le délai court entre deux arrivées de
/// données : une longue liste sur une connexion lente aboutit, une source
/// muette échoue en 8 s. Toute exception du client et tout 5xx sont une
/// erreur de transport.
Future<http.Response> sendOnce(
  http.Client client,
  http.BaseRequest request,
) async {
  final http.Response response;
  try {
    final streamed = await client.send(request).timeout(searchTimeout);
    final bytes = await http.ByteStream(streamed.stream.timeout(searchTimeout))
        .toBytes();
    response = http.Response.bytes(
      bytes,
      streamed.statusCode,
      headers: streamed.headers,
    );
  } on Object {
    throw searchUnavailable;
  }
  if (response.statusCode >= 500) throw searchUnavailable;
  return response;
}

final SourceNetworkError searchUnavailable = SourceNetworkError(
  attempts: 1,
  timeoutSeconds: searchTimeout.inSeconds,
);

/// Le JSON d'une réponse, `null` s'il est illisible.
Object? searchJson(http.Response response) {
  try {
    return jsonDecode(utf8.decode(response.bodyBytes, allowMalformed: true));
  } on FormatException {
    return null;
  }
}

/// Ce qu'une source a répondu : [complete] quand elle n'avait rien de plus.
typedef SearchAnswer = ({List<CardSuggestion> cards, bool complete});

/// Les réponses de la session (FT-140 Q7) : une saisie déjà cherchée ne
/// repart pas, et la suite d'une saisie à la réponse complète se trie sur
/// place. Un échec n'est pas gardé.
class SearchMemory {
  final Map<(CardLanguage, String), SearchAnswer> _answers = {};

  /// Les cartes à trier pour [query], sans autre tri que celui de la source.
  Future<List<CardSuggestion>> cards(
    String query,
    CardLanguage language,
    Future<SearchAnswer> Function() ask,
  ) async {
    final folded = foldName(query);
    if (_answers[(language, folded)] case final known?) return known.cards;
    for (var length = folded.length - 1; length > 0; length--) {
      final shorter = _answers[(language, folded.substring(0, length))];
      if (shorter != null && shorter.complete) return shorter.cards;
    }
    final answer = await ask();
    _answers[(language, folded)] = answer;
    return answer.cards;
  }
}

/// Le `s` qui finit un mot, avec la lettre d'avant.
final RegExp _wordFinalS = RegExp(r'\Ss(?=\s|$)', caseSensitive: false);

/// Le début de [query] que la source trouvera quelle que soit l'écriture du
/// génitif : elle distingue `harpies` de `Harpie's`, on lui demande donc
/// `harpie` et le tri se fait ici. Trop court, la saisie part entière.
String apostropheFreeStem(String query) {
  final text = query.trim();
  final finalS = text.indexOf(_wordFinalS);
  final cuts = [
    text.indexOf(RegExp('[$apostrophes]')),
    if (finalS >= 0) finalS + 1,
  ].where((i) => i >= 0);
  if (cuts.isEmpty) return text;
  final cut = cuts.reduce((a, b) => a < b ? a : b);
  final stem = text.substring(0, cut).trim();
  return stem.length < 2 ? text : stem;
}
