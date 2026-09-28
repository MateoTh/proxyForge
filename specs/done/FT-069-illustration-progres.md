---
id: FT-069
title: "Upscale de l'illustration : progression visible et mélange plus rapide"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-063]
evolves: "FT-063 (étape 4b du pipeline, mélange)"
created: 2026-09-28
updated: 2026-09-28
started: 2026-09-28
completed: 2026-09-28
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-069 : Upscale de l'illustration, progression et vitesse

## Contexte

Retour utilisateur du 2026-09-28, sur un deck de 75 cartes : « je reste coincé
à cette étape ». L'étape 4 affiche `Upscale ✓` et l'étape 5 ne démarre pas.
L'étape de mélange (FT-063) tourne en effet **sans rien afficher**, et
chaque pourcentage recalcule toutes les cartes. Le cache en est la preuve :
dossiers `illu30`, `illu40`, `illu50`.

Mesures sur Abrade (DBL 406, originale 745 × 1040, ×2 1490 × 2080, JIT) :

| Poste | Temps |
|-------|-------|
| mélange complet (FT-063) | 3 577 ms |
| redimensionnement bicubique de l'image entière | 2 443 ms |
| redimensionnement bicubique de la seule zone de l'illustration | 871 ms |
| encodage PNG niveau 6 / niveau 1 | 799 ms / 169 ms (3,9 Mo / 4,5 Mo ; sortie du moteur : 5,6 Mo) |
| décodage des deux PNG | 252 ms |

Le mélange est aussi limité à 4 en parallèle, sur une machine à 11 cœurs.

Fidélité à `proxyforge.py` : sans objet (étape propre à FT-063).

## Objectif

L'étape 4 montre la progression du mélange (`realesrgan-x4plus, ×2 ·
illustration 50 % · 32 / 75`), et le mélange coûte environ trois fois moins
cher par carte, réparti sur les cœurs disponibles.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-069-illustration-progres.md` | Source de vérité exécutable |
| 2 | Demande produit | Échange du 2026-09-28 (capture de l'étape 4) | Intention |
| 3 | Spec précédente | `specs/done/FT-063-upscale-illustration.md` | Mélange, étape 4b |

## Référence design canonique (si UI)

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| Étapes de la forge | desktop | écran de progression existant (FT-014) | Détail de l'étape 4 seulement ; aucune nouvelle ligne |

## Contrat UI / copy / responsive (si UI)

| Flux / écran | Titres / copy figés | Blocs / ordre | Composants partagés | Variantes responsive | Notes |
|--------------|---------------------|---------------|---------------------|----------------------|-------|
| Étape 4 pendant le mélange | `<modèle>, <×n> · illustration <p> % · <k> / <total>` (carte en cours, comme FT-014), barre `k / total` | ligne 4 existante, repasse **active** | — | — | terminée : `<modèle>, <×n> · illustration <p> %` |

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| `BlendProgress` | done / total / percent | émis à 0 puis après chaque face | seulement s'il y a au moins une face à mélanger | AC-1 |
| Parallélisme | `blendConcurrency` | cœurs − 1, entre 1 et 8 (câblage) ; 4 par défaut | — | AC-1 |
| Mélange | zone redimensionnée | la zone de l'originale qui couvre la boîte (+ 2 px), bicubique, à l'échelle upscalée / originale | mêmes pixels, à ±1 près, que le redimensionnement complet | AC-2 |
| Mélange | PNG | niveau 1 | — | AC-2 |

## Critères d'acceptation

- [x] AC-1 Pipeline (domaine) — sous 100 %, avec des faces à mélanger,
  l'orchestrateur émet `BlendProgress(done: 0, total: n, percent: p)` puis un
  `BlendProgress` par face terminée jusqu'à `done: n`, entre
  `UpscaleCompleted` et `ZipStarted` ; sans face à mélanger, aucun ; au plus
  `blendConcurrency` mélanges en même temps.
- [x] AC-2 Mélange (data) — le résultat hors boîte reste l'upscalée ; dans la
  boîte, il vaut, à ±1 près, celui du redimensionnement bicubique de l'image
  entière (image non uniforme) ; PNG décodable.
- [x] AC-3 Cubit — un `BlendProgress` repasse l'étape Upscale en **active**
  avec le détail `realesrgan-x4plus, ×2 · illustration 50 % · 33 / 75` et la
  fraction `32 / 75` ; le dernier la termine avec
  `realesrgan-x4plus, ×2 · illustration 50 %`.

## Spécification technique

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| AC-1 | domaine | `pipeline/forge_event.dart`, `forge_orchestrator.dart` | `BlendProgress`, `blendConcurrency` |
| AC-2 | data | `data/illustration_blender.dart` | zone seule, PNG niveau 1 |
| AC-3 | présentation | `forge_cubit.dart`, `formats.dart` | détail de l'étape 4 |
| — | app | `composition_root.dart` | parallélisme selon les cœurs |

## Précédents réutilisés

| Mécanisme | Précédent | Réutilisé tel quel / étendu / aucun |
|-----------|-----------|--------------------------------------|
| Détail « carte en cours » + barre | `upscaleProgressDetail` (FT-014) | même forme |

## Scénarios BDD de cadrage

```gherkin
Feature: Étape de mélange visible

  Scenario: AC-1 - Progression émise
    Given l'illustration à 50 % et deux cartes au cadre reconnu
    When je forge
    Then je reçois BlendProgress 0/2, puis 1/2, puis 2/2, avant le ZIP

  Scenario: AC-3 - Détail de l'étape 4
    Given un BlendProgress 32 / 75 à 50 %
    Then l'étape Upscale est active et affiche "realesrgan-x4plus, ×2 · illustration 50 % · 33 / 75"
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `forge_orchestrator.dart` | domaine | `forge_orchestrator_illustration_test.dart` | événements, aucun sans face, parallélisme |
| `illustration_blender.dart` | data | `illustration_blender_test.dart` | zone seule = image entière (±1) |
| `forge_cubit.dart` | présentation | `forge_cubit_illustration_test.dart` | détail, fraction, fin |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests unitaires | Code | Preuves |
|----|------------|---------------|-----------------|------|---------|
| AC-1 | — | AC-1 | orchestrateur | orchestrateur | — |
| AC-2 | — | — | blender | data | mesure avant / après |
| AC-3 | étape 4 | AC-3 | cubit | cubit, formats | — |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-09-28 | Mélange muet, 4 en parallèle, image entière redimensionnée, PNG niveau 6 (FT-063) | progression, cœurs − 1, zone seule, PNG niveau 1 | — |

## Validation finale / preuves

- [x] `dart format .` — 0 fichier modifié
- [x] `flutter analyze` — No issues found!
- [x] `flutter test` — `+726 -1` : seul échec `process_upscale_runner_test.dart: AC-7 - Kill`, instable et préexistant, hors périmètre
- [x] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-28 | **GO** — 3/3 AC | aucun (AC-7 Kill instable, hors périmètre) | `6f58b6d` |

Mesure après correction (Abrade, JIT) : **1 295 ms** par carte au lieu de
3 577 ms ; 20 cartes en parallèle en 13,4 s, soit environ 0,7 s par carte.

Au passage, le test FT-063 « At 100 %, no count » a été stabilisé : son
`pumpAndSettle` expirait sous la charge de la suite complète, à cause des
squelettes animés de l'Aperçu. Il utilise maintenant des `pump` explicites,
comme son voisin.

## Hors scope

- Garder un seul mélange quel que soit le pourcentage (chaque valeur reste en
  cache).
