import 'models/deck_entry.dart';
import 'models/printing.dart';

/// Regroupe les impressions par `(set, numéro)` en variantes d'artwork.
abstract final class PrintingCatalog {
  /// [printings] dans l'ordre Scryfall (`order=released`, `dir=asc`) ; les
  /// variantes sont rendues **dans l'ordre inverse** — la plus récente
  /// d'abord — sans retrier (deux impressions d'une même extension partagent
  /// leur date). Les impressions non imprimables sont exclues.
  static List<ArtworkVariant> build(
    List<Printing> printings, {
    required CardKey current,
  }) {
    final byKey = <CardKey, Map<String, Printing>>{};
    for (final p in printings) {
      if (!p.printable) continue;
      byKey.putIfAbsent(p.key, () => {}).putIfAbsent(p.lang, () => p);
    }
    final variants = [
      for (final MapEntry(key: key, value: languages) in byKey.entries)
        ArtworkVariant(
          set: languages.values.first.set,
          number: languages.values.first.number,
          languages: Map.unmodifiable(languages),
          isCurrent: key == current,
        ),
    ];
    return variants.reversed.toList();
  }
}
