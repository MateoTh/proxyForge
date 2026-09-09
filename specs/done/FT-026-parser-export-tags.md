---
id: FT-026
title: "Parser : suffixes d'export tolérés (catégorie Archidekt « [Ramp] », drapeau Moxfield « *F* »)"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-001, FT-009]
evolves: "FT-001 (formats de ligne), FT-009 (réécriture d'une ligne)"
created: 2026-09-09
updated: 2026-09-09
started: 2026-09-09
completed: 2026-09-09
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-026 : Suffixes d'export dans les lignes de decklist

## Contexte

Bug utilisateur du 2026-09-09 : un export **Archidekt** (`1x Sol Ring (msc)
212 [Ramp]`, `1x Garland, Royal Kidnapper (fic) 442 [Commander{top}]`) rend
**toutes** les cartes introuvables. `fullLine` ancre `(SET) numéro` en fin de
ligne ; la catégorie entre crochets fait échouer ce format, la ligne retombe en
« nom seul » avec `(msc) 212 [Ramp]` dans le nom, et Scryfall ne trouve rien.
Le script de référence avait la même limite (écart consigné : correction).

## Objectif

`DecklistParser.parseLine` ignore un ou plusieurs **suffixes d'export** en fin
de ligne : `[…]` (catégorie Archidekt, avec `{top}` ou autre à l'intérieur) et
`*F*` / `*E*` (drapeaux Moxfield). `rewriteDecklist` les **conserve** tels
qu'écrits quand il remplace `(SET) numéro`.

## Variantes de domaine

| Entité | Cas | Comportement | Preuve |
|--------|-----|--------------|--------|
| Ligne complète | `1x Sol Ring (msc) 212 [Ramp]` | `DeckEntry(1, Sol Ring, msc, 212)` | AC-1 |
| Ligne complète | `… (fic) 442 [Commander{top}]`, `… (plst) CN2-107 [Removal]` | idem ; le numéro garde son tiret | AC-1 |
| Ligne simple | `1 Sol Ring [Ramp]` | `DeckEntry(1, Sol Ring)` | AC-1 |
| Drapeau Moxfield | `1 Sol Ring (C21) 263 *F*` | `DeckEntry(1, Sol Ring, c21, 263)` | AC-1 |
| Plusieurs suffixes | `… (C21) 263 *F* [Ramp]` | tous retirés | AC-1 |
| Paire (FT-023) | `1 Treasure (TAFR) 15 // Soldier (TMKC) 3 [Jetons]` | paire reconnue | AC-1 |
| Réécriture (FT-009) | `1x Sol Ring (msc) 212 [Ramp]` → clé `msc-212` → `c21` `263` | `1x Sol Ring (C21) 263 [Ramp]` (suffixe et espaces conservés) | AC-2 |
| Fixture réelle | export Archidekt de 76 lignes (`test/fixtures/decklists/archidekt.txt`) | 76 entrées, 0 rejet, toutes avec set + numéro, Σ qté = 100 | AC-1 |

## Critères d'acceptation

- [x] AC-1 Parser : cas du tableau ; la fixture Archidekt → 76 entrées reconnues, aucune ligne rejetée, `Island (mh2) 483` × 12, `Garland, Royal Kidnapper` `fic` `442`, `Desertion` `plst` `CN2-107`.
- [x] AC-2 Rewriter : `1x Sol Ring (msc) 212 [Ramp]\n1 Island (mh2) 483 *F*` avec la clé `msc-212` → `1x Sol Ring (C21) 263 [Ramp]\n1 Island (mh2) 483 *F*`.

## Tests requis

| Fichier | Test |
|---------|------|
| `decklist_parser.dart` | `decklist_parser_test.dart` (AC-1) |
| `decklist_rewriter.dart` | `decklist_rewriter_test.dart` (AC-2) |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts |
|------|---------------------|-------------------|---------|
| | | | |

## Validation finale / preuves

- [x] `dart format .` / `flutter analyze` / `flutter test`
- [x] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-09 | GO | aucun — 2/2 ACs, 344 tests verts (+3), analyze clean, build macOS vert, sonde réelle : l'export Archidekt de l'utilisateur → 76 / 76 résolues | `84a97c1` |

### Preuves collées

```
$ flutter analyze
No issues found! (ran in 3.4s)
$ flutter test --timeout 30s
00:06 +344: All tests passed!
$ flutter build macos --debug
✓ Built build/macos/Build/Products/Debug/proxyforge.app
$ dart run tool/archidekt_probe.dart   # sonde jetable, non versionnée
76 lignes → 76 résolues, 0 introuvables
```

## Hors scope

Sections Archidekt / Moxfield (`Commander`, `Sideboard` en lignes nues restent
des lignes non reconnues, remontées comme aujourd'hui) ; import de la catégorie.
