import 'package:http/http.dart' as http;

import '../../domain/models/card_language.dart';
import '../../domain/models/card_suggestion.dart';
import '../../domain/models/source_error.dart';
import '../../domain/name_prefix.dart';
import '../../domain/ports/card_search.dart';
import '../card_search_http.dart';
import '../magic/http_scryfall_gateway.dart' show HttpScryfallGateway;
import '../scryfall_throttle.dart';
import 'http_ygoprodeck_gateway.dart';
import 'yugioh_card_mapper.dart';
import 'yugioh_gateway.dart';

/// La recherche Yu-Gi-Oh! sur desktop et téléphone (FT-140 AC-3) : `fname`
/// rend toutes les cartes dont le nom **contient** le texte, les débuts se
/// trient ici. En anglais ; en français si rien ne correspond, puisque l'app
/// lit les deux.
class YgoprodeckCardSearch implements CardSearch {
  YgoprodeckCardSearch({
    required http.Client client,
    Clock clock = DateTime.now,
    Delay delay = realDelay,
  }) : _http = CardSearchHttp(
         client: client,
         clock: clock,
         throttle: ScryfallThrottle(
           minInterval: interval,
           clock: clock,
           delay: delay,
         ),
         headers: const {
           'User-Agent': HttpScryfallGateway.userAgent,
           'Accept': 'application/json',
         },
       );

  static const Duration interval = Duration(milliseconds: 250);

  /// Ni jetons ni cartes Compétence.
  static const Set<String> _excluded = {'Token', 'Skill Card'};

  final CardSearchHttp _http;
  final SearchMemory _memory = SearchMemory();

  @override
  Future<void> prepare({required CardLanguage language}) async {}

  @override
  Future<List<CardSuggestion>> search(
    String query, {
    required CardLanguage language,
  }) async {
    final english = await _search(query, CardLanguage.en);
    return english.isNotEmpty ? english : _search(query, CardLanguage.fr);
  }

  Future<List<CardSuggestion>> _search(
    String query,
    CardLanguage language,
  ) async => rankSuggestions(
    await _memory.cards(query, language, () => _ask(query, language)),
    query,
    alphabetical: true,
  );

  Future<SearchAnswer> _ask(String query, CardLanguage language) async {
    // `Uri.https` écrit les espaces en `+` ; l'API les veut en `%20`.
    final response = await _http.get(
      Uri(
        scheme: 'https',
        host: HttpYgoprodeckGateway.host,
        path: HttpYgoprodeckGateway.path,
        query:
            'fname=${Uri.encodeComponent(apostropheFreeStem(query))}'
            '${language == CardLanguage.en ? '' : '&language=${language.code}'}',
      ),
    );
    final json = searchJson(response);
    final error = json is Map ? json['error'] : null;
    final none =
        response.statusCode == 400 &&
        error is String &&
        error.contains('No card matching');
    if (response.statusCode >= 400 && !none) {
      throw SourceRejected(status: response.statusCode, details: null);
    }
    return (
      cards: [
        for (final card in ygoprodeckCards(json))
          if (!_excluded.contains(card.type)) _suggestion(card),
      ],
      complete: true,
    );
  }

  static CardSuggestion _suggestion(YugiohCard card) => CardSuggestion(
    name: card.name,
    printedName: card.localName,
    aliases: {card.passcode, for (final a in card.artworks) a.passcode},
    thumbnailUrl: card.artworks.first.thumbnail,
    imageUrl: card.artworks.first.image,
  );
}
