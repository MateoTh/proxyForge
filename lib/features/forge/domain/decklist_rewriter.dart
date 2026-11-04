import 'package:equatable/equatable.dart';

import 'decklist_parser.dart';
import 'design_library.dart';
import 'models/card_language.dart';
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

/// Sentinelle : le suffixe de design de la ligne est gardé tel quel.
const Object _keepDesign = Object();

/// Un suffixe de design et l'espace qui le précède.
final RegExp _designTagWithSpace = RegExp(
  r'\s*\[\s*perso\s*:[^\]]*\]',
  caseSensitive: false,
);

String _designTag(String name) => ' [perso: $name]';

/// Un suffixe de langue (FT-079) et l'espace qui le précède.
final RegExp _languageTagWithSpace = RegExp(
  r'\s*\[\s*(' + CardLanguage.values.map((l) => l.code).join('|') + r')\s*\]',
  caseSensitive: false,
);

String _rewriteLine(
  String line,
  CardKey key,
  String target,
  DecklistParser parser, {
  Object? design = _keepDesign,
  Object? lang = _keepDesign,
}) {
  final entry = parser.parseLine(line.trim());
  // Une ligne paire (FT-023) appartient à la section, réécrite entière.
  if (entry == null || entry.key != key || entry.back != null) return line;
  final trailing = line.substring(line.trimRight().length);
  var body = line.trimRight();
  // Suffixes d'export (FT-026) : détachés puis remis tels qu'écrits.
  var tags = DecklistParser.trailingTags.firstMatch(body)?.group(0) ?? '';
  body = body.substring(0, body.length - tags.length);
  // FT-077 : le design du groupe remplace celui de la ligne, après les
  // autres suffixes.
  // FT-079 : la langue du groupe, avant le design.
  final keptDesign = identical(design, _keepDesign);
  if (!identical(lang, _keepDesign)) {
    final designs = _designTagWithSpace.allMatches(tags).map((m) => m[0]!);
    tags = tags
        .replaceAll(_designTagWithSpace, '')
        .replaceAll(_languageTagWithSpace, '');
    if (lang is CardLanguage) tags = '$tags [${lang.code}]';
    if (keptDesign) tags = '$tags${designs.join()}';
  }
  if (!keptDesign) {
    tags = tags.replaceAll(_designTagWithSpace, '');
    if (design is String) tags = '$tags${_designTag(design)}';
  }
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

/// Une ligne d'une carte répartie (FT-065) : quantité, impression et
/// design perso éventuel (FT-077, `[perso: <nom>]`).
class CardLine extends Equatable {
  const CardLine({
    required this.qty,
    required this.set,
    required this.number,
    this.design,
    this.lang,
  });

  final int qty;
  final String set;
  final String number;
  final String? design;

  /// Langue choisie à la main (FT-079) : `[fr]` écrit ; `null` : aucun
  /// suffixe (la ligne suit la langue préférée).
  final CardLanguage? lang;

  @override
  List<Object?> get props => [qty, set, number, design, lang];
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
        design: g.design,
        lang: g.lang,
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

/// Renomme le suffixe `[perso: from]` en `[perso: to]` sur toutes les lignes
/// (FT-077) ; `to == null` le retire. Nom comparé sans casse ; le reste,
/// octet pour octet.
String rewriteDesignName(String text, {required String from, String? to}) {
  final key = DesignLibrary.normalize(from);
  final out = StringBuffer();
  for (final m in RegExp(r'([^\r\n]*)(\r\n|\r|\n|$)').allMatches(text)) {
    final line = m.group(1)!;
    final ending = m.group(2)!;
    if (line.isEmpty && ending.isEmpty) break;
    final tags = DecklistParser.trailingTags.firstMatch(line);
    if (tags == null) {
      out
        ..write(line)
        ..write(ending);
      continue;
    }
    final renamed = tags.group(0)!.replaceAllMapped(_designTagWithSpace, (t) {
      final name = DecklistParser.designTag.firstMatch(t.group(0)!)!.group(1)!;
      if (DesignLibrary.normalize(name) != key) return t.group(0)!;
      return to == null ? '' : _designTag(to);
    });
    out
      ..write(line.substring(0, tags.start))
      ..write(renamed)
      ..write(ending);
  }
  return out.toString();
}
