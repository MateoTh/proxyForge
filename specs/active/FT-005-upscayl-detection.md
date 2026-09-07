---
id: FT-005
title: "Détection d'Upscayl — chemins par OS, PATH, override .app ou binaire, modèles dynamiques"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-002]
evolves: ""
created: 2026-09-07
updated: 2026-09-07
started: 2026-09-07
completed: 2026-09-07
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-005 : Détection d'Upscayl

## Contexte

FT-002 câble `UnavailableUpscaylLocator` (→ toujours « Upscayl introuvable »).
Le brief impose de **détecter** une installation existante, jamais de
l'embarquer (AGPL, licences des modèles) — décision réaffirmée par
l'utilisateur le 2026-09-07 (« détection seule », pas de téléchargement à la
demande). Faits relevés : `refs/proxyforge/NOTES-FT-005-upscayl.md` —
binaire sous `/Applications/Upscayl.app/Contents/Resources/bin/upscayl-bin`,
7 modèles `.param`, rien dans le `PATH`, et le sélecteur macOS ne descend pas
dans un `.app` : l'override manuel doit accepter le paquet lui-même.

## Objectif

Un `UpscaylLocator` réel, dont toute la logique est **pure** (domaine) et
testée sans disque, qui remplit `UpscaylDetected` avec le chemin affichable,
le binaire, le dossier des modèles et la liste dynamique des modèles ; et un
Cubit qui re-détecte quand l'utilisateur désigne Upscayl à la main.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-005-upscayl-detection.md` | Source de vérité |
| 2 | Brief | `refs/proxyforge/PORTAGE.md` § 5 (détection par OS, `.param` dynamiques, chemins > 256 car. Windows) | Contraintes |
| 3 | UX / maquette | FT-002 (indicateur Upscayl, panneau Réglages) | Aucun nouvel écran |
| 4 | Script de référence | `refs/proxyforge/proxyforge.py` `find_upscayl` (l. 248-266) | Comportement de référence |
| 4 | Notes machine | `refs/proxyforge/NOTES-FT-005-upscayl.md` | Fixtures |

## Référence design canonique (si UI)

`N/A` — aucun écran nouveau ; l'indicateur et le panneau Réglages de FT-002
sont réutilisés tels quels (contrat UI FT-002).

## Contrat UI / copy / responsive (si UI)

