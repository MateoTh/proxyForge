import 'package:equatable/equatable.dart';

import 'models/card_language.dart';
import 'models/deck_entry.dart';
import 'models/resolved_card.dart';

/// Une ligne voulue dans une langue dont l'impression n'existe pas (FT-079) :
/// elle reste en anglais.
class LanguageFallback extends Equatable {
  const LanguageFallback({
    required this.name,
    required this.code,
    required this.language,
    required this.printKey,
  });

  final String name;

  /// Impression de la ligne (`PMID 122p`).
  final String code;
  final CardLanguage language;
  final CardKey printKey;

  @override
  List<Object?> get props => [name, code, language, printKey];
}

class LanguageBinding extends Equatable {
  const LanguageBinding({
    required this.entries,
    required this.resolved,
    required this.fallbacks,
  });

  /// Les lignes, celles imprimées hors anglais re-clées `<impression>~<code>`.
  final List<DeckEntry> entries;

  /// Les cartes résolues, plus les impressions localisées.
  final Map<CardKey, ResolvedCard> resolved;
  final List<LanguageFallback> fallbacks;

  @override
  List<Object?> get props => [entries, resolved, fallbacks];
}

/// Langue voulue d'une ligne : son suffixe, sinon la préférence ; toujours
/// l'anglais pour un jeton (section Jetons) ou le dos d'une paire.
CardLanguage effectiveLanguage(DeckEntry e, CardLanguage preferred) {
  if (e.section != DeckSection.main || e.back != null) return CardLanguage.en;
  return e.lang ?? preferred;
}

/// Impressions × langues à demander à Scryfall, une fois chacune.
Set<(CardKey, CardLanguage)> wantedLocalizations(
  List<DeckEntry> entries,
  Map<CardKey, ResolvedCard> resolved, {
  required CardLanguage preferred,
}) => {
  for (final e in entries)
    if (effectiveLanguage(e, preferred) case final l
        when l != CardLanguage.en && resolved.containsKey(e.printKey))
      (e.printKey, l),
};

/// Lie chaque ligne à son impression dans sa langue voulue (FT-079), pur :
/// [localized] donne, par impression × langue, la carte localisée ou `null`
/// (404 → repli anglais signalé). Lignes anglaises, jetons, introuvables :
/// inchangés.
LanguageBinding bindLanguages(
  List<DeckEntry> entries,
  Map<CardKey, ResolvedCard> resolved, {
  required Map<(CardKey, CardLanguage), ResolvedCard?> localized,
  required CardLanguage preferred,
}) {
  final out = <DeckEntry>[];
  final cards = Map.of(resolved);
  final fallbacks = <LanguageFallback>[];
  for (final e in entries) {
    final lang = effectiveLanguage(e, preferred);
    final english = resolved[e.printKey];
    if (lang == CardLanguage.en || english == null) {
      out.add(e);
      continue;
    }
    final card = localized[(e.printKey, lang)];
    if (card == null) {
      final f = LanguageFallback(
        name: english.name,
        code:
            '${(english.set ?? e.setCode ?? '').toUpperCase()} '
                    '${english.number ?? e.number ?? ''}'
                .trim(),
        language: lang,
        printKey: e.printKey,
      );
      if (!fallbacks.contains(f)) fallbacks.add(f);
      out.add(e);
      continue;
    }
    final bound = DeckEntry(
      qty: e.qty,
      name: e.name,
      setCode: e.setCode,
      number: e.number,
      section: e.section,
      back: e.back,
      design: e.design,
      designId: e.designId,
      lang: e.lang,
      resolvedLang: lang,
      sides: e.sides,
      mpc: e.mpc,
      mpcBack: e.mpcBack,
    );
    out.add(bound);
    cards.putIfAbsent(bound.key, () => card);
  }
  return LanguageBinding(entries: out, resolved: cards, fallbacks: fallbacks);
}
