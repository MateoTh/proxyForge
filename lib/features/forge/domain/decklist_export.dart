import 'deck_quantities.dart';
import 'models/deck_entry.dart';
import 'models/resolved_card.dart';

/// En-tête de la section des jetons, telle que le parser la reconnaît.
const String tokenSectionHeader = '// Jetons';

/// Decklist des cartes **imprimées** (FT-019) : une ligne `qté Nom (SET) n°`
/// par carte résolue, quantités fusionnées par clé dans l'ordre de première
/// apparition, nom canonique Scryfall, impression définitive (celle résolue,
/// donc celle choisie à l'Aperçu). Les introuvables n'y sont pas. Les jetons,
/// emblèmes et donjons (`kind.isExtra`) vont sous `// Jetons` (FT-021) : le
/// fichier se réimporte tel quel, section autoritaire.
String printedDecklist(
  List<DeckEntry> entries,
  Map<CardKey, ResolvedCard> resolved,
) {
  final firstEntry = <CardKey, DeckEntry>{};
  for (final e in entries) {
    firstEntry.putIfAbsent(e.key, () => e);
  }
  final cards = StringBuffer();
  final extras = StringBuffer();
  for (final MapEntry(key: key, value: qty) in mergedQuantities(
    entries,
    resolved,
  ).entries) {
    final card = resolved[key]!;
    final entry = firstEntry[key]!;
    final set = card.set ?? entry.setCode;
    final number = card.number ?? entry.number;
    final buffer = card.kind.isExtra ? extras : cards;
    buffer.write('$qty ${card.name}');
    if (set != null && number != null) {
      buffer.write(' (${set.toUpperCase()}) $number');
    }
    buffer.write('\n');
  }
  if (extras.isEmpty) return cards.toString();
  return '$cards${cards.isEmpty ? '' : '\n'}$tokenSectionHeader\n$extras';
}
