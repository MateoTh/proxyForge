import 'decklist_parser.dart';
import 'models/deck_entry.dart';

/// Remplace l'extension et le numéro de toutes les lignes désignant [key],
/// sans toucher au reste : quantité, `x`, nom et espaces de bord tels
/// qu'écrits, autres lignes et fins de ligne octet pour octet. Une ligne
/// simple (`1 Sol Ring`) gagne `(SET) numéro`.
String rewriteDecklist(
  String text, {
  required CardKey key,
  required String set,
  required String number,
  DecklistParser parser = const DecklistParser(),
}) {
  final target = ' (${set.toUpperCase()}) $number';
  final out = StringBuffer();
  for (final m in RegExp(r'([^\r\n]*)(\r\n|\r|\n|$)').allMatches(text)) {
    final line = m.group(1)!;
    final ending = m.group(2)!;
    if (line.isEmpty && ending.isEmpty) break;
    out.write(_rewriteLine(line, key, target, parser));
    out.write(ending);
  }
  return out.toString();
}

String _rewriteLine(
  String line,
  CardKey key,
  String target,
  DecklistParser parser,
) {
  final entry = parser.parseLine(line.trim());
  // Une ligne paire (FT-023) appartient à la section, réécrite entière.
  if (entry == null || entry.key != key || entry.back != null) return line;
  final trailing = line.substring(line.trimRight().length);
  var body = line.trimRight();
  // Suffixes d'export (FT-026) : détachés puis remis tels qu'écrits.
  final tags = DecklistParser.trailingTags.firstMatch(body)?.group(0) ?? '';
  body = body.substring(0, body.length - tags.length);
  final full = DecklistParser.fullLine.firstMatch(body);
  String head;
  if (full == null) {
    head = body;
  } else {
    // La regex ancre `(SET) numéro` en fin de ligne : la dernière occurrence
    // de `(SET)` est donc la bonne, même si le nom contient des parenthèses.
    final marker = '(${full.group(3)!})';
    head = body.substring(0, body.lastIndexOf(marker)).trimRight();
  }
  return '$head$target$tags$trailing';
}
