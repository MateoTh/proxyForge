import '../../domain/language_binding.dart';
import '../../domain/models/card_details.dart';
import '../../domain/models/card_face.dart';
import '../../domain/models/card_language.dart';
import '../../domain/models/deck_entry.dart';
import '../../domain/models/printing.dart';
import '../../domain/models/resolved_card.dart';
import '../../domain/pipeline/forge_event.dart';
import '../../domain/ports/card_localizer.dart';
import '../../domain/ports/card_resolver.dart';
import '../../domain/ports/printings_gateway.dart';
import '../session_memo.dart';
import 'lorcana_gateway.dart';

/// Lorcana (FT-116) : résolution, autres artworks et langues, sur un même
/// [gateway]. Aucune requête par carte : la passerelle rend toutes les
/// cartes d'une langue, tout le reste se fait en mémoire.
///
/// - Une ligne ` #9-53` est lue à ce groupe et à ce numéro ; une ligne sans
///   impression, par son nom réduit à ses lettres et chiffres.
/// - L'impression retenue pour un nom : la normale la plus récente ; à
///   défaut la plus récente tout court.
/// - Un nom introuvable en anglais est cherché dans les autres langues,
///   chargées à ce moment-là seulement.
/// - La carte garde son groupe et son numéro dans toutes les langues : la
///   localiser, c'est lire le même `ref` dans l'index de la langue.
class LorcanaSource implements CardResolver, PrintingsGateway, CardLocalizer {
  LorcanaSource({required this.gateway});

  final LorcanaGateway gateway;

  final Map<CardLanguage, Future<_Index>> _indexes = {};

  /// Langues dont l'index a déjà été lu, pour la progression.
  final Set<CardLanguage> _loaded = {};

  Future<_Index> _index(CardLanguage lang) =>
      sessionMemo(_indexes, lang, () async {
        final index = _Index(await gateway.cards(lang));
        _loaded.add(lang);
        return index;
      });

  /// FT-140 : une carte par nom anglais, à l'impression retenue pour une
  /// ligne sans numéro, et la même en [language] (`null` si elle n'y est
  /// pas).
  Future<List<(LorcanaCard, LorcanaCard?)>> defaults(
    CardLanguage language,
  ) async {
    final english = await _index(CardLanguage.en);
    return [
      for (final card in english.defaults)
        (
          card,
          language == CardLanguage.en ? null : await _localized(card, language),
        ),
    ];
  }

  // --- Résolution (AC-3) ----------------------------------------------------

  @override
  Future<ResolveResult> resolve(
    List<DeckEntry> entries, {
    ResolveProgressCallback? onProgress,
  }) async {
    final uniques = <CardKey, DeckEntry>{};
    for (final e in entries) {
      uniques.putIfAbsent(e.key, () => e);
      if (e.backAsEntry case final back?) {
        uniques.putIfAbsent(back.key, () => back);
      }
    }
    onProgress?.call(uniques.length, 1, 1);
    final english = await _index(CardLanguage.en);
    final resolved = <CardKey, ResolvedCard>{};
    final notFound = <NotFoundCard>[];
    for (final e in uniques.values) {
      final card = await _resolve(e, english);
      if (card == null) {
        notFound.add(
          NotFoundCard(name: e.name, setCode: e.setCode, number: e.number),
        );
      } else {
        resolved[e.key] = _resolved(card, key: e.key);
      }
    }
    return ResolveResult(resolved: resolved, notFound: notFound);
  }

  Future<LorcanaCard?> _resolve(DeckEntry e, _Index english) async {
    final group = e.setCode;
    final number = e.number;
    if (group != null && number != null) {
      return english.byKey['${group.toLowerCase()}-${number.toLowerCase()}'];
    }
    final identity = lorcanaIdentity(e.name);
    if (identity.isEmpty) return null;
    final known = english.printings(identity);
    if (known.isNotEmpty) return known.first;
    // Un nom d'une autre langue : la première qui le connaît donne la carte.
    for (final lang in gateway.languages) {
      if (lang == CardLanguage.en) continue;
      final local = (await _index(lang)).printings(identity);
      for (final card in local) {
        final same = english.byRef[card.ref];
        if (same == null) continue;
        return english.printings(lorcanaIdentity(same.fullName)).first;
      }
    }
    return null;
  }

