import 'dart:convert';

/// Chemin de l'asset : le catalogue Riftbound embarqué (FT-119 AC-1), écrit
/// par `tool/riftbound/gen_catalog.dart`.
const String riftboundCatalogAsset = 'assets/riftbound/catalog.json';

/// Variante d'une impression, dans l'ordre où l'Aperçu les propose
/// (FT-119 AC-5).
enum RiftboundVariant { normal, altArt, overnumbered, special, signed }

/// Une extension du catalogue.
class RiftboundSet {
  const RiftboundSet({
    required this.code,
    required this.name,
    required this.total,
    required this.rank,
    required this.year,
  });

  /// Code en minuscules (`ogn`).
  final String code;
  final String name;

  /// Dernier numéro de la série courante : au-dessus, la carte est
  /// « overnumbered ».
  final int total;

  /// Rang de sortie, 1 pour la plus ancienne.
  final int rank;

  /// Année de sortie.
  final int year;
}

/// Une impression du catalogue : une ligne de la galerie officielle.
class RiftboundCard {
  const RiftboundCard({
    required this.id,
    required this.set,
    required this.number,
    required this.name,
    required this.subtitle,
    required this.tags,
    required this.type,
    required this.supertype,
    required this.artist,
    required this.image,
    required this.width,
    required this.height,
    required this.dotgg,
  });

  /// Identifiant officiel (`ogn-202a-298`).
  final String id;
  final RiftboundSet set;

  /// Numéro du `publicCode`, en minuscules, `*` écrit `s` : `202`, `202a`,
  /// `300s`, `r04a`, `sp1`, `t02`.
  final String number;

  /// Nom de la galerie : `Volibear` (champion), `Relentless Storm` (Legend),
  /// `Stormbringer` (sort de signature).
  final String name;

  /// `Furious` pour un champion, le champion pour une carte de signature.
  final String? subtitle;
  final List<String> tags;

  /// `unit`, `spell`, `gear`, `legend`, `battlefield`, `rune` ; vide quand
  /// la galerie ne le dit pas.
  final String type;

  /// `champion`, `signature`, `token`, `basic` ; vide sinon.
  final String supertype;
  final String? artist;

  /// Fichier de l'image officielle, et ses dimensions.
  final String image;
  final int width;
  final int height;

  /// Fichier de l'image DotGG ; `null` : DotGG ne l'a pas.
  final String? dotgg;

  bool get isLegend => type == 'legend';
  bool get isToken => supertype == 'token';

  /// Image servie en paysage (la plupart des Battlefields).
  bool get landscape => width > height;

  RiftboundVariant get variant {
    final m = _numberParts.firstMatch(number);
    if (m == null) return RiftboundVariant.normal;
    if (m.group(3) == 's') return RiftboundVariant.signed;
    if (m.group(1) == 'sp') return RiftboundVariant.special;
    if (m.group(3) == 'a') return RiftboundVariant.altArt;
    if (m.group(1) == '' && int.parse(m.group(2)!) > set.total) {
      return RiftboundVariant.overnumbered;
    }
    return RiftboundVariant.normal;
  }
}

/// Préfixe (`r`, `t`, `sp` ou rien), chiffres, lettre de variante.
final RegExp _numberParts = RegExp(r'^(r|t|sp|)(\d+)([a-z]?)$');

/// Le catalogue Riftbound en mémoire (FT-119) : toutes les impressions de la
/// galerie officielle, cherchées par code, par nom ou par identité, sans
/// réseau.
class RiftboundCatalog {
  RiftboundCatalog._(this.sets, this.cards) {
    for (final c in cards) {
      _byCode['${c.set.code}-${c.number}'] = c;
      _byIdentity.putIfAbsent(identityOf(c), () => []).add(c);
      _byName.putIfAbsent(normalizeName(c.name), () => []).add(c);
      if (c.type == 'unit' && c.supertype == 'champion') {
        _champions.add(normalizeName(c.name));
      }
    }
    for (final list in _byIdentity.values) {
      list.sort(_order);
    }
  }

  /// Lit le JSON de l'asset. Lève une `FormatException` s'il est illisible.
  factory RiftboundCatalog.parse(String json) {
    final root = jsonDecode(json);
    if (root is! Map) throw const FormatException('catalogue Riftbound');
    final sets = <String, RiftboundSet>{
      for (final s in root['sets'] as List)
        (s as Map)['code'] as String: RiftboundSet(
          code: s['code'] as String,
          name: s['name'] as String,
          total: s['total'] as int,
          rank: s['rank'] as int,
          year: s['year'] as int,
        ),
    };
    return RiftboundCatalog._(sets.values.toList(), [
      for (final c in root['cards'] as List)
        RiftboundCard(
          id: (c as Map)['id'] as String,
          set: sets[c['set']]!,
          number: c['number'] as String,
          name: c['name'] as String,
          subtitle: c['subtitle'] as String?,
          tags: [...?(c['tags'] as List?)?.cast<String>()],
          type: c['type'] as String? ?? '',
          supertype: c['supertype'] as String? ?? '',
          artist: c['artist'] as String?,
          image: c['image'] as String,
          width: c['w'] as int,
          height: c['h'] as int,
          dotgg: c['dotgg'] as String?,
        ),
    ]);
  }

