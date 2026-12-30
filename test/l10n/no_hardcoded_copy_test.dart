import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'copy_scan.dart';

/// FT-130 AC-7 : aucun texte d'interface français hors de `lib/l10n/`.
///
/// [pending] : fichiers encore à traduire. La liste s'est vidée lot après
/// lot (L1 à L4) ; elle est vide depuis L4. [exceptions] : fichiers dont
/// le français n'est pas un texte d'interface (expressions régulières des
/// analyseurs, table de translittération, `// Jetons`), justifiés un par
/// un. [technical] : textes exacts tolérés ailleurs (en-tête envoyé aux
/// sources, nom de fichier, messages techniques jamais affichés) ; toute
/// autre chaîne française de ces fichiers reste repérée.
const Set<String> pending = {};

const Map<String, String> exceptions = {
  // Table de translittération du ticket thermique (lettres accentuées →
  // ASCII de la police de l'imprimante) : des caractères, pas du texte.
  'lib/features/token_print/domain/ticket_text.dart':
      'transliteration table of the thermal ticket',
  // Expressions régulières des analyseurs : les decklists françaises
  // (« Jetons », « réserve », « Pokémon ») se lisent dans les deux langues.
  'lib/features/forge/domain/decklist_parser.dart': 'decklist parser regexes',
  'lib/features/forge/data/pokemon/pokemon_decklist_parser.dart':
      'decklist parser regexes',
  // FT-139 (Q1) : le suffixe `[côtés: …]` d'une ligne s'écrit toujours en
  // français, comme `[perso: …]` ; il se lit dans les deux langues.
  'lib/features/forge/domain/sides_notation.dart':
      'the [côtés: …] decklist suffix (FT-139)',
  'lib/features/forge/domain/name_prefix.dart':
      'accented letters folded to compare card names (FT-140)',
  // AC-15 : la decklist copiée écrit toujours « // Jetons ».
  'lib/features/forge/domain/decklist_export.dart':
      'the // Jetons section header (AC-15)',
};

const Map<String, String> technical = {
  // AC-15 : les requêtes aux sources sont les mêmes dans les deux langues.
  'proxyforge/0.1 (usage perso, impression proxy)':
      'User-Agent sent to Scryfall',
  // Noms de fichiers (Hors scope).
  'proxyforge-planche-couleur.pdf': 'file name',
  // Détails d'un rejet de source : jamais affichés (la carte d'erreur dit
  // « source injoignable »).
  'réponse illisible': 'SourceRejected details, never shown',
  // Raison d'un échec du moteur : jamais affichée (« Upscale ignoré »).
  'chemin trop long pour Windows (> \$maxWindowsPath caractères) : ':
      'UpscaleFailed message, never shown',
  // Erreurs de programmation (StateError, UnsupportedError, ArgumentError,
  // assert) : ne doivent jamais arriver.
  'objet \$i réservé mais non écrit': 'StateError',
  'L’upscale n’est pas disponible sur mobile.': 'UnsupportedError',
  'L’upscale n’est pas disponible sur le web.': 'UnsupportedError',
  r'IndexedDB annulée : ${tx.error}': 'StateError',
  'vignette non encodée': 'StateError',
  'Conflits non résolus': 'StateError',
  r'Aucune carte ne tient sur ${paper.label}': 'ArgumentError',
  'aucune decklist': 'StateError',
  'ForgeText.ui : 400 ou 700 seulement (FT-091), pas \$weight': 'assert',
  'fichier local sur le web : \$path': 'UnsupportedError',
  // Raison d'un aperçu de rendu impossible : jamais affichée (l'onglet
  // Rendu dit « renderFailed »).
  'aucune carte': 'RenderSampleFailed reason, never shown',
};

List<File> _sources() =>
    Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .where((f) => !f.path.startsWith('lib/l10n/'))
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));

List<String> _french(File f) =>
    frenchLiterals(f.readAsStringSync())
        .where((s) => !englishAllowed.any(s.contains))
        .where((s) => !technical.containsKey(s))
        .toList();

void main() {
  test('FT-130 AC-7 no French UI text outside lib/l10n/', () {
    final offenders = <String, List<String>>{};
    for (final f in _sources()) {
      if (pending.contains(f.path) || exceptions.containsKey(f.path)) {
        continue;
      }
      final french = _french(f);
      if (french.isNotEmpty) offenders[f.path] = french;
    }
    expect(offenders, isEmpty);
  });

  test('FT-130 AC-7 the pending list only holds files still in French', () {
    final translated = [
      for (final path in pending)
        if (!File(path).existsSync() || _french(File(path)).isEmpty) path,
    ];
    expect(translated, isEmpty, reason: 'remove them from pending');
  });

  test('FT-130 AC-7 (L4) nothing left to translate', () {
    expect(pending, isEmpty);
  });

  test('FT-130 AC-7 every tolerated text still exists', () {
    final all = {
      for (final f in _sources()) ...frenchLiterals(f.readAsStringSync()),
    };
    expect(technical.keys.where((t) => !all.contains(t)), isEmpty);
  });

  test('FT-130 AC-7 lib/l10n/ exists', () {
    expect(File('lib/l10n/app_strings_fr.dart').existsSync(), isTrue);
    expect(File('lib/l10n/app_strings_en.dart').existsSync(), isTrue);
  });
}
