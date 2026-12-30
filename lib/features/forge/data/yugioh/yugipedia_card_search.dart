import 'package:http/http.dart' as http;

import '../../domain/models/card_language.dart';
import '../../domain/models/card_suggestion.dart';
import '../../domain/models/source_error.dart';
import '../../domain/name_prefix.dart';
import '../../domain/ports/card_search.dart';
import '../card_search_http.dart';
import '../scryfall_throttle.dart';
import 'http_yugipedia_gateway.dart';
import 'yugipedia_wikitext.dart';

/// La recherche Yu-Gi-Oh! sur le web (FT-140 AC-3) : les pages de Yugipedia
/// dont le titre commence ainsi, cartes du TCG seulement. Les redirections
/// du wiki donnent les noms français et les anciens noms. Sans vignette :
/// leurs images pèsent 560 Ko (Q6) ; [imageOf] demande celle d'une carte.
///
/// [throttle] est celui de la passerelle et des images : une requête par
/// seconde en tout.
class YugipediaCardSearch implements CardSearch, LateCardImages {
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

  /// Les images déjà demandées, par nom ; un échec n'est pas gardé.
  final Map<String, Uri?> _images = {};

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

  @override
  Future<Uri?> imageOf(CardSuggestion card) async {
    if (_images.containsKey(card.name)) return _images[card.name];
    final Map<Object?, Object?> result;
    try {
      result = (await _query({
        'redirects': '1',
        'prop': 'pageimages',
        'piprop': 'original|name',
        'titles': card.name,
      })).result;
    } on SourceError {
      return null;
    }
    return _images[card.name] = switch (result['pages']) {
      [
        {
          'pageimage': final String file,
          'original': {'source': final String source},
        },
        ...,
      ]
          when isYugipediaScan(file) =>
        Uri.parse(source),
      _ => null,
    };
  }

  Future<SearchAnswer> _ask(String query) async {
    final (:result, :complete) = await _query({
      'generator': 'prefixsearch',
      'gpssearch': apostropheFreeStem(query),
      // Le maximum : les pages d'anime et de jeux vidéo comptent aussi, et
      // « Dark Magician » n'arrive qu'après la cinquantième de « dark mag ».
      'gpslimit': '500',
      'redirects': '1',
      'prop': 'categories',
      'clcategories': _tcgCards,
      'cllimit': 'max',
    });
    final pages = result['pages'];
    final redirects = result['redirects'];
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
      complete: complete,
    );
  }

  /// `action=query`, une seule tentative ; [complete] : rien de plus à lire.
  Future<({Map<Object?, Object?> result, bool complete})> _query(
    Map<String, String> parameters,
  ) async {
    final response = await _http.get(
      Uri.https(HttpYugipediaGateway.host, HttpYugipediaGateway.path, {
        'action': 'query',
        'format': 'json',
        'formatversion': '2',
        'origin': '*',
        ...parameters,
      }),
    );
    final json = searchJson(response);
    if (response.statusCode >= 400 || json is! Map || json['error'] != null) {
      throw SourceRejected(status: response.statusCode, details: null);
    }
    final result = json['query'];
    return (
      result: result is Map ? result : const <Object?, Object?>{},
      complete: json['continue'] == null,
    );
  }
}
