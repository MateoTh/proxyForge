/// FT-130 AC-6 / AC-7 : repérage des textes français dans une source Dart.
///
/// Une chaîne compte comme française si elle a une lettre accentuée du
/// français, des guillemets « », un mot-outil français entre deux espaces
/// ou un mot courant de l'interface française. Le repérage est un filet,
/// pas une preuve : les tests d'écran comparent aussi le rendu anglais au
/// rendu français (AC-9 à AC-12). Les commentaires (`//`, `///`) sont ignorés.
library;

final RegExp _literal = RegExp(
  r"""(?:r?'((?:[^'\\\n]|\\.)*)'|r?"((?:[^"\\\n]|\\.)*)")""",
);
final RegExp _accent = RegExp('[àâçéèêëîïôûùüÿœæÀÂÇÉÈÊËÎÏÔÛÙÜŸŒÆ«»]');
final RegExp _frenchWord = RegExp(
  r'(^|\s)(le|la|les|des|du|une|et|pour|avec|sans|dans|sur|vos|votre|'
  r'aucun|aucune|est|sont|pas|ou)\s',
  caseSensitive: false,
);

/// Mots de l'interface française sans accent ni mot-outil (mot entier,
/// casse comprise) : « Rendu », « Papier », « Forger »…
final RegExp _frenchVocabulary = RegExp(
  r'\b(Rendu|Papier|Licences|Forger|Modifier|Ouvrir|Fermer|Annuler|Copier|'
  r'Coller|Choisir|Dossier|Fichiers?|Cartes?|cartes?|Jetons?|jetons?|Vider|'
  r'Planche|planche|Recto|Verso|Officiel|Neutre|Droits|Arrondis|Retour|'
  r'Suivant|Valider|Enregistrer|Importer|Exporter|Langue|Couleur|Moteur|'
  r'Nouvelle|Nouveau|Aucun|impressions?|'
  r'Remplacer|Garder|Supprimer|Continuer|Traits|Bord|'
  r'Classique|Anglais|Japonais|Allemand|Italien|Espagnol|Chinois|'
  r'Portugais|Russe|Coréen|exemplaires?|Exemplaires?|Rechercher|Recherche|'
  r'Imprimer|imprimer|Partager|Lancer|Essayer|Tout|tout|tous|'
  r'Toutes|toutes)\b',
);

/// Noms propres et noms de langue écrits dans leur langue : permis partout.
const List<String> englishAllowed = ['Français', 'Pokémon', 'Mateo', 'Matéo'];

/// [s] a l'air français (accent, « », mot-outil ou mot de l'interface).
bool looksFrench(String s) =>
    _accent.hasMatch(s) ||
    _frenchWord.hasMatch(s) ||
    _frenchVocabulary.hasMatch(s);

/// [s] a l'air français une fois retirés les noms permis partout
/// ([englishAllowed]) : pour un texte affiché, pas pour une source.
bool showsFrench(String s) =>
    looksFrench(englishAllowed.fold(s, (t, w) => t.replaceAll(w, '')));

/// Les chaînes françaises de [source], dans l'ordre.
List<String> frenchLiterals(String source) {
  final out = <String>[];
  for (final line in source.split('\n')) {
    final code = _stripComment(line);
    for (final m in _literal.allMatches(code)) {
      final s = m.group(1) ?? m.group(2) ?? '';
      if (looksFrench(s)) out.add(s);
    }
  }
  return out;
}

/// La ligne sans son commentaire de fin (hors chaînes).
String _stripComment(String line) {
  final t = line.trimLeft();
  if (t.startsWith('//')) return '';
  var quote = '';
  for (var i = 0; i < line.length - 1; i++) {
    final c = line[i];
    if (quote.isEmpty) {
      if (c == "'" || c == '"') {
        quote = c;
      } else if (c == '/' && line[i + 1] == '/') {
        return line.substring(0, i);
      }
    } else if (c == r'\') {
      i++;
    } else if (c == quote) {
      quote = '';
    }
  }
  return line;
}
