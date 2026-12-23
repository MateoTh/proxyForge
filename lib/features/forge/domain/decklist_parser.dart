import 'decklist_lines.dart';
import 'game/deck_parser.dart';
import 'models/card_language.dart';
import 'models/deck_entry.dart';
import 'models/decklist_parse_result.dart';
import 'models/print_settings.dart';
import 'sides_notation.dart';
import 'mpc/mpc_notation.dart';

/// Étape 1 du pipeline : texte de decklist → entrées typées + rejets.
///
/// Transposition de `LINE_RE` / `LINE_RE_SIMPLE` du script. Le groupe numéro
/// accepte lettres (tout alphabet), chiffres, `_`, `-`, `★` et `†` : les
/// numéros de collection ne sont **pas** numériques.
class DecklistParser implements DeckParser {
  const DecklistParser();

  /// `1 Adrix et Nev, jumemages (C21) 336` / `4x Lightning Bolt (2ED) 162`.
  /// Groupes : 1 quantité (absente : 1 exemplaire), 2 nom, 3 extension,
  /// 4 numéro.
  static final RegExp fullLine = RegExp(
    r'^\s*(?:(\d+)\s*x?\s+)?(.+?)\s+\((\w{2,6})\)\s+([\p{L}\p{N}_\u2605\u2020-]+)\s*$',
    unicode: true,
  );

  /// `2 Treasure (TAFR) 15 // Soldier (TMKC) 3` (FT-023) : deux moitiés
  /// portant chacune `(SET) numéro`. Groupes : 1 quantité, 2–4 recto,
  /// 5 suffixes du recto (FT-113 : `[perso: Or]` avant le `//`), 6–8 dos.
  /// Sans `(SET) numéro` avant le `//`, la ligne est une carte dont le nom
  /// contient `//` (`Wicked // Cursed`). Les suffixes du dos sont en fin de
  /// ligne, retirés avant.
  static final RegExp pairLine = RegExp(
    r'^\s*(?:(\d+)\s*x?\s+)?(.+?)\s+\((\w{2,6})\)\s+([\p{L}\p{N}_\u2605\u2020-]+)'
    r'((?:\s*(?:\[[^\]]*\]|\*[A-Za-z]\*))*)'
    r'\s*//\s*(.+?)\s+\((\w{2,6})\)\s+([\p{L}\p{N}_\u2605\u2020-]+)\s*$',
    unicode: true,
  );

  /// Suffixes d'export ignorés en fin de ligne (FT-026) : catégorie
  /// Archidekt `[Ramp]`, `[Commander{top}]` ; drapeau Moxfield `*F*`. Un ou
  /// plusieurs, dans n'importe quel ordre. Les noms de cartes ne contiennent
  /// ni crochets ni astérisques.
  static final RegExp trailingTags = RegExp(
    r'(\s*(\[[^\]]*\]|\*[A-Za-z]\*))+\s*$',
  );

  /// Suffixe d'un design perso (FT-077) : `[perso: Bolt alter]`, casse et
  /// espaces libres. `[perso]` seul (cartes inventées) n'en est pas un.
  static final RegExp designTag = RegExp(
    r'\[\s*perso\s*:\s*([^\]]*?)\s*\]',
    caseSensitive: false,
  );

  /// Nom du design porté par les suffixes de [line] (le dernier gagne).
  static String? designOf(String line) {
    final tags = trailingTags.firstMatch(line)?.group(0);
    if (tags == null) return null;
    final names = designTag.allMatches(tags).map((m) => m.group(1)!).toList();
    if (names.isEmpty) return null;
    final name = names.last.replaceAll(RegExp(r'\s+'), ' ').trim();
    return name.isEmpty ? null : name;
  }

  /// Suffixe de langue (FT-079) : `[fr]`, casse et espaces libres ; seuls
  /// les codes de [CardLanguage] comptent.
  static final RegExp languageTag = RegExp(
    r'\[\s*(' + CardLanguage.values.map((l) => l.code).join('|') + r')\s*\]',
    caseSensitive: false,
  );

  /// Langue portée par les suffixes de [line] (la dernière gagne).
  static CardLanguage? languageOf(String line) {
    final tags = trailingTags.firstMatch(line)?.group(0);
    if (tags == null) return null;
    final codes = languageTag.allMatches(tags).toList();
    return codes.isEmpty ? null : CardLanguage.fromCode(codes.last.group(1));
  }

  /// Côtés à imprimer portés par les suffixes de [line] (FT-139 ; le dernier
  /// gagne).
  static TwoSidedPrint? sidesOf(String line) {
    final tags = trailingTags.firstMatch(line)?.group(0);
    return tags == null ? null : readSidesTags(tags);
  }

  /// La ligne sans ses suffixes d'export, `trim()`ée.
  static String stripTags(String line) =>
      line.replaceFirst(trailingTags, '').trim();

  /// `1 Nom` sans extension ni numéro.
  static final RegExp _simple = RegExp(r'^\s*(?:(\d+)\s*x?\s+)?(.+?)\s*$');

  /// Une ligne sans quantité qui n'est pas une carte : en-tête de section
  /// d'un export (`Deck`, `Sideboard`, `Commander`, `SIDEBOARD:`,
  /// `Creatures (20)`, `Total Cards: 60`, `About`, `Name Mon deck` d'Arena,
  /// `SB: 1 Deadly Dispute` de MTGO).
  static final RegExp _sectionHeader = RegExp(
    r'^(about|name\s.*|deck|decklist|main|main\s*deck|mainboard|sideboard|'
    r'side|commanders?|companions?|maybeboard|considering|tokens?|jetons?|'
    r'réserve|reserve|lands?|creatures?|instants?|sorcer(y|ies)|artifacts?|'
    r'enchantments?|planeswalkers?|battles?|spells?|other)$'
    r'|:\s*\(?\d*\)?$'
    r'|^\w+:\s*\d'
    r'|\(\d+\)$',
    caseSensitive: false,
  );