`N/A` (FT-002). Une seule précision : le chemin affiché pour une détection
automatique est le **paquet / dossier d'installation** (`/Applications/Upscayl.app`,
`C:\Program Files\Upscayl`), pas le binaire — comme la maquette.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| `HostOs` | | `macos` | candidats : `/Applications/Upscayl.app` puis `$HOME/Applications/Upscayl.app`, chacun avec `Contents/Resources/bin/upscayl-bin` puis `Contents/Resources/app.asar.unpacked/resources/mac/bin/upscayl-bin` ; affichage = le `.app` | AC-1 |
| `HostOs` | | `windows` | candidats : `%PROGRAMFILES%\Upscayl\resources\bin\upscayl-bin.exe` puis `%LOCALAPPDATA%\Programs\Upscayl\resources\bin\upscayl-bin.exe` (repli littéral `C:\Program Files` si la variable manque) ; affichage = dossier `Upscayl` (parent de `resources`) ; séparateur `\` | AC-2 |
| `HostOs` | | `linux` | aucun candidat d'installation ; `PATH` seulement | AC-3 |
| Repli `PATH` | | tous OS | pour chaque dossier de `PATH` (séparateur `:` / `;`) : `upscayl-bin` puis `realesrgan-ncnn-vulkan` (`.exe` sous Windows) ; modèles = `<dossier>/models` ; affichage = chemin du binaire | AC-3 |
| Candidat | dossier `models` | absent | candidat **rejeté** (comme le script), on passe au suivant | AC-4 |
| Candidat | dossier `models` | présent, aucun `.param` | **détecté**, `models = []` (l'installation existe ; le menu affiche « — », `model` reste `null`) | AC-4 |
| Modèles | fichiers | `*.param` | nom sans extension, **triés**, non récursif ; les autres fichiers (`.bin`, …) ignorés | AC-1 |
| Override | forme | chemin finissant par `.app` (insensible à la casse) | résolu **dans** le paquet avec les mêmes sous-chemins que macOS ; affichage = l'override | AC-5 |
| Override | forme | autre chemin existant | traité comme le binaire ; `models` = `<parent>/../models` (règle du script : `bin_path.parent.parent / models`) puis `<parent>/models` (règle PATH) | AC-5 |
| Override | résolution | échoue | **`missing`** — pas de repli silencieux sur la détection automatique : l'utilisateur a désigné quelque chose, il doit voir que ça ne marche pas | AC-5 |
| Override | valeur | `null` | détection automatique | AC-1 |
| `UpscaylDetected` | champs | `path` (affichage), `binaryPath`, `modelsDir`, `models` | tous renseignés ; `path` est ce que FT-002 affiche | AC-1 |
| Cubit | `chooseUpscaylManually` | chemin choisi | enregistre l'override **et re-détecte** ; `upscayl`, `model` mis à jour (`_defaultModel`) | AC-6 |
| Cubit | `start` | | passe `settings.upscaylOverride` au locator | AC-6 |
| Sandbox macOS | lecture `/Applications` | | lisible depuis le sandbox (dossier système) ; `$HOME/Applications` aussi. Le **lancement** du binaire n'est pas dans ce chantier | hors scope |

## Persistance / offline

`N/A` (l'override vit dans `ForgeSettings`, en mémoire — FT-002).

## Critères d'acceptation

- [x] AC-1 macOS : l'installation standard est détectée (`path` = `/Applications/Upscayl.app`, `binaryPath` = `…/Contents/Resources/bin/upscayl-bin`, `modelsDir` = `…/Contents/Resources/models`, `models` = les 7 noms réels triés) ; la variante `app.asar.unpacked` et `$HOME/Applications` aussi.
- [x] AC-2 Windows : `%PROGRAMFILES%` puis `%LOCALAPPDATA%\Programs`, chemins avec `\`, affichage = dossier d'installation.
- [x] AC-3 `PATH` : repli sur `upscayl-bin` puis `realesrgan-ncnn-vulkan` dans les dossiers du `PATH` (avec `.exe` sous Windows) ; rien nulle part → `UpscaylMissing`.
- [x] AC-4 Modèles : dossier `models` absent → candidat rejeté ; présent sans `.param` → détecté avec `models` vide ; seuls les `.param` comptent, triés.
- [x] AC-5 Override : un `.app` est résolu dedans ; un binaire est accepté avec ses modèles ; un override invalide → `missing` sans repli automatique.
- [x] AC-6 Cubit : `start` transmet l'override ; « Choisir manuellement… » re-détecte et rafraîchit statut + modèle par défaut ; un sélecteur annulé ne change rien.
- [x] AC-7 Données : `IoFileProbe` répond `exists` pour fichier **et** dossier, et `listFiles` renvoie les noms de fichiers (pas les dossiers) d'un répertoire, `[]` s'il n'existe pas.
- [x] AC-8 Câblage : `composition_root` utilise le locator réel ; `UnavailableUpscaylLocator` supprimé ; dette FT-002 levée ; garde de pureté du domaine verte (`HostOs` maison, pas de `TargetPlatform` en domaine).

## Cible de convergence

### Architecture cible

```
lib/features/forge/
├── domain/
│   ├── models/host_os.dart            # enum HostOs { macos, windows, linux }
│   ├── models/upscayl_status.dart     # UpscaylDetected += binaryPath, modelsDir
│   ├── ports/file_probe.dart          # exists(path), listFiles(dir)
│   ├── ports/upscayl_locator.dart     # detect({String? override})
│   └── upscayl_resolver.dart          # UpscaylResolver implements UpscaylLocator (pur)
├── data/
│   ├── io_file_probe.dart             # dart:io
│   └── provisional/unavailable_upscayl_locator.dart   # SUPPRIMÉ
└── presentation/cubit/forge_cubit.dart  # start / chooseUpscaylManually
lib/app/composition_root.dart            # UpscaylResolver(IoFileProbe(), hostOs, Platform.environment)
```

### Reliquats / dépréciations

- `UnavailableUpscaylLocator` supprimé ; ligne « Levée le » du registre des
  dettes FT-002 renseignée.

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| 1–5 | domaine | `domain/upscayl_resolver.dart`, `domain/models/host_os.dart`, `domain/ports/file_probe.dart` | créer |
| 1,6 | domaine | `domain/models/upscayl_status.dart`, `domain/ports/upscayl_locator.dart` | étendre |
| 6 | présentation | `presentation/cubit/forge_cubit.dart` | étendre (`start`, `chooseUpscaylManually`) |
| 7 | données | `data/io_file_probe.dart` | créer |
| 8 | données | `data/provisional/unavailable_upscayl_locator.dart` | supprimer |
| 8 | app | `lib/app/composition_root.dart` | câbler |
| 6 | test | `test/support/forge_fakes.dart` | `detectedUpscayl` complet, mock `detect(override:)` |

## Précédents réutilisés

| Mécanisme | Précédent (fichier:lignes) | Réutilisé tel quel / étendu / aucun |
|-----------|----------------------------|--------------------------------------|
| Candidats macOS + `models = bin.parent.parent / models` + repli `PATH` | `proxyforge.py:248-266` | étendu : `$HOME/Applications`, Windows, override |
| Port + impl I/O séparés | FT-002 (`FileRevealer` / `ProcessFileRevealer`) | pattern |
| `_defaultModel` | `forge_cubit.dart` (FT-002) | tel quel |

## Scénarios BDD de cadrage

### Couche domaine — UpscaylResolver

```gherkin
Feature: UpscaylResolver

  Scenario: AC-1 - Standard macOS install
    Given a macOS probe where /Applications/Upscayl.app/Contents/Resources/bin/upscayl-bin exists
      and /Applications/Upscayl.app/Contents/Resources/models lists the 7 real .param files plus their .bin twins
    When detect() runs
    Then UpscaylDetected(path "/Applications/Upscayl.app", binaryPath ".../bin/upscayl-bin", modelsDir ".../models",
      models [digital-art-4x, high-fidelity-4x, remacri-4x, ultramix-balanced-4x, ultrasharp-4x, upscayl-lite-4x, upscayl-standard-4x])

  Scenario: AC-1 - asar variant and ~/Applications
    Given only /Users/me/Applications/Upscayl.app/Contents/Resources/app.asar.unpacked/resources/mac/bin/upscayl-bin exists with a models dir
    When detect() runs
    Then path is "/Users/me/Applications/Upscayl.app" and binaryPath is the asar path

  Scenario: AC-2 - Windows Program Files then LOCALAPPDATA
    Given a windows probe with PROGRAMFILES "C:\Program Files" and the binary under it
    Then path is "C:\Program Files\Upscayl", binaryPath ends with "\resources\bin\upscayl-bin.exe"
    Given only %LOCALAPPDATA%\Programs\Upscayl\resources\bin\upscayl-bin.exe exists
    Then path is "C:\Users\me\AppData\Local\Programs\Upscayl"

  Scenario: AC-3 - PATH fallback and nothing at all
    Given a linux probe with PATH "/usr/bin:/opt/homebrew/bin" and /opt/homebrew/bin/realesrgan-ncnn-vulkan + /opt/homebrew/bin/models
    Then path and binaryPath are "/opt/homebrew/bin/realesrgan-ncnn-vulkan", modelsDir "/opt/homebrew/bin/models"
    Given a probe where nothing exists
    Then the result is UpscaylMissing

  Scenario: AC-4 - Models directory rules
    Given the standard binary exists but no models dir, and a PATH binary with models
    Then the PATH binary wins
    Given the standard binary and an empty models dir
    Then detected with models []
    Given a models dir with foo.param, foo.bin, README.md, bar.param
    Then models are [bar, foo]

  Scenario: AC-5 - Override
    Given override "/Volumes/Apps/Upscayl.app" whose Contents/Resources/bin/upscayl-bin exists with models
    Then path is the override and binaryPath is inside it
    Given override "/opt/tools/bin/upscayl-bin" existing with /opt/tools/models
    Then binaryPath is the override, modelsDir "/opt/tools/models"
    Given override "/opt/tools/upscayl-bin" existing with /opt/tools/models (sibling rule)
    Then modelsDir "/opt/tools/models"
    Given override "/nowhere/Upscayl.app" while the standard install exists
    Then the result is UpscaylMissing
