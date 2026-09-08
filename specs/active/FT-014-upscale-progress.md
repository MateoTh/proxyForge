---
id: FT-014
title: "Progression de l'upscale — compteur de cartes et barre par carte, lus sur stderr d'upscayl-bin"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-007]
evolves: "FT-007 (UpscaleProcess), FT-002 (étape 4)"
created: 2026-09-08
updated: 2026-09-08
started: 2026-09-08
completed: 2026-09-08
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-014 : Progression de l'upscale

## Contexte

Demande utilisateur du 2026-09-08 : pendant l'upscale (le plus long du
pipeline, ~12 s par image ×2 sur la machine), l'étape 4 n'affiche qu'une barre
indéterminée. Fait mesuré le 2026-09-08 : `upscayl-bin` écrit sur **stderr**,
pour chaque image, des lignes `0.00%` … `95.83%` (pas de ~4 %), puis
`100.00`, puis `Upscayled Successfully!` ; stdout est vide. Un seul appel
traite tout le lot (FT-007), le total d'images est connu de l'orchestrateur.

## Objectif

`UpscaleProcess.progress` (flux de `UpscaleTick(done, fraction)`) alimenté
par le parsing de stderr ; `UpscaleProgress(done, total, fraction)` dans le
contrat `ForgeEvent` ; étape 4 : détail `upscayl-standard-4x, ×2 · 17 / 185`
et **barre de la carte en cours** (elle repart à zéro à chaque carte —
demande explicite), sans nouvel élément d'écran (design-freeze respecté :
même ligne, même barre que FT-002).

## Variantes de domaine

| Entité | Champ | Valeur | Comportement décidé | Preuve |
|--------|-------|--------|---------------------|--------|
| stderr | ligne `NN.NN%` | | `fraction = NN.NN / 100` pour l'image en cours | AC-1 |
| stderr | ligne `Upscayled Successfully!` | | `done += 1`, `fraction = 0` | AC-1 |
| stderr | autre ligne (`100.00`, bannière, GPU) | | ignorée ; conservée dans la queue de 800 caractères pour le message d'échec (FT-007) | AC-1 |
| ticks | consécutifs identiques | | dédoublonnés | AC-1 |
| `UpscaleTick` | `fraction` | 0..1 | | AC-1 |
| `_Finished` (échec avant lancement) | `progress` | flux vide | | AC-1 |
| `UpscaleProgress` | `total` | nombre d'images copiées dans `raw/` | | AC-2 |
| Cubit | compteur | `min(done + 1, total) / total` | « carte 17 sur 185 » pendant la 17ᵉ ; à la fin, `UpscaleCompleted` passe l'étape en done | AC-3 |
| Cubit | barre | `fraction` du tick | une barre **par carte** | AC-3 |
| Cubit | `UpscaleStarted` | | inchangé : détail `modèle, ×S`, barre indéterminée jusqu'au premier tick | AC-3 |

## Critères d'acceptation

- [x] AC-1 Runner : un script qui imite stderr (`0.00%`, `50.00%`, `Upscayled Successfully!`, `0.00%`, `25.00%`, `Upscayled Successfully!`) donne les ticks `(0, 0)`, `(0, 0.5)`, `(1, 0)`, `(1, 0.25)`, `(2, 0)` ; l'échec conserve la queue de stderr ; binaire absent → flux vide.
- [x] AC-2 Orchestrateur : les ticks du processus deviennent `UpscaleProgress(done, total: nombre d'images, fraction)` entre `UpscaleStarted` et `UpscaleCompleted`.
- [x] AC-3 Cubit : `UpscaleProgress(16, 185, 0.42)` → étape 4 active, détail `upscayl-standard-4x, ×2 · 17 / 185`, fraction 0.42.
- [x] AC-4 Formats : `upscaleProgressDetail`.
- [x] AC-5 Run réel : `upscayl-bin` sur 2 images du cache → ticks observés de 0 à 2 avec fractions croissantes.

## Tests requis

| Fichier lib | Test | Cas |
|-------------|------|-----|
| `process_upscale_runner.dart` | `process_upscale_runner_test.dart` | AC-1 ×1 |
| `forge_orchestrator.dart` | `forge_orchestrator_test.dart` | AC-2 ×1 |
| `forge_cubit.dart` | `forge_cubit_test.dart` | AC-3 ×1 |
| `formats.dart` | `formats_test.dart` | AC-4 ×1 |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts |
|------|---------------------|------------------|---------|
| 2026-09-08 | FT-007 : stderr seulement collecté pour l'échec | stderr parsé ligne à ligne en ticks de progression | runner, port, événement, Cubit |

## Registre des dettes

| Dette | Substitution | Retour |
|-------|--------------|--------|
| Barre globale (toutes cartes) plutôt que par carte | compteur `17 / 185` | un changement de fraction dans le Cubit si l'usage le réclame |

## Validation finale / preuves

- [x] format / analyze / test
- [x] run réel

### Verdicts QA

| Date | Verdict | Points bloquants | HEAD |
|------|---------|------------------|------|
| 2026-09-08 | GO | aucun — 5/5 ACs, 231 tests verts (+5), build macOS vert, run réel du runner sur upscayl-bin | `99a0fb6` |

### Preuves collées

```
$ dart format .
Formatted 122 files (0 changed)
$ flutter analyze
No issues found!
$ flutter test --timeout 30s
00:05 +231: All tests passed!
$ flutter build macos --debug
✓ Built build/macos/Build/Products/Debug/proxyforge.app
```

Run réel (`ProcessUpscaleRunner` sur `upscayl-bin`, 1 image du cache, ×2,
upscayl-standard-4x) : **25 ticks** en **11,6 s**, réguliers (~0,5 s), de
`0/0.00` à `0/0.96` puis `1/0.00` à la fin ; issue `UpscaleSucceeded`. Sur
2 images : 50 ticks, `0 → 2`, succès.

Deux pièges rencontrés et consignés : (1) `await _progress.close()` sans
abonné ne se résout jamais → fermer sans attendre (trois tests FT-007
bloquaient) ; (2) un run lancé par l'outil puis **passé en arrière-plan** a mis
20 min pour 2 images (processus ralenti par le système, pas par le code) —
le même run au premier plan fait 22 s. **Non vérifié** : Windows.

## Hors scope

Temps restant estimé ; progression Windows non vérifiée (même binaire, même sortie supposée).
