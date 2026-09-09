---
id: FT-019
title: "Decklist imprimée — <base>.decklist.txt avec les noms canoniques et les impressions définitives"
status: done
priority: medium
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-006, FT-009]
evolves: "FT-007 (sorties de l'orchestrateur)"
created: 2026-09-09
updated: 2026-09-09
started: 2026-09-09
completed: 2026-09-09
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-019 : Decklist imprimée

## Contexte

Demande utilisateur du 2026-09-09 : obtenir à la fin **la decklist des cartes
imprimées**, avec l'extension définitive quand elle a changé à l'Aperçu.
L'Aperçu réécrit déjà la ligne (FT-009) ; la résolution donne le nom canonique
et l'impression exacte. On écrit un fichier texte à côté du ZIP et du PDF.

## Objectif

`printedDecklist(entries, resolved)` (pur) : une ligne `qté Nom (SET) numéro`
par carte **résolue** (donc imprimée), quantités fusionnées par clé, ordre de
première apparition, nom **canonique Scryfall**, extension en majuscules ;
écrit par l'orchestrateur dans `<outputDir>/<zipBaseName>.decklist.txt` avant
les sorties, quelle que soit la sortie choisie.

## Variantes de domaine

| Entité | Champ | Valeur | Comportement décidé | Preuve |
|--------|-------|--------|---------------------|--------|
| Ligne | carte résolue | | `qté Nom (SET) numéro` ; `SET` = `ResolvedCard.set` sinon celui de la ligne, idem numéro ; sans set ni numéro : `qté Nom` | AC-1 |
| Ligne | carte introuvable / ligne non reconnue | | **absente** (elle n'est pas imprimée) | AC-1 |
| Quantités | plusieurs lignes de même clé | | fusionnées (comme le ZIP), première apparition | AC-1 |
| Fichier | nom | `<zipBaseName>.decklist.txt` | distinct du `.txt` d'entrée : jamais d'écrasement de la source si le dossier de sortie est celui de la decklist | AC-2 |
| Fichier | aucune carte résolue | | pas de fichier | AC-2 |
| Fichier | échec d'écriture | | `Failed(OutputWriteFailed(path))` | AC-2 |
| Bannière Terminé | | inchangée (deux lignes maquettées) ; le fichier est dans le dossier révélé | dette |

## Critères d'acceptation

- [x] AC-1 Pur : `4 Lightning Bolt (2ED) 162` + `1 Delver of Secrets (ISD) 51` résolus → `4 Lightning Bolt (2ED) 162\n1 Delver of Secrets // Insectile Aberration (ISD) 51\n` ; `1 Sol Ring` résolu en `c21 263` → `1 Sol Ring (C21) 263` ; deux lignes `Bolt` (3 + 1) → `4 …` ; carte introuvable absente ; rien de résolu → `''`.
- [x] AC-2 Orchestrateur : `TextWriter.write('/out/deck.decklist.txt', …)` appelé une fois avant `ZipStarted`, y compris en sortie PDF seule ; aucune carte résolue → pas d'appel ; échec → `Failed(OutputWriteFailed('/out/deck.decklist.txt'))`.
- [x] AC-3 `IoTextWriter` : écrit (UTF-8, crée le dossier, écrase).

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts |
|------|---------------------|------------------|---------|
| — | | | |

## Registre des dettes

| Dette | Substitution | Retour |
|-------|--------------|--------|
| Fichier non montré à Terminé | dossier révélé ; nom prévisible | ligne de fichier en FT-012 bis (maquette) |

## Validation finale / preuves

- [x] format / analyze / test

### Verdicts QA

| Date | Verdict | Points bloquants | HEAD |
|------|---------|------------------|------|
| 2026-09-09 | GO | aucun — 3/3 ACs, 256 tests verts (+6), build macOS vert | `e339161` |

### Preuves collées

```
$ flutter analyze
No issues found!
$ flutter test --timeout 30s
+256: All tests passed!
$ flutter build macos --debug
✓ Built build/macos/Build/Products/Debug/proxyforge.app
```

Fait relevé en écrivant les tests : `slug()` conserve la casse et l'espace
(`name-Sol Ring`), la clé d'une ligne simple se dérive donc de `DeckEntry.key`.

## Hors scope

Format Moxfield / Archidekt ; commentaires et sideboard conservés.
