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

  /// Cartes complètes (tous les artworks), par identité.
  final Map<String, YugiohCard?> _full = {};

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
      final found = _find(e);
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
  /// sinon le premier de la carte trouvée par nom.
  (YugiohCard, YugiohArtwork)? _find(DeckEntry e) {
    final passcode = _passcodeOf(e);
    final byPasscode = _byPasscode[passcode];
    if (byPasscode != null) {
      return (
        byPasscode,
        byPasscode.artworks.firstWhere(
          (a) => a.passcode == passcode,
          orElse: () => byPasscode.artworks.first,
        ),
      );
    }
    final name = _nameOf(e);
    if (name == null) return null;
    final card =
        _byName[_lower(name)] ??
        (e.number == null ? null : _byName[_lower('$name ${e.number}')]) ??
        _byFrenchName[_lower(name)];
    return card == null ? null : (card, card.artworks.first);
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
        _full[yugiohIdentity(card.name)] = card;
      }
    }
  }

  // --- Autres artworks (AC-5) -----------------------------------------------

  /// La carte entière, par son nom anglais (mémo de session).
  Future<YugiohCard?> _card(String identity) async {
    if (!_full.containsKey(identity)) {
      final cards = await gateway.cardsByName([identity]);
      _full[identity] = cards
          .where((c) => yugiohIdentity(c.name) == identity)
          .firstOrNull;
    }
    return _full[identity];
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
    final card = await _card(yugiohIdentity(identity));
    if (card == null) return const [];
    return [for (final a in card.artworks.reversed) yugiohPrinting(card, a)];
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
