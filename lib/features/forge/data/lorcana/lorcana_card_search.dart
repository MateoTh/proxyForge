import '../../domain/models/card_language.dart';
import '../../domain/models/card_suggestion.dart';
import '../../domain/name_prefix.dart';
import '../../domain/ports/card_search.dart';
import '../card_search_http.dart';
import '../session_memo.dart';
import 'lorcana_source.dart';

/// La recherche Lorcana (FT-140 AC-4) : dans l'index de [source], le même
/// que celui de la forge. Il se télécharge au premier usage du champ, puis
/// sert hors connexion (desktop, téléphone).
class LorcanaCardSearch implements CardSearch {
  LorcanaCardSearch({required this.source});

  final LorcanaSource source;

  final Map<CardLanguage, Future<List<CardSuggestion>>> _names = {};

  @override
  Future<void> prepare({required CardLanguage language}) => _index(language);

  /// L'index a son propre délai, plus long : au bout de 8 s la recherche se
  /// dit indisponible, le téléchargement continue et « Réessayer » le
  /// retrouve.
  @override
  Future<List<CardSuggestion>> search(
    String query, {
    required CardLanguage language,
  }) async => rankSuggestions(
    await _index(language)
        .timeout(searchTimeout, onTimeout: () => throw searchUnavailable),
    query,
    alphabetical: true,
  );

  Future<List<CardSuggestion>> _index(CardLanguage language) => sessionMemo(
    _names,
    language,
    () async => [
      for (final (card, local) in await source.defaults(language))
        CardSuggestion(
          name: card.fullName,
          printedName: local?.fullName,
          thumbnailUrl: (local ?? card).thumbnailUrl,
          imageUrl: (local ?? card).imageUrl,
        ),
    ],
  );
}
