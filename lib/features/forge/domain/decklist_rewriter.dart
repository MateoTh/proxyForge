import 'package:equatable/equatable.dart';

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

/// Une ligne d'une carte répartie (FT-065) : quantité et impression.
class CardLine extends Equatable {
  const CardLine({required this.qty, required this.set, required this.number});

  final int qty;
  final String set;
  final String number;

  @override
  List<Object?> get props => [qty, set, number];
}

/// Réécrit les lignes d'une carte (FT-065) : la première ligne de la section
/// principale dont la clé est dans [lineKeys] sert de gabarit et devient une
/// ligne par groupe de [groups] (quantité et `(SET) numéro` remplacés ; `x`,
/// nom, suffixes d'export, espaces et fin de ligne conservés) ; les autres
/// lignes de la carte disparaissent. Lignes paires (FT-023), section
/// `// Jetons` et autres lignes : octet pour octet.
String rewriteCardLines(
  String text, {
  required Set<CardKey> lineKeys,
  required List<CardLine> groups,
  DecklistParser parser = const DecklistParser(),
}) {
  final out = StringBuffer();
  var inTokens = false;
  var written = false;
  final lines = RegExp(r'([^\r\n]*)(\r\n|\r|\n|$)').allMatches(text).toList();
  // Fin de ligne à insérer entre deux groupes quand le gabarit n'en a pas.
  final anyEnding = lines
      .map((m) => m.group(2)!)
      .firstWhere((e) => e.isNotEmpty, orElse: () => '\n');
  for (final m in lines) {
    final line = m.group(1)!;
    final ending = m.group(2)!;
    if (line.isEmpty && ending.isEmpty) break;
    final trimmed = line.trim();
    if (trimmed.startsWith('//')) {
      inTokens = DecklistParser.tokenHeader.hasMatch(trimmed);
    }
    final entry = inTokens ? null : parser.parseLine(trimmed);
    final ours =
        entry != null && entry.back == null && lineKeys.contains(entry.key);
    if (!ours) {
      out
        ..write(line)
        ..write(ending);
      continue;
    }
    if (written) continue;
    written = true;
    for (var i = 0; i < groups.length; i++) {
      final g = groups[i];
      final target = ' (${g.set.toUpperCase()}) ${g.number}';
      final rewritten = _rewriteLine(
        line,
        entry.key,
        target,
        parser,
      ).replaceFirstMapped(RegExp(r'^(\s*)\d+'), (q) => '${q[1]}${g.qty}');
      out
        ..write(rewritten)
        ..write(
          i < groups.length - 1
              ? (ending.isEmpty ? anyEnding : ending)
              : ending,
        );
    }
  }
  return out.toString();
}
