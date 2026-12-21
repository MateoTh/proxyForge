---
id: FT-133
title: "Decklist : les séparateurs Unicode U+2028 / U+2029 sont des fins de ligne"
status: approved
priority: medium
assigned_to: "Matéo"
assigned_agent: "claude"
depends_on: [EN-006, FT-112, FT-116, FT-118, FT-119]
evolves: "FT-001 (lecture de la decklist), FT-005 / FT-022 (réécriture)"
created: 2026-12-21
updated: 2026-12-21
started: 2026-12-21
completed:
sdd_pipeline: proxyforge-sdd
phase: P2
---

# FT-133 : Séparateurs de ligne Unicode dans la decklist

> Sujet à part sur décision de Matéo (bug repéré le 2026-12-10). Branche
> `claude/decklist-unicode-32da94` (worktree, depuis `main` 46a86e3).
> Chantier court, domaine pur, aucun écran : spec → tests rouges → code →
> QA → démonstration à Matéo. Pas de fusion, de push, de tag ni de mise en
> ligne sans son mot.

## Contexte

Une decklist copiée depuis certains sites ou depuis Notes contient
U+2028 (LINE SEPARATOR) ou U+2029 (PARAGRAPH SEPARATOR) entre deux cartes :
invisibles, affichés comme un retour à la ligne. `LineSplitter` de Dart ne
coupe que sur `\n`, `\r` et `\r\n` : deux cartes restent sur une même ligne,
qui n'est pas reconnue (ou dont la seconde carte est perdue).

Constat sur `main` 46a86e3 :

- Lecture par `const LineSplitter().convert(text)` dans les cinq
  analyseurs : `DecklistParser` (Magic), `PokemonDecklistParser`,
  `LorcanaDecklistParser`, `YugiohDeckParser` (`normalize`, `parse`,
  `signatureCount`), `RiftboundDecklistParser` (`parse`,
  `signatureCount`).
- Réécriture par `RegExp(r'([^\r\n]*)(\r\n|\r|\n|$)')`, écrite quatre fois :
  trois dans `decklist_rewriter.dart`, une dans `token_section.dart`.
- Le script de référence lit par `str.splitlines()`, qui coupe sur U+2028
  et U+2029 : le comportement actuel est un **écart** avec la référence,
  corrigé ici.
- Un premier correctif, Magic seul, existe non commité dans le checkout
  principal (`ft/build-windows`). Il sert de référence de lecture ; il
  n'est ni modifié ni repris tel quel.

## Objectif

Les cinq jeux lisent U+2028 et U+2029 comme des fins de ligne, par **un
seul** découpage partagé avec la réécriture, qui conserve les fins de
ligne d'origine.

## Variantes de domaine

| Fin de ligne | Décision |
|--------------|----------|
| `\n`, `\r`, `\r\n` | Inchangé |
| U+2028, U+2029 | **Fins de ligne**, à la lecture comme à la réécriture |
| `\v`, `\f`, U+001C à U+001E, U+0085 (aussi coupés par `splitlines()`) | **Exclus** : jamais observés dans une decklist collée ; écart avec la référence gardé et consigné ici |

## Critères d'acceptation

- **AC-1** — Dans chacun des cinq jeux, une decklist dont deux cartes sont
  séparées par U+2028 donne les mêmes cartes que la même decklist avec
  `\n`, sans ligne non reconnue.
- **AC-2** — Même chose avec U+2029.
- **AC-3** — Les numéros de ligne des lignes non reconnues comptent ces
  séparateurs comme des fins de ligne.
- **AC-4** — La réécriture (`rewriteDecklist`, `rewriteCardLines`,
  `rewriteDesignName`, `writeTokenSection`) voit les mêmes lignes que la
  lecture et rend les séparateurs d'origine, caractère pour caractère.
- **AC-5** — La reconnaissance du jeu (`signatureCount` de Yu-Gi-Oh! et de
  Riftbound) et la conversion Yu-Gi-Oh! (`normalize`) coupent de la même
  façon.
- **AC-6** — Aucun changement pour une decklist sans ces caractères : la
  suite existante reste verte sans être modifiée.

## Spécification technique

- Nouveau fichier `lib/features/forge/domain/decklist_lines.dart` (Dart
  pur) :
  - `decklistLineWithEnding` : `RegExp(r'([^\r\n\u2028\u2029]*)(\r\n|\r|\n|\u2028|\u2029|$)')`,
    une ligne (groupe 1) et sa fin (groupe 2) ;
  - `decklistRows(text)` : les couples (ligne, fin), sans le couple vide
    final ;
  - `decklistLines(text)` : les lignes sans leur fin, même résultat que
    `LineSplitter` pour `\n`, `\r`, `\r\n`.
