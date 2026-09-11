---
id: FT-041
title: "Version unifiée : l'écran À-propos lit la version depuis le bundle (pubspec) via package_info_plus"
status: done
priority: low
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-036]
evolves: "FT-036 (appVersion/appBuild en dur → source unique pubspec)"
created: 2026-09-11
updated: 2026-09-11
started: 2026-09-11
completed: 2026-09-11
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-041 : Version unifiée depuis pubspec

## Contexte

Phase 1.2 de la mise en prod (`refs/desktop-release/PLAN.md`). FT-036 a codé
`appVersion`/`appBuild` **en dur** dans `app_info.dart`, dette de
désynchronisation avec `version:` de `pubspec.yaml` (seule source officielle,
déjà utilisée par le bundle natif et `tool/package_macos.sh`). Décision
utilisateur (2026-09-11) : unifier via **`package_info_plus`** (dépendance
approuvée) — lecture de la version compilée à l'exécution.

## Objectif

L'écran À-propos et la page de licences affichent la version **lue depuis le
bundle** (donc depuis `pubspec`), sans constante à maintenir à la main.

## Référence design canonique

`N/A` — aucun changement d'écran (l'À-propos existe, FT-036) ; seule la source
de la valeur change.

## Critères d'acceptation

- [x] AC-1 : `loadAppInfo(probe)` renseigne `appVersion` et `appBuild` à partir
      du `PackageInfo` rendu par `probe`.
- [x] AC-2 : `main()` appelle `loadAppInfo()` (sonde réelle
      `PackageInfo.fromPlatform`) avant `runApp`.
- [x] AC-3 : plus aucune version en dur dans `app_info.dart` (les valeurs de
      repli avant chargement sont neutres, non « 0.1.0 »).
- [x] AC-4 : l'écran À-propos et la page de licences consomment ces valeurs
      (call sites inchangés : `appVersion` / `appBuild`).

## Spécification technique

| AC | Fichier | Action |
|----|---------|--------|
| — | `pubspec.yaml` | dép. `package_info_plus` (fait) |
| AC-1,3 | `lib/app/app_info.dart` | `appVersion`/`appBuild` mutables + `loadAppInfo([probe])` |
| AC-2 | `lib/main.dart` | `await loadAppInfo();` avant `runApp` |

## Précédents réutilisés

| Mécanisme | Précédent | Réutilisé |
|-----------|-----------|-----------|
| Constantes d'identité | `app_info.dart` (FT-036) | étendu (version dynamique) |
| Version = pubspec | `tool/package_macos.sh` (sed sur pubspec) | même source, côté runtime |

## Scénarios BDD de cadrage

```gherkin
Feature: Version affichée = version du bundle

  Scenario: AC-1 - loadAppInfo lit la version
    Given une sonde rendant PackageInfo version 1.2.3 build 7
    When on appelle loadAppInfo(sonde)
    Then appVersion vaut 1.2.3 et appBuild vaut 7
```

## Tests requis

| Fichier | Test | Cas |
|---------|------|-----|
| `app_info.dart` | `test/app/app_info_test.dart` | `loadAppInfo` remplit version/build |

## Registre des dettes

Lève la dette FT-036 (`appVersion`/`appBuild` en dur).

## Validation finale / preuves

- [x] `dart format .` (exit 0)
- [x] `flutter analyze` (exit 0)
- [x] `flutter test` (exit 0, 364 verts)
- [x] `flutter build macos` (exit 0, plugin enregistré)
- [x] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-11 | **GO** | Aucun. `analyze` exit 0 ; `flutter test` 364 verts (app_info_test : loadAppInfo remplit version/build) ; `flutter build macos` exit 0 (package_info_plus enregistré). Bundle vérifié CFBundleShortVersionString=0.1.0 / CFBundleVersion=1 = `pubspec` → l'À-propos lira cette source unique. | `9af3769` |

## Hors scope

- Affichage du nom d'app / identifiant de paquet (dispo via PackageInfo, non
  requis ici).
