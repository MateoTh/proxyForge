import '../../domain/models/card_language.dart';
import 'lorcana_gateway.dart';

/// `metadata.generatedOn` d'un `allCards.json` ou d'un `metadata.json`
/// LorcanaJSON (FT-116) ; `null` s'il manque.
String? lorcanaJsonGeneratedOn(Map<String, Object?> json) {
  final metadata = json['metadata'];
  final value = metadata is Map ? metadata['generatedOn'] : json['generatedOn'];
  return value is String && value.isNotEmpty ? value : null;
}

/// Les cartes d'un `allCards.json` LorcanaJSON (FT-116), dans l'ordre du
/// fichier. Une carte sans numéro ou sans image est écartée. [today] date
/// une extension qui n'a pas encore de date de sortie : elle est forcément
/// récente.
List<LorcanaCard> lorcanaJsonCards(
  Map<String, Object?> index, {
  required CardLanguage lang,
  required DateTime today,
}) {
  final sets = index['sets'];
  final cards = index['cards'];
  Map<Object?, Object?>? setOf(String code) {
    final set = sets is Map ? sets[code] : null;
    return set is Map ? set : null;
  }

  final out = <LorcanaCard>[];
  if (cards is! List) return out;
  for (final c in cards) {
    if (c is! Map) continue;
    final id = c['id'];
    final number = c['number'];
    final setCode = c['setCode'];
    final name = c['name'];
    final images = c['images'];
    final full = images is Map ? images['full'] : null;
    if (id == null ||
        number is! int ||
        setCode is! String ||
        name is! String ||
        full is! String ||
        full.isEmpty) {
      continue;
    }
    final imageUrl = Uri.tryParse(full);
    if (imageUrl == null) continue;
    final thumbnail = images is Map ? images['thumbnail'] : null;
    final promo = c['promoGrouping'];
    final promoGroup = promo is String && promo.isNotEmpty ? promo : null;
    final variant = c['variant'];
    final version = c['version'];
    final set = setOf(setCode);
    final setName = set?['name'];
    out.add(
      LorcanaCard(
        ref: '$id',
        group: (promoGroup ?? setCode).toLowerCase(),
        number: '$number${variant is String ? variant : ''}'.toLowerCase(),
        name: name,
        version: version is String && version.isNotEmpty ? version : null,
        kind: _kind(setCode, promoGroup, c['rarity']),
        artist: c['artistsText'] is String ? c['artistsText'] as String : null,
        setName: promoGroup != null
            ? 'Promo $promoGroup'
            : (setName is String ? setName : setCode),
        releasedAt: DateTime.tryParse('${set?['releaseDate']}') ?? today,
        imageUrl: imageUrl,
        thumbnailUrl:
            (thumbnail is String ? Uri.tryParse(thumbnail) : null) ?? imageUrl,
        imageLang: lang,
        location: c['type'] == 'Location',
      ),
    );
  }
  return out;
}

LorcanaKind _kind(String setCode, String? promoGroup, Object? rarity) {
  if (setCode.startsWith('Q')) return LorcanaKind.quest;
  if (promoGroup != null) return LorcanaKind.promo;
  return switch (rarity) {
    'Enchanted' => LorcanaKind.enchanted,
    'Epic' => LorcanaKind.epic,
    'Iconic' => LorcanaKind.iconic,
    'Special' => LorcanaKind.promo,
    _ => LorcanaKind.normal,
  };
}
