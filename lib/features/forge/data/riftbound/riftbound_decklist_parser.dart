import 'dart:convert';

import '../../domain/decklist_parser.dart';
import '../../domain/game/deck_parser.dart';
import '../../domain/models/deck_entry.dart';
import '../../domain/models/decklist_parse_result.dart';
import 'riftbound_catalog.dart';

/// L'export « Text list » de Piltover Archive (FT-119 AC-2) :
///
/// ```text
/// Legend:
/// 1 Volibear, Relentless Storm
/// MainDeck:
/// 3 Vi, Destructive
/// Runes:
/// 8 Body Rune
/// ```
///
/// Lignes `N Nom` ou `N Nom SET-NUM` (`3 Jinx, Rebel OGN-202a`, l'impression
/// qu'écrit l'app) ; en-têtes de section ignorés, avec ou sans `:` ni `(n)` ;
/// toutes les sections sont imprimées, runes et réserve comprises ; suffixe
/// `[perso: nom]` comme sur Magic, `[fr]` toléré sans effet (anglais seul).
/// Une ligne au format Magic, un code Tabletop Simulator ou un « Deck code »
/// ne sont pas reconnus. Pas de section Jetons.
class RiftboundDecklistParser implements DeckParser {
  const RiftboundDecklistParser();

  /// Code d'extension de trois caractères, tiret, numéro : `OGN-202a`,
  /// `OGN-300s`, `OGN-300*`, `RAD-R04a`, `VEN-SP1`, `UNL-T02`, casse libre.
  static const String _code =
      r'([A-Za-z][A-Za-z0-9]{2})-((?:[Rr]|[Tt]|[Ss][Pp])?\d{1,3}[A-Za-z]?\*?)';

  static final RegExp _full = RegExp(r'^(\d+)\s*x?\s+(.+?)\s+' + _code + r'$');

  static final RegExp _simple = RegExp(r'^(\d+)\s*x?\s+(.+?)$');

  /// `Legend:`, `MainDeck:`, `Main Deck`, `Runes (12)`, `Rune Pool`,
  /// `Sideboard:` ; jamais une ligne qui commence par un chiffre.
  static final RegExp _header = RegExp(
    r'^(legends?|champions?|main\s*deck|battlefields?|runes?|rune\s+pool|'
    r'sideboard)\s*(\(\d+\))?\s*:?\s*(\(\d+\))?$',
    caseSensitive: false,
  );

  /// Les en-têtes qu'aucun autre jeu n'écrit : `MainDeck` et `Sideboard`
  /// n'en sont pas.
  static final RegExp _signingHeader = RegExp(
    r'^(legends?|champions?|battlefields?|runes?|rune\s+pool)\s*(\(\d+\))?'
    r'\s*:?\s*(\(\d+\))?$',
    caseSensitive: false,
  );

  /// `8 Body Rune` : les six runes de base.
  static final RegExp _rune = RegExp(
    r'^\d+\s*x?\s+(fury|calm|mind|body|chaos|order)\s+rune$',
    caseSensitive: false,
  );

  @override
  DecklistParseResult parse(String text) {
    final entries = <DeckEntry>[];
    final unrecognized = <UnrecognizedLine>[];
    final lines = const LineSplitter().convert(text);
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i].trim();
      if (line.isEmpty ||
          line.startsWith('#') ||
          line.startsWith('//') ||
          _header.hasMatch(line)) {
        continue;
      }
      final entry = parseLine(line);
      if (entry != null) {
        entries.add(entry);
      } else {
        unrecognized.add(UnrecognizedLine(lineNumber: i + 1, raw: line));
      }
    }
    return DecklistParseResult(entries: entries, unrecognized: unrecognized);
  }

  /// Une ligne faite seulement de codes : `OGN-249-1 VEN-139-2 …` (Tabletop
  /// Simulator) ou un code de deck d'un seul bloc (`CIAAAAAA…`).
  static final RegExp _codesOnly = RegExp(
    r'^[A-Z]{2,4}-[A-Za-z0-9-]+(\s+[A-Z]{2,4}-[A-Za-z0-9-]+)*$'
    r'|^[A-Z0-9]{16,}$',
  );

  @override
  DeckEntry? parseLine(String line, {DeckSection section = DeckSection.main}) {
    if (_header.hasMatch(line)) return null;
    // Sans quantité : un exemplaire, comme en Magic. Un code Tabletop
    // Simulator ou un code de deck n'est pas un nom de carte.
    if (_codesOnly.hasMatch(line)) return null;
    line = DecklistParser.withImpliedQuantity(line);
    final design = DecklistParser.designOf(line);
    final body = DecklistParser.stripTags(line);
    // Une ligne Magic n'est pas une carte Riftbound au nom étrange.
    if (DecklistParser.fullLine.hasMatch(body)) return null;
    final full = _full.firstMatch(body);
    final number = full == null
        ? null
        : RiftboundCatalog.normalizeNumber(full.group(4)!);
    if (full != null && number != null) {
      final qty = int.parse(full.group(1)!);
      if (qty == 0) return null;
      return DeckEntry(
        qty: qty,
        name: full.group(2)!.trim(),
        setCode: full.group(3)!.toLowerCase(),
        number: number,
        design: design,
      );
    }
    final simple = _simple.firstMatch(body);
    if (simple == null) return null;
    final qty = int.parse(simple.group(1)!);
    if (qty == 0) return null;
    return DeckEntry(qty: qty, name: simple.group(2)!.trim(), design: design);
  }

  /// FT-119 AC-3 : signent ce format les en-têtes propres au jeu, les lignes
  /// de runes et les lignes terminées par un code `SET-NUM`.
  @override
  int signatureCount(String text) {
    var count = 0;
    for (final raw in const LineSplitter().convert(text)) {
      final line = raw.trim();
      if (line.isEmpty) continue;
      if (_signingHeader.hasMatch(line)) {
        count++;
        continue;
      }
      final body = DecklistParser.stripTags(line);
      if (_rune.hasMatch(body)) {
        count++;
        continue;
      }
      final entry = parseLine(line);
      if (entry != null && entry.setCode != null) count++;
    }
    return count;
  }

  /// ` SET-NUM` en fin de ligne, et l'espace qui le précède.
  static final RegExp _printing = RegExp(r'\s+' + _code + r'$');

  @override
  String withoutPrinting(String body) {
    if (!_full.hasMatch(body)) return body;
    return body.replaceFirst(_printing, '');
  }

  @override
  String printingSuffix(String set, String number) =>
      ' ${set.toUpperCase()}-${RiftboundCatalog.writeNumber(number)}';
}
