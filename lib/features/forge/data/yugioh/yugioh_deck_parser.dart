import 'dart:convert';
import 'dart:typed_data';

import '../../domain/decklist_parser.dart';
import '../../domain/file_name_slug.dart';
import '../../domain/game/deck_normalizer.dart';
import '../../domain/game/deck_parser.dart';
import '../../domain/models/deck_entry.dart';
import '../../domain/models/decklist_parse_result.dart';

/// Les decklists Yu-Gi-Oh! (FT-118), sous quatre formes :
///
/// - le fichier `.ydk` (`#main`, `#extra`, `!side`, un passcode par ligne,
///   une ligne par exemplaire) et le lien `ydke://<main>!<extra>!<side>!`
///   (base64 des passcodes en entiers 32 bits petit-boutiste) : **convertis**
///   en lignes « quantité passcode » par [normalize] ;
/// - la liste « Export to List » de YGOPRODeck (`== MONSTER CARDS (16
///   cards) ==`, puis `3 Elfnote Lucina`) ;
/// - la liste « quantité + nom », `x` facultatif.
///
/// Une carte se désigne par son nom (`3 Dark Magician`), par le passcode de
/// son artwork (`3 46986415`), ou par les deux (`3 Dark Magician 46986415`,
/// le passcode l'emporte et le nom sert de repli). Un code d'extension final
/// (`LOB-EN005`) est toléré et ignoré. Main, Extra et Side Deck vont tous
/// dans la section principale.
///
/// `art:n` désigne l'artwork n° n de la page Yugipedia de la carte (web) ;
/// l'app l'écrit `art:<page>.<n>`, qui ne dépend pas du nom écrit sur la
/// ligne. Desktop et mobile l'ignorent : la carte y est lue par son nom ou
/// son passcode.
/// `[perso: nom]` comme sur Magic ; un suffixe de langue est retiré, sans
/// effet (images en anglais seulement).
class YugiohDeckParser implements DeckParser, DeckNormalizer {
  const YugiohDeckParser({this.yugipedia = false});

  /// Vrai sur le web (Yugipedia) : un passcode y désigne la carte, pas son
  /// artwork ; il reste donc sur la ligne quand on choisit un artwork.
  final bool yugipedia;

  /// Extension conventionnelle d'une carte désignée par son passcode.
  static const String set = 'ygo';

  /// Extension conventionnelle d'un artwork de Yugipedia.
  static const String artSet = 'art';

  /// `<page>.<n>`, la forme écrite par l'app.
  static final RegExp _pageArt = RegExp(r'^\d+\.\d+$');

  static const String ydkePrefix = 'ydke://';

  static const String _mainTitle = 'Main Deck';
  static const String _extraTitle = 'Extra Deck';
  static const String _sideTitle = 'Side Deck';

  /// En-têtes d'un `.ydk`.
  static final RegExp _ydkHeader = RegExp(
    r'^(#main|#extra|!side)\b',
    caseSensitive: false,
  );

  /// `== MONSTER CARDS (16 cards) ==`, `== EXTRA DECK (2 cards) ==`.
  static final RegExp _listHeader = RegExp(
    r'^==.*\(\s*\d+\s+cards?\s*\)\s*==$',
  );

  /// Titres de section des listes : `Main`, `Monsters`, `Spells`, `Traps`,
  /// `Extra`, `Side`, suivis ou non de ` Deck`, `:` ou `(n)`.
  static final RegExp _sectionHeader = RegExp(
    r'^(main|monsters?|spells?|traps?|extra|side)(\s+deck)?\s*(:|\(\s*\d+\s*\))?$',
    caseSensitive: false,
  );

  /// Un passcode : 4 à 9 chiffres (pas de règle « huit chiffres »).
  static final RegExp _passcode = RegExp(r'^\d{4,9}$');

  /// Un nombre seul sur sa ligne, dans un `.ydk`.
  static final RegExp _digits = RegExp(r'^\d+$');

  /// `N reste`, `x` facultatif.
  static final RegExp _line = RegExp(r'^(\d+)\s*x?\s+(.+)$');

  /// Quantité (et `x`) d'une ligne, sans ce qui suit.
  static final RegExp _quantity = RegExp(r'^\d+\s*x?(?=\s)');

  /// `Nom passcode`.
  static final RegExp _nameThenPasscode = RegExp(r'^(.*\S)\s+(\d{4,9})$');

