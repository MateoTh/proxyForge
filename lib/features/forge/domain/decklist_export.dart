import 'deck_quantities.dart';
import 'models/deck_entry.dart';
import 'models/resolved_card.dart';

/// Decklist des cartes **imprimées** (FT-019) : une ligne `qté Nom (SET) n°`
/// par carte résolue, quantités fusionnées par clé dans l'ordre de première
/// apparition, nom canonique Scryfall, impression définitive (celle résolue,
/// donc celle choisie à l'Aperçu). Les introuvables n'y sont pas.
String printedDecklist(
  List<DeckEntry> entries,
  Map<CardKey, ResolvedCard> resolved,
) {
  final firstEntry = <CardKey, DeckEntry>{};
  for (final e in entries) {
    firstEntry.putIfAbsent(e.key, () => e);
  }
  final buffer = StringBuffer();
  for (final MapEntry(key: key, value: qty) in mergedQuantities(
    entries,
    resolved,
  ).entries) {
    final card = resolved[key]!;
    final entry = firstEntry[key]!;
    final set = card.set ?? entry.setCode;
    final number = card.number ?? entry.number;
    buffer.write('$qty ${card.name}');
    if (set != null && number != null) {
      buffer.write(' (${set.toUpperCase()}) $number');
    }
    buffer.write('\n');
  }
  return buffer.toString();
}
