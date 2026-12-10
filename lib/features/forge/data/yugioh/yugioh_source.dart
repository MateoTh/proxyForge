import '../../domain/models/card_language.dart';
import '../../domain/models/deck_entry.dart';
import '../../domain/models/printing.dart';
import '../../domain/models/resolved_card.dart';
import '../../domain/pipeline/forge_event.dart';
import '../../domain/ports/card_resolver.dart';
import '../../domain/ports/printings_gateway.dart';
import 'yugioh_card_mapper.dart';
import 'yugioh_deck_parser.dart';
import 'yugioh_gateway.dart';

/// Yu-Gi-Oh! (FT-118) : résolution et autres artworks, sur un même
/// [gateway] (débit partagé).
///
/// - Une carte se **désigne** par le passcode de son artwork ; son
///   **identité**, ce qui regroupe ses artworks, est son nom anglais.
/// - Un deck se résout en une requête par lot : tous les passcodes, puis les
///   noms en anglais, puis les noms restants en français. Un passcode
///   inconnu accompagné d'un nom repasse par le nom ; un nom inconnu suivi
///   d'un nombre est réessayé nombre compris.
/// - `?id=<artwork>` ne rend que cet artwork : les autres se demandent par
///   nom, à l'ouverture de la carte.
/// - Sur le web (Yugipedia, un [YugiohArtworkSource]), une carte arrive avec
///   sa seule image principale ; ses artworks se lisent dans sa page, à la
///   demande, et `art:<page>.<n>` désigne l'un d'eux. Desktop et mobile
///   ignorent `art:n`.
///
/// Les réponses (cartes inconnues comprises) sont gardées pour la session,
/// par passcode et par nom ; une requête en échec ne l'est pas.
class YugiohSource implements CardResolver, PrintingsGateway {
  YugiohSource({required this.gateway});

  final YugiohGateway gateway;

  /// Par passcode ; `null` : inconnu de la source.
  final Map<String, YugiohCard?> _byPasscode = {};

  /// Par nom en minuscules, anglais puis français.
  final Map<String, YugiohCard?> _byName = {};
  final Map<String, YugiohCard?> _byFrenchName = {};

  /// Cartes complètes (tous les artworks), par identité en minuscules.
  final Map<String, YugiohCard?> _full = {};

  /// Artworks listés par la page d'une carte (web), par identité en
  /// minuscules.
  final Map<String, List<YugiohArtwork>> _listed = {};

  static String _id(String name) => yugiohIdentity(name).toLowerCase();

  static final RegExp _passcode = RegExp(r'^\d{4,9}$');

  static String _lower(String name) => name.trim().toLowerCase();

  /// Le passcode que désigne [e] : son numéro, ou son nom s'il n'est fait
  /// que de chiffres (première impression d'un nom, planche de l'accueil).
  static String? _passcodeOf(DeckEntry e) {
    if (e.setCode == YugiohDeckParser.set && e.number != null) {
      return YugiohDeckParser.normalizePasscode(e.number!);
    }
    return _passcode.hasMatch(e.name)
        ? YugiohDeckParser.normalizePasscode(e.name)
        : null;
  }

  /// Le nom que porte [e], `null` pour une ligne « passcode seul ».
  static String? _nameOf(DeckEntry e) =>
      _passcode.hasMatch(e.name) ? null : e.name;

  // --- Résolution (AC-4) ----------------------------------------------------

  @override
  Future<ResolveResult> resolve(
    List<DeckEntry> entries, {
    ResolveProgressCallback? onProgress,
  }) async {
    final uniques = <CardKey, DeckEntry>{};
    for (final e in entries) {
      uniques.putIfAbsent(e.key, () => e);
    }
    final ordered = uniques.values.toList();
    if (ordered.isNotEmpty) onProgress?.call(ordered.length, 1, 1);

    // 1. Tous les passcodes, en une requête par lot.
    await _askPasscodes({for (final e in ordered) ?_passcodeOf(e)});

    // 2. Les noms des lignes sans passcode connu, en anglais.
    bool pending(DeckEntry e) => _byPasscode[_passcodeOf(e)] == null;
    final named = [
      for (final e in ordered)
        if (pending(e) && _nameOf(e) != null) e,
    ];
    await _askNames({for (final e in named) _nameOf(e)!});

    // 3. Un nom inconnu suivi d'un nombre : le nombre faisait partie du nom.
    String? withNumber(DeckEntry e) =>
        e.number == null || _nameOf(e) == null ? null : '${e.name} ${e.number}';
    bool unnamed(DeckEntry e) => _byName[_lower(_nameOf(e)!)] == null;
    await _askNames({
      for (final e in named)
        if (unnamed(e)) ?withNumber(e),
    });
    bool unknown(DeckEntry e) =>
        unnamed(e) &&
        (withNumber(e) == null || _byName[_lower(withNumber(e)!)] == null);

    // 4. Les noms restants, en français.
    await _askNames({
      for (final e in named)
        if (unknown(e)) _nameOf(e)!,
    }, french: true);

    final resolved = <CardKey, ResolvedCard>{};
    final notFound = <NotFoundCard>[];
    for (final e in ordered) {
      final found = await _find(e);
      if (found == null) {
        notFound.add(
          NotFoundCard(name: e.name, setCode: e.setCode, number: e.number),
        );
      } else {
        resolved[e.key] = yugiohResolvedCard(found.$1, found.$2, key: e.key);
      }
    }
    return ResolveResult(resolved: resolved, notFound: notFound);
  }

