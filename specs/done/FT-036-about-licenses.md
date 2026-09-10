---
id: FT-036
title: "Écran À-propos / Licences : exposer version, attributions et licences (conformité AGPL) avant distribution"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-034]
evolves: ""
created: 2026-09-10
updated: 2026-09-10
started: 2026-09-10
completed: 2026-09-10
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-036 : Écran À-propos / Licences

## Contexte

Phase 1 de la mise en prod desktop (`refs/desktop-release/PLAN.md`). proxyforge
distribue dans son bundle le moteur `upscayl-bin` (**AGPL-3.0**) et les modèles
Real-ESRGAN (**BSD-3**). Distribuer le binaire **exige** de fournir les licences
et l'accès à la source correspondante. Les fichiers existent déjà dans le bundle
(`Resources/engine/licenses/…` mac, `engine\licenses\…` win) mais ne sont **pas
exposés dans l'UI** — obligation légale non satisfaite.

## Objectif

Un écran **À-propos / Licences** accessible depuis les Réglages, affichant : nom
+ version de l'app, copyright, attribution du moteur (upscayl-bin AGPL-3.0 + URL
source) et des modèles (BSD-3), et un accès aux **textes de licence complets**
(y compris les dépendances Flutter/Dart, via le registre de licences standard).

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-036-about-licenses.md` | Source de vérité |
| 2 | Plan release | `refs/desktop-release/PLAN.md` (Phase 1.1) | Intention |
| 3 | Obligation légale | AGPL-3.0 (upscayl-bin), BSD-3 (modèles) | Contenu à exposer |

## Référence design canonique (si UI)

`N/A` — **écran texte-only**, exemption de maquette **validée explicitement par
l'utilisateur le 2026-09-10** (« texte-only sans maquette »). Réutilise les
composants existants du panneau Réglages (`_Group`, `path()`, `ForgeText`,
`ForgeSecondaryButton`) ; aucun nouveau composant visuel. La liste complète des
licences utilise la page de licences **native Flutter** (`showLicensePage`).

## Contrat UI / copy / responsive (si UI)

| Écran | Copy figée | Blocs / ordre | Composants | Notes |
|-------|-----------|---------------|------------|-------|
| Réglages → onglet **Installation** | Groupe **« À propos »** en dernier | version+build, copyright, attribution moteur, bouton « Licences » | `_Group`, `ForgeSecondaryButton` | après « Format de la face arrière » |

Copy du groupe :
- Version : `proxyforge <appVersion> (build <appBuild>)` (mono).
- Copyright : `<appCopyright>` (ui, fg3).
- Attribution : `Moteur d'upscale : upscayl-bin (AGPL-3.0) · modèles Real-ESRGAN (BSD-3)`.
- Source : `Code source du moteur : github.com/upscayl/upscayl-ncnn` (mono, fg3).
- Bouton : `Licences` → ouvre `showLicensePage`.

## Variantes de domaine

| Entité | Champ | Valeur | Comportement | Preuve |
|--------|-------|--------|--------------|--------|
| Registre licences | entrées | upscayl-bin (AGPL-3.0), Real-ESRGAN models (BSD-3-Clause), proxyforge (NOTICE) | ajoutées à `LicenseRegistry`, visibles dans `showLicensePage` | `licenses_test` |

## Critères d'acceptation

- [x] AC-1 : l'onglet **Installation** des Réglages affiche un groupe « À propos »
      avec la version (`appVersion`/`appBuild`), le copyright et l'attribution
      moteur (mentionnant `AGPL-3.0` et `BSD-3`).
- [x] AC-2 : un bouton « Licences » y ouvre la page de licences native
      (`showLicensePage`).
- [x] AC-3 : au démarrage, `LicenseRegistry` reçoit les licences **upscayl-bin
      (AGPL-3.0)**, **Real-ESRGAN models (BSD-3-Clause)** et le **NOTICE**
      proxyforge, chacune avec son texte non vide chargé depuis les assets.
- [x] AC-4 : les textes de licence sont embarqués comme **assets** lisibles
      indépendamment de la plateforme (mac/win).

## Cible de convergence

### Architecture cible

- Constantes d'identité d'app dans `lib/app/app_info.dart` (nom, version, build,
  copyright).