  // --- Autres artworks (AC-4) -----------------------------------------------

  /// Les impressions anglaises de la carte, **dans l'ordre du port** : la
  /// plus ancienne d'abord (comme `order=released` chez Scryfall ; le
  /// catalogue les inverse). À l'écran : la plus récente d'abord ; à date
  /// égale, les normales d'abord, puis le plus petit numéro. [multilingual]
  /// est sans effet : les langues passent par [printLanguages] et
  /// [printingsIn].
  @override
  Future<List<Printing>> printings(
    String identity, {
    bool multilingual = true,
  }) async {
    final english = await _index(CardLanguage.en);
    return [
      for (final card in english.printings(identity).reversed)
        _printing(card, english: card, lang: CardLanguage.en),
    ];
  }

  // --- Langues (AC-7) -------------------------------------------------------

  @override
  Future<List<Printing>> printLanguages(String set, String number) async {
    final english = (await _index(CardLanguage.en))
        .byKey['${set.toLowerCase()}-${number.toLowerCase()}'];
    if (english == null) return const [];
    return [
      for (final lang in gateway.languages)
        if (await _localized(english, lang) case final local?)
          _printing(local, english: english, lang: lang),
    ];
  }

  @override
  Future<List<Printing>> printingsIn(
    String identity,
    CardLanguage language,
  ) async {
    final english = await _index(CardLanguage.en);
    return [
      for (final card in english.printings(identity))
        if (await _localized(card, language) case final local?)
          _printing(local, english: card, lang: language),
    ];
  }

  /// [english] en [language], avec une image dans cette langue ; `null`
  /// sinon (carte absente de l'index, ou non traduite chez dreamborn).
  Future<LorcanaCard?> _localized(
    LorcanaCard english,
    CardLanguage language,
  ) async {
    if (language == CardLanguage.en) return english;
    if (!gateway.languages.contains(language)) return null;
    final local = (await _index(language)).byRef[english.ref];
    return local == null || local.imageLang != language ? null : local;
  }

  /// Un index par langue voulue, puis [bindLanguages]. [withScans] est sans
  /// effet : Lorcana n'a pas d'autre source d'images.
  @override
  Future<LanguageBinding> localize(
    List<DeckEntry> entries,
    Map<CardKey, ResolvedCard> resolved, {
    required CardLanguage preferred,
    void Function(int done, int total)? onProgress,
    bool withScans = true,
  }) async {
    final wanted = wantedLocalizations(
      entries,
      resolved,
      preferred: preferred,
    ).toList();
    final misses = {
      for (final (_, lang) in wanted)
        if (gateway.languages.contains(lang) && !_loaded.contains(lang)) lang,
    };
    if (misses.isNotEmpty) onProgress?.call(0, misses.length);
    var done = 0;
    for (final lang in misses) {
      await _index(lang);
      onProgress?.call(++done, misses.length);
    }
    final english = wanted.isEmpty ? null : await _index(CardLanguage.en);
    final localized = <(CardKey, CardLanguage), ResolvedCard?>{};
    for (final w in wanted) {
      final (print, lang) = w;
      final card = resolved[print]!;
      final source = english?.byKey['${card.set}-${card.number}'];
      final local = source == null ? null : await _localized(source, lang);
      localized[w] = local == null || source == null
          ? null
          : _resolved(
              local,
              key: CardKey('${print.value}~${lang.code}'),
              english: source,
            );
    }
    return bindLanguages(
      entries,
      resolved,
      localized: localized,
      preferred: preferred,
    );
  }

  // --- Vers le domaine ------------------------------------------------------

