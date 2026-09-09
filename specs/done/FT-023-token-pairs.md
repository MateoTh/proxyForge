---
id: FT-023
title: "Jetons recto-verso — paires « A // B » dans la decklist, appariement automatique, impression un jeton par face"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-020, FT-021]
evolves: "FT-001 (parser : ligne paire), FT-003 (résolution des dos), FT-006 (ZIP : dos d'un jeton), FT-010 (exemplaire à deux images), FT-019 (export), FT-021 (appariement automatique à Forger)"
created: 2026-09-09
updated: 2026-09-09
started: 2026-09-09
completed: 2026-09-09
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-023 : Jetons recto-verso

## Contexte

Précision utilisateur du 2026-09-09 : les jetons s'impriment **recto-verso,
un jeton par face**, pour gagner de la place ; il choisit qui va au dos de
qui. Cadrage (ne pas rouvrir) : **recto-verso automatique par défaut**, **deux
faces toujours différentes** (jamais Trésor / Trésor), **appariement
automatique + retouche** (jamais deux jetons créés par la même carte ;
emblèmes, donjons et jetons déjà double face restent simple face), syntaxe
**`//`** dans la decklist, maquette en **prompt complémentaire**
(`refs/proxyforge/PROMPT-CLAUDE-DESIGN-jetons-recto-verso.md`).

Ce chantier couvre le **pipeline** (parser, résolution, exemplaires, pairage
automatique, PDF, ZIP, export, Forger). L'Aperçu (mode, pins, panneau
« Choisir le dos ») suit en FT-024 (logique) puis avec les maquettes (UI).

La mécanique d'impression existe : un exemplaire porte déjà deux images
(FT-015) ; une paire est un exemplaire dont le dos est **l'image d'un autre
jeton**. Proxxied apparie recto / verso par nom + suffixe : le dos d'une paire
prend le nom du recto avec le suffixe.

## Objectif

1. Parser : `2 Treasure (TAFR) 15 // Soldier (TMKC) 3` → une entrée à **dos**
   (`DeckEntry.back: CardRef`). Les deux moitiés portent `(SET) n°` ; sinon
   c'est un nom contenant `//` (`Wicked // Cursed`, `Fire // Ice`).
2. Résolution : les dos sont résolus comme des cartes (introuvable →
   `notFound`).
3. `mergedCopies(entries, resolved)` : exemplaires physiques `(recto, dos?,
   qté)` fusionnés, dans l'ordre ; remplace `mergedQuantities` pour le PDF, le
   ZIP et l'export.
4. `pairTokens(tokens, pinned:)` (pur) : appariement automatique + pins.
5. PDF : dos d'une paire = image et couleur de bordure du jeton de dos, planche
   recto-verso ; ZIP : `Treasure [1].png` + `Treasure [1] (back).png` (image du
   Soldat) ; export : ligne `qté A (SET) n // B (SET) n`.