- Les huit `LineSplitter` des analyseurs passent à `decklistLines`, les
  quatre expressions de la réécriture à `decklistRows` /
  `decklistLineWithEnding`.
- `process_upscale_runner.dart` (sortie d'un processus) n'est pas touché.
- Yu-Gi-Oh! : `normalize` réécrit déjà en `\n` un `.ydk` ou un lien
  `ydke://` ; inchangé. Une liste qu'il ne convertit pas est rendue telle
  quelle, séparateurs compris.

## Précédents réutilisés

| Mécanisme | Précédent | Réutilisé |
|-----------|-----------|-----------|
| Ligne + fin par expression régulière | `decklist_rewriter.dart`, `token_section.dart` | Étendu, mis en commun |
| `lineWithEnding` / `linesOf` | Correctif non commité du checkout principal | Idée reprise, placée hors de `DecklistParser` pour les cinq jeux |

## Scénarios BDD de cadrage

```gherkin
Feature: Fins de ligne d'une decklist

  Scenario Outline: AC-1 / AC-2 - Un séparateur Unicode sépare deux cartes
    Given une decklist <jeu> dont deux cartes sont séparées par <séparateur>
    When je la lis
    Then je lis les mêmes cartes qu'avec un retour à la ligne
    And aucune ligne n'est « non reconnue »

    Examples:
      | jeu        | séparateur |
      | Magic      | U+2028     |
      | Magic      | U+2029     |
      | Pokémon    | U+2028     |
      | Pokémon    | U+2029     |
      | Lorcana    | U+2028     |
      | Lorcana    | U+2029     |
      | Yu-Gi-Oh!  | U+2028     |
      | Yu-Gi-Oh!  | U+2029     |
      | Riftbound  | U+2028     |
      | Riftbound  | U+2029     |

  Scenario: AC-3 - Le numéro de ligne compte les séparateurs
    Given « 1 Sol Ring » U+2028 « Sideboard » U+2029 « 1 Island »
    When je la lis comme une decklist Magic
    Then la ligne 2 « Sideboard » est non reconnue

  Scenario: AC-4 - La réécriture garde le séparateur d'origine
    Given « 32 Mountain (DMU) 280 » U+2028 « 1 Giada, Font of Hope » U+2029 « 1 Sol Ring »
    When je choisis l'impression SNC 15 de Giada
    Then seule la ligne de Giada change
    And U+2028 et U+2029 sont rendus à leur place

  Scenario: AC-5 - Le jeu est reconnu malgré les séparateurs
    Given un .ydk dont les lignes sont séparées par U+2028
    When je cherche le jeu de la decklist
    Then Yu-Gi-Oh! compte autant de lignes signées qu'avec des retours à la ligne
```

## Tests requis

| Fichier lib impacté | Fichier de test | Cas minimum |
|---------------------|-----------------|-------------|
| `domain/decklist_lines.dart` | `test/features/forge/domain/decklist_lines_test.dart` | Égalité avec `LineSplitter` sur `\n`, `\r`, `\r\n` ; U+2028 / U+2029 ; fins rendues |
| `domain/decklist_parser.dart` | `decklist_parser_test.dart` | AC-1, AC-2, AC-3 |
| `data/pokemon/…parser.dart` | `pokemon_decklist_parser_test.dart` | AC-1, AC-2 |
| `data/lorcana/…parser.dart` | `lorcana_decklist_parser_test.dart` | AC-1, AC-2 |
| `data/yugioh/yugioh_deck_parser.dart` | `yugioh_deck_parser_test.dart` | AC-1, AC-2, AC-5 |
| `data/riftbound/…parser.dart` | `riftbound_decklist_parser_test.dart` | AC-1, AC-2, AC-5 |
| `domain/decklist_rewriter.dart` | `decklist_rewriter_test.dart` | AC-4 (trois fonctions) |
| `domain/token_section.dart` | `token_section_test.dart` | AC-4 |

## Journal de pivot

_(vide)_

## Validation finale / preuves

_(à remplir en P6)_

## Hors scope

- Les autres caractères coupés par `splitlines()` (voir Variantes).
- L'affichage de ces caractères dans le champ de saisie.
- Le correctif non commité du checkout principal : à jeter par Matéo une
  fois celui-ci fusionné.
