import '../../domain/models/card_details.dart';
import '../../domain/models/card_face.dart';
import '../../domain/models/card_language.dart';
import '../../domain/models/deck_entry.dart';
import '../../domain/models/printing.dart';
import '../../domain/models/resolved_card.dart';
import 'pokemon_decklist_parser.dart';

/// Une extension TCGdex (FT-112).
class TcgdexSet {
  const TcgdexSet({
    required this.id,
    required this.name,
    required this.code,
    required this.releaseDate,
    required this.serieId,
  });

  /// `null` si la réponse n'a pas d'identifiant.
  static TcgdexSet? fromJson(Map<String, Object?> json) {
    final id = json['id'];
    if (id is! String) return null;
    final abbreviation = json['abbreviation'];
    final official = abbreviation is Map ? abbreviation['official'] : null;
    final serie = json['serie'];
    return TcgdexSet(
      id: id,
      name: json['name'] is String ? json['name'] as String : id,
      code: (official is String && official.isNotEmpty ? official : id)
          .toLowerCase(),
      releaseDate: DateTime.tryParse('${json['releaseDate']}'),
      serieId: serie is Map ? serie['id'] as String? : null,
    );
  }

  final String id;
  final String name;

  /// Code écrit dans la decklist, en minuscules : l'abréviation officielle
  /// (`obf`), sinon l'identifiant TCGdex.
  final String code;
  final DateTime? releaseDate;
  final String? serieId;

  /// Pokémon TCG Pocket, le jeu mobile : ses cartes n'existent pas en papier.
  bool get pocket => serieId == 'tcgp';
}

/// Identité d'une carte à travers ses impressions (FT-112 AC-3) : deux
/// cartes de même nom mais d'attaques différentes (Charizard ex d'OBF et de
/// 151) sont deux cartes. Pokémon : nom, PV, attaques, talents ; dresseurs
/// et énergies spéciales : le nom ; énergies de base : le nom sans
/// « Basic ». Le nom vient en premier : il sert à chercher les impressions.
String pokemonIdentity(Map<String, Object?> card) {
  final name = '${card['name'] ?? ''}'.trim();
  if (card['category'] == 'Energy' && card['energyType'] == 'Normal') {
    return basicEnergyName(name);
  }
  if (card['category'] != 'Pokemon') return name;
  List<String> names(Object? list) => [
    if (list is List)
      for (final a in list)
        if (a is Map && a['name'] is String) a['name'] as String,
  ];
  return [
    name,
    '${card['hp'] ?? ''}',
    names(card['attacks']).join(','),
    names(card['abilities']).join(','),
  ].join('|');
}

/// `Basic Grass Energy` → `Grass Energy`.
String basicEnergyName(String name) =>
    name.replaceFirst(RegExp(r'^basic\s+', caseSensitive: false), '');

/// Le nom à chercher pour retrouver les impressions d'une [identity].
String identityName(String identity) => identity.split('|').first;

/// Le numéro d'une carte TCGdex, sans zéros de tête (`054` → `54`).
String? tcgdexNumber(Map<String, Object?> card) {
  final id = card['localId'];
  return id is String ? PokemonDecklistParser.normalizeNumber(id) : null;
}

/// L'impression [a] passe-t-elle avant [b] pour une carte écrite sans
/// extension ? La plus récente ; à date égale, le plus petit numéro (la carte
/// normale avant les raretés secrètes).
bool tcgdexNewer(
  (Map<String, Object?>, TcgdexSet) a,
  (Map<String, Object?>, TcgdexSet) b,
) {
  final da = a.$2.releaseDate ?? DateTime(1996);
  final db = b.$2.releaseDate ?? DateTime(1996);
  if (da != db) return da.isAfter(db);
  return tcgdexNumberOrder(a.$1) < tcgdexNumberOrder(b.$1);
}

/// Le numéro d'une carte pour un tri ; un numéro à lettres passe en dernier.
int tcgdexNumberOrder(Map<String, Object?> card) =>
    int.tryParse(tcgdexNumber(card) ?? '') ?? 1 << 30;

/// Base des images d'une carte, `null` si TCGdex n'en a pas.
String? tcgdexImage(Map<String, Object?> card) {
  final image = card['image'];
  return image is String && image.isNotEmpty ? image : null;
}

CardDetails _details(Map<String, Object?> card, TcgdexSet set) => CardDetails(
  faceNames: ['${card['name'] ?? ''}'],
  artist: card['illustrator'] as String?,
  setName: set.name,
  releaseYear: set.releaseDate?.year,
);

/// Une carte TCGdex → carte résolue ; `null` sans image. [english] : la
/// carte anglaise dont [card] est la localisation (nom, identité).
ResolvedCard? toResolvedCard(
  Map<String, Object?> card,
  TcgdexSet set, {
  required CardKey key,
  CardLanguage lang = CardLanguage.en,
  ResolvedCard? english,
}) {
  final image = tcgdexImage(card);
  final number = tcgdexNumber(card);
  if (image == null || number == null) return null;
  final name = '${card['name'] ?? ''}';
  return ResolvedCard(
    key: key,
    name: english?.name ?? name,
    faces: [
      CardFace(side: FaceSide.front, imageUrl: Uri.parse('$image/high.png')),
    ],
    identity: english?.identity ?? pokemonIdentity(card),
    thumbnailUrl: Uri.parse('$image/low.png'),
    set: set.code,
    number: number,
    lang: lang.code,
    printedName: lang == CardLanguage.en ? null : name,
    details: _details(card, set),
  );
}

/// Une carte TCGdex → impression ; [englishName] : le nom anglais, pour une
/// impression localisée.
Printing? toPrinting(
  Map<String, Object?> card,
  TcgdexSet set, {
  CardLanguage lang = CardLanguage.en,
  String? englishName,
}) {
  final number = tcgdexNumber(card);
  if (number == null) return null;
  final image = tcgdexImage(card);
  final name = '${card['name'] ?? ''}';
  return Printing(
    set: set.code,
    setName: set.name,
    number: number,
    lang: lang.code,
    name: englishName ?? name,
    printedName: lang == CardLanguage.en ? null : name,
    artist: card['illustrator'] as String?,
    frameEffects: const [],
    releasedAt: set.releaseDate ?? DateTime(1996),
    paper: !set.pocket,
    digital: set.pocket,
    thumbnailUrl: image == null ? null : Uri.parse('$image/low.png'),
    layout: 'normal',
    faces: [
      if (image != null)
        CardFace(side: FaceSide.front, imageUrl: Uri.parse('$image/high.png')),
    ],
    details: _details(card, set),
  );
}
