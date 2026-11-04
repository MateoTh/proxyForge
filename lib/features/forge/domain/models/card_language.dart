/// Langues d'impression Scryfall retenues (FT-079) : code (suffixe de
/// decklist `[fr]`), nom (réglage), adjectif (« impression française »),
/// tournure (« en français »).
enum CardLanguage {
  en('en', 'Anglais', 'anglaise', 'en anglais'),
  fr('fr', 'Français', 'française', 'en français'),
  de('de', 'Allemand', 'allemande', 'en allemand'),
  it('it', 'Italien', 'italienne', 'en italien'),
  es('es', 'Espagnol', 'espagnole', 'en espagnol'),
  pt('pt', 'Portugais', 'portugaise', 'en portugais'),
  ja('ja', 'Japonais', 'japonaise', 'en japonais'),
  ko('ko', 'Coréen', 'coréenne', 'en coréen'),
  ru('ru', 'Russe', 'russe', 'en russe'),
  zhs(
    'zhs',
    'Chinois simplifié',
    'en chinois simplifié',
    'en chinois simplifié',
  ),
  zht(
    'zht',
    'Chinois traditionnel',
    'en chinois traditionnel',
    'en chinois traditionnel',
  );

  const CardLanguage(this.code, this.label, this.adjective, this.inLabel);

  final String code;
  final String label;
  final String adjective;
  final String inLabel;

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
