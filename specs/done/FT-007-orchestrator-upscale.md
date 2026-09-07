---
id: FT-007
title: "Orchestrateur définitif et upscale — dossier de travail, upscayl-bin en un appel, annulation, échec en douceur"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-002, FT-003, FT-004, FT-005, FT-006]
evolves: ""
created: 2026-09-07
updated: 2026-09-07
started: 2026-09-07
completed: 2026-09-07
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-007 : Orchestrateur définitif et upscale

## Contexte

Dernier stub : `ProvisionalPipeline` fait tout sauf l'étape 4. Le script
(`upscale`, l. 269-298 ; `main`, l. 335-394) copie les images uniques dans
`raw/`, lance **un seul** `upscayl-bin -i raw -o upscaled -s S -n modèle -m
models -f png`, et en cas d'échec **continue avec les images brutes**. Le
brief ajoute : détection par OS (FT-005), limite des chemins > 256 caractères
sous Windows, échelle ×2 par défaut, ne jamais faire échouer le pipeline sur
l'upscale. FT-002 impose que l'annulation arrête le travail et que l'étape 4
soit à progression indéterminée.

## Objectif

`ForgeOrchestrator` (domaine pur, sur ports) remplace le pipeline provisoire :
cinq étapes réelles, upscale via `UpscaleRunner`, dossier de travail via
`Workspace`, annulation qui tue le processus, nettoyage systématique.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-007-orchestrator-upscale.md` | Source de vérité |
| 2 | Brief | `refs/proxyforge/PORTAGE.md` § 5 | Contraintes |
| 3 | UX / maquette | FT-002 : étape 4 indéterminée « modèle, ×S », « Annuler », « Upscale ignoré » | copy figée |
| 4 | Script | `proxyforge.py` `upscale` (l. 269-298), `main` (l. 350-390) | référence |

## Référence design canonique / Contrat UI

`N/A` — aucun écran nouveau. La copy provisoire « Cette version ne sait pas
encore upscaler » (`UpscaleSkipReason.unavailable`, FT-006) est **supprimée**.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| `ForgeRequest.upscayl` | | `UpscaylDetected` et `settings.skipUpscale == false` et `settings.model != null` | étape 4 exécutée | AC-1 |
| `ForgeRequest.upscayl` | | `UpscaylMissing` / `UpscaylUnknown`, ou `skipUpscale == true` | `UpscaleSkipped(notInstalled)` ; ZIP depuis les images brutes | AC-2 |
| `ForgeRequest.upscayl` | | détecté mais `model == null` (aucun `.param`) | `UpscaleSkipped(notInstalled)` (installation inutilisable) | AC-2 |
| Dossier de travail | | | `Workspace.create()` → `raw/`, `upscaled/` sous le temp système, noms courts (`pf_<aléa>`) ; images uniques **copiées** depuis le cache sous leur nom de cache ; `dispose()` en `finally`, succès ou non | AC-1, AC-6 |
| `UpscaleJob` | arguments | | `-i raw -o upscaled -s <2|3|4> -n <modèle> -m <modelsDir> -f png` (ordre du script) | AC-1, AC-7 |
| Sortie upscayl | fichier | `upscaled/<même nom>.png` | attendu pour chaque image copiée ; **une** absente → `UpscaleSkipped(failed)`, ZIP depuis les brutes | AC-3 |
| `UpscaleOutcome` | | `succeeded` | `UpscaleCompleted` ; ZIP depuis `upscaled/` | AC-1 |
| `UpscaleOutcome` | | `failed(message)` (code ≠ 0, binaire introuvable, chemin > 256 car. sous Windows) | `UpscaleSkipped(failed)`, ZIP depuis les brutes ; `message` = 800 derniers caractères de stderr (comme le script), journalisé, pas affiché | AC-3 |
| `UpscaleOutcome` | | `killed` | run annulé : plus aucun événement | AC-5 |
| Annulation | pendant résolution / téléchargement | | flag vérifié entre deux lots / deux images ; plus aucun événement après | AC-5 |
| Annulation | pendant upscale | | `UpscaleProcess.kill()` puis arrêt | AC-5 |
| Annulation | pendant ZIP | | l'écriture en cours se termine (courte), mais plus aucun événement émis ; le fichier partiel peut rester (dette) | AC-5 |
| Windows | chemin > 256 caractères (`raw/`, `upscaled/`, binaire, modèles) | | le runner refuse **avant** de lancer : `failed('chemin trop long…')` | AC-7 |
| Sandbox macOS | `Process.start` du binaire d'un autre bundle | | **deux issues** : ça tourne → rien ; refus (`ProcessException`, code ≠ 0 lié au sandbox) → `UpscaleSkipped(failed)` visible, et **STOP** pour décision utilisateur (désactiver `app-sandbox`, usage perso hors App Store) — pas de contournement inventé | QA réel |
| `UpscaleSkipReason` | | `unavailable` | **supprimé** | AC-8 |
| Aucune carte résolue | | | ZIP vide (FT-006) ; l'upscale n'est pas lancé (rien à traiter) → `UpscaleCompleted` émis (trivialement vrai), pas d'avertissement, aucun dossier de travail créé | AC-4 |

## Persistance / offline

| Flux | Stockage | Succès | Échec | Notes |
|------|----------|--------|-------|-------|
| dossier de travail | `<temp>/pf_<aléa>/{raw,upscaled}` | supprimé après le ZIP | supprimé aussi (`finally`) | jamais dans `outputDir` (le script y laissait `raw/` sans `--keep`) |

## Critères d'acceptation

- [x] AC-1 Upscale nominal : Upscayl détecté, modèle choisi → images copiées dans `raw/`, `UpscaleStarted(modèle, échelle)`, runner appelé avec le job exact, `UpscaleCompleted`, ZIP planifié depuis `upscaled/`, `dispose()` appelé.
- [x] AC-2 Sans upscale : manquant / inconnu / `skipUpscale` / pas de modèle → `UpscaleSkipped(notInstalled)`, runner **jamais** appelé, ZIP depuis les images du cache.
- [x] AC-3 Échec en douceur : `failed(message)` ou fichier de sortie manquant → `UpscaleSkipped(failed)`, ZIP depuis les brutes, pipeline **terminé** (`ZipCompleted`).
- [x] AC-4 Événements complets : `ParseCompleted → ResolveProgress* → ResolveCompleted → DownloadProgress* → UpscaleStarted → UpscaleCompleted → ZipStarted → ZipCompleted` ; erreurs Scryfall / écriture mappées comme FT-003 / FT-006 ; « aucune carte reconnue » comme FT-002.
- [x] AC-5 Annulation : annuler pendant l'upscale appelle `kill()` et n'émet plus rien ; annuler entre deux téléchargements n'appelle ni upscale ni ZIP ; `dispose()` appelé dans tous les cas.
- [x] AC-6 Nettoyage : `dispose()` après `ZipCompleted`, après `Failed`, après annulation.
- [x] AC-7 Runner réel : arguments dans l'ordre du script ; code 0 → `succeeded` ; code ≠ 0 → `failed` avec la fin de stderr ; binaire introuvable → `failed` ; `kill()` → `killed` ; Windows + chemin > 256 → `failed` sans lancer.
- [x] AC-8 Câblage : `ForgeOrchestrator` remplace `ProvisionalPipeline` (dossier `provisional/` **supprimé**), `UpscaleSkipReason.unavailable` et sa copy supprimés, `ForgeRequest.upscayl` renseigné par le Cubit, dette FT-002 levée, garde de pureté verte.

## Cible de convergence

### Architecture cible

```
lib/features/forge/
├── domain/
│   ├── forge_orchestrator.dart         # ForgeOrchestrator implements ForgePipeline (pur, StreamController + flag d'annulation)
│   ├── models/upscale_job.dart         # UpscaleJob(binaryPath, modelsDir, model, scale, inputDir, outputDir), UpscaleOutcome
│   ├── pipeline/forge_request.dart     # + upscayl: UpscaylStatus
│   ├── pipeline/forge_event.dart       # UpscaleSkipReason { notInstalled, failed }
│   ├── ports/upscale_runner.dart       # UpscaleRunner.start(job) → UpscaleProcess { done, kill() }
│   └── ports/workspace.dart            # WorkspaceFactory.create() → Workspace { rawDir, upscaledDir, copyIn(src, name), exists(path), dispose() }
├── data/
│   ├── process_upscale_runner.dart     # Process.start, stderr tail, kill, garde Windows 256
│   ├── temp_workspace.dart             # Directory.systemTemp
│   └── provisional/                    # SUPPRIMÉ
├── presentation/cubit/forge_cubit.dart # forge() : request.upscayl = state.upscayl
└── presentation/formats.dart           # − copy `unavailable`
lib/app/composition_root.dart
```

### Reliquats / dépréciations

- `ProvisionalPipeline`, `UpscaleSkipReason.unavailable` supprimés ; dette
  FT-002 « stub pipeline » **levée** ; dette FT-006 « copy provisoire » levée.

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| 1–6 | domaine | `forge_orchestrator.dart`, `models/upscale_job.dart`, `ports/upscale_runner.dart`, `ports/workspace.dart`, `pipeline/forge_request.dart`, `pipeline/forge_event.dart` | créer / étendre |
| 7 | données | `process_upscale_runner.dart`, `temp_workspace.dart` | créer |
| 8 | données | `provisional/` | supprimer |
| 8 | présentation | `cubit/forge_cubit.dart`, `formats.dart` | étendre / nettoyer |
| 8 | app | `composition_root.dart` | câbler |

### Constantes

| Script | Dart |
|--------|------|
| `cmd = [bin, "-i", raw, "-o", up, "-s", scale, "-n", model, "-m", models, "-f", "png"]` | `UpscaleJob.arguments` (même ordre) |
| `proc.stderr[-800:]` | `stderrTail = 800` |
| `shutil.rmtree(raw_dir)` sauf `--keep` | `Workspace.dispose()` toujours |
| — | `maxWindowsPath = 250` |

## Précédents réutilisés

| Mécanisme | Précédent (fichier:lignes) | Réutilisé tel quel / étendu / aucun |
|-----------|----------------------------|--------------------------------------|
| Un appel pour tout le lot, échec → images brutes | `proxyforge.py:269-298, 372-380` | tel quel |
| Enchaînement des étapes, mapping des erreurs | `ProvisionalPipeline` (FT-003…006) | **absorbé** puis supprimé |
| `ZipPlanner`, `ImageCache`, `CardResolver`, `UpscaylDetected` | FT-006, FT-004, FT-003, FT-005 | tel quel |
| Processus injectable (`ProcessRun`) | `ProcessFileRevealer` (FT-002) | pattern étendu (`Process.start` + kill) |

## Scénarios BDD de cadrage

### Couche domaine — ForgeOrchestrator (ports factices)

```gherkin
Feature: ForgeOrchestrator

  Scenario: AC-1/AC-4 - Nominal run with upscale
    Given a request "4 Lightning Bolt (2ED) 162" with Upscayl detected (bin B, models M, model "upscayl-standard-4x"), scale x2
      and fakes: resolver → Bolt (1 face), cache → /cache/2ed-162.png, workspace W (raw R, upscaled U), runner → succeeded, U/2ed-162.png exists
    When the orchestrator runs
    Then events are ParseCompleted, ResolveProgress, ResolveCompleted, DownloadProgress(1,1,0),
      UpscaleStarted("upscayl-standard-4x", x2), UpscaleCompleted, ZipStarted, ZipCompleted
    And W.copyIn was called with (/cache/2ed-162.png, "2ed-162.png")
    And the runner job is UpscaleJob(B, M, "upscayl-standard-4x", x2, R, U)
    And the zip plan sources are all U/2ed-162.png
    And W.dispose was called once

  Scenario: AC-2 - Upscale skipped when unusable
    Given Upscayl missing | unknown | detected with skipUpscale | detected with model null
    Then UpscaleSkipped(notInstalled) replaces UpscaleStarted/Completed, the runner is never started, zip sources are the cache paths

  Scenario: AC-3 - Runner failure falls back to raw images
    Given a runner → failed("boom")
    Then UpscaleSkipped(failed), then ZipStarted, ZipCompleted with cache sources
    Given a runner → succeeded but U/2ed-162.png does not exist
    Then UpscaleSkipped(failed) as well

  Scenario: AC-5 - Cancel during upscale kills the process
    Given a runner whose done never completes
    When the subscription is cancelled while UpscaleStarted is the last event
    Then kill was called, no further event, dispose called

  Scenario: AC-5 - Cancel between downloads
    Given a cache whose fetch resolves after the subscription is cancelled
    Then no UpscaleStarted, no zip write, dispose called

  Scenario: AC-4 - Error mapping unchanged
    Given resolver → ScryfallNetworkError(3, 30) → Failed(ScryfallUnreachable(3, 30))
    Given zip writer → FileSystemException → Failed(OutputWriteFailed)
    Given no recognized card → Failed(NoCardRecognized)
    And dispose is called after each Failed
