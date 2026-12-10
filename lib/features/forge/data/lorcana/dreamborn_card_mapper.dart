import '../../domain/models/card_language.dart';
import 'lorcana_gateway.dart';

/// Dates de sortie des extensions 1 à 14 (FT-116) : dreamborn.ink n'en donne
/// pas ; relevées dans LorcanaJSON le 2026-12-10.
final Map<int, DateTime> dreambornReleaseDates = {
  1: DateTime(2023, 9, 1),
  2: DateTime(2023, 12, 1),
  3: DateTime(2024, 3, 8),
  4: DateTime(2024, 5, 31),
  5: DateTime(2024, 8, 23),
  6: DateTime(2024, 11, 25),
  7: DateTime(2025, 3, 21),
  8: DateTime(2025, 6, 6),
  9: DateTime(2025, 9, 5),
  10: DateTime(2025, 11, 14),
  11: DateTime(2026, 2, 20),
  12: DateTime(2026, 5, 15),
  13: DateTime(2026, 7, 24),
  14: DateTime(2026, 10, 23),
};

/// Base des images : `…/images/<language>/cards/<id>`, sans extension.
const String dreambornImages = 'https://cdn.dreamborn.ink/images';

/// Les cartes d'un `cards.json` de dreamborn.ink (FT-116), dans l'ordre du
/// fichier. [setNames] : `sets.json` (`001` → « The First Chapter ») ; une
/// extension qui n'y est pas porte son numéro. Une extension absente de
/// [dreambornReleaseDates] sort [today] : elle est forcément récente.
List<LorcanaCard> dreambornCards(
  List<Object?> cards, {
  required Map<String, String> setNames,
  required DateTime today,
}) {
  final out = <LorcanaCard>[];
  for (final c in cards) {
    if (c is! Map) continue;
    final id = c['id'];
    final setId = c['setId'];
    final rawNumber = c['number'];
    final name = c['name'];
    if (id is! String ||
        id.isEmpty ||
        setId is! String ||
        rawNumber is! String ||
        rawNumber.isEmpty ||
        name is! String) {
      continue;
    }
    // « 3/P1 » : numéro 3 du groupe de promos P1.
    final slash = rawNumber.indexOf('/');
    final promoGroup = slash < 0 ? null : rawNumber.substring(slash + 1);
    final number = slash < 0 ? rawNumber : rawNumber.substring(0, slash);
    final set = int.tryParse(setId);
    final setLabel = set == null ? setId : '$set';
    final language = CardLanguage.fromCode('${c['language']}');
    final title = c['title'];
    final image = Uri.parse(
      '$dreambornImages/${language?.code ?? c['language'] ?? 'en'}/cards/$id',
    );
    out.add(
      LorcanaCard(
        ref: id,
        group: (promoGroup ?? setLabel).toLowerCase(),
        number: number.toLowerCase(),
        name: name,
        version: title is String && title.isNotEmpty ? title : null,
        kind: promoGroup != null
            ? LorcanaKind.promo
            : switch (c['rarity']) {
                'enchanted' => LorcanaKind.enchanted,
                'epic' => LorcanaKind.epic,
                'iconic' => LorcanaKind.iconic,
                'promo' => LorcanaKind.promo,
                _ => LorcanaKind.normal,
              },
        artist: c['illustrator'] is String ? c['illustrator'] as String : null,
        setName: promoGroup != null
            ? 'Promo $promoGroup'
            : (setNames[setId] ?? setLabel),
        releasedAt: dreambornReleaseDates[set] ?? today,
        imageUrl: image,
        thumbnailUrl: image,
        imageLang: language ?? CardLanguage.en,
        location: c['type'] == 'location',
      ),
    );
  }
  return out;
}
