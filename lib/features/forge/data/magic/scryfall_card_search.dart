import 'package:http/http.dart' as http;

import '../../domain/models/card_language.dart';
import '../../domain/models/card_suggestion.dart';
import '../../domain/models/source_error.dart';
import '../../domain/name_prefix.dart';
import '../../domain/ports/card_search.dart';
import '../card_search_http.dart';
import '../scryfall_throttle.dart';
import 'http_scryfall_gateway.dart';

/// La recherche Magic (FT-140 AC-1) : `/cards/search`, cartes papier dont le
/// nom commence ainsi, les plus jouées d'abord (EDHREC). Deux recherches par
/// seconde au plus.
class ScryfallCardSearch implements CardSearch {
  ScryfallCardSearch({
    required http.Client client,
    Clock clock = DateTime.now,
    Delay delay = realDelay,
    bool sendUserAgent = true,
  }) : _http = CardSearchHttp(
         client: client,
         clock: clock,
         throttle: ScryfallThrottle(
           minInterval: interval,
           clock: clock,
           delay: delay,
         ),
         headers: {
           if (sendUserAgent) 'User-Agent': HttpScryfallGateway.userAgent,
           'Accept': 'application/json',
         },
       );

  static const Duration interval = Duration(milliseconds: 500);

  final CardSearchHttp _http;
  final SearchMemory _memory = SearchMemory();

  @override
  Future<void> prepare({required CardLanguage language}) async {}

  @override
  Future<List<CardSuggestion>> search(
    String query, {
    required CardLanguage language,
  }) async => rankSuggestions(
    await _memory.cards(query, language, () => _ask(query, language)),
    query,
  );

  Future<SearchAnswer> _ask(String query, CardLanguage language) async {
    final languages = language == CardLanguage.en
        ? ''
        : '(lang:en or lang:${language.code}) ';
    final response = await _http.get(
      HttpScryfallGateway.searchEndpoint.replace(
        queryParameters: {
          'q':
              'game:paper -is:extra $languages'
              'name:/^${scryfallNamePattern(query)}/',
          'unique': 'cards',
          'order': 'edhrec',
        },
      ),
    );
    final json = searchJson(response);
    if (response.statusCode == 404 &&
        json is Map &&
        json['code'] == 'not_found') {
      return (cards: const <CardSuggestion>[], complete: true);
    }
    final data = json is Map ? json['data'] : null;
    if (response.statusCode >= 400 || data is! List) {
      throw SourceRejected(status: response.statusCode, details: null);
    }
    return (
      cards: [
        for (final card in data)
          if (card is Map) ?_suggestion(card),
      ],
      complete: (json as Map)['has_more'] != true,
    );
  }

  static CardSuggestion? _suggestion(Map<Object?, Object?> card) {
    final name = card['name'];
    if (name is! String) return null;
    final faces = [
      if (card['card_faces'] case final List<Object?> list)
        for (final f in list)
          if (f is Map) f,
    ];
    return CardSuggestion(
      name: name,
      printedName: _printedName(card, faces),
      thumbnailUrl: _image(card, faces, 'small'),
      imageUrl: _image(card, faces, 'large'),
    );
  }

  static String? _printedName(
    Map<Object?, Object?> card,
    List<Map<Object?, Object?>> faces,
  ) {
    if (card['printed_name'] case final String printed) return printed;
    final printed = [for (final f in faces) f['printed_name']]
        .whereType<String>();
    return printed.isEmpty ? null : printed.join(' // ');
  }

  /// L'image de la carte, sinon celle de son recto.
  static Uri? _image(
    Map<Object?, Object?> card,
    List<Map<Object?, Object?>> faces,
    String size,
  ) {
    for (final side in [card, ...faces.take(1)]) {
      final images = side['image_uris'];
      if (images is! Map) continue;
      if (images[size] case final String url) return Uri.parse(url);
    }
    return null;
  }
}

final RegExp _notWord = RegExp(r'[^\p{L}\p{N}\s-]', unicode: true);

/// [query] en expression régulière de Scryfall, qui distingue les accents et
/// les apostrophes : chaque lettre devient sa famille (`l[iìíîï]m`), une
/// apostrophe est facultative, et un `s` final de mot peut en suivre une
/// (`urzas` trouve « Urza's »).
String scryfallNamePattern(String query) {
  final text = query
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'\s+'), ' ')
      // Accents, composés ou écrits à part : repliés avant d'être rouverts.
      .splitMapJoin(
        RegExp('[$apostrophes ]'),
        onMatch: (m) => m[0]!,
        onNonMatch: foldName,
      );
  final out = StringBuffer();
  for (var i = 0; i < text.length; i++) {
    final char = text[i];
    final pair = i + 1 < text.length ? text.substring(i, i + 2) : '';
    if (apostrophes.contains(char)) {
      out.write("'?");
    } else if (pair == 'ae' || pair == 'oe') {
      out.write('($pair|${accentsOf(pair)})');
      i++;
    } else if (char == 's' &&
        i > 0 &&
        text[i - 1] != ' ' &&
        !apostrophes.contains(text[i - 1]) &&
        (i + 1 == text.length || text[i + 1] == ' ')) {
      out.write("'?s");
    } else if (accentsOf(char) case final accents when accents.isNotEmpty) {
      out.write('[$char$accents]');
    } else {
      out.write(char.replaceAllMapped(_notWord, (m) => '\\${m[0]}'));
    }
  }
  return out.toString();
}
