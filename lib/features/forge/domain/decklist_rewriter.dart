import 'package:equatable/equatable.dart';

import 'decklist_lines.dart';
import 'decklist_parser.dart';
import 'design_library.dart';
import 'game/deck_parser.dart';
import 'models/card_language.dart';
import 'models/deck_entry.dart';
import 'mpc/mpc_art.dart';
import 'mpc/mpc_notation.dart';
import 'models/print_settings.dart';
import 'sides_notation.dart';

/// Remplace l'extension et le numéro de toutes les lignes désignant [key],
/// sans toucher au reste : quantité, `x`, nom et espaces de bord tels
/// qu'écrits, autres lignes et fins de ligne octet pour octet. Une ligne
/// simple (`1 Sol Ring`) gagne `(SET) numéro`. FT-112 : l'impression s'écrit
/// dans le format du [parser] (` OBF 125` pour Pokémon).
String rewriteDecklist(
  String text, {
  required CardKey key,
  required String set,
  required String number,
  DeckParser parser = const DecklistParser(),
}) {
  final target = parser.printingSuffix(set, number);
  final out = StringBuffer();
  for (final m in decklistLineWithEnding.allMatches(text)) {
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
  DeckParser parser, {
  Object? design = _keepDesign,
  Object? lang = _keepDesign,
  Object? sides = _keepDesign,
  String? mpc,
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
  // FT-139 : les côtés du groupe, en dernier ; sans exception, le suffixe du
  // gabarit part (une valeur inconnue reste).
  if (sides is TwoSidedPrint) {
    tags = '${withoutSidesTags(tags)}${sidesTag(sides)}';
  } else if (sides == null) {
    tags = withoutSidesTags(tags, keepUnknown: true);
  }
  // FT-138 : [mpc] remplace les suffixes MPC, en dernier ; `null` les garde.
  if (mpc != null) tags = '${tags.replaceAll(mpcTagWithSpace, '')}$mpc';
  final head = parser.withoutPrinting(body);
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
    this.sides,
    this.mpc,
    this.mpcBack,
  });

  final int qty;
  final String set;
  final String number;
  final String? design;

  /// Langue choisie à la main (FT-079) : `[fr]` écrit ; `null` : aucun
  /// suffixe (la ligne suit la langue préférée).
  final CardLanguage? lang;

  /// Côtés à imprimer de ces exemplaires (FT-139) : `[côtés: avant]` écrit ;
  /// `null` : pas de suffixe (ils suivent le réglage du deck).
  final TwoSidedPrint? sides;

  /// Arts MPC du recto et du verso (FT-138) ; `null` : aucun suffixe.
  final MpcArt? mpc;
  final MpcArt? mpcBack;

  @override
  List<Object?> get props => [
    qty,
    set,
    number,
    design,
    lang,
    sides,
    mpc,
    mpcBack,
  ];
}

