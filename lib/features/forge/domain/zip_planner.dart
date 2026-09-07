import 'models/card_face.dart';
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
    // Quantité totale par clé, dans l'ordre de première apparition.
    final quantities = <CardKey, int>{};
    for (final e in entries) {
      if (!resolved.containsKey(e.key)) continue;
      quantities.update(e.key, (q) => q + e.qty, ifAbsent: () => e.qty);
    }

    // Homonymes : plusieurs clés → même nom de base.
    final byName = <String, List<CardKey>>{};
    for (final key in quantities.keys) {
      final base = sanitizeZipName(resolved[key]!.name);
      byName.putIfAbsent(base, () => []).add(key);
    }

    final suffix = backSuffix.isEmpty ? forcedBackSuffix : backSuffix;
    final plan = <ZipEntry>[];
    for (final MapEntry(key: key, value: qty) in quantities.entries) {
      final card = resolved[key]!;
      final qualifier = byName[sanitizeZipName(card.name)]!.length > 1
          ? _qualifier(entries.firstWhere((e) => e.key == key))
          : '';
      for (final face in card.faces) {
        final source = images[(key, face.side)];
        if (source == null) continue;
        for (var copy = 1; copy <= qty; copy++) {
          plan.add(
            ZipEntry(
              arcname: zipFileName(
                name: card.name,
                copyIndex: copy,
                qty: qty,
                back: face.side == FaceSide.back,
                backSuffix: suffix,
                qualifier: qualifier,
              ),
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
    return '(${set.toUpperCase()} $number)';
  }
}
