import 'dart:convert';

import 'models/deck_entry.dart';
import 'models/decklist_parse_result.dart';

/// Étape 1 du pipeline : texte de decklist → entrées typées + rejets.
///
/// Transposition de `LINE_RE` / `LINE_RE_SIMPLE` du script. Le groupe numéro
/// accepte lettres (tout alphabet), chiffres, `_`, `-`, `★` et `†` : les
/// numéros de collection ne sont **pas** numériques.
class DecklistParser {
  const DecklistParser();

  /// `1 Adrix et Nev, jumemages (C21) 336` / `4x Lightning Bolt (2ED) 162`.
  /// Groupes : 1 quantité, 2 nom, 3 extension, 4 numéro.
  static final RegExp fullLine = RegExp(
    r'^\s*(\d+)\s*x?\s+(.+?)\s+\((\w{2,6})\)\s+([\p{L}\p{N}_\u2605\u2020-]+)\s*$',
    unicode: true,
  );

  /// `1 Nom` sans extension ni numéro.
  static final RegExp _simple = RegExp(r'^\s*(\d+)\s*x?\s+(.+?)\s*$');

  /// En-tête de la section des jetons (FT-021) : `// Jetons`, `// Tokens`,
  /// casse libre, deux-points tolérés. Toute autre ligne `//` la ferme.
  static final RegExp tokenHeader = RegExp(
    r'^//\s*(jetons|tokens)\s*:?\s*$',
    caseSensitive: false,
  );

  DecklistParseResult parse(String text) {
    final entries = <DeckEntry>[];
    final unrecognized = <UnrecognizedLine>[];
    var section = DeckSection.main;
    var hasTokenSection = false;

    final lines = const LineSplitter().convert(text);
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i].trim();
      if (line.startsWith('//')) {
        if (tokenHeader.hasMatch(line)) {
          section = DeckSection.tokens;
          hasTokenSection = true;
        } else {
          section = DeckSection.main;
        }
        continue;
      }
      if (line.isEmpty || line.startsWith('#')) continue;

      final entry = parseLine(line, section: section);
      if (entry != null) {
        entries.add(entry);
      } else {
        unrecognized.add(UnrecognizedLine(lineNumber: i + 1, raw: line));
      }
    }

    return DecklistParseResult(
      entries: entries,
      unrecognized: unrecognized,
      hasTokenSection: hasTokenSection,
    );
  }

  /// Une ligne déjà `trim()`ée → entrée, ou `null` si non reconnue
  /// (quantité 0 comprise).
  DeckEntry? parseLine(String line, {DeckSection section = DeckSection.main}) {
    final full = fullLine.firstMatch(line);
    if (full != null) {
      final qty = int.parse(full.group(1)!);
      if (qty == 0) return null;
      return DeckEntry(
        qty: qty,
        name: full.group(2)!.trim(),
        setCode: full.group(3)!.toLowerCase(),
        number: full.group(4)!,
        section: section,
      );
    }

    final simple = _simple.firstMatch(line);
    if (simple != null) {
      final qty = int.parse(simple.group(1)!);
      if (qty == 0) return null;
      return DeckEntry(
        qty: qty,
        name: simple.group(2)!.trim(),
        section: section,
      );
    }

    return null;
  }
}
