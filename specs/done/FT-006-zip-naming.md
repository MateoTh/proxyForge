---
id: FT-006
title: "Construction du ZIP — un fichier par exemplaire, nommage canonique, suffixe verso paramétré, pipeline provisoire complet sans upscale"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-002, FT-003, FT-004]
evolves: ""
created: 2026-09-07
updated: 2026-09-07
started: 2026-09-07
completed: 2026-09-07
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-006 : Construction du ZIP et nommage des fichiers

## Contexte

Étape 5 du pipeline. Le script (`build_zip`, l. 306-329) émet **un fichier
par exemplaire physique** (`<Nom> [n]<suffixe>.png`, `[n]` omis si quantité
1, suffixe verso en fin de nom) à partir d'un seul upscale par carte unique,
et assainit les noms avec `SANITIZE`. Le brief ajoute : suffixe verso
**paramétrable** (convention Proxxied non confirmée) et assainissement plus
strict sous Windows. Décision utilisateur (2026-09-07) : les fichiers portent
le **nom Scryfall canonique** (anglais), comme le script. Avec FT-003 et
FT-004 livrés, ce chantier rend le pipeline provisoire **complet sans
upscale** : « Forger » produit un vrai ZIP importable dans Proxxied.

## Objectif

Un planificateur pur qui transforme decklist + cartes résolues + images en
liste `(nom dans l'archive, fichier source)`, un écrivain ZIP réel, et le
pipeline provisoire qui enchaîne les cinq étapes en signalant honnêtement
l'upscale non disponible.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-006-zip-naming.md` | Source de vérité |
| 2 | Brief | `refs/proxyforge/PORTAGE.md` § 6, § « Point non résolu » | Contraintes |
| 3 | UX / maquette | FT-002 : bandeau succès, « Upscale ignoré », carte d'erreur | copy figée + extensions ci-dessous |
| 4 | Script | `proxyforge.py` `build_zip` (l. 306-329), `SANITIZE` (l. 57) | référence |

## Référence design canonique

`N/A` — aucun écran nouveau. Deux **extensions de copy** dans les gabarits
existants de FT-002 (même carte d'erreur, même section d'avertissement) :

## Contrat UI / copy (extensions)

