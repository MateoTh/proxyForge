import '../../domain/decklist_lines.dart';
import '../../domain/decklist_parser.dart';
import '../../domain/game/deck_parser.dart';
import '../../domain/models/deck_entry.dart';
import '../../domain/models/decklist_parse_result.dart';

/// L'export Pokémon TCG Live (FT-112), tel que le produisent Pokémon TCG
/// Live et Limitless :
///
/// ```text
/// Pokémon: 20
/// 4 Mega Kangaskhan ex MEG 104
/// Energy: 14
/// 6 Grass Energy MEE 9
/// Total Cards: 60
/// ```
///
/// Lignes `N Nom CODE NUMÉRO` ou `N Nom` ; en-têtes de section et total
/// ignorés ; suffixes `[fr]` et `[perso: nom]` comme sur Magic ; préfixe `* `
/// de l'ancien Pokémon TCG Online toléré. Une ligne au format Magic
/// (`(SET) n`) n'est pas reconnue. Pas de section Jetons.
class PokemonDecklistParser implements DeckParser {
  const PokemonDecklistParser();

  /// Code d'extension : majuscules, chiffres, tirets (`OBF`, `PR-SV`,
  /// `30C`) ; numéro : lettres et chiffres, avec au moins un chiffre
  /// (`125`, `SWSH062`, `TG05`).
  static final RegExp _full = RegExp(
    r'^(\d+)\s*x?\s+(.+?)\s+([A-Z0-9][A-Z0-9.]*(?:-[A-Z0-9.]+)*)\s+'
    r'([A-Za-z0-9-]*\d[A-Za-z0-9-]*)$',
  );

  static final RegExp _simple = RegExp(r'^(\d+)\s*x?\s+(.+?)$');

  /// `Pokémon: 20`, `Pokemon - 20`, `Trainer: 26`, `Energy (14)`,
  /// `Total Cards: 60` ; jamais une ligne qui commence par un chiffre.
  static final RegExp _header = RegExp(
    r'^(pok[eé]mon|trainers?|energy|energies|total\s+cards)\s*[:(\-–]',
    caseSensitive: false,
  );

  /// Préfixe de l'ancien Pokémon TCG Online.
  static final RegExp _star = RegExp(r'^\*\s*');

  /// `054` → `54` : le même numéro, écrit avec ou sans zéros.
  static String normalizeNumber(String number) =>
      RegExp(r'^\d+$').hasMatch(number)
      ? number.replaceFirst(RegExp(r'^0+(?=\d)'), '')
      : number;

  @override
  DecklistParseResult parse(String text) {
    final entries = <DeckEntry>[];
    final unrecognized = <UnrecognizedLine>[];
    final lines = decklistLines(text);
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

  @override
  DeckEntry? parseLine(String line, {DeckSection section = DeckSection.main}) {
    if (_header.hasMatch(line)) return null;
    // Sans quantité : un exemplaire, comme en Magic.
    line = DecklistParser.withImpliedQuantity(line);
    final design = DecklistParser.designOf(line);
    final lang = DecklistParser.languageOf(line);
    final body = DecklistParser.stripTags(line).replaceFirst(_star, '');
    // Une ligne Magic n'est pas une carte Pokémon au nom étrange.
    if (DecklistParser.fullLine.hasMatch(body)) return null;
    final full = _full.firstMatch(body);
    if (full != null) {
      final qty = int.parse(full.group(1)!);
      if (qty == 0) return null;
      return DeckEntry(
        qty: qty,
        name: full.group(2)!.trim(),
        setCode: full.group(3)!.toLowerCase(),
        number: normalizeNumber(full.group(4)!),
        design: design,
        lang: lang,
      );
    }
    final simple = _simple.firstMatch(body);
    if (simple == null) return null;
    final qty = int.parse(simple.group(1)!);
    if (qty == 0) return null;
    return DeckEntry(
      qty: qty,
      name: simple.group(2)!.trim(),
      design: design,
      lang: lang,
    );
  }

  /// `CODE NUMÉRO` en fin de ligne, et l'espace qui le précède.
  static final RegExp _printing = RegExp(
    r'\s+[A-Z0-9][A-Z0-9.]*(?:-[A-Z0-9.]+)*\s+[A-Za-z0-9-]*\d[A-Za-z0-9-]*$',
  );

  /// Quantité, `x`, préfixe `* ` et nom gardés tels qu'écrits.
  /// EN-007 : une ligne signe ce format quand elle porte extension et numéro.
  @override
  int signatureCount(String text) =>
      parse(text).entries
          .where((e) => e.setCode != null && e.number != null)
          .length;

  @override
  String withoutPrinting(String body) {
    if (!_full.hasMatch(body.replaceFirst(_star, ''))) return body;
    return body.replaceFirst(_printing, '');
  }

  @override
  String printingSuffix(String set, String number) =>
      ' ${set.toUpperCase()} $number';
}