  static List<String> _frameEffects(LorcanaCard card) => switch (card.kind) {
    LorcanaKind.enchanted => const ['enchanted'],
    LorcanaKind.epic => const ['epic'],
    LorcanaKind.iconic => const ['iconic'],
    _ => const [],
  };

  static CardDetails _details(LorcanaCard card) => CardDetails(
    faceNames: [card.fullName],
    artist: card.artist,
    setName: card.setName,
    releaseYear: card.releasedAt.year,
    frameEffects: _frameEffects(card),
    promo: card.kind == LorcanaKind.promo,
  );

  /// [english] : la carte anglaise dont [card] est la localisation. Fond
  /// perdu noir, toujours (bordure noire, ou illustration jusqu'au bord).
  static ResolvedCard _resolved(
    LorcanaCard card, {
    required CardKey key,
    LorcanaCard? english,
  }) {
    final source = english ?? card;
    return ResolvedCard(
      key: key,
      name: source.fullName,
      faces: [CardFace(side: FaceSide.front, imageUrl: card.imageUrl)],
      identity: lorcanaIdentity(source.fullName),
      thumbnailUrl: card.thumbnailUrl,
      set: card.group,
      number: card.number,
      lang: (english == null ? CardLanguage.en : card.imageLang).code,
      printedName: english == null ? null : card.fullName,
      details: _details(card),
    );
  }

  static Printing _printing(
    LorcanaCard card, {
    required LorcanaCard english,
    required CardLanguage lang,
  }) {
    final local = lang != CardLanguage.en;
    return Printing(
      set: card.group,
      setName: card.setName,
      number: card.number,
      lang: lang.code,
      name: english.fullName,
      printedName: local ? card.fullName : null,
      artist: card.artist,
      frameEffects: _frameEffects(card),
      releasedAt: card.releasedAt,
      paper: true,
      digital: false,
      thumbnailUrl: card.thumbnailUrl,
      layout: 'normal',
      promo: card.kind == LorcanaKind.promo,
      faces: [CardFace(side: FaceSide.front, imageUrl: card.imageUrl)],
      details: _details(card),
    );
  }
}

/// Les cartes d'une langue, rangées pour les recherches.
class _Index {
  _Index(List<LorcanaCard> cards) {
    for (final card in cards) {
      // Clé en double (`P2` n° 26) : la première carte du fichier.
      byKey.putIfAbsent(card.key, () => card);
      byRef.putIfAbsent(card.ref, () => card);
      _byIdentity
          .putIfAbsent(lorcanaIdentity(card.fullName), () => [])
          .add(card);
    }
    for (final list in _byIdentity.values) {
      list.sort(_order);
    }
  }

  final Map<String, LorcanaCard> byKey = {};
  final Map<String, LorcanaCard> byRef = {};
  final Map<String, List<LorcanaCard>> _byIdentity = {};

  /// Les impressions d'une identité : la plus récente d'abord ; à date
  /// égale, les normales d'abord, puis le plus petit numéro. La première
  /// est celle qu'on retient par défaut.
  List<LorcanaCard> printings(String identity) =>
      _byIdentity[identity] ?? const [];

  /// La première impression de chaque identité.
  Iterable<LorcanaCard> get defaults => _byIdentity.values.map((l) => l.first);

  static final RegExp _digits = RegExp(r'^\d+');

  static int _numeric(LorcanaCard card) =>
      int.tryParse(_digits.stringMatch(card.number) ?? '') ?? 1 << 30;

  static int _order(LorcanaCard a, LorcanaCard b) {
    final byDate = b.releasedAt.compareTo(a.releasedAt);
    if (byDate != 0) return byDate;
    final an = a.kind == LorcanaKind.normal ? 0 : 1;
    final bn = b.kind == LorcanaKind.normal ? 0 : 1;
    if (an != bn) return an - bn;
    final byNumber = _numeric(a).compareTo(_numeric(b));
    if (byNumber != 0) return byNumber;
    final bySuffix = a.number.compareTo(b.number);
    return bySuffix != 0 ? bySuffix : a.group.compareTo(b.group);
  }
}
