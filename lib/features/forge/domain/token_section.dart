import 'decklist_export.dart';
import 'decklist_parser.dart';

/// Une ligne de la section des jetons, au format de l'export (FT-019) :
/// `2 Treasure (TAFR) 15`.
String tokenLine(int qty, String name, String set, String number) =>
    '$qty $name (${set.toUpperCase()}) $number';

/// Écrit la section `// Jetons` de [text] avec [lines] (FT-022) : la section
/// existante — de son en-tête à la prochaine ligne `//` exclue, ou la fin —
/// est remplacée, l'en-tête conservé tel qu'écrit ; sinon la section est
/// ajoutée en fin de texte après une ligne vide. Le reste du texte est
/// conservé octet pour octet, fins de ligne comprises. `[]` laisse l'en-tête
/// seul : section vide, donc aucun jeton (FT-021).
String writeTokenSection(String text, List<String> lines) {
  final rows = <(String, String)>[];
  for (final m in RegExp(r'([^\r\n]*)(\r\n|\r|\n|$)').allMatches(text)) {
    final line = m.group(1)!;
    final ending = m.group(2)!;
    if (line.isEmpty && ending.isEmpty) break;
    rows.add((line, ending));
  }
  final eol = rows
      .map((r) => r.$2)
      .firstWhere((e) => e.isNotEmpty, orElse: () => '\n');
  final out = StringBuffer();

  final headerIndex = rows.indexWhere(
    (r) => DecklistParser.tokenHeader.hasMatch(r.$1.trim()),
  );
  if (headerIndex >= 0) {
    for (var i = 0; i < headerIndex; i++) {
      out.write(rows[i].$1);
      out.write(rows[i].$2);
    }
    final (header, headerEnding) = rows[headerIndex];
    final sectionEol = headerEnding.isEmpty ? eol : headerEnding;
    out.write(header);
    out.write(sectionEol);
    for (final l in lines) {
      out.write(l);
      out.write(sectionEol);
    }
    var i = headerIndex + 1;
    while (i < rows.length && !rows[i].$1.trim().startsWith('//')) {
      i++;
    }
    for (; i < rows.length; i++) {
      out.write(rows[i].$1);
      out.write(rows[i].$2);
    }
    return out.toString();
  }

  if (text.trim().isNotEmpty) {
    for (final (line, ending) in rows) {
      out.write(line);
      out.write(ending.isEmpty ? eol : ending);
    }
    out.write(eol);
  }
  out.write(tokenSectionHeader);
  out.write(eol);
  for (final l in lines) {
    out.write(l);
    out.write(eol);
  }
  return out.toString();
}
