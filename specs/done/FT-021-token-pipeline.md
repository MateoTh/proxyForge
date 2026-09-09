---
id: FT-021
title: "Jetons dans le pipeline — section « // Jetons » de la decklist, détection automatique à Forger, impression après les cartes, export"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-020, FT-007, FT-010, FT-019]
evolves: "FT-001 (parser : sections), FT-007 (orchestrateur : étape 2), FT-010 (ordre des exemplaires), FT-019 (export)"
created: 2026-09-09
updated: 2026-09-09
started: 2026-09-09
completed: 2026-09-09
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-021 : Jetons dans le pipeline

## Contexte

Suite de FT-020 (détection et résolution pures). Il faut maintenant que
**Forger** imprime les jetons, que l'utilisateur passe ou non par l'Aperçu, et
que la decklist reste l'unique source de vérité — comme le choix d'impression
(FT-009) réécrit la ligne, le choix des jetons s'écrit **dans la decklist**.

Décisions (cadrage du 2026-09-09, complétées ici) :

- La decklist peut contenir une **section `// Jetons`** (ou `// Tokens`,
  casse libre) : les lignes qui suivent sont des jetons, au même format
  (`1 Treasure (TAFR) 15`, ou `1 Treasure` par nom). C'est aussi la syntaxe de
  l'ajout manuel.
- **Section présente → autoritaire** : on imprime exactement ce qu'elle
  liste (même vide : aucun jeton). **Section absente → détection
  automatique**, un exemplaire par jeton distinct (cadrage), ajouté après les
  cartes. L'Aperçu (FT-022) écrira la section dès que l'utilisateur touche à
  un jeton ; sans geste, ce qu'il voit (tout coché ×1) est ce que Forger fait.
- Les jetons s'impriment **après les cartes** (PDF et ordre des exemplaires),
  les jetons double face (The Ring) rejoignent le groupe recto-verso de
  FT-015 après les cartes double face.
- `<base>.decklist.txt` (FT-019) reçoit une section `// Jetons` :
  ré-importable telle quelle, elle devient autoritaire.
- Un échec Scryfall pendant la résolution des jetons échoue le run comme la
  résolution des cartes (même service, même carte d'erreur).
- Pas de réglage « sans jetons » : décocher à l'Aperçu (ou une section
  `// Jetons` vide) suffit.

Écart au script : `proxyforge.py` n'a ni sections ni jetons (extension).

## Objectif

1. `DecklistParser` : en-tête `// Jetons` → `DeckEntry.section = tokens`,
   `DecklistParseResult.hasTokenSection`.
2. `ForgeOrchestrator` : sans section, détecte (`TokenDetector`) et résout
   (`TokenResolver`) les jetons, les ajoute (qté 1) aux entrées et cartes
   résolues, annonce `ResolveCompleted.tokenCount`.
3. `PrintPlanner` : exemplaires des cartes (`kind == card`) avant les extras.
4. `printedDecklist` : section `// Jetons` pour les extras.
5. Câblage : `ScryfallTokenResolver` dans `composition_root`.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-021-token-pipeline.md` | Source de vérité |
| 2 | Demande produit | cadrage du 2026-09-09 | Intention |
| 3 | UX / maquette | N/A (pipeline) | |
| 4 | Refs | `specs/done/FT-020-token-detection.md` | Faits Scryfall |

## Référence design canonique (si UI)

`N/A` — aucune UI (le détail de l'étape 2 n'affiche pas encore les jetons :
dette pour FT-022).

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve |
|--------|--------------|--------|---------------------|--------|
| Parser | ligne `//` | `// Jetons`, `//jetons`, `// Tokens`, `// JETONS :` | ouvre la section : entrées suivantes `section: tokens`, `hasTokenSection = true` | AC-1 |
| Parser | ligne `//` | autre (`// Sideboard`) | ferme la section (retour à `main`), reste un commentaire | AC-1 |
| Parser | ligne `#` | | commentaire, sans effet sur la section | AC-1 |
| Parser | en-tête | absent | `hasTokenSection = false`, tout `main` | AC-1 |
| `DeckEntry` | `section` | | dans `props` ; **pas** dans `key` (une même carte a la même clé quelle que soit la section) | AC-1 |
| Orchestrateur | `hasTokenSection` | `false` | détection + résolution ; entrées `DeckEntry(qty: 1, name, setCode, number, section: tokens)` ajoutées **après** les entrées ; `resolved[key] = jeton` ; `ResolveCompleted(tokenCount: n)` | AC-2 |
| Orchestrateur | `hasTokenSection` | `true` | aucun appel au `TokenResolver` ; les lignes de la section passent par le `CardResolver` comme les autres ; `tokenCount = 0` | AC-2 |
| Orchestrateur | parties détectées | `[]` | aucun appel au `TokenResolver` | AC-2 |
| Orchestrateur | `excludeOracleIds` | | `oracle_id` de toutes les cartes résolues | AC-2 |
| Orchestrateur | `ScryfallError` (jetons) | | `Failed(ScryfallUnreachable)`, même mapping que la résolution | AC-2 |
| Orchestrateur | annulation pendant les jetons | | run arrêté sans événement | AC-2 |
| `PrintPlanner` | `kind` | `card` puis `isExtra` | partition stable des exemplaires ; le regroupement DFC de FT-015 s'applique ensuite | AC-3 |
| `printedDecklist` | extras | aucun | texte FT-019 inchangé | AC-4 |
| `printedDecklist` | extras | ≥ 1 | lignes des cartes, ligne vide, `// Jetons`, lignes des extras ; sans carte : `// Jetons` en tête | AC-4 |
| `printedDecklist` | partition | | par `kind` de la carte résolue, pas par section d'entrée (une vraie carte écrite sous `// Jetons` est une carte) | AC-4 |