  /// Code d'extension final, d'un bloc : `LOB-EN005`, `LOB-005`,
  /// `LDK2-FRK01`, `25TH-EN001`.
  static final RegExp _setCode = RegExp(
    r'^(.*\S)\s+[A-Z0-9]{2,5}-(?:[A-Z]{2})?[A-Z0-9]{3}$',
  );

  /// `art:n`, l'artwork n° n de Yugipedia (web).
  static final RegExp _art = RegExp(
    r'^(.*\S)\s+art:(\S+)$',
    caseSensitive: false,
  );

  /// `02729965` → `2729965` : le même passcode, écrit avec ou sans zéros.
  static String normalizePasscode(String passcode) =>
      passcode.replaceFirst(RegExp(r'^0+(?=\d)'), '');

  /// Les passcodes du Main, de l'Extra et du Side Deck d'un lien `ydke://` ;
  /// `null` s'il est illisible (base64 invalide, longueur qui n'est pas un
  /// multiple de 4 octets, moins de trois parties).
  static List<List<int>>? decodeYdke(String link) {
    final text = link.trim();
    if (!text.toLowerCase().startsWith(ydkePrefix)) return null;
    final parts = text.substring(ydkePrefix.length).split('!');
    if (parts.length < 3) return null;
    final out = <List<int>>[];
    for (final part in parts.take(3)) {
      final Uint8List bytes;
      try {
        bytes = base64.decode(base64.normalize(part.trim()));
      } on FormatException {
        return null;
      }
      if (bytes.length % 4 != 0) return null;
      final data = ByteData.sublistView(bytes);
      out.add([
        for (var i = 0; i < bytes.length; i += 4)
          data.getUint32(i, Endian.little),
      ]);
    }
    return out;
  }

  // --- Conversion (AC-1) ----------------------------------------------------

  @override
  String normalize(String text) {
    final lines = const LineSplitter().convert(text);
    final first = lines.indexWhere((l) => l.trim().isNotEmpty);
    if (first < 0) return text;
    if (lines[first].trim().toLowerCase().startsWith(ydkePrefix)) {
      final decks = decodeYdke(lines[first]);
      if (decks == null) return text;
      return _write([
        for (final deck in decks) [for (final p in deck) '$p'],
      ], rest: lines.skip(first + 1));
    }
    if (!lines.any((l) => _ydkHeader.hasMatch(l.trim()))) return text;
    final sections = <List<String>>[[], [], []];
    var current = 0;
    for (final raw in lines) {
      final line = raw.trim();
      if (line.isEmpty) continue;
      final header = _ydkHeader.firstMatch(line)?.group(1)?.toLowerCase();
      if (header != null) {
        current = switch (header) {
          '#main' => 0,
          '#extra' => 1,
          _ => 2,
        };
        continue;
      }
      // `#created by …` et tout autre commentaire.
      if (line.startsWith('#') || line.startsWith('//')) continue;
      sections[current].add(line);
    }
    return _write(sections);
  }

  /// Sections titrées, exemplaires regroupés dans l'ordre de première
  /// apparition, section vide omise, fins de ligne `\n`. Une ligne qui n'est
  /// pas un passcode est gardée telle quelle, à sa place.
  static String _write(
    List<List<String>> sections, {
    Iterable<String> rest = const [],
  }) {
    const titles = [_mainTitle, _extraTitle, _sideTitle];
    final out = StringBuffer();
    for (var s = 0; s < sections.length; s++) {
      if (sections[s].isEmpty) continue;
      out.writeln(titles[s]);
      final counts = <String, int>{};
      for (final line in sections[s]) {
        final key = _digits.hasMatch(line) ? normalizePasscode(line) : line;
        counts[key] = (counts[key] ?? 0) + 1;
      }
      for (final MapEntry(key: line, value: n) in counts.entries) {
        out.writeln(_digits.hasMatch(line) ? '$n $line' : line);
      }
    }
    for (final line in rest) {
      if (line.trim().isNotEmpty) out.writeln(line.trimRight());
    }
    return out.toString();
  }

  // --- Lecture (AC-1) -------------------------------------------------------

  static bool _ignored(String line) =>
      line.isEmpty ||
      line.startsWith('#') ||
      line.startsWith('//') ||
      _listHeader.hasMatch(line) ||
      _sectionHeader.hasMatch(line);

  @override
  DecklistParseResult parse(String text) {
    final entries = <DeckEntry>[];
    final unrecognized = <UnrecognizedLine>[];
    final lines = const LineSplitter().convert(normalize(text));
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i].trim();
      if (_ignored(line)) continue;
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
  DeckEntry? parseLine(String line, {DeckSection section = DeckSection.main}) =>
      _read(line)?.entry;

