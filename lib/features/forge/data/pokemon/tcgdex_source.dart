import '../../domain/language_binding.dart';
import '../../domain/models/card_language.dart';
import '../../domain/models/deck_entry.dart';
import '../../domain/models/printing.dart';
import '../../domain/models/resolved_card.dart';
import '../../domain/pipeline/forge_event.dart';
import '../../domain/ports/card_localizer.dart';
import '../../domain/ports/card_resolver.dart';
import '../../domain/ports/printings_gateway.dart';
import 'tcgdex_card_mapper.dart';
import 'tcgdex_gateway.dart';

/// Pokémon sur TCGdex (FT-112) : résolution, autres artworks et langues, sur
/// un même [gateway] (débit partagé).
///
/// - Une ligne `CODE NUMÉRO` est lue à l'extension dont l'abréviation
///   officielle est le code (le premier identifiant qui a ce numéro) ; une
///   ligne sans code, par son nom.
/// - Une carte sans image (les énergies de base récentes) prend l'impression
///   papier la plus récente de la même carte qui en a une.
/// - Pokémon TCG Pocket (série `tcgp`) n'existe pas en papier : jamais
///   proposé.
///
/// Toutes les réponses (404 comprises) sont gardées pour la session ; une
/// requête en échec ne l'est pas.
class TcgdexSource implements CardResolver, PrintingsGateway, CardLocalizer {
  TcgdexSource({required this.gateway});

  /// Langues servies par TCGdex dans la numérotation internationale.
  static const List<CardLanguage> languages = [
    CardLanguage.en,
    CardLanguage.fr,
    CardLanguage.de,
    CardLanguage.it,
    CardLanguage.es,
    CardLanguage.pt,
  ];

  final TcgdexGateway gateway;

  final Map<String, Future<List<String>>> _ids = {};
  final Map<String, Future<TcgdexSet?>> _sets = {};
  final Map<String, Future<Map<String, Object?>?>> _cards = {};
  final Map<String, Future<List<Map<String, Object?>>>> _named = {};
  final Map<String, Future<List<Printing>>> _printings = {};

  /// Localisations déjà demandées (`set/numéro/langue`), pour la progression.
  final Set<String> _asked = {};