```

### Couche données — ProcessUpscaleRunner (scripts shell jetables)

```gherkin
Feature: ProcessUpscaleRunner
  Scenario: AC-7 - Arguments and success
    Given a fake binary (sh) that records its arguments and copies raw/* to upscaled/
    When start(job).done completes
    Then outcome is succeeded and the recorded arguments are -i R -o U -s 2 -n model -m M -f png
  Scenario: AC-7 - Failure carries the stderr tail
    Given a fake binary writing "vulkan device not found" to stderr and exiting 1
    Then outcome is failed with a message containing that text
  Scenario: AC-7 - Missing binary
    Then outcome is failed (ProcessException), no throw
  Scenario: AC-7 - Kill
    Given a fake binary that sleeps
    When kill() is called
    Then done completes with killed
  Scenario: AC-7 - Windows path guard
    Given os windows and a raw path of 300 characters
    Then outcome is failed("chemin trop long…") without any process started
```

### Couche données — TempWorkspace

```gherkin
Feature: TempWorkspace
  Scenario: AC-6 - Create, copy, exists, dispose
    Then create() yields raw/ and upscaled/ under the system temp, copyIn copies bytes under the given name,
      exists reflects the filesystem, dispose removes everything
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `forge_orchestrator.dart` | domaine | `test/features/forge/domain/forge_orchestrator_test.dart` | 10 cas AC-1..6 (absorbe `provisional_pipeline_test.dart`, supprimé) |
| `process_upscale_runner.dart` | données | `test/features/forge/data/process_upscale_runner_test.dart` | 5 cas AC-7 |
| `temp_workspace.dart` | données | `test/features/forge/data/temp_workspace_test.dart` | AC-6 |
| `forge_cubit.dart` | bloc_test | `forge_cubit_test.dart` | +1 : la requête porte `upscayl` |
| présentation | widget | `forge_page_test.dart` | copy `unavailable` retirée du test AC-8 FT-006 |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests | Code | Preuves |
|----|------------|---------------|-------|------|---------|
| 1–6 | FT-002 étape 4, Annuler, Upscale ignoré | Orchestrateur ×6 | `forge_orchestrator_test` | `forge_orchestrator.dart`, `upscale_job.dart`, ports | QA GO |
| 7 | — | Runner ×5 | `process_upscale_runner_test` | `process_upscale_runner.dart` | QA GO |
| 6 | — | Workspace ×1 | `temp_workspace_test` | `temp_workspace.dart` | QA GO |
| 8 | — | Cubit ×1, garde | `forge_cubit_test`, `domain_purity_test` | `forge_cubit.dart`, `composition_root.dart`, `formats.dart` | QA GO |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|------------------|------------------------|
| 2026-09-07 | Script : `raw/` et `upscaled/` dans le dossier de sortie, supprimés sauf `--keep` | temp système, toujours supprimés | persistance |
| 2026-09-07 | Script : `subprocess.run` bloquant, pas d'annulation | `Process.start` + `kill()` sur annulation | AC-5 |
| 2026-09-07 | Script : fichier de sortie supposé présent | vérifié, sinon échec en douceur | AC-3 |
| 2026-09-07 | Pipeline provisoire en `async*` | orchestrateur sur `StreamController` avec flag d'annulation (un `async*` ne peut pas interrompre un `await` en cours) | AC-5 |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| Annulation pendant l'écriture du ZIP : fichier partiel possible dans `outputDir` | AC-5 (aucun événement émis) | écrire dans `<nom>.zip.part` puis renommer | |
| `message` d'échec upscayl journalisé seulement (pas dans l'UI) | AC-3 | bouton « Détails » si le besoin apparaît | |
| Sandbox macOS : issue inconnue avant le run réel | variante ci-dessus | STOP + décision utilisateur si refus | |

## Validation finale / preuves

- [x] `dart format .`
- [x] `flutter analyze`
- [x] `flutter test`
- [x] Design canonique figé ou `N/A`
- [x] QA exécutée : bout en bout **réel** avec le vrai `upscayl-bin` via l'orchestrateur (hors suite, hors sandbox, ci-dessous) ; le run dans l'app sandboxée reste à faire par l'utilisateur

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-07 | GO | aucun — 8/8 ACs, 138 tests verts (14 orchestrateur, 5 runner, 1 workspace, Cubit/page adaptés), upscale réel de bout en bout concluant, build macOS vert. **Réserve hors QA** : exécution depuis l'app sandboxée non vérifiée (variante à deux issues, décision utilisateur si refus) | `ce8d5fa` |

### Preuves collées

```
$ dart format .
Formatted 93 files (0 changed) in 0.22 seconds.
$ flutter analyze
No issues found! (ran in 3.2s)
$ flutter test
00:03 +138: All tests passed!
$ flutter build macos --debug
✓ Built build/macos/Build/Products/Debug/proxyforge.app
```

Bout en bout réel (test jetable, `ForgeOrchestrator` + gateway, cache, `TempWorkspace`, `ProcessUpscaleRunner` sur `/Applications/Upscayl.app/Contents/Resources/bin/upscayl-bin`, `ArchiveZipWriter` — non versionné) :

```
+7 ms     ParseCompleted(1, 1, [])                      1 Delver of Secrets (ISD) 51
+371 ms   ResolveCompleted([])
+382 ms   DownloadProgress(2, 2, 2)                     2 faces, toutes depuis le cache
+400 ms   UpscaleStarted(upscayl-standard-4x, ×2)
+23 245 ms UpscaleCompleted()                           ≈ 11 s / image sur le GPU
+23 332 ms ZipCompleted(upscaled.zip, 2, 10 971 463)

upscaled.zip :
  Delver of Secrets Insectile Aberration.png          1490×2080 px   ← 745×1040 × 2
  Delver of Secrets Insectile Aberration (back).png   1490×2080 px
```

Le dossier de travail temporaire a été supprimé après le ZIP (`dispose()`).

## Hors scope

- Progression fine de l'upscale (le binaire n'en donne pas en mode dossier).
- Persistance des réglages, taille de fenêtre, distribution signée.

## Artefacts temporaires

- `plans/orchestrator/` : gitignored.
