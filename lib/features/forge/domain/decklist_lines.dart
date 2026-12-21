/// Le découpage en lignes d'une decklist, partagé par les analyseurs des
/// cinq jeux et par la réécriture, pour que tous voient les mêmes lignes
/// (FT-133).
library;

/// Une ligne et sa fin (groupes 1 et 2). Les fins sont `\r\n`, `\r`, `\n`
/// et les séparateurs Unicode U+2028 / U+2029 qu'un copier-coller depuis une
/// page web ou Notes glisse entre deux cartes : invisibles, affichés comme
/// un retour à la ligne, et coupés par `str.splitlines()` dans le script de
/// référence — mais pas par `LineSplitter`.
final RegExp decklistLineWithEnding = RegExp(
  r'([^\r\n\u2028\u2029]*)(\r\n|\r|\n|\u2028|\u2029|$)',
);

/// Les couples (ligne, fin) de [text], dans l'ordre : les recoller redonne
/// [text] caractère pour caractère. La dernière ligne a une fin vide si le
/// texte ne se termine pas par une fin de ligne.
List<(String, String)> decklistRows(String text) => [
  for (final m in decklistLineWithEnding.allMatches(text))
    if (m.group(1)!.isNotEmpty || m.group(2)!.isNotEmpty)
      (m.group(1)!, m.group(2)!),
];

/// Les lignes de [text], sans leur fin : comme `LineSplitter`, plus
/// U+2028 et U+2029.
List<String> decklistLines(String text) => [
  for (final (line, _) in decklistRows(text)) line,
];
