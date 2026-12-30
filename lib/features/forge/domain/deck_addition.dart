import 'package:equatable/equatable.dart';

import 'decklist_lines.dart';
import 'decklist_parser.dart';
import 'decklist_rewriter.dart';
import 'game/deck_parser.dart';
import 'models/card_suggestion.dart';
import 'models/deck_entry.dart';
import 'name_prefix.dart';

/// La decklist après l'ajout d'une carte (FT-140).
class DeckAddition extends Equatable {
  const DeckAddition({
    required this.text,
    required this.start,
    required this.end,
    required this.added,
    required this.copies,
  });

  final String text;

  /// La ligne écrite ou changée, dans [text] : `text.substring(start, end)`.
  final int start;
  final int end;

  /// Vrai : une nouvelle ligne ; faux : un exemplaire de plus.
  final bool added;

  /// Exemplaires de la carte dans le deck, après l'ajout.
  final int copies;

  @override
  List<Object?> get props => [text, start, end, added, copies];
}

final RegExp _dash = RegExp(r'\s+-\s+');

/// Deux graphies d'un même nom ont la même clé : `Elsa - Snow Queen` et
/// `Elsa, Snow Queen`. Un tiret sans espaces compte : `Charizard-EX` et
/// `Charizard ex` sont deux cartes.
String _nameKey(String name) => foldName(name.replaceAll(_dash, ', '));

bool Function(DeckEntry) _isCard(CardSuggestion card) {
  final keys = {
    for (final name in [
      card.name,
      frontName(card.name),
      ?card.printedName,
      ...card.aliases,
    ])
      _nameKey(name),
  };
  return (entry) => keys.contains(_nameKey(entry.name));
}

/// Exemplaires de [card] dans les cartes de [text], toutes lignes comptées ;
/// ni la section `// Jetons` ni les lignes paires (FT-023).
int copiesInDeck(
  String text,
  CardSuggestion card, {
  DeckParser parser = const DecklistParser(),
}) {
  final isCard = _isCard(card);
  return mainDeckRows(
    text,
    parser,
  ).map((r) => r.$2).nonNulls.where(isCard).fold(0, (n, e) => n + e.qty);
}

/// Ajoute un exemplaire de [card] à [text] : la première ligne de la carte
/// gagne un exemplaire ; sans ligne, `1 Nom` s'écrit après la dernière carte,
/// avant `// Jetons`. Le reste, octet pour octet.
DeckAddition addToDeck(
  String text,
  CardSuggestion card, {
  DeckParser parser = const DecklistParser(),
}) {
  final isCard = _isCard(card);
  final rows = mainDeckRows(text, parser);
  final copies = copiesInDeck(text, card, parser: parser) + 1;
  final index = rows.indexWhere((r) => r.$2 != null && isCard(r.$2!));
  if (index < 0) return _newLine(text, '1 ${card.name}', copies);
  final (row, entry) = rows[index];
  final line = withQuantity(row.line, entry!.qty + 1);
  final start = rows
      .take(index)
      .fold(0, (n, r) => n + r.$1.line.length + r.$1.ending.length);
  return DeckAddition(
    text: text.replaceRange(start, start + row.line.length, line),
    start: start,
    end: start + line.length,
    added: false,
    copies: copies,
  );
}

DeckAddition _newLine(String text, String line, int copies) {
  DeckAddition at(String before, String after) => DeckAddition(
    text: '$before$line$after',
    start: before.length,
    end: before.length + line.length,
    added: true,
    copies: copies,
  );
  if (text.trim().isEmpty) return at('', '');
  final rows = decklistRows(text);
  final header = rows.indexWhere(
    (r) => DecklistParser.tokenHeader.hasMatch(r.$1.trim()),
  );
  final cards = header < 0 ? rows : rows.sublist(0, header);
  final last = cards.lastIndexWhere((r) => r.$1.trim().isNotEmpty);
  final eol = rows
      .map((r) => r.$2)
      .firstWhere((e) => e.isNotEmpty, orElse: () => '\n');
  // Que des jetons : la carte passe devant.
  if (last < 0) return at('', '$eol$text');
  final offset = cards
      .take(last + 1)
      .fold(0, (n, r) => n + r.$1.length + r.$2.length);
  final before = text.substring(0, offset);
  final ending = cards[last].$2;
  return ending.isEmpty
      ? at('$before$eol', '')
      : at(before, '$ending${text.substring(offset)}');
}

/// La ligne `1 [name]` se relit-elle avec exactement ce nom ? `Unown [K]`
/// perd ses crochets chez l'analyseur : la carte n'est pas proposée.
bool readsBack(String name, DeckParser parser) {
  final entry = parser.parseLine('1 $name');
  return entry != null &&
      entry.qty == 1 &&
      entry.name == name &&
      entry.setCode == null &&
      entry.number == null &&
      entry.back == null;
}
