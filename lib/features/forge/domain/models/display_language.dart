/// Langue d'affichage de l'app (FT-130) — à ne pas confondre avec la
/// langue des cartes (`CardLanguage`, FT-079).
enum DisplayLanguage {
  fr('fr', 'Français'),
  en('en', 'English');

  const DisplayLanguage(this.code, this.nativeName);

  /// Code ISO 639-1, celui de `Locale.languageCode` et de `<html lang>`.
  final String code;

  /// Le nom de la langue dans sa propre langue (sélecteur des Réglages).
  final String nativeName;

  /// `null` pour un code inconnu ou absent.
  static DisplayLanguage? fromCode(Object? code) =>
      code is String ? _byCode[code.toLowerCase()] : null;

  static final Map<String, DisplayLanguage> _byCode = {
    for (final l in values) l.code: l,
  };
}

/// FT-130 AC-1 : la langue affichée sans choix enregistré — la première
/// langue du système (ou du navigateur) que l'app connaît, sinon l'anglais.
DisplayLanguage resolveDisplayLanguage(Iterable<String> languageCodes) {
  for (final code in languageCodes) {
    final l = DisplayLanguage.fromCode(code);
    if (l != null) return l;
  }
  return DisplayLanguage.en;
}