  /// La carte de [e] et son artwork : celui du passcode s'il est connu,
  /// sinon le premier de la carte trouvée par nom ; sur le web, celui que
  /// désigne `art:n`.
  Future<(YugiohCard, YugiohArtwork)?> _find(DeckEntry e) async {
    final passcode = _passcodeOf(e);
    var card = _byPasscode[passcode];
    if (card == null) {
      final name = _nameOf(e);
      if (name == null) return null;
      card =
          _byName[_lower(name)] ??
          (e.number == null ? null : _byName[_lower('$name ${e.number}')]) ??
          _byFrenchName[_lower(name)];
    }
    if (card == null) return null;
    final main = card.artworks.firstWhere(
      (a) => a.passcode == passcode,
      orElse: () => card!.artworks.first,
    );
    if (gateway is! YugiohArtworkSource ||
        e.setCode != YugiohDeckParser.artSet) {
      return (card, main);
    }
    // `art:<page>.<n>` ou `art:n` : le numéro est après le dernier point ;
    // 0 ou un numéro inconnu : l'image principale.
    final n = e.number!.split('.').last;
    if (n == '0') return (card, main);
    final picked = (await _listedOf(card))
        .where((a) => a.passcode.split('.').last == n)
        .firstOrNull;
    return (card, picked == null || picked.image == main.image ? main : picked);
  }

  /// Les artworks que la page de [card] liste (web), demandés une fois.
  Future<List<YugiohArtwork>> _listedOf(YugiohCard card) async {
    final Object source = gateway;
    if (source is! YugiohArtworkSource) return const [];
    final id = _id(card.name);
    return _listed[id] ??= await source.artworksOf(card);
  }

  /// Tous les artworks de [card], le premier par défaut. Sur le web, l'image
  /// principale de la page garde sa désignation (`<page>.0`) à la place de
  /// son numéro : c'est elle que porte une carte résolue sans `art:n`.
  Future<List<YugiohArtwork>> _artworksOf(YugiohCard card) async {
    if (gateway is! YugiohArtworkSource) return card.artworks;
    final main = card.artworks.first;
    final listed = await _listedOf(card);
    return [
      if (!listed.any((a) => a.image == main.image)) main,
      for (final a in listed) a.image == main.image ? main : a,
    ];
  }

  Future<void> _askPasscodes(Set<String> passcodes) async {
    final asked = [
      for (final p in passcodes)
        if (!_byPasscode.containsKey(p)) p,
    ];
    if (asked.isEmpty) return;
    final cards = await gateway.cardsByPasscode(asked);
    for (final p in asked) {
      _byPasscode[p] = null;
    }
    for (final card in cards) {
      // La source rend la carte sous le passcode demandé (YGOPRODeck) ou dit
      // à quelles questions elle répond (Yugipedia).
      for (final p in {
        card.passcode,
        ...card.queries.map(YugiohDeckParser.normalizePasscode),
      }) {
        if (asked.contains(p)) _byPasscode[p] = card;
      }
      // Sur le web, une page est la carte entière, d'où qu'elle vienne.
      if (gateway is YugiohArtworkSource) _full[_id(card.name)] = card;
    }
  }

  Future<void> _askNames(Set<String> names, {bool french = false}) async {
    final memo = french ? _byFrenchName : _byName;
    final asked = <String, String>{
      for (final n in names)
        if (!memo.containsKey(_lower(n))) _lower(n): n,
    };
    if (asked.isEmpty) return;
    final cards = await gateway.cardsByName(
      asked.values.toList(),
      french: french,
    );
    for (final key in asked.keys) {
      memo[key] = null;
    }
    for (final card in cards) {
      for (final n in {
        if (french) ?card.localName else card.name,
        ...card.queries,
      }) {
        if (asked.containsKey(_lower(n))) memo[_lower(n)] = card;
      }
      // Une réponse par nom porte tous les artworks de la carte.
      if (!french || card.artworks.length > 1) {
        _full[_id(card.name)] = card;
      }
    }
  }

  // --- Autres artworks (AC-5) -----------------------------------------------

  /// La carte entière, par son nom anglais (mémo de session).
  Future<YugiohCard?> _card(String identity) async {
    final id = _id(identity);
    if (!_full.containsKey(id)) {
      final cards = await gateway.cardsByName([yugiohIdentity(identity)]);
      _full[id] = cards.where((c) => _id(c.name) == id).firstOrNull;
    }
    return _full[id];
  }

  /// Une impression par artwork. Le catalogue inverse l'ordre reçu (le plus
  /// récent d'abord chez Scryfall) : on rend donc le dernier artwork en
  /// premier, pour qu'ils s'affichent dans l'ordre de la source, le premier
  /// par défaut. [multilingual] est sans effet : images en anglais.
  @override
  Future<List<Printing>> printings(
    String identity, {
    bool multilingual = true,
  }) async {
    final card = await _card(identity);
    if (card == null) return const [];
    final artworks = await _artworksOf(card);
    return [for (final a in artworks.reversed) yugiohPrinting(card, a)];
  }

  /// Pas de bande de langues : une carte n'a que son image anglaise.
  @override
  Future<List<Printing>> printLanguages(String set, String number) async =>
      const [];

  @override
  Future<List<Printing>> printingsIn(
    String identity,
    CardLanguage language,
  ) async => const [];
}