/// Réécrit les lignes d'une carte (FT-065) : la première ligne de la section
/// principale dont la clé est dans [lineKeys] sert de gabarit et devient une
/// ligne par groupe de [groups] (quantité et `(SET) numéro` remplacés ; `x`,
/// nom, suffixes d'export, espaces et fin de ligne conservés) ; les autres
/// lignes de la carte disparaissent. Lignes paires (FT-023), section
/// `// Jetons` et autres lignes : octet pour octet. [keepSides] : le suffixe
/// `[côtés: …]` du gabarit reste tel qu'écrit (carte à une face, FT-139).
String rewriteCardLines(
  String text, {
  required Set<CardKey> lineKeys,
  required List<CardLine> groups,
  bool keepSides = false,
  DeckParser parser = const DecklistParser(),
}) {
  final out = StringBuffer();
  var inTokens = false;
  var written = false;
  final lines = decklistLineWithEnding.allMatches(text).toList();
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
      final target = parser.printingSuffix(g.set, g.number);
      final rewritten =
          _rewriteLine(
            line,
            entry.key,
            target,
            parser,
            design: g.design,
            lang: g.lang,
            sides: keepSides ? _keepDesign : g.sides,
            mpc: mpcTags(g.mpc, g.mpcBack),
          ).replaceFirstMapped(
            // Sans quantité écrite (1 par défaut), elle est ajoutée.
            RegExp(r'^(\s*)(\d+|(?=\S))'),
            (q) => q[2]!.isEmpty ? '${q[1]}${g.qty} ' : '${q[1]}${g.qty}',
          );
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

/// Une ligne et sa fin, telles qu'écrites.
typedef _Row = ({String line, String ending});

/// Les lignes de [text] et, pour chacune, l'entrée qu'elle porte dans la
/// section principale (`null` : en-tête, commentaire, ligne paire FT-023,
/// section `// Jetons`, ou ligne non reconnue).
List<(_Row, DeckEntry?)> _mainRows(String text, DeckParser parser) {
  final rows = <(_Row, DeckEntry?)>[];
  var inTokens = false;
  for (final m in decklistLineWithEnding.allMatches(text)) {
    final line = m.group(1)!;
    final ending = m.group(2)!;
    if (line.isEmpty && ending.isEmpty) break;
    final trimmed = line.trim();
    if (trimmed.startsWith('//')) {
      inTokens = DecklistParser.tokenHeader.hasMatch(trimmed);
    }
    final entry = inTokens ? null : parser.parseLine(trimmed);
    rows.add((
      (line: line, ending: ending),
      entry != null && entry.back == null ? entry : null,
    ));
  }
  return rows;
}

/// Recolle [rows] ; une dernière ligne retirée ne laisse pas de fin de
/// ligne orpheline (`A\nB` sans `B` donne `A`).
String _join(List<_Row> rows, {required bool droppedLast}) {
  final out = StringBuffer();
  for (var i = 0; i < rows.length; i++) {
    final r = rows[i];
    out.write(r.line);
    if (!(droppedLast && i == rows.length - 1)) out.write(r.ending);
  }
  return out.toString();
}

/// L'art écrit sur une ligne, au-delà de l'impression (FT-138) : ce qui
/// distingue deux lignes d'une même impression.
class LineArt extends Equatable {
  const LineArt({
    this.design,
    this.lang,
    this.mpc,
    this.mpcBack,
    this.ignoreMpc = false,
    this.ignoreMpcBack = false,
  });

  LineArt.of(DeckEntry e)
    : this(design: e.design, lang: e.lang, mpc: e.mpc, mpcBack: e.mpcBack);

  final String? design;
  final CardLanguage? lang;
  final MpcArt? mpc;
  final MpcArt? mpcBack;

  /// L'image écrite ne compte pas : un design la couvre, ou la carte n'a pas
  /// de verso.
  final bool ignoreMpc;
  final bool ignoreMpcBack;

  /// La ligne [e] montre-t-elle cet art ?
  bool shownBy(DeckEntry e) =>
      design?.toLowerCase() == e.design?.toLowerCase() &&
      lang == e.lang &&
      (ignoreMpc || mpc == e.mpc) &&
      (ignoreMpcBack || mpcBack == e.mpcBack);

  /// Le nom d'un design se compare sans casse (FT-077).
  @override
  List<Object?> get props => [design?.toLowerCase(), lang, mpc, mpcBack];
}

/// FT-134 : « + » / « − » d'une carte dans le panneau. La quantité de la
/// **dernière** ligne de la section principale dont la clé est dans
/// [lineKeys] change de [delta] ; seul le nombre change (`x`, nom,
/// impression écrite ou non, suffixes, espaces et fin de ligne gardés) ; une
/// ligne sans quantité (1) la reçoit ; à 0, la ligne disparaît. Les autres
/// lignes, octet pour octet. FT-138 : la ligne est la dernière qui porte
/// [art] ; à défaut (`null`, ou une carte dont aucune ligne ne l'écrit), la
/// dernière de la carte. [where] restreint les lignes dans les deux cas
/// (FT-139 : celles des mêmes côtés à imprimer).
String stepCardLine(
  String text, {
  required Set<CardKey> lineKeys,
  required int delta,
  LineArt? art,
  bool Function(DeckEntry entry)? where,
  DeckParser parser = const DecklistParser(),
}) {
  final rows = _mainRows(text, parser);
  bool ours((_Row, DeckEntry?) r) =>
      r.$2 != null &&
      lineKeys.contains(r.$2!.key) &&
      (where == null || where(r.$2!));
  var index = rows.lastIndexWhere(
    (r) => ours(r) && art?.shownBy(r.$2!) == true,
  );
  if (index < 0) index = rows.lastIndexWhere(ours);
  if (index < 0 || delta == 0) return text;
  final ((:line, :ending), entry) = rows[index];
  final next = entry!.qty + delta;
  final kept = [for (final r in rows) r.$1];
  if (next <= 0) {
    kept.removeAt(index);
    return _join(kept, droppedLast: index == rows.length - 1 && ending.isEmpty);
  }
  kept[index] = (
    line: line.replaceFirstMapped(
      // Sans quantité écrite (1 par défaut), elle est ajoutée.
      RegExp(r'^(\s*)(\d+|(?=\S))'),
      (q) => q[2]!.isEmpty ? '${q[1]}$next ' : '${q[1]}$next',
    ),
    ending: ending,
  );
  return _join(kept, droppedLast: false);
}

/// FT-134 : « Retirer du deck ». Toutes les lignes de la section principale
/// dont la clé est dans [lineKeys] disparaissent ; lignes paires (FT-023),
/// section `// Jetons` et autres lignes, octet pour octet.
String removeCardLines(
  String text, {
  required Set<CardKey> lineKeys,
  DeckParser parser = const DecklistParser(),
}) {
  final rows = _mainRows(text, parser);
  bool ours((_Row, DeckEntry?) r) =>
      r.$2 != null && lineKeys.contains(r.$2!.key);
  if (!rows.any(ours)) return text;
  final kept = [
    for (final r in rows)
      if (!ours(r)) r.$1,
  ];
  // La dernière ligne gardée perd sa fin si toutes celles qui la suivaient
  // sont parties et que le texte ne finissait pas par une fin de ligne.
  final lastKept = rows.lastIndexWhere((r) => !ours(r));
  final droppedTail = lastKept < rows.length - 1 && rows.last.$1.ending.isEmpty;
  return _join(kept, droppedLast: droppedTail);
}

/// La ligne [line] avec le suffixe de [sides] pour seul `[côtés: …]`
/// (FT-139) ; `null` le retire. Une ligne qui dit déjà [sides] reste telle
/// qu'écrite ; espaces de fin gardés.
String withSidesTag(String line, TwoSidedPrint? sides) {
  final body = line.trimRight();
  final tags = DecklistParser.trailingTags.firstMatch(body)?.group(0) ?? '';
  if (sides != null && readSidesTags(tags) == sides) return line;
  final kept = withoutSidesTags(tags);
  if (sides == null && kept == tags) return line;
  return '${body.substring(0, body.length - tags.length)}$kept'
      '${sides == null ? '' : sidesTag(sides)}${line.substring(body.length)}';
}

/// FT-139 : « Côtés à imprimer » d'une carte à un exemplaire. Seul le suffixe `[côtés: …]` change, sur
/// toutes les lignes de la section principale dont la clé est dans
/// [lineKeys] ; les autres lignes, octet pour octet.
String rewriteCardSides(
  String text, {
  required Set<CardKey> lineKeys,
  required TwoSidedPrint? sides,
  DeckParser parser = const DecklistParser(),
}) => _join([
  for (final (row, entry) in _mainRows(text, parser))
    entry != null && lineKeys.contains(entry.key)
        ? (line: withSidesTag(row.line, sides), ending: row.ending)
        : row,
], droppedLast: false);

/// Renomme le suffixe `[perso: from]` en `[perso: to]` sur toutes les lignes
/// (FT-077) ; `to == null` le retire. Nom comparé sans casse ; le reste,
/// octet pour octet.
String rewriteDesignName(String text, {required String from, String? to}) {
  final key = DesignLibrary.normalize(from);
  final out = StringBuffer();
  for (final m in decklistLineWithEnding.allMatches(text)) {
    final line = m.group(1)!;
    final ending = m.group(2)!;
    if (line.isEmpty && ending.isEmpty) break;
    // FT-113 : toute la ligne, pour le recto d'une paire (`… 15 [perso: Or]
    // // Soldier …`) ; les noms de cartes n'ont pas de crochets (FT-026).
    final renamed = line.replaceAllMapped(_designTagWithSpace, (t) {
      final name = DecklistParser.designTag.firstMatch(t.group(0)!)!.group(1)!;
      if (DesignLibrary.normalize(name) != key) return t.group(0)!;
      return to == null ? '' : _designTag(to);
    });
    out
      ..write(renamed)
      ..write(ending);
  }
  return out.toString();
}