## Critères d'acceptation

- [x] AC-1 Parser : `1 Sol Ring (C21) 263\n// Jetons\n1 Treasure (TAFR) 15\n2 Soldier\n// Sideboard\n1 Bolt` → sections `main, tokens, tokens, main`, `hasTokenSection`, `unrecognized` vide ; `//jetons`, `// TOKENS :` acceptés ; `# jetons` n'ouvre rien ; la decklist de référence → `hasTokenSection == false` et tout `main` ; `DeckEntry(section: tokens).key == DeckEntry(...).key`.
- [x] AC-2 Orchestrateur : Bolt résolu avec la partie Treasure, `FakeTokenResolver` rendant Treasure `tafr-15` → `TokenResolver.resolve([Treasure], excludeOracleIds: {oracle de Bolt})` appelé une fois ; `ResolveCompleted(notFound: [], tokenCount: 1)` ; téléchargement de 2 faces ; ZIP `Lightning Bolt [1..4].png` + `Treasure.png` ; `<base>.decklist.txt` = `4 Lightning Bolt (2ED) 162\n\n// Jetons\n1 Treasure (TAFR) 15\n` ; plan PDF de 5 exemplaires, Treasure en dernier. Texte avec `// Jetons` (vide ou `1 Treasure (TAFR) 15`) → `TokenResolver` jamais appelé, `tokenCount 0`. Bolt sans parties → jamais appelé. `ScryfallNetworkError` du `TokenResolver` → `Failed(ScryfallUnreachable(3, 30))`, aucun téléchargement.
- [x] AC-3 `PrintPlanner` : entrées `[Treasure (token), Bolt ×2]` → emplacements `Bolt, Bolt, Treasure` ; en recto-verso sans image de dos, `[The Ring (emblem, 2 faces), Delver (2 faces), Bolt, Treasure]` → `Delver, The Ring, Bolt, Treasure`.
- [x] AC-4 `printedDecklist` : Bolt + Treasure (kind token) → `4 Lightning Bolt (2ED) 162\n\n// Jetons\n1 Treasure (TAFR) 15\n` ; Treasure seul → `// Jetons\n1 Treasure (TAFR) 15\n` ; sans extra → inchangé.
- [x] AC-5 Câblage : `composition_root` construit `ScryfallTokenResolver` sur le gateway partagé ; `flutter build macos` vert.

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| 1 | domain | `models/deck_entry.dart` | `DeckSection`, `section` |
| 1 | domain | `models/decklist_parse_result.dart` | `hasTokenSection` |
| 1 | domain | `decklist_parser.dart` | en-tête de section |
| 2 | domain | `pipeline/forge_event.dart` | `ResolveCompleted.tokenCount` |
| 2 | domain | `forge_orchestrator.dart` | `tokenResolver`, `detector`, étape 2 bis |
| 3 | domain | `print_planner.dart` | partition par `kind` |
| 4 | domain | `decklist_export.dart` | section `// Jetons` |
| 5 | app | `lib/app/composition_root.dart` | `ScryfallTokenResolver` |
| 2 | test | `test/support/orchestrator_fakes.dart` | `FakeTokenResolver` |

