import 'package:equatable/equatable.dart';

import 'models/card_language.dart';
import 'models/printing.dart';

/// Une langue dans laquelle une impression existe (FT-080), et si son image
/// Scryfall est en basse définition.
class PrintLanguage extends Equatable {
  const PrintLanguage(this.language, {required this.lowRes});

  final CardLanguage language;
  final bool lowRes;

  @override
  List<Object?> get props => [language, lowRes];
}

/// Langues d'une impression, depuis la recherche `lang:any` : l'anglais
/// d'abord, puis l'ordre de [CardLanguage] ; une langue une fois (la
/// première vue) ; les langues hors [CardLanguage] (`ph`, `la`…) ignorées.
List<PrintLanguage> printLanguagesOf(Iterable<Printing> printings) {
  final seen = <CardLanguage, PrintLanguage>{};
  for (final p in printings) {
    final l = CardLanguage.fromCode(p.lang);
    if (l == null) continue;
    seen.putIfAbsent(l, () => PrintLanguage(l, lowRes: p.lowRes));
  }
  return [for (final l in CardLanguage.values) ?seen[l]];
}
