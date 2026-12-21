import '../../../../l10n/fr/domain_labels_fr.dart';

/// Langues d'impression Scryfall retenues (FT-079) : code (suffixe de
/// decklist `[fr]`), nom (réglage), adjectif (« impression française »),
/// tournure (« en français »).
enum CardLanguage {
  en('en'),
  fr('fr'),
  de('de'),
  it('it'),
  es('es'),
  pt('pt'),
  ja('ja'),
  ko('ko'),
  ru('ru'),
  zhs('zhs'),
  zht('zht');

  const CardLanguage(this.code);

  final String code;

  /// FT-130 L4 : le français vit dans `lib/l10n/fr/domain_labels_fr.dart` ;
  /// les écrans passent par `AppStrings.cardLanguageLabel`.
  String get label => cardLanguageFr(this).label;
  String get adjective => cardLanguageFr(this).adjective;
  String get inLabel => cardLanguageFr(this).inLabel;

  /// Code affiché (mono) : `FR`, `ZHS`.
  String get tag => code.toUpperCase();

  static CardLanguage? fromCode(String? code) {
    if (code == null) return null;
    final c = code.trim().toLowerCase();
    for (final l in values) {
      if (l.code == c) return l;
    }
    return null;
  }
}
