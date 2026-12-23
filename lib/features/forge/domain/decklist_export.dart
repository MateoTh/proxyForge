import 'deck_copies.dart';
import 'decklist_parser.dart';
import 'game/deck_parser.dart';
import 'models/card_language.dart';
import 'models/deck_entry.dart';
import 'models/resolved_card.dart';
import 'mpc/mpc_notation.dart';
import 'sides_notation.dart';

/// En-tête de la section des jetons, telle que le parser la reconnaît.
const String tokenSectionHeader = '// Jetons';

/// Decklist des cartes **imprimées** (FT-019) : une ligne `qté Nom (SET) n°`
/// par carte résolue, quantités fusionnées par clé dans l'ordre de première
/// apparition, nom canonique Scryfall, impression définitive (celle résolue,
/// donc celle choisie à l'Aperçu). Les introuvables n'y sont pas. Les jetons,
/// emblèmes et donjons (`kind.isExtra`) vont sous `// Jetons` (FT-021) : le
/// fichier se réimporte tel quel, section autoritaire. FT-112 : l'impression
/// s'écrit dans le format du [parser].
String printedDecklist(
  List<DeckEntry> entries,
  Map<CardKey, ResolvedCard> resolved, {
  DeckParser parser = const DecklistParser(),
}) {
  final firstEntry = <CardKey, DeckEntry>{};
  for (final e in entries) {
    firstEntry.putIfAbsent(e.key, () => e);
  }
  String designation(CardKey key, {String? fallbackSet, String? fallbackNum}) {
    final card = resolved[key]!;
    final set = card.set ?? fallbackSet;
    final number = card.number ?? fallbackNum;
    return set != null && number != null
        ? '${card.name}${parser.printingSuffix(set, number)}'
        : card.name;
  }

  final cards = StringBuffer();
  final extras = StringBuffer();
  for (final spec in mergedCopies(entries, resolved)) {
    final card = resolved[spec.front]!;
    final entry = firstEntry[spec.front]!;
    final buffer = card.kind.isExtra ? extras : cards;
    buffer.write(
      '${spec.qty} ${designation(spec.front, fallbackSet: entry.setCode, fallbackNum: entry.number)}',
    );
    // FT-079 : la langue réellement imprimée ; `[en]` choisi à la main
    // reste écrit.
    final printed = entry.resolvedLang;
    if (printed != null && printed != CardLanguage.en) {
      buffer.write(' [${printed.code}]');
    } else if (entry.lang == CardLanguage.en && !card.kind.isExtra) {
      buffer.write(' [en]');
    } else if (entry.mpcBound && entry.lang != null) {
      // FT-138 : l'art MPC cache la langue écrite, il ne l'efface pas.
      buffer.write(' [${entry.lang!.code}]');
    }
    // FT-077 : le design de la ligne, pour réimporter le même deck.
    if (entry.design case final design? when entry.designId != null) {
      buffer.write(' [perso: $design]');
    }
    // FT-139 : l'exception de ces exemplaires.
    if (spec.sides case final value?) buffer.write(sidesTag(value));
    if (entry.mpcBound) buffer.write(mpcTags(entry.mpc, entry.mpcBack));
    if (spec.back case final back?) {
      // FT-023 : le jeton au dos, même syntaxe que le parser.
      final ref = entries
          .firstWhere((e) => e.key == spec.front && e.backKey == back)
          .back!;
      buffer.write(
        ' // ${designation(back, fallbackSet: ref.setCode, fallbackNum: ref.number)}',
      );
      // FT-113 : le design du dos, en fin de ligne.
      if (ref.design case final design? when ref.designId != null) {
        buffer.write(' [perso: $design]');
      }
      if (ref.mpcBound) buffer.write(mpcTags(ref.mpc, null));
    }
    buffer.write('\n');
  }
  if (extras.isEmpty) return cards.toString();
  return '$cards${cards.isEmpty ? '' : '\n'}$tokenSectionHeader\n$extras';
}