## Précédents réutilisés

| Mécanisme | Précédent | Réutilisé |
|-----------|-----------|-----------|
| Lignes `//` ignorées | `decklist_parser.dart` | étendu (en-tête reconnu) |
| Mapping `ScryfallError` → `Failed` | `forge_orchestrator.dart:_mapError` | tel quel |
| Regroupement DFC en tête | `print_planner.dart:_duplex` | inchangé, appliqué après la partition |
| Fusion des quantités | `deck_quantities.dart` | tel quel |

## Scénarios BDD de cadrage

```gherkin
Feature: Jetons à Forger

  Scenario: AC-2 - Sans section, les jetons détectés sont imprimés après les cartes
    Given une decklist « 4 Lightning Bolt (2ED) 162 » dont Bolt cite le jeton Treasure
    When je forge
    Then le ZIP contient les quatre Bolt et « Treasure.png »
    And la decklist imprimée se termine par « // Jetons » puis « 1 Treasure (TAFR) 15 »

  Scenario: AC-2 - Une section « // Jetons » est autoritaire
    Given une decklist avec une section « // Jetons » vide
    When je forge
    Then aucun jeton n'est résolu ni imprimé
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `decklist_parser.dart` | domaine | `decklist_parser_test.dart` | en-têtes, fermeture, `#`, référence, clé |
| `forge_orchestrator.dart` | domaine | `forge_orchestrator_test.dart` | auto, section vide, section pleine, sans partie, erreur |
| `print_planner.dart` | domaine | `print_planner_test.dart` | partition simplex, duplex + DFC |
| `decklist_export.dart` | domaine | `decklist_export_test.dart` | avec / sans extras, extras seuls |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Scénarios BDD | Tests unitaires | Code | Preuves |
|----|---------------|-----------------|------|---------|
| 1 | — | parser_test | parser, `DeckEntry`, `DecklistParseResult` | QA |
| 2 | Jetons à Forger ×2 | orchestrator_test | orchestrateur, `ResolveCompleted` | QA |
| 3 | — | planner_test | `print_planner.dart` | QA |
| 4 | — | export_test | `decklist_export.dart` | QA |
| 5 | — | build | `composition_root.dart` | QA |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| | | | |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| Détail de l'étape 2 sans « · n jetons » | `ResolveCompleted.tokenCount` émis | FT-022 (maquette) | |
| Résumé de run : les lignes de la section comptent comme des cartes | `ParseCompleted` inchangé | FT-022 | |

## Validation finale / preuves

- [x] `dart format .`
- [x] `flutter analyze`
- [x] `flutter test`
- [x] Design canonique `N/A`
- [x] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-09 | GO | aucun — 5/5 ACs, 289 tests verts (+12), analyze clean, build macOS vert, sonde réseau réelle | `812c476` |

### Preuves collées

```
$ dart format lib test
Formatted 137 files (2 changed) in 0.28 seconds.
$ flutter analyze
No issues found! (ran in 3.6s)
$ flutter test --timeout 30s
00:06 +289: All tests passed!
$ flutter build macos --debug
✓ Built build/macos/Build/Products/Debug/proxyforge.app
$ dart run tool/tokens_probe.dart   # sonde jetable, non versionnée
83 lignes, 83 résolues (1390 ms) ; 49 parties → 32 jetons (2034 ms)
  jeton  token    totj-1     Copy (1 face(s))
  …
  jeton  emblem   tcmm-80    Elspeth, Sun's Champion Emblem (1 face(s))
  jeton  token    twoe-17    Wicked // Cursed (1 face(s))
  …
--- section export ---
// Jetons
1 Copy (TOTJ) 1
1 Vampire Rogue (TOTJ) 8
…
1 Rat Rogue (TNEO) 5
```

Faits relevés : `deck-test.txt` (83 lignes) crée **32 jetons distincts** ;
trois « Spirit » d'`oracle_id` différents restent trois jetons (règle
« nom + caractéristiques ») ; `Wicked // Cursed` est un jeton **flip** (une
seule image, deux moitiés) — corrigé le 2026-09-09 : la preuve initiale le
disait double face à tort. Attendu à l'usage : sur un deck Commander, la feuille de
jetons est longue — l'Aperçu (FT-022) sert à élaguer.

## Hors scope

UI de l'Aperçu (FT-022 : section Jetons, écriture de la section dans le
texte, résumé « · 4 jetons ») ; quantité par carte créatrice ; réglage global
« sans jetons ».
