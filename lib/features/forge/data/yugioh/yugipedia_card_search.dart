import 'package:http/http.dart' as http;

import '../../domain/models/card_language.dart';
import '../../domain/models/card_suggestion.dart';
import '../../domain/models/source_error.dart';
import '../../domain/name_prefix.dart';
import '../../domain/ports/card_search.dart';
import '../card_search_http.dart';
import '../scryfall_throttle.dart';
import 'http_yugipedia_gateway.dart';

/// La recherche Yu-Gi-Oh! sur le web (FT-140 AC-3) : les pages de Yugipedia
/// dont le titre commence ainsi, cartes du TCG seulement. Les redirections
/// du wiki donnent les noms français et les anciens noms. Sans vignette :
/// leurs images pèsent 560 Ko (Q6).
///
/// [throttle] est celui de la passerelle et des images : une requête par
/// seconde en tout.
class YugipediaCardSearch implements CardSearch {
  YugipediaCardSearch({
    required http.Client client,
    required ScryfallThrottle throttle,
    Clock clock = DateTime.now,
  }) : _http = CardSearchHttp(
         client: client,
         throttle: throttle,
         clock: clock,
         headers: HttpYugipediaGateway.browserHeaders,
       );

  static const String _tcgCards = 'Category:TCG cards';

  /// `DA01-AE001` : une redirection par code d'extension n'est pas un nom.
  static final RegExp _setCode = RegExp(r'^[A-Z0-9]{2,5}-[A-Z]{0,2}\d+$');

  final CardSearchHttp _http;
  final SearchMemory _memory = SearchMemory();

  @override
  Future<void> prepare({required CardLanguage language}) async {}

  @override
  Future<List<CardSuggestion>> search(
    String query, {
    required CardLanguage language,
  }) async => rankSuggestions(
    await _memory.cards(query, CardLanguage.en, () => _ask(query)),
    query,
    alphabetical: true,
  );

  Future<SearchAnswer> _ask(String query) async {
    final parameters = {
      'action': 'query',
      'format': 'json',
      'formatversion': '2',
      'origin': '*',
      'generator': 'prefixsearch',
      'gpssearch': apostropheFreeStem(query),
      // Le maximum : les pages d'anime et de jeux vidéo comptent aussi, et
      // « Dark Magician » n'arrive qu'après la cinquantième de « dark mag ».
      'gpslimit': '500',
      'redirects': '1',
      'prop': 'categories',
      'clcategories': _tcgCards,
      'cllimit': 'max',
    };
    final response = await _http.get(
      Uri.https(
        HttpYugipediaGateway.host,
        HttpYugipediaGateway.path,
        parameters,
      ),
    );
    final json = searchJson(response);
    if (response.statusCode >= 400 || json is! Map || json['error'] != null) {
      throw SourceRejected(status: response.statusCode, details: null);
    }
    final result = json['query'];
    final pages = result is Map ? result['pages'] : null;
    final redirects = result is Map ? result['redirects'] : null;
    final otherNames = <String, List<String>>{};
    for (final r in redirects is List ? redirects : const <Object?>[]) {
      if (r case {'from': final String from, 'to': final String to}
          when !_setCode.hasMatch(from)) {
        otherNames.putIfAbsent(to, () => []).add(from);
      }
    }
    return (
      cards: [
        for (final page in pages is List ? pages : const <Object?>[])
          if (page case {
            'title': final String title,
            'categories': [_, ...],
          }) ...[
            CardSuggestion(name: title),
            // Le tri garde la première qui commence par la saisie.
            for (final other in otherNames[title] ?? const <String>[])
              CardSuggestion(name: title, printedName: other),
          ],
      ],
      complete: json['continue'] == null,
    );
  }
}