  static Future<T> _memo<T>(
    Map<String, Future<T>> memo,
    String key,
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

  Future<TcgdexSet?> _set(String id) => _memo(_sets, id, () async {
    final json = await gateway.set(id);
    return json == null ? null : TcgdexSet.fromJson(json);
  });

  /// Identifiants TCGdex d'un code de decklist ; un code qui n'est pas une
  /// abréviation officielle est essayé comme identifiant.
  Future<List<String>> _setIds(String code) =>
      _memo(_ids, code.toLowerCase(), () async {
        final ids = await gateway.setIdsForCode(code.toUpperCase());
        if (ids.isNotEmpty) return ids;
        final id = code.toLowerCase();
        return await _set(id) == null ? const [] : [id];
      });

  Future<Map<String, Object?>?> _card(String lang, String id, String number) =>
      _memo(_cards, '$lang/$id/$number', () => gateway.card(lang, id, number));

  Future<List<Map<String, Object?>>> _cardsNamed(String name) =>
      _memo(_named, name.toLowerCase(), () => gateway.cardsNamed(name));

  // --- Résolution (AC-2) ----------------------------------------------------

  @override
  Future<ResolveResult> resolve(
    List<DeckEntry> entries, {
    ResolveProgressCallback? onProgress,
  }) async {
    final uniques = <CardKey, DeckEntry>{};
    for (final e in entries) {
      uniques.putIfAbsent(e.key, () => e);
      if (e.backAsEntry case final back?) {
        uniques.putIfAbsent(back.key, () => back);
      }
    }
    final ordered = uniques.values.toList();
    final resolved = <CardKey, ResolvedCard>{};
    final notFound = <NotFoundCard>[];
    for (var i = 0; i < ordered.length; i++) {
      onProgress?.call(ordered.length, i + 1, ordered.length);
      final e = ordered[i];
      final card = await _resolve(e);
      if (card == null) {
        notFound.add(
          NotFoundCard(name: e.name, setCode: e.setCode, number: e.number),
        );
      } else {
        resolved[e.key] = card;
      }
    }
    return ResolveResult(resolved: resolved, notFound: notFound);
  }

  Future<ResolvedCard?> _resolve(DeckEntry e) async {
    final code = e.setCode;
    final number = e.number;
    if (code == null || number == null) {
      final wanted = basicEnergyName(e.name).toLowerCase();
      final named = await _cardsNamed(e.name);
      final best = await _newest(
        named.where(
          (c) =>
              '${c['name']}'.toLowerCase() == e.name.toLowerCase() ||
              (c['energyType'] == 'Normal' &&
                  basicEnergyName('${c['name']}').toLowerCase() == wanted),
        ),
      );
      return best == null ? null : toResolvedCard(best.$1, best.$2, key: e.key);
    }
    for (final id in await _setIds(code)) {
      final json = await _card('en', id, number);
      final set = json == null ? null : await _set(id);
      if (json == null || set == null) continue;
      final card = toResolvedCard(json, set, key: e.key);
      if (card != null) return card;
      // Sans image : la même carte, ailleurs.
      final best = await _sameCard(pokemonIdentity(json));
      return best == null ? null : toResolvedCard(best.$1, best.$2, key: e.key);
    }
    return null;
  }

  Future<(Map<String, Object?>, TcgdexSet)?> _sameCard(String identity) async {
    final named = await _cardsNamed(identityName(identity));
    return _newest(named.where((c) => pokemonIdentity(c) == identity));
  }

  /// L'impression papier la plus récente avec une image ; à date égale, le
  /// plus petit numéro (la carte normale avant les raretés secrètes).
  Future<(Map<String, Object?>, TcgdexSet)?> _newest(
    Iterable<Map<String, Object?>> cards,
  ) async {
    (Map<String, Object?>, TcgdexSet)? best;
    for (final c in cards) {
      if (tcgdexImage(c) == null) continue;
      final set = await _setOf(c);
      if (set == null || set.pocket) continue;
      if (best == null || _newer((c, set), best)) best = (c, set);
    }
    return best;
  }

  static bool _newer(
    (Map<String, Object?>, TcgdexSet) a,
    (Map<String, Object?>, TcgdexSet) b,
  ) {
    final da = a.$2.releaseDate ?? DateTime(1996);
    final db = b.$2.releaseDate ?? DateTime(1996);
    if (da != db) return da.isAfter(db);
    return _numberOrder(a.$1) < _numberOrder(b.$1);
  }

  static int _numberOrder(Map<String, Object?> card) =>
      int.tryParse(tcgdexNumber(card) ?? '') ?? 1 << 30;

  Future<TcgdexSet?> _setOf(Map<String, Object?> card) async {
    final set = card['set'];
    final id = set is Map ? set['id'] : null;
    return id is String ? _set(id) : null;
  }

  // --- Autres artworks (AC-3) -----------------------------------------------

  /// Les impressions anglaises de la carte, la plus ancienne d'abord (comme
  /// `order=released` chez Scryfall : le catalogue les inverse).
  /// [multilingual] est sans effet : les langues passent par
  /// [printLanguages] et [printingsIn].
  @override
  Future<List<Printing>> printings(
    String identity, {
    bool multilingual = true,
  }) => _memo(_printings, identity, () async {
    final named = await _cardsNamed(identityName(identity));
    final found = <(Printing, int)>[];
    for (final c in named) {
      if (pokemonIdentity(c) != identity || tcgdexImage(c) == null) continue;
      final set = await _setOf(c);
      if (set == null || set.pocket) continue;
      final p = toPrinting(c, set);
      if (p != null) found.add((p, _numberOrder(c)));
    }
    found.sort((a, b) {
      final byDate = a.$1.releasedAt.compareTo(b.$1.releasedAt);
      return byDate != 0 ? byDate : a.$2.compareTo(b.$2);
    });
    return [for (final (p, _) in found) p];
  });

  // --- Langues (AC-4) -------------------------------------------------------

  @override
  Future<List<Printing>> printLanguages(String set, String number) async {
    for (final id in await _setIds(set)) {
      final english = await _card('en', id, number);
      final s = english == null ? null : await _set(id);
      if (english == null || s == null) continue;
      return [
        for (final lang in languages)
          if (await _card(lang.code, id, number) case final json?
              when tcgdexImage(json) != null)
            ?toPrinting(json, s, lang: lang, englishName: '${english['name']}'),
      ];
    }
    return const [];
  }

  @override
  Future<List<Printing>> printingsIn(
    String identity,
    CardLanguage language,
  ) async {
    final english = await printings(identity);
    final out = <Printing>[];
    for (final p in english.reversed) {
      final local = await _localized(p.set, p.number, language);
      if (local == null) continue;
      final printing = toPrinting(
        local.$1,
        local.$2,
        lang: language,
        englishName: p.name,
      );
      if (printing != null) out.add(printing);
    }
    return out;
  }

  /// La carte [set] [number] en [language], avec une image ; `null` sinon.
  Future<(Map<String, Object?>, TcgdexSet)?> _localized(
    String set,
    String number,
    CardLanguage language,
  ) async {
    for (final id in await _setIds(set)) {
      final json = await _card(language.code, id, number);
      final s = json == null ? null : await _set(id);
      if (json == null || s == null) continue;
      return tcgdexImage(json) == null ? null : (json, s);
    }
    return null;
  }

  /// Une requête par impression × langue voulue, puis [bindLanguages].
  /// [withScans] est sans effet : Pokémon n'a pas d'autre source d'images.
  @override
  Future<LanguageBinding> localize(
    List<DeckEntry> entries,
    Map<CardKey, ResolvedCard> resolved, {
    required CardLanguage preferred,
    void Function(int done, int total)? onProgress,
    bool withScans = true,
  }) async {
    final wanted = wantedLocalizations(
      entries,
      resolved,
      preferred: preferred,
    ).toList();
    String asked((CardKey, CardLanguage) w) {
      final english = resolved[w.$1]!;
      return '${english.set}/${english.number}/${w.$2.code}';
    }

    final misses = {
      for (final w in wanted)
        if (!_asked.contains(asked(w))) w,
    };
    if (misses.isNotEmpty) onProgress?.call(0, misses.length);
    var done = 0;
    final localized = <(CardKey, CardLanguage), ResolvedCard?>{};
    for (final w in wanted) {
      final (print, lang) = w;
      final english = resolved[print]!;
      final set = english.set;
      final number = english.number;
      final local = set == null || number == null
          ? null
          : await _localized(set, number, lang);
      localized[w] = local == null
          ? null
          : toResolvedCard(
              local.$1,
              local.$2,
              key: CardKey('${print.value}~${lang.code}'),
              lang: lang,
              english: english,
            );
      _asked.add(asked(w));
      if (misses.contains(w)) onProgress?.call(++done, misses.length);
    }
    return bindLanguages(
      entries,
      resolved,
      localized: localized,
      preferred: preferred,
    );
  }
}
