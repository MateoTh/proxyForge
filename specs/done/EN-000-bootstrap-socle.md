---
id: EN-000
title: "Bootstrap socle proxyforge"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: []
created: 2026-09-07
updated: 2026-09-07
started: 2026-09-07
completed: 2026-09-07
sdd_pipeline: proxyforge-sdd
phase: P7
---

# EN-000 : Bootstrap socle proxyforge

Chantier **niveau 0/1** (bootstrap docs + squelette) — pipeline allégé annoncé.

## Contexte

Portage de `refs/proxyforge/proxyforge.py` (CLI Python) vers une app desktop
Flutter macOS + Windows, cadré par `refs/proxyforge/PORTAGE.md`. Le dépôt doit
porter dès le départ le cadre SDD (specs, règles, guides) hérité de GameJam et
adapté au domaine, et les dépendances arbitrées par le brief.

## Objectif

Un dépôt qui compile, dont la suite de tests tourne, et dans lequel un agent
peut ouvrir le premier chantier fonctionnel sans STOP administratif.

## Critères d'acceptation

- [x] AC-1 : projet Flutter `--empty`, plateformes `macos` + `windows` uniquement.
- [x] AC-2 : cadre SDD présent : `CLAUDE.md`, `AGENTS.md`, `RUNBOOK-US.md`,
  `specs/{_templates,active,done}`, `refs/`, `plans/` (gitignored),
  `.cursor/rules/`, `agents/`, `test/AGENTS.md`.
- [x] AC-3 : références permanentes versionnées sous `refs/proxyforge/` :
  script Python, brief, decklist de test, prompt de maquette.
- [x] AC-4 : dépendances arbitrées (tableau ci-dessous) ajoutées ; aucune autre.
- [x] AC-5 : `flutter analyze` propre, `flutter test` vert (smoke).

## Spécification technique

### Dépendances arbitrées (brief § « Correspondance des dépendances »)

| Besoin | Package | Pourquoi |
|--------|---------|----------|
| État | `flutter_bloc`, `equatable` | convention maison (Cubit, états immuables) |
| HTTP Scryfall | `http` | remplace `requests` |
| ZIP | `archive` | remplace `zipfile` |
| Cache par OS | `path_provider` | `Library/Caches` / `%LOCALAPPDATA%` |
| Fichier `.txt` | `file_picker` | sélecteur natif |
| Dépôt drag & drop | `desktop_drop` | la zone de dépôt du brief ; `file_picker` seul ne le fait pas |
| Chemins | `path` | jointures portables |
| Tests | `bloc_test`, `mocktail` | convention maison |

`subprocess` → `dart:io` `Process` (aucun package). Toute dépendance
supplémentaire = demande explicite (AGENTS.md § Limites).

### Fichiers impactés

| AC | Zone | Fichier | Action |
|----|------|---------|--------|
| 1 | racine | `pubspec.yaml`, `macos/`, `windows/`, `lib/main.dart` | `flutter create --empty --platforms=macos,windows --org dev.thiebaultmateo` |
| 2 | docs | `CLAUDE.md`, `AGENTS.md`, `RUNBOOK-US.md`, `.cursor/rules/*.mdc`, `agents/**`, `test/AGENTS.md`, `specs/_templates/*` | portés depuis GameJam, adaptés au domaine |
| 3 | refs | `refs/proxyforge/{proxyforge.py,PORTAGE.md,deck-test.txt,PROMPT-CLAUDE-DESIGN.md}` | copiés |
| 4 | racine | `pubspec.yaml` | `flutter pub add …` |
| 5 | test | `test/app_smoke_test.dart` | smoke minimal sur `MainApp` |

## Tests / preuves

| AC | Preuve | Commande / artefact |
|----|--------|---------------------|
| 5 | analyse propre + suite verte | voir § Validation finale |

## Journal de pivot

| Date | Décision | Impacts |
|------|----------|---------|
| 2026-09-07 | Domaine sans I/O : `domain/` parle aux I/O via des ports abstraits implémentés dans `data/` (écart avec le script, qui mélange tout) | testabilité `dart test` sans réseau ni GPU ; consigné dans `agents/architecture/overview.md` |
| 2026-09-07 | Deux bugs du script identifiés à **corriger** dans le port, à cadrer dans leurs chantiers respectifs : (a) `zip(batch, data)` désaligne les cartes dès qu'une entrée est `not_found` (`resolve`, l. 194) ; (b) dédup du téléchargement par `slug(name)` alors que la résolution est par `set-numero` (`download`, l. 222) — deux impressions homonymes se télescopent | à porter dans la spec du client Scryfall et celle du cache / ZIP |
| 2026-09-07 | Cartes `meld` : face unique, comme le script (le verso meld est un objet Scryfall séparé, pas une `card_face`) | exclusion explicite ; à réarbitrer sur demande |

## Validation finale

- [x] `dart format .`
- [x] `flutter analyze`
- [x] `flutter test`
- [x] Docs synchronisées

### Verdicts QA

| Date | Verdict | Notes |
|------|---------|-------|
| 2026-09-07 | GO | Preuves ci-dessous, HEAD = commit `[DOC] bootstrap` |

```
$ dart format .
Formatted 2 files (0 changed) in 0.02 seconds.
$ flutter analyze
Analyzing proxyforge...
No issues found! (ran in 3.8s)
$ flutter test
00:00 +1: All tests passed!
```

## Hors scope

- Tout code de pipeline (parser, Scryfall, cache, Upscayl, ZIP) → chantiers FT.
- Toute UI produit → bloquée par design-freeze jusqu'à import de la maquette
  (`refs/proxyforge/PROMPT-CLAUDE-DESIGN.md`).
- Signature / notarisation macOS, certificat Windows (brief § Distribution).
