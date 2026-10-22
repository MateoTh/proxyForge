import 'models/token_art.dart';
import 'ports/token_search_gateway.dart';
import 'token_name_translator.dart';

/// Recherche de jetons par nom (EN-002 AC-1) : un candidat par face porteuse
/// d'un `art_crop`, noms égaux à la requête d'abord, puis ordre Scryfall.
/// Avec un [translator] (FT-075), une requête française passe par ses mots
/// anglais ; le nom exact se compare alors sans ordre.
class TokenSearch {
  const TokenSearch(this.gateway, {this.translator});

  final TokenSearchGateway gateway;
  final TokenNameTranslator? translator;

  Future<List<TokenArt>> search(String query) async {
    final q = query.trim();
    if (q.isEmpty) return const [];
    final words = translator?.translate(q);
    final cards = words == null
        ? await gateway.searchTokens(q)
        : await gateway.searchTokens(q, words: words);
    final arts = [for (final card in cards) ...artsOf(card)];
    final wanted = q.toLowerCase();
    final wantedWords = words == null ? null : _bag(words.join(' '));
    bool exact(TokenArt a) {
      if (a.name.toLowerCase() == wanted) return true;
      if (wantedWords == null) return false;
      final have = _bag(a.name);
      return have.length == wantedWords.length && have.containsAll(wantedWords);
    }

    return [...arts.where(exact), ...arts.where((a) => !exact(a))];
  }

  static Set<String> _bag(String text) =>
      TokenNameTranslator.normalize(text).split(' ').toSet();

  /// Les faces d'une carte : `card_faces` porteuses d'`image_uris`
  /// (`double_faced_token`), sinon la carte elle-même.
  static List<TokenArt> artsOf(Map<String, Object?> card) {
    final set = card['set'];
    final number = card['collector_number'];
    if (set is! String || number is! String) return const [];
    final faces = card['card_faces'];
    final sources = [
      if (faces is List)
        for (final f in faces)
          if (f is Map && f['image_uris'] is Map) f.cast<String, Object?>(),
    ];
    return [
      for (final source in sources.isEmpty ? [card] : sources)
        ?_art(source, set: set, number: number, fallback: card),
    ];
  }

  static TokenArt? _art(
    Map<String, Object?> face, {
    required String set,
    required String number,
    required Map<String, Object?> fallback,
  }) {
    final uris = face['image_uris'];
    final crop = uris is Map ? uris['art_crop'] : null;
    final url = crop is String ? Uri.tryParse(crop) : null;
    if (url == null) return null;
    String? text(String key) {
      final v = face[key] ?? fallback[key];
      return v is String ? v : null;
    }

    return TokenArt(
      name: text('name') ?? '',
      typeLine: text('type_line') ?? '',
      set: set,
      number: number,
      artCropUrl: url,
      power: face['power'] as String?,
      toughness: face['toughness'] as String?,
      artist: text('artist'),
      oracleText: switch (text('oracle_text')) {
        final t? when t.trim().isNotEmpty => t,
        _ => null,
      },
    );
  }
}