| Écran | Libellé | Notes |
|-------|---------|-------|
| Terminé § Upscale ignoré | « upscayl a échoué, le ZIP contient les images brutes `745×1040`. » | inchangé — raison `failed` |
| Terminé § Upscale ignoré | « Upscayl introuvable, le ZIP contient les images brutes `745×1040`. » | raison `notInstalled` |
| Terminé § Upscale ignoré | « Cette version ne sait pas encore upscaler ; le ZIP contient les images brutes `745×1040`. » | raison `unavailable` — **provisoire**, supprimée à FT-007 |
| Erreur | « Écriture impossible » / « Le ZIP n'a pas pu être écrit dans `<chemin>` : `<cause>`. » | nouvelle cause `OutputWriteFailed`, sans « Réessayer » ? → **avec** « Réessayer » (disque plein, dossier verrouillé : réessayer a un sens) |
| Erreur | « Pipeline indisponible » | **supprimée** : le pipeline provisoire aboutit désormais |

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| Exemplaires | quantité | Σ des `qty` des entrées partageant une `CardKey` | **fusion par clé** : `4 Bolt` + `1 Bolt` → 5 fichiers `[1]`…`[5]` (le script produisait `Bolt [1..4]` **et** `Bolt`, avec collision possible) | AC-1 |
| Nom de base | | nom Scryfall canonique de la carte résolue | décision utilisateur ; `slug` FT-001 puis assainissement strict | AC-1, AC-4 |
| Index | quantité totale = 1 | pas de `[n]` | AC-1 |
| Index | quantité totale > 1 | ` [n]`, n de 1 à total | AC-1 |
| Face | `back` | suffixe `settings.backSuffix` **après** l'index (`Nom [2] (back).png`) ; vide autorisé (alors recto et verso porteraient le même nom → le verso reçoit ` (back)` quand même : un ZIP ne peut pas contenir deux fois le même nom) | AC-2 |
| Ordre | | par carte unique dans l'ordre de première apparition ; pour chaque face, tous les exemplaires (comme le script) | AC-1 |
| Carte non résolue | | absente du ZIP (déjà signalée « introuvable ») | AC-3 |
| Aucune carte résolue | | ZIP **vide** produit (0 fichier), les introuvables restent dans les avertissements — pas de nouvelle erreur (le script s'arrêtait sur « Aucune image résolue ») | AC-7 |
| Homonymes | deux clés → même nom de base | chaque clé **set+numéro** reçoit ` (SET NUMÉRO)` après le nom ; une clé par nom ne change pas | AC-5 |
| Assainissement | tous OS | `slug` (retire `<>:"/\|?*` + contrôle) **puis** : points et espaces finaux retirés, noms réservés Windows (`CON`, `PRN`, `AUX`, `NUL`, `COM1-9`, `LPT1-9`, insensible à la casse) préfixés `_` — toujours appliqué, le ZIP voyage | AC-4 |
| ZIP | chemin | `<outputDir>/<zipBaseName>.zip` ; dossier créé ; fichier existant **écrasé** (comme le script) | AC-6 |
| ZIP | compression | `store` (les PNG sont déjà compressés ; le script utilisait `compresslevel=1`) | AC-6 |
| ZIP | échec d'écriture (`FileSystemException`) | `Failed(OutputWriteFailed(path, reason))`, `retryable = true` | AC-7 |
| `UpscaleSkipReason` | | `unavailable` (nouveau, provisoire) | pipeline provisoire : étape 4 `skipped`, avertissement copy dédiée | AC-7 |
| `ForgeWarnings.upscaleSkipped` | type | `UpscaleSkipReason?` (était `bool`) | la copy dépend de la raison | AC-8 |
| `PipelineUnavailable` | | supprimé | plus aucun chemin ne l'émet | AC-7 |

## Persistance / offline

| Flux | Stockage | Succès | Échec | Notes |
|------|----------|--------|-------|-------|
| écriture ZIP | `<outputDir>/<base>.zip` (écrasement) | `ZipCompleted(path, fileCount, bytes)` | `OutputWriteFailed` | écriture en flux, une entrée à la fois |

## Critères d'acceptation

- [x] AC-1 Exemplaires : `1 Bolt` → `Lightning Bolt.png` ; `4 Bolt` → `Lightning Bolt [1..4].png` ; `4 Bolt` + `1 Bolt` (même clé) → `[1..5]` ; ordre : cartes dans l'ordre de première apparition, faces puis exemplaires.
- [x] AC-2 Verso : DFC ×2 → `Delver of Secrets  Insectile Aberration [1].png`, `[2].png`, puis `[1] (back).png`, `[2] (back).png` (le `//` a été retiré par `slug` et le double espace réduit → `Delver of Secrets Insectile Aberration`) ; suffixe `_back` honoré ; suffixe vide → ` (back)` forcé.
- [x] AC-3 Non résolue : une entrée introuvable ne produit aucun fichier et n'empêche pas les autres.
- [x] AC-4 Assainissement : `CON` → `_CON.png` ; `Name. ` → `Name.png` ; `A<b>:c` → `Abc.png` ; `Fire // Ice` → `Fire Ice.png`.
- [x] AC-5 Homonymes : `2ed-162` et `msc-806` (« Lightning Bolt ») → `Lightning Bolt (2ED 162).png` et `Lightning Bolt (MSC 806).png`.
- [x] AC-6 Écriture : l'archive relue contient exactement les noms planifiés avec les octets des sources ; `fileCount` et `bytes` justes ; dossier de sortie créé ; fichier existant écrasé.
- [x] AC-7 Pipeline provisoire : `… DownloadProgress → UpscaleSkipped(unavailable) → ZipStarted → ZipCompleted(<out>/<base>.zip, n, bytes)` ; échec d'écriture → `Failed(OutputWriteFailed)` ; `PipelineUnavailable` n'existe plus.
- [x] AC-8 Présentation : copy « Upscale ignoré » selon la raison (3 variantes) ; carte d'erreur « Écriture impossible » avec « Réessayer » ; compteur d'avertissements inchangé.
- [x] AC-9 Câblage : `ArchiveZipWriter` + `ZipPlanner` dans `ProvisionalPipeline` (renommé) ; garde de pureté verte.

## Cible de convergence

### Architecture cible

```
lib/features/forge/
├── domain/
│   ├── zip_naming.dart                 # zipFileName(+ qualifier), sanitizeZipName (strict)
│   ├── zip_planner.dart                # ZipPlanner.plan(entries, resolved, images, backSuffix) → List<ZipEntry>
│   ├── models/zip_entry.dart           # ZipEntry(arcname, sourcePath), ZipResult(path, fileCount, bytes)
│   ├── models/forge_failure.dart       # − PipelineUnavailable, + OutputWriteFailed
│   ├── pipeline/forge_event.dart       # UpscaleSkipReason.unavailable
│   └── ports/zip_writer.dart           # ZipWriter.write(zipPath, entries)
├── data/
│   ├── archive_zip_writer.dart         # package:archive, store, écriture en flux
│   └── provisional/provisional_pipeline.dart   # renommé depuis unavailable_pipeline ; 5 étapes
└── presentation/                       # formats (copy), forge_state (ForgeWarnings), warnings_panel
```

### Reliquats / dépréciations

- `unavailable_pipeline.dart` → `provisional_pipeline.dart` (`ProvisionalPipeline`).
- `PipelineUnavailable` et sa copy supprimés ; dette FT-002 « Pipeline
  indisponible » **levée** (la dette « stub pipeline » reste : l'upscale
  manque, FT-007).

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| 1–5 | domaine | `zip_naming.dart`, `zip_planner.dart`, `models/zip_entry.dart`, `ports/zip_writer.dart` | créer / étendre |
| 7 | domaine | `models/forge_failure.dart`, `pipeline/forge_event.dart` | étendre |
| 6 | données | `archive_zip_writer.dart` | créer |
| 7 | données | `provisional/provisional_pipeline.dart` | renommer + étendre |
| 8 | présentation | `formats.dart`, `cubit/forge_state.dart`, `cubit/forge_cubit.dart`, `widgets/warnings_panel.dart` | étendre |
| 9 | app | `composition_root.dart` | câbler |

## Précédents réutilisés

| Mécanisme | Précédent (fichier:lignes) | Réutilisé tel quel / étendu / aucun |
|-----------|----------------------------|--------------------------------------|
| `<Nom> [n]<suffixe>.png`, faces puis exemplaires | `proxyforge.py:306-329` | étendu : fusion par clé, homonymes, strict Windows |
| `zipFileName` | `domain/zip_naming.dart` (FT-002) | étendu (`qualifier`, assainissement strict) |
| `slug` | FT-001 | tel quel |
| Erreurs mappées en `ForgeFailure` dans le pipeline provisoire | FT-003 | pattern |

## Scénarios BDD de cadrage

### Couche domaine — ZipPlanner

```gherkin
Feature: ZipPlanner

  Scenario: AC-1 - Copies are numbered per unique card, merged across entries
    Given entries "4 Lightning Bolt (2ED) 162" and "1 Lightning Bolt (2ED) 162", the card resolved as "Lightning Bolt" with one face at /c/2ed-162.png
    When the plan is built with suffix " (back)"
    Then arcnames are "Lightning Bolt [1].png" … "Lightning Bolt [5].png", all from /c/2ed-162.png
    Given a single "1 Sol Ring (C21) 263"
    Then the arcname is "Sol Ring.png"

  Scenario: AC-2 - Double-faced card, faces then copies, suffix after the index
    Given "2 Delver of Secrets (ISD) 51" resolved with front /c/isd-51.png and back /c/isd-51-back.png
    Then arcnames are ["Delver of Secrets Insectile Aberration [1].png", "… [2].png", "… [1] (back).png", "… [2] (back).png"]
    Given suffix "_back" → "… [1]_back.png"
    Given suffix "" → "… [1] (back).png" (forced)

  Scenario: AC-3 - Unresolved entries are skipped
    Given two entries of which one is not in resolved
    Then only the resolved one yields files

  Scenario: AC-4 - Strict sanitizing
    Then plan names for cards named "CON", "Name. ", 'A<b>:c', "Fire // Ice" are "_CON.png", "Name.png", "Abc.png", "Fire Ice.png"

  Scenario: AC-5 - Homonyms are qualified by set and number
    Given 2ed-162 and msc-806 both resolved as "Lightning Bolt", qty 1 each
    Then arcnames are "Lightning Bolt (2ED 162).png" and "Lightning Bolt (MSC 806).png"
```

### Couche données — ArchiveZipWriter

```gherkin
Feature: ArchiveZipWriter
  Scenario: AC-6 - Round trip, overwrite, directory creation
    Given two source files with distinct bytes in a temp dir and a missing output dir
    When write(<out>/deck.zip, [a.png ← src1, b [1] (back).png ← src2]) runs
    Then the zip exists, decodes to exactly those two names with matching bytes, fileCount is 2, bytes equals the zip size
    When write runs again with a single entry
    Then the zip now holds exactly one file
```

### Couche données — ProvisionalPipeline

```gherkin
Feature: ProvisionalPipeline end to end (no upscale)
  Scenario: AC-7 - Five steps
    Given a resolver returning Bolt ×4 and a fake cache and a fake zip writer
    Then events are ParseCompleted, ResolveProgress, ResolveCompleted, DownloadProgress(1,1,0), UpscaleSkipped(unavailable), ZipStarted, ZipCompleted("/out/decklist.zip", 4, bytes)
    And the writer received arcnames "Lightning Bolt [1..4].png"
  Scenario: AC-7 - Write failure
    Given a zip writer throwing FileSystemException("Disk full", "/out/decklist.zip")
    Then the last event is Failed(OutputWriteFailed(path "/out/decklist.zip", reason contains "Disk full"))
```

### Couche présentation

```gherkin
Feature: Copy
  Scenario: AC-8 - Upscale skipped copy by reason
    Given a done state with upscaleSkipped = failed / notInstalled / unavailable
    Then the panel shows respectively "upscayl a échoué…", "Upscayl introuvable, le ZIP…", "Cette version ne sait pas encore upscaler…"
  Scenario: AC-8 - Output write failure card
    Given a failed state OutputWriteFailed("/out/deck.zip", "Disk full")
    Then it shows "Écriture impossible", a body containing "/out/deck.zip" and "Disk full", and "Réessayer"
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `zip_planner.dart`, `zip_naming.dart` | domaine | `test/features/forge/domain/zip_planner_test.dart` (+ `zip_naming_test.dart` inchangé vert) | 8 cas AC-1..5 |
| `archive_zip_writer.dart` | données | `test/features/forge/data/archive_zip_writer_test.dart` | AC-6 |
| `provisional_pipeline.dart` | données | `test/features/forge/data/provisional_pipeline_test.dart` (renommé) | AC-7 ×2 + existants |
| `formats.dart`, `warnings_panel.dart`, `forge_state.dart` | widget / unitaire | `forge_page_test.dart`, `formats_test.dart`, `forge_cubit_test.dart` | AC-8 |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests | Code | Preuves |
|----|------------|---------------|-------|------|---------|
| 1–5 | — | Planner ×5 | `zip_planner_test` | `zip_planner.dart`, `zip_naming.dart`, `zip_entry.dart` | QA GO |
| 6 | — | Writer ×1 | `archive_zip_writer_test` | `archive_zip_writer.dart` | QA GO |
| 7 | FT-002 bandeau succès | Pipeline ×2 | `provisional_pipeline_test` | `provisional_pipeline.dart`, `forge_failure.dart`, `forge_event.dart` | QA GO |
| 8 | extensions de copy | Copy ×2 | `forge_page_test`, `formats_test`, `forge_cubit_test` | `formats.dart`, `forge_state.dart`, `warnings_panel.dart` | QA GO |
| 9 | — | garde | `domain_purity_test` | `composition_root.dart` | QA GO |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|------------------|------------------------|
| 2026-09-07 | Script : numérotation par entrée de decklist | fusion par clé, numérotation sur le total | AC-1 |
| 2026-09-07 | Script : homonymes non gérés (collision) | qualificatif ` (SET NUMÉRO)` | AC-5 |
| 2026-09-07 | Script : `compresslevel=1` | `store` | AC-6 |
| 2026-09-07 | Nom depuis la decklist envisagé | nom Scryfall canonique (décision utilisateur) | § Contexte |
| 2026-09-07 | Copy « Pipeline indisponible » (FT-002, provisoire) | supprimée ; « Upscale ignoré » provisoire à la place | contrat UI |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| Copy « Cette version ne sait pas encore upscaler » (`UpscaleSkipReason.unavailable`) | AC-8 | FT-007 supprime la raison et la copy | 2026-09-07 (FT-007) |
| Convention recto/verso Proxxied non confirmée (suffixe par défaut ` (back)`) | réglage exposé (FT-002) | valider à l'import réel dans Proxxied | |

## Validation finale / preuves

- [x] `dart format .`
- [x] `flutter analyze`
- [x] `flutter test`
- [x] Design canonique figé ou `N/A`
- [x] QA exécutée (dont un ZIP **réel** produit de bout en bout et relu, hors suite)

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-07 | GO | aucun — 9/9 ACs, 126 tests verts (10 planificateur, 2 écrivain, 8 pipeline provisoire, copy page/formats/Cubit adaptés), ZIP réel produit de bout en bout et relu, build macOS vert | `e8a80b7` |

### Preuves collées

```
$ dart format .
Formatted 85 files (0 changed) in 0.21 seconds.
$ flutter analyze
No issues found! (ran in 3.1s)
$ flutter test
00:02 +126: All tests passed!
$ flutter build macos --debug
✓ Built build/macos/Build/Products/Debug/proxyforge.app
```

Bout en bout réel (test jetable, `ProvisionalPipeline` avec gateway, cache disque et écrivain réels, non versionné) — decklist de 6 lignes reconnues + « Deck » :

```
ParseCompleted(6, 7, [Deck]) → ResolveProgress(6, 1, 1)
→ ResolveCompleted([Slaughter Specialist (pmid) 999zz])
→ DownloadProgress 1/6 … 6/6 (0 depuis le cache, premier run)
→ UpscaleSkipped(unavailable) → ZipStarted → ZipCompleted(e2e.zip, 7, 11 314 139)

e2e.zip :
  Adrix and Nev, Twincasters [1].png                    ← « Adrix et Nev, jumemages » ×2, nom canonique
  Adrix and Nev, Twincasters [2].png
  Compost.png                                           ← (PLST) UDS-102, numéro non numérique
  Delver of Secrets Insectile Aberration.png            ← `//` retiré par slug
  Delver of Secrets Insectile Aberration (back).png     ← suffixe verso en fin de nom
  Lightning Bolt (2ED 162).png                          ← homonymes qualifiés
  Lightning Bolt (MSC 806).png
1 827 ms au total.
```

## Hors scope

- Upscale, orchestrateur définitif → FT-007.
- Import dans Proxxied (vérification de la convention verso, bleed) : validation manuelle par l'utilisateur.

## Artefacts temporaires

- `plans/zip-naming/` : gitignored.
