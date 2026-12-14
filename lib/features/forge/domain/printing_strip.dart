import 'models/card_language.dart';

/// Bande des impressions (FT-080) : langue montrée par une vignette.
/// FT-125 : l'ordre de la bande d'avant (`order`, `stops`) est retiré, la
/// bande et la vue grande carte suivent l'ordre du catalogue (FT-123).
abstract final class PrintingStrip {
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