- Enregistrement des licences tierces isolé et testable
  (`lib/app/licenses.dart`, chargeur d'asset injecté).

### Reliquats / dépréciations

- `appVersion`/`appBuild` **maintenus à la main** en attendant la Phase 1.2
  (unification depuis `pubspec`) — dette ci-dessous.

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| AC-4 | assets | `assets/licenses/{upscayl-bin-AGPL-3.0,Real-ESRGAN-models-BSD-3,NOTICE}.txt` | Copier depuis `third_party/engine/licenses` |
| AC-4 | conf | `pubspec.yaml` | Déclarer `assets/licenses/` |
| AC-1,2 | app | `lib/app/app_info.dart` | Constantes nom/version/build/copyright |
| AC-3 | app | `lib/app/licenses.dart` | `proxyforgeLicenses(AssetLoader)` async* |
| AC-3 | app | `lib/main.dart` | `LicenseRegistry.addLicense(...)` |
| AC-1,2 | présentation | `settings_panel.dart` | Groupe « À propos » + `onShowLicenses` |
| AC-2 | présentation | `forge_page.dart` | Câbler `onShowLicenses` → `showLicensePage` |

## Précédents réutilisés

| Mécanisme | Précédent | Réutilisé |
|-----------|-----------|-----------|
| Groupe de réglages | `settings_panel.dart` `_Group` | tel quel |
| Bouton secondaire | `ForgeSecondaryButton` | tel quel |
| Assets embarqués | `assets/backs/`, `assets/fonts/` (pubspec) | étendu |
| Version du moteur | `bundledEngineVersion` (FT-035) | affichée dans l'attribution |

## Scénarios BDD de cadrage

### Couche app

```gherkin
Feature: Enregistrement des licences tierces

  Scenario: AC-3 - les licences AGPL et BSD sont enregistrées avec leur texte
    Given un chargeur d'assets qui rend le texte de chaque licence
    When on énumère proxyforgeLicenses
    Then il y a une entrée "upscayl-bin (AGPL-3.0)" avec le texte AGPL
    And une entrée "Real-ESRGAN models (BSD-3-Clause)" avec le texte BSD
    And une entrée "proxyforge" avec le NOTICE
```

### Couche présentation

```gherkin
Feature: Réglages — À propos

  Scenario: AC-1 - le groupe À propos s'affiche
    Given les Réglages ouverts sur l'onglet Installation
    Then on voit la version, le copyright et l'attribution AGPL-3.0 / BSD-3
    And un bouton "Licences"
```

## Tests requis

| Fichier lib | Couche | Fichier de test | Cas minimum |
|-------------|--------|-----------------|-------------|
| `lib/app/licenses.dart` | app | `test/app/licenses_test.dart` | 3 entrées, paquets + texte |
| `settings_panel.dart` | présentation | `test/features/forge/presentation/forge_page_test.dart` | groupe À propos + bouton Licences |

## Matrice AC → BDD → unitaires → code → preuves

| AC | BDD | Tests | Code | Preuves |
|----|-----|-------|------|---------|
| AC-1 | À propos s'affiche | forge_page_test | settings_panel | (QA) |
| AC-2 | — | forge_page_test | forge_page | (QA) |
| AC-3 | licences enregistrées | licenses_test | licenses.dart | (QA) |
| AC-4 | — | (build) | pubspec + assets | (QA) |

## Registre des dettes

| Dette | Substitution | Retour | Levée |
|-------|--------------|--------|-------|
| `appVersion`/`appBuild` codés en dur | constantes uniques `app_info.dart` | Phase 1.2 : dériver de `pubspec` (dep `package_info_plus` à faire approuver) | — |

## Validation finale / preuves

- [x] `dart format .` (exit 0)
- [x] `flutter analyze` (exit 0 — No issues found!)
- [x] `flutter test` (exit 0 — 355 tests verts)
- [x] Design canonique figé ou `N/A` (`N/A`, exemption texte-only validée)
- [x] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-10 | **GO** | Aucun. `dart format` exit 0 ; `flutter analyze` exit 0 (No issues found!) ; `flutter test` exit 0 (355 verts) ; `flutter build macos --debug` exit 0. Assets de licence vérifiés présents dans `flutter_assets/assets/licenses/` du bundle. Groupe À-propos rendu + bouton Licences ouvrant `LicensePage` (test widget) ; licences AGPL/BSD/NOTICE enregistrées (test unitaire). Codes vérifiés séparément. | `f6b820e` |

## Hors scope

- Intégration au menu natif macOS (« About proxyforge » dans la barre de menus).
- Unification de la version depuis `pubspec` (Phase 1.2).
- Toute nouvelle dépendance (aucune : `showLicensePage`/`LicenseRegistry` sont
  dans `flutter`).

## Artefacts temporaires

- `plans/about-licenses/` : gitignored.
