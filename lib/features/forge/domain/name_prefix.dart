import 'models/card_suggestion.dart';

// FT-140 (Q1) : comparer le début d'un nom de carte à ce qui est tapé, sans
// la casse, les accents ni les apostrophes.

const Map<String, String> _families = {
  'a': 'àáâäãå',
  'c': 'ç',
  'e': 'èéêë',
  'i': 'ìíîï',
  'n': 'ñ',
  'o': 'òóôöõø',
  'u': 'ùúûü',
  'y': 'ýÿ',
  'ae': 'æ',
  'oe': 'œ',
  'ss': 'ß',
};

final Map<String, String> _plain = {
  for (final MapEntry(key: base, value: letters) in _families.entries)
    for (final letter in letters.split('')) letter: base,
};

/// Les lettres accentuées de [letter] (`e` → `èéêë`), vide si elle n'en a
/// pas.
String accentsOf(String letter) => _families[letter] ?? '';

/// Vraies apostrophes, guillemets simples et accents graves.
const String apostrophes = "'’‘ʼ`´";

final RegExp _combining = RegExp(r'[\u0300-\u036f]');
final RegExp _space = RegExp(r'\s');

/// Un caractère replié ; vide : il ne compte pas.
String _fold(String char) {
  if (apostrophes.contains(char) || _combining.hasMatch(char)) return '';
  if (_space.hasMatch(char)) return ' ';
  final lower = char.toLowerCase();
  return _plain[lower] ?? lower;
}

/// [name] sans casse, accents ni apostrophes, espaces réduits.
String foldName(String name) {
  final out = StringBuffer();
  var pendingSpace = false;
  for (final char in name.split('')) {
    final folded = _fold(char);
    if (folded.isEmpty) continue;
    if (folded == ' ') {
      pendingSpace = out.isNotEmpty;
      continue;
    }
    if (pendingSpace) out.write(' ');
    pendingSpace = false;
    out.write(folded);
  }
  return out.toString();
}

/// Le nombre de caractères de [name] que couvre [query] ; `null` si le nom ne
/// commence pas ainsi.
int? prefixLength(String name, String query) {
  final wanted = foldName(query);
  if (wanted.isEmpty) return 0;
  var at = 0;
  var afterSpace = true;
  for (var i = 0; i < name.length; i++) {
    final folded = _fold(name[i]);
    if (folded == ' ' && afterSpace) continue;
    for (final char in folded.split('')) {
      if (at == wanted.length) break;
      if (wanted[at] != char) return null;
      at++;
    }
    if (folded.isNotEmpty) afterSpace = folded == ' ';
    if (at == wanted.length) {
      // L'accent écrit à part reste avec sa lettre.
      var end = i + 1;
      while (end < name.length && _combining.hasMatch(name[end])) {
        end++;
      }
      return end;
    }
  }
  return null;
}

/// Les cartes de [cards] dont un nom commence par [query], une par nom : le
/// nom exact d'abord, puis l'ordre donné, ou l'ordre [alphabetical] du nom
/// montré.
List<CardSuggestion> rankSuggestions(
  Iterable<CardSuggestion> cards,
  String query, {
  bool alphabetical = false,
}) {
  final wanted = foldName(query);
  final seen = <String>{};
  final kept = <({CardSuggestion card, String label})>[];
  for (final card in cards) {
    final label = card.labelFor(query);
    if (prefixLength(label, query) == null || !seen.add(card.name)) continue;
    kept.add((card: card, label: foldName(label)));
  }
  if (alphabetical) {
    kept.sort((a, b) {
      final byLabel = a.label.compareTo(b.label);
      return byLabel != 0 ? byLabel : a.card.name.compareTo(b.card.name);
    });
  }
  bool exact(({CardSuggestion card, String label}) k) =>
      k.label == wanted || foldName(frontName(k.card.name)) == wanted;
  return [
    for (final k in kept)
      if (exact(k)) k.card,
    for (final k in kept)
      if (!exact(k)) k.card,
  ];
}

/// Le recto d'une carte à deux noms : `Fire // Ice` → `Fire`.
String frontName(String name) => name.split(' // ').first;
