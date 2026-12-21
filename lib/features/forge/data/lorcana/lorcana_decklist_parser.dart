import '../../domain/decklist_lines.dart';
import '../../domain/decklist_parser.dart';
import '../../domain/game/deck_parser.dart';
import '../../domain/models/deck_entry.dart';
import '../../domain/models/decklist_parse_result.dart';
import '../pokemon/pokemon_decklist_parser.dart';

/// L'export texte de dreamborn.ink (FT-116) :
///
/// ```text
/// 4 Elsa - Snow Queen
/// 4 Let It Go
/// ```
///
/// Lignes `N Nom - Version` ou `N Nom` (action, chanson, objet), sans
/// extension ni numéro ; le nom est gardé tel qu'écrit. Une impression
/// choisie s'écrit ` #9-53` (extension ou groupe de promos, tiret, numéro).
/// Suffixes `[fr]` et `[perso: nom]` comme sur Magic. Aucun en-tête connu :
/// une ligne sans quantité n'est pas reconnue, pas plus qu'une ligne que
/// Magic ou Pokémon signe.
class LorcanaDecklistParser implements DeckParser {
  const LorcanaDecklistParser();

  static const PokemonDecklistParser _pokemon = PokemonDecklistParser();

  static final RegExp _line = RegExp(r'^(\d+)\s*x?\s+(.+?)$');

  /// ` #9-53`, ` #P1-3`, ` #3-4a`, ` #Q1-12` en fin de ligne.
  static final RegExp _printing = RegExp(r'\s+#([A-Za-z0-9]+)-(\d+[A-Za-z]?)$');

  @override
  DecklistParseResult parse(String text) {
    final entries = <DeckEntry>[];
    final unrecognized = <UnrecognizedLine>[];
    final lines = decklistLines(text);
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i].trim();
      if (line.isEmpty || line.startsWith('#') || line.startsWith('//')) {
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
    // Sans quantité : un exemplaire, comme en Magic.
    line = DecklistParser.withImpliedQuantity(line);
    final design = DecklistParser.designOf(line);
    final lang = DecklistParser.languageOf(line);
    final body = DecklistParser.stripTags(line);
    // Une ligne Magic ou Pokémon n'est pas une carte Lorcana au nom étrange.
    if (DecklistParser.fullLine.hasMatch(body)) return null;
    if (_pokemon.parseLine(body)?.setCode != null) return null;
    final printing = _printing.firstMatch(body);
    final match = _line.firstMatch(
      printing == null ? body : body.substring(0, printing.start),
    );
    if (match == null) return null;
    final qty = int.parse(match.group(1)!);
    if (qty == 0) return null;
    return DeckEntry(
      qty: qty,
      name: match.group(2)!.trim(),
      setCode: printing?.group(1)!.toLowerCase(),
      number: printing?.group(2)!.toLowerCase(),
      design: design,
      lang: lang,
    );
  }

  /// Une ligne signe ce format quand son nom porte ` - ` (nom et version),
  /// ou quand elle porte une impression ` #G-NUM`. Une action seule ne signe
  /// rien.
  @override
  int signatureCount(String text) =>
      parse(text).entries
          .where((e) => e.setCode != null || e.name.contains(' - '))
          .length;

  @override
  String withoutPrinting(String body) => body.replaceFirst(_printing, '');

  @override
  String printingSuffix(String set, String number) =>
      ' #${set.toUpperCase()}-$number';
}