```

### Couche présentation — ForgeCubit

```gherkin
Feature: ForgeCubit upscayl

  Scenario: AC-6 - start passes the override to the locator
    Given initial settings with upscaylOverride "/x/Upscayl.app"
    When start runs
    Then locator.detect(override: "/x/Upscayl.app") was called

  Scenario: AC-6 - Manual choice re-detects and refreshes the model
    Given a started cubit with Upscayl missing and a picker returning "/x/Upscayl.app"
      and a locator answering detected([remacri-4x, upscayl-standard-4x]) for that override
    When the user chooses manually
    Then settings.upscaylOverride is "/x/Upscayl.app", upscayl is detected and settings.model is "upscayl-standard-4x"

  Scenario: AC-6 - Cancelled picker changes nothing
    When the picker returns null
    Then detect is not called again and settings are unchanged
```

### Couche données — IoFileProbe

```gherkin
Feature: IoFileProbe

  Scenario: AC-7 - exists and listFiles on a temp dir
    Given a temp dir with a.param, a.bin and a sub-directory
    Then exists(dir) and exists(dir/a.param) are true, exists(dir/nope) is false
    And listFiles(dir) is [a.bin, a.param] (files only, sorted), listFiles(dir/nope) is []
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `upscayl_resolver.dart` | domaine | `test/features/forge/domain/upscayl_resolver_test.dart` | 12 cas AC-1..5 |
| `forge_cubit.dart` | bloc_test | `forge_cubit_test.dart` (groupe « upscayl ») | 3 cas AC-6 |
| `io_file_probe.dart` | données | `test/features/forge/data/io_file_probe_test.dart` | AC-7 |
| `domain/**` | garde | `domain_purity_test.dart` | AC-8 |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests | Code | Preuves |
|----|------------|---------------|-------|------|---------|
| 1–5 | FT-002 | Resolver ×5 groupes | `upscayl_resolver_test` | `upscayl_resolver.dart`, `host_os.dart`, `file_probe.dart`, `upscayl_status.dart` | QA GO |
| 6 | FT-002 | Cubit ×3 | `forge_cubit_test` | `forge_cubit.dart`, `upscayl_locator.dart` | QA GO |
| 7 | — | Probe ×1 | `io_file_probe_test` | `io_file_probe.dart` | QA GO |
| 8 | — | garde | `domain_purity_test` | `composition_root.dart` | QA GO |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|------------------|------------------------|
| 2026-09-07 | Script : seul `/Applications` et `PATH` | + `$HOME/Applications`, Windows (`PROGRAMFILES`, `LOCALAPPDATA`), override `.app` | variantes |
| 2026-09-07 | Script : `models` obligatoire, sinon candidat rejeté (conservé) ; rien sur le dossier vide | dossier vide → détecté, `models = []` | AC-4 |
| 2026-09-07 | Option « télécharger à la demande » proposée | écartée par l'utilisateur (détection seule) | § Contexte |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| Exécution du binaire depuis l'app sandboxée non vérifiée | détection seule ici | chantier upscale (FT-007) : premier `Process.run` réel, décision sandbox à consigner | |

