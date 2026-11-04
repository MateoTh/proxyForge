import 'deck_copies.dart';
import 'models/card_face.dart';
import 'models/card_language.dart';
import 'models/deck_entry.dart';
import 'models/resolved_card.dart';
import 'models/zip_entry.dart';
import 'zip_naming.dart';

/// Étape 5, partie pure : decklist + cartes résolues + images → liste
/// `(nom dans l'archive, fichier source)`. Un fichier par exemplaire
/// physique (brief § 6), quantités **fusionnées par clé**, homonymes
/// qualifiés par set + numéro.
class ZipPlanner {
  const ZipPlanner();

  /// Suffixe imposé au verso quand le réglage est vide : un ZIP ne peut pas
  /// contenir deux fois le même nom.
  static const String forcedBackSuffix = ' (back)';

  List<ZipEntry> plan({
    required List<DeckEntry> entries,
    required Map<CardKey, ResolvedCard> resolved,
    required Map<(CardKey, FaceSide), String> images,
    required String backSuffix,
  }) {
    final copies = mergedCopies(entries, resolved);

    // Homonymes : plusieurs clés → même nom de base.
    final byName = <String, Set<CardKey>>{};
    for (final spec in copies) {
      final base = sanitizeZipName(resolved[spec.front]!.name);
      byName.putIfAbsent(base, () => {}).add(spec.front);
    }

    final suffix = backSuffix.isEmpty ? forcedBackSuffix : backSuffix;
    final plan = <ZipEntry>[];
    for (final spec in copies) {
      final key = spec.front;
      final qty = spec.qty;
      final card = resolved[key]!;
      final entry = entries.firstWhere((e) => e.key == key);
      // FT-077 : un design est toujours qualifié, pour ne jamais se confondre
      // avec l'impression Scryfall de la même carte.
      final qualifier = entry.designId != null && entry.design != null
          ? '(perso ${entry.design})'
          : byName[sanitizeZipName(card.name)]!.length > 1
          ? _qualifier(entry)
          : '';
      String name(int copy, {required bool back}) => zipFileName(
        name: card.name,
        copyIndex: copy,
        qty: qty,
        back: back,
        backSuffix: suffix,
        qualifier: qualifier,
      );
      if (spec.back case final backKey?) {
        // FT-023 : un jeton au dos — nommé comme le recto avec le suffixe,
        // c'est ainsi que Proxxied apparie les deux faces.
        final front = images[(key, FaceSide.front)];
        final back = images[(backKey, FaceSide.front)];
        for (var copy = 1; copy <= qty; copy++) {
          if (front != null) {
            plan.add(
              ZipEntry(arcname: name(copy, back: false), sourcePath: front),
            );
          }
          if (back != null) {
            plan.add(
              ZipEntry(arcname: name(copy, back: true), sourcePath: back),
            );
          }
        }
        continue;
      }
      for (final face in card.faces) {
        final source = images[(key, face.side)];
        if (source == null) continue;
        for (var copy = 1; copy <= qty; copy++) {
          plan.add(
            ZipEntry(
              arcname: name(copy, back: face.side == FaceSide.back),
              sourcePath: source,
            ),
          );
        }
      }
    }
    return plan;
  }

  /// ` (2ED 162)` ; une clé par nom reste nue.
  static String _qualifier(DeckEntry e) {
    final set = e.setCode;
    final number = e.number;
    if (set == null || number == null) return '';
    // FT-079 : la langue distingue deux groupes de la même impression.
    final lang = e.resolvedLang;
    final tag = lang == null || lang == CardLanguage.en ? '' : ' ${lang.tag}';
    return '(${set.toUpperCase()} $number$tag)';
  }
}
