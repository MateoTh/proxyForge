import 'package:proxyforge/features/forge/data/magic/scryfall_localizer.dart';
import 'package:proxyforge/features/forge/domain/decklist_parser.dart';
import 'package:proxyforge/features/forge/domain/game/card_format.dart';
import 'package:proxyforge/features/forge/domain/game/deck_parser.dart';
import 'package:proxyforge/features/forge/domain/game/game.dart';
import 'package:proxyforge/features/forge/domain/game/game_id.dart';
import 'package:proxyforge/features/forge/domain/models/card_language.dart';
import 'package:proxyforge/features/forge/domain/models/deck_entry.dart';
import 'package:proxyforge/features/forge/domain/models/decklist_parse_result.dart';
import 'package:proxyforge/features/forge/domain/models/printing.dart';
import 'package:proxyforge/features/forge/domain/ports/card_localizer.dart';
import 'package:proxyforge/features/forge/domain/ports/card_resolver.dart';
import 'package:proxyforge/features/forge/domain/ports/card_search.dart';
import 'package:proxyforge/features/forge/domain/ports/printings_gateway.dart';
import 'package:proxyforge/features/forge/domain/ports/scan_source.dart';
import 'package:proxyforge/features/forge/domain/ports/token_resolver.dart';
import 'package:proxyforge/features/forge/domain/token_detector.dart';

import 'orchestrator_fakes.dart';

/// EN-006 : un jeu « Magic » de test, aux ports fournis par le test. Seuls
/// les ports changent ; format, parser, détecteur et nom de source sont ceux
/// de Magic, pour que les tests existants gardent leur comportement.
Game testGame({
  CardResolver? resolver,
  TokenResolver? tokenResolver,
  PrintingsGateway? printings,
  CardLocalizer? localizer,
  ScanSource? scans,
  MpcSupport? mpc,
  CardSearch? search,
  TokenDetector detector = const TokenDetector(),
}) => Game(
  id: GameId.magic,
  sourceName: 'Scryfall',
  sourceHost: 'api.scryfall.com',
  format: CardFormat.magic,
  parser: const DecklistParser(),
  resolver: resolver ?? FakeResolver(),
  printings: printings ?? const NoPrintings(),
  tokens: TokenSupport(
    detector: detector,
    resolver: tokenResolver ?? FakeTokenResolver(),
  ),
  localizer: localizer,
  // Comme Magic : les images Gatherer du localisateur servent aussi à
  // l'Aperçu.
  scans: scans ?? (localizer is LanguageLocalizer ? localizer.scans : null),
  mpc: mpc,
  search: search,
  languages: CardLanguage.values,
);

/// Catalogue d'impressions vide.
class NoPrintings implements PrintingsGateway {
  const NoPrintings();

  @override
  Future<List<Printing>> printings(
    String identity, {
    bool multilingual = true,
  }) async => const [];

  @override
  Future<List<Printing>> printLanguages(String set, String number) async =>
      const [];

  @override
  Future<List<Printing>> printingsIn(
    String identity,
    CardLanguage language,
  ) async => const [];
}

/// Format d'un deuxième jeu, distinct de Magic (celui de Yu-Gi-Oh).
const fakeFormat = CardFormat(widthMm: 59, heightMm: 86, cornerRadiusMm: 2);

/// EN-006 AC-9 : lignes `N Nom set-num`, sans section ni suffixe.
class FakeParser implements DeckParser {
  const FakeParser();

  static final _line = RegExp(r'^(\d+)\s+(.+?)\s+([a-z0-9.]+)-([0-9a-z]+)$');

  @override
  DecklistParseResult parse(String text) {
    final entries = <DeckEntry>[];
    final unrecognized = <UnrecognizedLine>[];
    final lines = text.split('\n');
    for (var i = 0; i < lines.length; i++) {
      final raw = lines[i].trim();
      if (raw.isEmpty) continue;
      final entry = parseLine(raw);
      if (entry == null) {
        unrecognized.add(UnrecognizedLine(lineNumber: i + 1, raw: raw));
        continue;
      }
      entries.add(entry);
    }
    return DecklistParseResult(entries: entries, unrecognized: unrecognized);
  }

  @override
  DeckEntry? parseLine(String line, {DeckSection section = DeckSection.main}) {
    final m = _line.firstMatch(line);
    if (m == null) return null;
    return DeckEntry(
      qty: int.parse(m[1]!),
      name: m[2]!,
      setCode: m[3],
      number: m[4],
      section: section,
    );
  }

  @override
  int signatureCount(String text) => parse(text).entries.length;

  @override
  String withoutPrinting(String body) {
    final m = _line.firstMatch(body);
    return m == null ? body : '${m[1]} ${m[2]}';
  }

  @override
  String printingSuffix(String set, String number) => ' $set-$number';
}

/// EN-006 AC-9 : un deuxième jeu, sans jetons, sans langues, sans zone
/// d'illustration, au format 59 × 86 et aux clés de cache préfixées.
Game fakeGame({required CardResolver resolver, GameId id = GameId.pokemon}) =>
    Game(
      id: id,
      sourceName: 'Fakedex',
      sourceHost: 'api.fakedex.test',
      format: fakeFormat,
      parser: const FakeParser(),
      resolver: resolver,
      printings: const NoPrintings(),
      cacheNamespace: 'fakedex',
    );
