import 'ticket_text.dart';

/// Noms de jetons français → mots anglais (FT-075). Scryfall n'a aucune
/// impression française de jeton : le dictionnaire (sous-types, généré par
/// `tool/gen_token_names_fr.py`) traduit la requête avant la recherche.
class TokenNameTranslator {
  const TokenNameTranslator(this.terms);

  /// `assets/token_names_fr.json` décodé ; illisible → dictionnaire vide.
  factory TokenNameTranslator.fromJson(Map<String, Object?> json) {
    final raw = json['terms'];
    if (raw is! Map) return const TokenNameTranslator({});
    return TokenNameTranslator({
      for (final e in raw.entries)
        if (e.key is String && e.value is String)
          normalize(e.key as String): e.value as String,
    });
  }

  /// Clé normalisée (minuscules, sans accents) → mot anglais.
  final Map<String, String> terms;

  bool get isEmpty => terms.isEmpty;

  /// Minuscules, sans accents, espaces simples.
  static String normalize(String text) =>
      ticketText(text.toLowerCase())
          .trim()
          .split(RegExp(r'\s+'))
          .where((w) => w.isNotEmpty)
          .join(' ');

  /// Les mots anglais de [query], le plus long terme connu d'abord ; un mot
  /// inconnu est gardé tel quel. `null` si rien n'a été traduit.
  List<String>? translate(String query) {
    final words = normalize(query).split(' ').where((w) => w.isNotEmpty);
    final list = words.toList();
    if (list.isEmpty || terms.isEmpty) return null;
    final longest = terms.keys.fold(
      1,
      (n, k) => k.split(' ').length > n ? k.split(' ').length : n,
    );
    final out = <String>[];
    var translated = false;
    for (var i = 0; i < list.length;) {
      var matched = false;
      for (var n = longest; n >= 1; n--) {
        if (i + n > list.length) continue;
        final english = terms[list.sublist(i, i + n).join(' ')];
        if (english != null) {
          out.add(english);
          i += n;
          translated = matched = true;
          break;
        }
      }
      if (!matched) out.add(list[i++]);
    }
    return translated ? out : null;
  }
}