  final List<RiftboundSet> sets;
  final List<RiftboundCard> cards;

  final Map<String, RiftboundCard> _byCode = {};
  final Map<String, List<RiftboundCard>> _byIdentity = {};
  final Map<String, List<RiftboundCard>> _byName = {};
  final Set<String> _champions = {};

  /// Variante, puis rang d'extension, puis numéro.
  static int _order(RiftboundCard a, RiftboundCard b) {
    final v = a.variant.index.compareTo(b.variant.index);
    if (v != 0) return v;
    final r = a.set.rank.compareTo(b.set.rank);
    return r != 0 ? r : a.number.compareTo(b.number);
  }

  /// Casse, apostrophes typographiques, espaces ; `" - "` vaut `", "`.
  static String normalizeName(String name) => name
      .replaceAll(RegExp('[‘’ʼ`]'), "'")
      .replaceAll(RegExp(r'\s+-\s+'), ', ')
      .replaceAll(RegExp(r'\s*,\s*'), ', ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim()
      .toLowerCase();

  /// Un numéro tel qu'on l'écrit (`202A`, `7`, `300*`, `R4a`, `SP1`) → celui
  /// du catalogue (`202a`, `007`, `300s`, `r04a`, `sp1`) ; `null` s'il n'en a
  /// pas la forme.
  static String? normalizeNumber(String raw) {
    final m = RegExp(r'^(r|t|sp|)(\d+)([a-z]?)(\*?)$')
        .firstMatch(raw.trim().toLowerCase());
    if (m == null) return null;
    final prefix = m.group(1)!;
    final width = switch (prefix) {
      '' => 3,
      'sp' => 1,
      _ => 2,
    };
    final suffix = m.group(4) == '*' ? 's' : m.group(3)!;
    return '$prefix${m.group(2)!.padLeft(width, '0')}$suffix';
  }

  /// Un numéro du catalogue tel qu'il s'écrit dans une decklist : préfixe en
  /// majuscules, lettre de variante en minuscule (`R04a`, `SP1`, `300s`).
  static String writeNumber(String number) {
    final m = _numberParts.firstMatch(number);
    if (m == null) return number;
    return '${m.group(1)!.toUpperCase()}${m.group(2)}${m.group(3)}';
  }

  /// L'impression [set] [number] (numéro du catalogue), ou `null`.
  RiftboundCard? byCode(String set, String number) =>
      _byCode['${set.toLowerCase()}-$number'];

  /// Identité d'une carte à travers ses impressions : nom et sous-titre
  /// normalisés.
  String identityOf(RiftboundCard card) => normalizeName(
    card.subtitle == null ? card.name : '${card.name}, ${card.subtitle}',
  );

  /// Les impressions d'une identité, dans l'ordre de l'Aperçu ; `[]` si
  /// inconnue.
  List<RiftboundCard> printingsOf(String identity) =>
      _byIdentity[identity] ?? const [];

  /// Les impressions de la carte que désigne [name] dans une decklist, la
  /// première étant celle par défaut ; `[]` si aucune carte ne porte ce nom.
  ///
  /// 1. `Nom` ou `Nom, Sous-titre`, tels que la galerie les écrit ;
  /// 2. `Champion, Titre` : la Legend nommée `Titre` dont un tag est
  ///    `Champion` ;
  /// 3. `Nom` seul d'une carte à sous-titre, quand un seul sous-titre porte
  ///    ce nom (`Stormbringer`, sort de signature de Volibear).
  List<RiftboundCard> named(String name) {
    final key = normalizeName(name);
    final exact = _byIdentity[key];
    if (exact != null) return exact;
    final comma = key.indexOf(', ');
    if (comma > 0) {
      final champion = key.substring(0, comma);
      final title = key.substring(comma + 2);
      final legend = (_byName[title] ?? const <RiftboundCard>[]).where(
        (c) => c.isLegend && c.tags.any((t) => normalizeName(t) == champion),
      );
      if (legend.isNotEmpty) return printingsOf(identityOf(legend.first));
    }
    final identities = {
      for (final c in _byName[key] ?? const <RiftboundCard>[]) identityOf(c),
    };
    return identities.length == 1 ? printingsOf(identities.single) : const [];
  }

  /// Nom affiché et écrit dans la decklist, celui de Piltover Archive :
  /// `Volibear, Relentless Storm` (Legend : champion, titre),
  /// `Volibear, Furious` (champion), `Stormbringer` (carte de signature).
  String displayName(RiftboundCard card) {
    if (card.isLegend) {
      final champion = card.tags
          .where((t) => _champions.contains(normalizeName(t)))
          .firstOrNull;
      final tag = champion ?? card.tags.lastOrNull;
      return tag == null ? card.name : '$tag, ${card.name}';
    }
    if (card.subtitle == null || card.supertype == 'signature') {
      return card.name;
    }
    return '${card.name}, ${card.subtitle}';
  }
}