6. Forger sans section : les jetons détectés sont **appariés automatiquement**
   (ce que l'Aperçu montrera par défaut).

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-023-token-pairs.md` | Source de vérité |
| 2 | Demande produit | cadrage du 2026-09-09 (soir) | Intention |
| 3 | UX / maquette | N/A (pipeline) | |
| 4 | Refs | `specs/done/FT-021-token-pipeline.md` | section autoritaire |

## Référence design canonique (si UI)

`N/A` — pipeline.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve |
|--------|--------------|--------|---------------------|--------|
| Parser | ligne | `qté A (SET) n // B (SET) n` | `DeckEntry(qty, A, set, n, back: CardRef(B, set, n))` ; casse des sets en minuscules ; `x` toléré | AC-1 |
| Parser | ligne | `1 Wicked // Cursed (TWOE) 17`, `1 Fire // Ice (APC) 128`, `1 Treasure // Soldier` | **une** carte dont le nom contient `//` (pas de `(SET) n°` avant le `//`) | AC-1 |
| `DeckEntry` | `back` | | dans `props` ; `key` = recto ; `backKey` = clé du dos | AC-1 |
| `rewriteDecklist` | ligne paire | | **inchangée** (la section est réécrite entière par l'Aperçu) | AC-1 |
| Résolution | dos | | identifiant ajouté aux uniques ; résolu sous sa propre clé ; introuvable → `NotFoundCard(B…)` et la paire s'imprime **simple face** | AC-2, AC-3 |
| `mergedCopies` | groupe | `(recto, dos)` | quantités fusionnées, ordre de première apparition ; recto non résolu → ignoré ; dos non résolu → `dos = null` | AC-3 |
| `pairTokens` | appariable | `kind == token && !dfc` | seuls les jetons stricts à une face s'apparient | AC-4 |
| `pairTokens` | faces | même jeton | **jamais** apparié avec lui-même (Trésor ×4 → 4 simple face) | AC-4 |
| `pairTokens` | créateurs | intersection non vide | pas appariés entre eux (les deux servent en même temps) ; sans autre partenaire → simple face | AC-4 |
| `pairTokens` | `pinned[front] = back` | | paire imposée d'abord, `min(qté)` exemplaires ; le reste en automatique | AC-4 |
| `pairTokens` | `pinned[front] = null` | | recto **verrouillé simple face** | AC-4 |
| `pairTokens` | ordre | | résultat trié par le rang du recto dans la liste ; recto = le jeton de rang le plus bas | AC-4 |
| PDF | paire | | `_Copy(front, back, couleur recto, couleur dos)` ; dos = image du jeton de dos ; planche recto-verso (FT-015) ; extras après les cartes | AC-5 |
| ZIP | paire | | dos nommé comme le recto avec le suffixe (convention Proxxied), source = image recto du jeton de dos | AC-6 |
| Export | paire | | `qté A (SET) n // B (SET) n` sous `// Jetons` (nature du recto) | AC-7 |
| Forger | sans section | | jetons détectés → `pairTokens` avec les créateurs par **nom** de jeton (`TokenDetector.creators`) → entrées paires / simples | AC-8 |
| Forger | avec section | | inchangé (FT-021) : les lignes, paires comprises, font foi | AC-8 |

## Critères d'acceptation

- [x] AC-1 Parser : `2 Treasure (TAFR) 15 // Soldier (TMKC) 3` → `DeckEntry(qty: 2, name: 'Treasure', setCode: 'tafr', number: '15', back: CardRef(name: 'Soldier', setCode: 'tmkc', number: '3'))`, `backKey == CardKey('tmkc-3')` ; `1 Wicked // Cursed (TWOE) 17` → `name == 'Wicked // Cursed'`, `back == null` ; `1 Treasure // Soldier` → nom `Treasure // Soldier` ; `rewriteDecklist` sur un texte contenant une ligne paire pour la clé `tafr-15` la laisse intacte.
- [x] AC-2 `ScryfallResolver` : entrée `Treasure // Soldier` → identifiants `tafr/15` **et** `tmkc/3` demandés ; `resolved` contient `tafr-15` et `tmkc-3` ; Soldier absent de la réponse → `notFound` contient `NotFoundCard(name: 'Soldier', setCode: 'tmkc', number: '3')`.
- [x] AC-3 `mergedCopies` : `[T//S ×2, T ×1, T//S ×1, Ghost//S ×1]` → `[CopySpec(tafr-15, tmkc-3, 3), CopySpec(tafr-15, null, 1)]` ; `T//Ghost ×1` (dos non résolu) → `CopySpec(tafr-15, null, 1)` fusionné avec les `T` seuls.
- [x] AC-4 `pairTokens` : `[Treasure ×3 {Innkeeper}, Soldier ×2 {Elspeth}, Food ×1 {Goose}, Emblème ×1, Ring ×1 (dfc)]` → `[T//S ×2, T//F ×1, Emblème ×1, Ring ×1]` ; `[Treasure ×4]` → `[T ×4]` ; `[Treasure {X}, Food {X}]` → deux simples ; pins `{T: F}` → `[T//F ×1, T//S ×2, …]` ; pins `{T: null}` → `[T ×3, S//F ×1, S ×1, …]` ; `[]` → `[]`.
- [x] AC-5 `PrintPlanner` (A4 duplex sans image de dos) : `T//S ×1` + `Bolt ×1` → page recto `Bolt, Treasure`, page verso : emplacement miroir de Treasure = image de Soldier avec la couleur de bordure de Soldier (`white` dans le test) ; `duplexPageCount == 2`.
- [x] AC-6 `ZipPlanner` : `T//S ×2` → `['Treasure [1].png', 'Treasure [1] (back).png', 'Treasure [2].png', 'Treasure [2] (back).png']`, dos lus dans `/c/tmkc-3.png`.
- [x] AC-7 `printedDecklist` : `Bolt ×4` + `T//S ×2` + `T ×1` → `'4 Lightning Bolt (2ED) 162\n\n// Jetons\n2 Treasure (TAFR) 15 // Soldier (TMKC) 3\n1 Treasure (TAFR) 15\n'`.
- [x] AC-8 Orchestrateur sans section : Bolt cite Treasure, Sol Ring cite Soldier → `TokenResolver` rend les deux → decklist imprimée `…\n\n// Jetons\n1 Treasure (TAFR) 15 // Soldier (TMKC) 3\n`, ZIP `Treasure.png` + `Treasure (back).png`, plan PDF `duplexPageCount == 2` (A3 bord long, sans image de dos), `ResolveCompleted(tokenCount: 2)` ; Bolt seul citant les deux → deux lignes simples (même créateur).

## Cible de convergence

- `domain/models/deck_entry.dart` : `CardRef`, `DeckEntry.back`, `backKey`.
- `domain/decklist_parser.dart` : `pairLine`.
- `domain/decklist_rewriter.dart` : garde sur `back`.
- `domain/scryfall_resolver.dart` : uniques + dos.
- `domain/deck_copies.dart` : `CopySpec`, `mergedCopies`.
- `domain/token_pairer.dart` : `PairableToken`, `TokenPairing`, `pairTokens`.
- `domain/token_detector.dart` : `creators(resolved) → Map<String, Set<CardKey>>`.
- `domain/print_planner.dart`, `zip_planner.dart`, `decklist_export.dart`, `forge_orchestrator.dart`.

## Précédents réutilisés

| Mécanisme | Précédent | Réutilisé |
|-----------|-----------|-----------|
| Exemplaire à deux images, planche recto-verso | `print_planner.dart:_Copy/_duplex` | étendu (couleur du dos) |
| Suffixe du dos | `zip_naming.dart` | tel quel |
| Fusion des quantités | `deck_quantities.dart` | généralisée (`mergedCopies`) |

## Scénarios BDD de cadrage

```gherkin
Feature: Jetons recto-verso

  Scenario: AC-8 - Forger apparie les jetons de cartes différentes
    Given une decklist sans section dont Bolt crée un Trésor et Sol Ring un Soldat
    When je forge
    Then la decklist imprimée contient « 1 Treasure (TAFR) 15 // Soldier (TMKC) 3 »
    And le ZIP contient « Treasure.png » et « Treasure (back).png »

  Scenario: AC-4 - Deux jetons de la même carte ne partagent pas une carte
    Given un Trésor et une Nourriture créés par la même carte
    When j'apparie automatiquement
    Then chacun reste en simple face
```

## Tests requis

| Fichier lib | Test | Cas minimum |
|-------------|------|-------------|
| parser, rewriter, deck_entry | `decklist_parser_test`, `decklist_rewriter_test` | AC-1 |
| resolver | `scryfall_resolver_test` | AC-2 |
| `deck_copies.dart` | `deck_copies_test` | AC-3 |
| `token_pairer.dart` | `token_pairer_test` | AC-4 |
| planner, zip, export | tests existants | AC-5, 6, 7 |
| orchestrateur, detector | `forge_orchestrator_test`, `token_detector_test` | AC-8 |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| | | | |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| L'Aperçu écrit encore des lignes simples (défait l'appariement dès la première action) | Forger direct apparie | FT-024 | |
| Créateurs par **nom** de jeton (deux Soldats homonymes partagent leurs créateurs) | heuristique | — | |

## Validation finale / preuves

- [x] `dart format .`
- [x] `flutter analyze`
- [x] `flutter test`
- [x] Design canonique `N/A`
- [x] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-09 | GO | aucun — 8/8 ACs, 322 tests verts (+20), analyze clean, build macOS vert, sonde réseau réelle | `a8016e6` |

### Preuves collées

```
$ dart format lib test
Formatted 143 files (1 changed) in 0.31 seconds.
$ flutter analyze
No issues found! (ran in 3.7s)
$ flutter test --timeout 30s
00:06 +322: All tests passed!
$ flutter build macos --debug
✓ Built build/macos/Build/Products/Debug/proxyforge.app
$ dart run tool/pairs_probe.dart   # sonde jetable, non versionnée — deck-test.txt
32 jetons → 17 cartes (15 recto-verso, 2 simple face)
  1 Copy (TOTJ) 1 // Vampire Rogue (TOTJ) 8
  1 Goat (TELD) 1 // Inkling (TSOC) 22
  1 Soldier (TMKC) 3 // Human Soldier (TIKO) 5
  …
  1 Elspeth, Sun's Champion Emblem (TCMM) 80   [emblem]
  1 Wicked // Cursed (TWOE) 17 // Warrior (TPIP) 5
  …
  1 Food (TPIP) 14 // Spirit (TNEO) 2
  1 Rat Rogue (TNEO) 5
```

Faits relevés : sur `deck-test.txt`, 32 jetons tiennent sur **17 cartes**
au lieu de 32 ; l'emblème reste seul, le dernier jeton impair aussi.
`Wicked // Cursed` est un jeton **flip** (`layout: flip`, une seule image) :
il s'apparie légitimement, et la ligne `1 Wicked // Cursed (TWOE) 17 //
Warrior (TPIP) 5` se relit correctement (le `//` du nom n'est pas suivi de
`(SET) n°`).

## Hors scope

Aperçu (FT-024) ; dos par exemplaire ; glisser-déposer ; image de dos
générique pour les jetons seuls (ils suivent le réglage existant).
