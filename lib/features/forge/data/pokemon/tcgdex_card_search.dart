import '../../domain/models/card_language.dart';
import '../../domain/models/card_suggestion.dart';
import '../../domain/name_prefix.dart';
import '../../domain/ports/card_search.dart';
import '../session_memo.dart';
import 'tcgdex_card_mapper.dart';
import 'tcgdex_gateway.dart';
import 'tcgdex_source.dart';

/// La recherche Pokémon (FT-140 AC-2) : la liste complète de TCGdex, lue une
/// fois par session et par langue, puis tout se trie ici. Une ligne par nom,
/// avec la vignette de l'impression que l'app retiendrait
/// (`TcgdexSource`) ; ni Pocket, ni nom sans aucune image.
class TcgdexCardSearch implements CardSearch {
  TcgdexCardSearch({required this.gateway});

  final TcgdexListGateway gateway;

  final Map<String, Future<List<Map<String, Object?>>>> _lists = {};
  final Map<String, Future<List<Map<String, Object?>>>> _sets = {};
  final Map<CardLanguage, Future<List<CardSuggestion>>> _names = {};

  @override
  Future<void> prepare({required CardLanguage language}) => _index(language);

  @override
  Future<List<CardSuggestion>> search(
    String query, {
    required CardLanguage language,
  }) async =>
      rankSuggestions(await _index(language), query, alphabetical: true);

  Future<List<CardSuggestion>> _index(CardLanguage language) {
    final lang = TcgdexSource.languages.contains(language)
        ? language
        : CardLanguage.en;
    return sessionMemo(_names, lang, () async {
      final english = _list(CardLanguage.en);
      final sets = sessionMemo(_sets, '', gateway.setList);
      final local = lang == CardLanguage.en ? null : _list(lang);
      await Future.wait<void>([english, sets, ?local]);
      return _suggestions(await english, await sets, await local ?? const []);
    });
  }

  Future<List<Map<String, Object?>>> _list(CardLanguage lang) =>
      sessionMemo(_lists, lang.code, () => gateway.cardList(lang.code));

  static List<CardSuggestion> _suggestions(
    List<Map<String, Object?>> english,
    List<Map<String, Object?>> setList,
    List<Map<String, Object?>> localList,
  ) {
    final sets = {
      for (final json in setList)
        if (TcgdexSet.fromJson(json) case final set?) set.id: set,
    };
    final local = {for (final card in localList) card['id']: card};
    final byName = <String, _Name>{};
    for (final card in english) {
      final name = card['name'];
      final set = sets[_setId(card)];
      if (name is! String || set == null || set.pocket) continue;
      final written = _basicEnergy.hasMatch(name)
          ? basicEnergyName(name)
          : name;
      final group = byName.putIfAbsent(written, _Name.new);
      if (written != name) group.aliases.add(name);
      if (tcgdexImage(card) == null) continue;
      final best = group.best;
      if (best == null || tcgdexNewer((card, set), best)) {
        group.best = (card, set);
      }
      // Une impression sans traduction n'empêche pas de trouver le nom.
      if (local[card['id']]?['name'] case final String localName) {
        group.localName = localName;
      }
    }
    return [
      for (final MapEntry(key: name, value: group) in byName.entries)
        if (group.best case (final card, _))
          _suggestion(name, group, card, local),
    ];
  }

  static CardSuggestion _suggestion(
    String name,
    _Name group,
    Map<String, Object?> card,
    Map<Object?, Map<String, Object?>> local,
  ) {
    final translated = local[card['id']];
    final image =
        (translated == null ? null : tcgdexImage(translated)) ??
        tcgdexImage(card)!;
    return CardSuggestion(
      name: name,
      printedName: switch (translated?['name']) {
        final String printed => printed,
        _ => group.localName,
      },
      aliases: group.aliases,
      thumbnailUrl: Uri.parse('$image/low.png'),
      imageUrl: Uri.parse('$image/high.webp'),
    );
  }

  static final RegExp _basicEnergy = RegExp(
    r'^basic\s.+\senergy$',
    caseSensitive: false,
  );

  /// L'extension d'une carte de la liste : son identifiant sans son numéro.
  static String? _setId(Map<String, Object?> card) {
    final (id, number) = (card['id'], card['localId']);
    if (id is! String || number is! String || !id.endsWith('-$number')) {
      return null;
    }
    return id.substring(0, id.length - number.length - 1);
  }
}

/// Les impressions d'un nom, réduites à ce que la liste montre.
class _Name {
  final Set<String> aliases = {};
  (Map<String, Object?>, TcgdexSet)? best;
  String? localName;
}
