import '../../domain/language_binding.dart';
import '../../domain/models/card_face.dart';
import '../../domain/models/card_language.dart';
import '../../domain/models/deck_entry.dart';
import '../../domain/models/resolved_card.dart';
import '../../domain/ports/card_localizer.dart';
import '../../domain/ports/scan_source.dart';
import 'face_extractor.dart';
import 'localized_card_gateway.dart';
import 'scryfall_card_mapper.dart';

/// La localisation sur Scryfall (FT-079) : une requête par impression ×
/// langue voulue, puis [bindLanguages]. Rien à demander : aucune requête.
/// Les requêtes partent [concurrency] à la fois : le débit reste celui du
/// gateway (throttle Scryfall), seule la latence se recouvre.
///
/// Les réponses (404 compris) sont gardées pour la session : changer
/// d'impression ou de langue ne redemande que ce qui est nouveau, et deux
/// passes simultanées partagent la requête en vol. Une requête en échec
/// n'est pas gardée.
class LanguageLocalizer implements CardLocalizer {
  LanguageLocalizer({
    required this.gateway,
    required this.faces,
    this.concurrency = 8,
    this.scans,
  });

  final LocalizedCardGateway gateway;
  final FaceExtractor faces;
  final int concurrency;

  /// Images hors Scryfall (FT-082, Gatherer) pour toute impression
  /// localisée ; `null` : Scryfall seul.
  final ScanSource? scans;

  final Map<String, Future<Map<String, Object?>?>> _memo = {};

  Future<Map<String, Object?>?> _localized(
    String set,
    String number,
    String lang,
  ) {
    final key = '$set/$number/$lang';
    final known = _memo[key];
    if (known != null) return known;
    final request = gateway.localized(set, number, lang);
    _memo[key] = request;
    request.then<void>(
      (_) {},
      onError: (Object _) {
        if (identical(_memo[key], request)) _memo.remove(key);
      },
    );
    return request;
  }

  /// FT-082 : toute impression localisée prend les images de [scans] quand
  /// elles existent, que Scryfall l'ait en basse définition ou non
  /// (arbitrage du 2026-12-01 : seul l'anglais reste sur Scryfall). Une
  /// double face prend recto **et** verso, ou reste entière sur Scryfall.
  /// Pas de page, erreur : la carte reste telle quelle.
  Future<ResolvedCard> _sharpen(
    ResolvedCard card,
    ResolvedCard english,
    CardLanguage lang,
  ) async {
    final source = scans;
    final twoSided = card.faces.length == 2;
    if (source == null || (card.faces.length != 1 && !twoSided)) return card;
    Scan? scan;
    try {
      scan = await source.scan(
        set: (card.set ?? english.set ?? '').toLowerCase(),
        number: card.number ?? english.number ?? '',
        language: lang,
        name: english.name,
        printedName: card.printedName,
        twoSided: twoSided,
      );
    } on Object {
      return card;
    }
    if (scan == null || (twoSided && scan.back == null)) return card;
    return card.withScan(
      front: scan.front,
      back: twoSided ? scan.back : null,
      source: CardFace.gatherer,
    );
  }

  static String _keyOf(ResolvedCard english, CardLanguage lang) =>
      '${(english.set ?? '').toLowerCase()}/${english.number ?? ''}/'
      '${lang.code}';

  /// [onProgress] ne compte que les requêtes à faire : `(0, n)` d'abord,
  /// rien du tout quand tout est déjà connu.
  @override
  Future<LanguageBinding> localize(
    List<DeckEntry> entries,
    Map<CardKey, ResolvedCard> resolved, {
    required CardLanguage preferred,
    void Function(int done, int total)? onProgress,
    bool withScans = true,
  }) async {
    final wanted = wantedLocalizations(entries, resolved, preferred: preferred);
    final localized = <(CardKey, CardLanguage), ResolvedCard?>{};
    final queue = wanted.toList();
    final misses = {
      for (final (print, lang) in queue)
        if (!_memo.containsKey(_keyOf(resolved[print]!, lang))) (print, lang),
    };
    if (misses.isNotEmpty) onProgress?.call(0, misses.length);
    var next = 0;
    var done = 0;
    Future<void> worker() async {
      while (next < queue.length) {
        final (print, lang) = queue[next++];
        final english = resolved[print]!;
        final json = await _localized(
          (english.set ?? '').toLowerCase(),
          english.number ?? '',
          lang.code,
        );
        final card = json == null
            ? null
            : ScryfallCardMapper.toResolved(
                json,
                key: CardKey('${print.value}~${lang.code}'),
                faces: faces,
                fallbackName: english.name,
              );
        localized[(print, lang)] = card == null || !withScans
            ? card
            : await _sharpen(card, english, lang);
        if (misses.contains((print, lang))) {
          onProgress?.call(++done, misses.length);
        }
      }
    }

    await Future.wait([for (var i = 0; i < concurrency; i++) worker()]);
    return bindLanguages(
      entries,
      resolved,
      localized: localized,
      preferred: preferred,
    );
  }
}
