import 'models/card_language.dart';
import 'models/deck_entry.dart';
import 'models/printing.dart';

/// Bande des impressions (FT-065, FT-080) : ordre et langue montrée,
/// partagés par la bande et la vue grande carte en mode impressions
/// (FT-084 : ← → suit exactement la bande).
abstract final class PrintingStrip {
  /// L'impression courante, les impressions portées par d'autres groupes,
  /// un séparateur `null` s'il y en a, puis les autres, dans l'ordre
  /// Scryfall.
  static List<ArtworkVariant?> order(
    List<ArtworkVariant> all, {
    required CardKey? current,
    Set<CardKey> carried = const {},
  }) {
    final own = [
      ...all.where((v) => v.key == current),
      ...all.where((v) => v.key != current && carried.contains(v.key)),
    ];
    final others = [
      for (final v in all)
        if (!carried.contains(v.key) && v.key != current) v,
    ];
    return [...own, if (carried.isNotEmpty) null, ...others];
  }

  /// [order] sans le séparateur : les arrêts de ← →.
  static List<ArtworkVariant> stops(
    List<ArtworkVariant> all, {
    required CardKey? current,
    Set<CardKey> carried = const {},
  }) => [for (final v in order(all, current: current, carried: carried)) ?v];

  /// Langue montrée par une vignette : celle de la carte pour l'impression
  /// courante, celle du groupe si l'impression y existe ([inLanguage]),
  /// sinon `null` (l'impression principale, en anglais).
  static String? shownLanguage({
    required bool current,
    required String cardLanguage,
    required bool? inLanguage,
    required CardLanguage? language,
  }) {
    if (current) return cardLanguage;
    if (inLanguage == true && language != null) return language.code;
    return null;
  }
}