  /// Un nom de carte commence par une majuscule.
  static final RegExp _capital = RegExp(r'^\p{Lu}', unicode: true);

  /// Une ligne sans quantité ni `(SET) numéro` est une carte si elle
  /// commence par une majuscule et n'est pas un en-tête : `Sol Ring` oui,
  /// `Sideboard` et du texte libre (`bonjour`) non.
  static bool _looksLikeCard(String name) {
    final n = name.trim();
    return _capital.hasMatch(n) && !_sectionHeader.hasMatch(n);
  }

  static final RegExp _startsWithDigit = RegExp(r'^\d');

  /// La même règle pour les autres jeux (FIX du 2026-12-11) : une ligne sans
  /// quantité qui ressemble à une carte reçoit `1 ` ; toute autre ligne est
  /// rendue telle quelle. Chaque parseur écarte d'abord ses propres en-têtes.
  static String withImpliedQuantity(String line) {
    final t = line.trimLeft();
    if (_startsWithDigit.hasMatch(t)) return line;
    return _looksLikeCard(stripTags(t)) ? '1 $t' : line;
  }

  /// Quantité d'une ligne : absente, un exemplaire (bug du 2026-12-10).
  static int _qty(String? raw) => raw == null ? 1 : int.parse(raw);

  /// En-tête de la section des jetons (FT-021) : `// Jetons`, `// Tokens`,
  /// casse libre, deux-points tolérés. Toute autre ligne `//` la ferme.
  static final RegExp tokenHeader = RegExp(
    r'^//\s*(jetons|tokens)\s*:?\s*$',
    caseSensitive: false,
  );

  @override
  DecklistParseResult parse(String text) {
    final entries = <DeckEntry>[];
    final unrecognized = <UnrecognizedLine>[];
    var section = DeckSection.main;
    var hasTokenSection = false;

    final lines = decklistLines(text);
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

  /// EN-007 : une ligne signe ce format quand elle porte extension et numéro.
  @override
  int signatureCount(String text) =>
      parse(text).entries
          .where((e) => e.setCode != null && e.number != null)
          .length;

  @override
  String withoutPrinting(String body) {
    final full = fullLine.firstMatch(body);
    if (full == null) return body;
    // La regex ancre `(SET) numéro` en fin de ligne : la dernière occurrence
    // de `(SET)` est donc la bonne, même si le nom contient des parenthèses.
    final marker = '(${full.group(3)!})';
    return body.substring(0, body.lastIndexOf(marker)).trimRight();
  }

  @override
  String printingSuffix(String set, String number) =>
      ' (${set.toUpperCase()}) $number';

  /// Une ligne déjà `trim()`ée → entrée, ou `null` si non reconnue
  /// (quantité 0 comprise).
  @override
  DeckEntry? parseLine(String line, {DeckSection section = DeckSection.main}) {
    // FT-113 : un design se lit aussi dans la section Jetons ; la langue
    // non (les jetons restent en anglais).
    final design = designOf(line);
    final lang = section == DeckSection.main ? languageOf(line) : null;
    // FT-139 : pas pour les jetons ni les lignes paires.
    final sides = section == DeckSection.main ? sidesOf(line) : null;
    // FT-138 : l'art MPC de la ligne ; sur une paire, celui du dos.
    final tags = trailingTags.firstMatch(line)?.group(0) ?? '';
    final mpc = mpcFrontOf(tags);
    final mpcBack = mpcBackOf(tags);
    line = stripTags(line);
    final pair = pairLine.firstMatch(line);
    if (pair != null) {
      final qty = _qty(pair.group(1));
      if (qty == 0) return null;
      // FT-113 : un design par moitié — celui du recto avant le `//`, celui
      // du dos en fin de ligne.
      return DeckEntry(
        qty: qty,
        name: pair.group(2)!.trim(),
        setCode: pair.group(3)!.toLowerCase(),
        number: pair.group(4)!,
        section: section,
        design: designOf(pair.group(5)!),
        mpc: mpcFrontOf(pair.group(5)!),
        mpcBack: mpcBackOf(pair.group(5)!),
        back: CardRef(
          name: pair.group(6)!.trim(),
          setCode: pair.group(7)!.toLowerCase(),
          number: pair.group(8)!,
          design: design,
          mpc: mpc,
        ),
      );
    }

    final full = fullLine.firstMatch(line);
    if (full != null) {
      final qty = _qty(full.group(1));
      if (qty == 0) return null;
      return DeckEntry(
        qty: qty,
        name: full.group(2)!.trim(),
        setCode: full.group(3)!.toLowerCase(),
        number: full.group(4)!,
        section: section,
        design: design,
        lang: lang,
        sides: sides,
        mpc: mpc,
        mpcBack: mpcBack,
      );
    }

    final simple = _simple.firstMatch(line);
    if (simple != null) {
      if (simple.group(1) == null && !_looksLikeCard(simple.group(2)!)) {
        return null;
      }
      final qty = _qty(simple.group(1));
      if (qty == 0) return null;
      return DeckEntry(
        qty: qty,
        name: simple.group(2)!.trim(),
        section: section,
        design: design,
        lang: lang,
        sides: sides,
        mpc: mpc,
        mpcBack: mpcBack,
      );
    }

    return null;
  }
}