## Validation finale / preuves

- [x] `dart format .`
- [x] `flutter analyze`
- [x] `flutter test`
- [x] Design canonique figé ou `N/A`
- [x] QA exécutée — détection réelle prouvée hors GUI (résolveur + `IoFileProbe` sur cette machine, ci-dessous) ; la vérification visuelle dans l'app (`flutter run -d macos`) reste à faire par l'utilisateur au prochain lancement

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-07 | GO | aucun — 8/8 ACs, 78 tests verts (15 `upscayl_resolver`, 1 `io_file_probe`, 3 Cubit FT-005, garde de pureté), détection réelle vérifiée sur la machine de dev, build macOS debug vert | `3a08c77` |

### Preuves collées

```
$ dart format .
Formatted 62 files (0 changed) in 0.16 seconds.
$ flutter analyze
No issues found! (ran in 3.0s)
$ flutter test
All tests passed! (78, 4 s)
$ flutter build macos --debug
✓ Built build/macos/Build/Products/Debug/proxyforge.app
```

Détection réelle (test jetable, `UpscaylResolver` + `IoFileProbe`, non versionné) :

```
AUTO   UpscaylDetected(/Applications/Upscayl.app,
         /Applications/Upscayl.app/Contents/Resources/bin/upscayl-bin,
         /Applications/Upscayl.app/Contents/Resources/models,
         [digital-art-4x, high-fidelity-4x, remacri-4x, ultramix-balanced-4x,
          ultrasharp-4x, upscayl-lite-4x, upscayl-standard-4x])
VIAAPP /Applications/Upscayl.app — 7 modèles      (override = le .app)
VIABIN …/Contents/Resources/models                (override = le binaire)
BAD    UpscaylMissing()                            (override invalide, pas de repli)
```

## Hors scope

- Lancer `upscayl-bin` (arguments, dossier in/out, limite 256 caractères
  Windows, échec en douceur) → chantier upscale.
- Téléchargement / embarquement d'Upscayl — écartés.
- Persistance de l'override.

## Artefacts temporaires

- `refs/proxyforge/NOTES-FT-005-upscayl.md` : notes de cadrage, absorbées par
  cette spec → à purger en P7 (les faits sont ici).