  /// Une ligne de carte et ce qui la signe (passcode, `art:n`, code
  /// d'extension) ; `null` : pas une carte.
  ({DeckEntry entry, bool signed})? _read(String line) {
    if (_ignored(line)) return null;
    // Sans quantité : un exemplaire, comme en Magic.
    line = DecklistParser.withImpliedQuantity(line);
    final design = DecklistParser.designOf(line);
    final body = DecklistParser.stripTags(line);
    // Une ligne Magic n'est pas une carte Yu-Gi-Oh! au nom étrange.
    if (DecklistParser.fullLine.hasMatch(body)) return null;
    final m = _line.firstMatch(body);
    if (m == null) return null;
    final qty = int.parse(m.group(1)!);
    if (qty == 0) return null;
    var rest = m.group(2)!.trim();
    var signed = false;
    String? artwork;
    final art = _art.firstMatch(rest);
    if (art != null) {
      rest = art.group(1)!;
      artwork = art.group(2)!;
      signed = true;
    }
    String name;
    String? passcode;
    if (_passcode.hasMatch(rest)) {
      name = passcode = normalizePasscode(rest);
      signed = true;
    } else {
      final named = _nameThenPasscode.firstMatch(rest);
      if (named != null) {
        rest = named.group(1)!;
        passcode = normalizePasscode(named.group(2)!);
        signed = true;
      }
      final coded = _setCode.firstMatch(rest);
      if (coded != null) {
        rest = coded.group(1)!;
        signed = true;
      }
      name = rest;
    }
    if (artwork != null) {
      // `art:<page>.<n>` se suffit ; un `art:n` écrit à la main n'a de sens
      // qu'avec sa carte : la clé porte son nom.
      return (
        entry: DeckEntry(
          qty: qty,
          name: name,
          setCode: artSet,
          number: _pageArt.hasMatch(artwork)
              ? artwork
              : '${slug(name)}.$artwork',
          design: design,
        ),
        signed: true,
      );
    }
    return (
      entry: DeckEntry(
        qty: qty,
        name: name,
        setCode: passcode == null ? null : set,
        number: passcode,
        design: design,
      ),
      signed: signed,
    );
  }

  // --- Signature (AC-3) -----------------------------------------------------

  /// Les lignes qu'aucun autre jeu n'écrirait : le lien `ydke://`, les
  /// en-têtes d'un `.ydk` et de la liste YGOPRODeck, un passcode seul, une
  /// carte désignée par un passcode, par `art:n` ou suivie d'un code
  /// d'extension d'un bloc. `3 Ash Blossom & Joyous Spring` ne signe rien.
  @override
  int signatureCount(String text) {
    var n = 0;
    for (final raw in const LineSplitter().convert(text)) {
      final line = raw.trim();
      if (line.toLowerCase().startsWith(ydkePrefix) ||
          _ydkHeader.hasMatch(line) ||
          _listHeader.hasMatch(line) ||
          _passcode.hasMatch(line) ||
          (_read(line)?.signed ?? false)) {
        n++;
      }
    }
    return n;
  }

  // --- Écriture d'un artwork (AC-5) -----------------------------------------

  /// `3 Dark Magician 46986414` → `3 Dark Magician` ; `3 46986414` → `3` ;
  /// `art:n` et le code d'extension partent aussi : le passcode de l'artwork
  /// choisi les remplace. Sur le web ([yugipedia]), seul `art:n` part : le
  /// passcode y désigne la carte.
  @override
  String withoutPrinting(String body) {
    var head = body;
    final art = _art.firstMatch(head);
    if (art != null) head = art.group(1)!;
    if (yugipedia) return head;
    final m = _line.firstMatch(head);
    if (m == null) return head;
    final quantity = _quantity.firstMatch(head)!.group(0)!;
    var rest = m.group(2)!.trim();
    if (_passcode.hasMatch(rest)) return quantity;
    final named = _nameThenPasscode.firstMatch(rest);
    if (named != null) rest = named.group(1)!;
    final coded = _setCode.firstMatch(rest);
    if (coded != null) rest = coded.group(1)!;
    return '$quantity $rest';
  }

  /// Un artwork se désigne par son passcode ; un artwork de Yugipedia, par
  /// `art:<page>.<n>`.
  @override
  String printingSuffix(String set, String number) =>
      set == artSet ? ' art:$number' : ' $number';
}
