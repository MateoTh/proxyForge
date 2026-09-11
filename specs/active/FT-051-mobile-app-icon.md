---
id: FT-051
title: "Icône d'application mobile : iOS (carré plein) et Android (mipmaps + icône adaptative + monochrome)"
status: done
priority: medium
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [EN-001, FT-042, FT-039]
evolves: "FT-042 (générateur d'icône étendu aux cibles mobiles)"
created: 2026-09-11
updated: 2026-09-11
started: 2026-09-11
completed: 2026-09-11
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-051 : Icône d'application (iOS + Android)

## Contexte

Les projets `ios/` et `android/` générés par EN-001 portent encore l'icône
Flutter par défaut (le F bleu), ce qui fait « proof of concept » sur l'écran
d'accueil. Le desktop a déjà son icône (FT-042) et son générateur
`tool/gen_icon.swift` (CoreGraphics, sans dépendance) qui dessine le logo
figé : carte blanche arrondie + grille 3×3 violette **sans la cellule
centrale**, repère 64×64 de `refs/identity/proxyforge-mark.svg`.

Chaque plateforme impose une composition différente, donc **le même dessin,
trois habillages** :

| Cible | Habillage | Pourquoi |
|-------|-----------|----------|
| macOS (existant) | squircle violet, rayon 22,5 %, logo à 70 % | le système n'arrondit pas |
| iOS | **carré plein** violet, logo à 70 % | iOS applique lui-même le masque arrondi ; une icône déjà arrondie ou transparente est rejetée / mal rendue |
| Android (legacy) | carré plein violet, logo à 70 % | `mipmap/ic_launcher.png`, masqué par le lanceur |
| Android (adaptatif) | fond violet **séparé** du logo, logo à 55 % sur fond transparent | le lanceur anime les deux couches et masque jusqu'à 72/108 ; le contenu doit tenir dans la zone sûre |
| Android (monochrome) | logo seul en blanc opaque, cellules évidées | icône thématique Android 13+ ; le système applique sa teinte |

## Objectif

Remplacer les icônes par défaut sur les deux plateformes avec le logo figé,
en étendant le générateur existant plutôt qu'en ajoutant un outil.

## Référence design canonique

| Élément | Réf | Contrat |
|---------|-----|---------|
| Logo | `refs/identity/proxyforge-mark.svg`, FT-042 | repère 64×64 : carte `6,5,52,54` r10 blanche ; 8 cellules `9×12` r1 violettes aux positions de la grille 3×3 sans le centre |
| Violet | `ForgeColors.pr` (FT-038) | `#7C5CF0` |

## Contrat UI / copy / responsive

`N/A` (asset, aucune copy).

## Invariants de cohérence

- Un seul dessin, un seul générateur : toute retouche du logo se répercute sur les cinq habillages par régénération.
- Le violet est exactement celui de l'accent de l'app (`#7C5CF0`).

## Variantes de domaine

`N/A`.

## Critères d'acceptation

- [x] AC-1 : `tool/gen_icon.swift` accepte un **mode** (`squircle`, `square`, `logo`) ; sans argument il rend le squircle macOS comme avant (FT-042 non régressé).
- [x] AC-2 : les 15 fichiers de `ios/Runner/Assets.xcassets/AppIcon.appiconset/` sont régénérés en mode `square`, chacun aux dimensions carrées exactes déclarées par `Contents.json` (20 → 1024), **sans canal alpha transparent** sur l'icône 1024 (règle App Store).
- [x] AC-3 : les cinq `mipmap-{m,h,xh,xxh,xxxh}dpi/ic_launcher.png` sont régénérés en mode `square` aux tailles 48 / 72 / 96 / 144 / 192.
- [x] AC-4 : l'icône adaptative existe : `mipmap-anydpi-v26/ic_launcher.xml` déclare `background` (couleur `@color/ic_launcher_background` = `#7C5CF0`), `foreground` (`@mipmap/ic_launcher_foreground`) et `monochrome` ; les `ic_launcher_foreground.png` et `ic_launcher_monochrome.png` existent aux cinq densités, à 108 dp (108 / 162 / 216 / 324 / 432).
- [x] AC-5 : `values/ic_launcher_background.xml` définit la couleur ; le manifeste continue de pointer `@mipmap/ic_launcher` (inchangé).
- [x] AC-6 : un test lit les en-têtes PNG et vérifie toutes les dimensions ci-dessus ainsi que la présence des XML ; `flutter analyze` propre, `flutter test` vert, `dart format` sans diff.

## Cible de convergence

### Architecture cible

- `tool/gen_icon.swift` : un générateur, quatre modes, appelé par `tool/gen_mobile_icons.sh` qui écrit les 30 fichiers.

### Reliquats / dépréciations

- Icône Windows (`.ico`) : toujours hors scope (dette FT-042 inchangée).
- Le générateur dépend de Swift / CoreGraphics, donc de macOS. Acceptable : c'est déjà le cas depuis FT-042 et la machine de build est un Mac.

## Spécification technique

### Fichiers impactés

| AC | Zone | Fichier | Action |
|----|------|---------|--------|
| AC-1 | Outillage | `tool/gen_icon.swift` | Argument de mode |
| AC-2..4 | Outillage | `tool/gen_mobile_icons.sh` | Nouveau : régénère les 30 PNG |
| AC-2 | iOS | `ios/Runner/Assets.xcassets/AppIcon.appiconset/*.png` | Régénérés |
| AC-3/4 | Android | `android/app/src/main/res/mipmap-*/ic_launcher*.png` | Régénérés / créés |
| AC-4 | Android | `android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml` | Nouveau |
| AC-5 | Android | `android/app/src/main/res/values/ic_launcher_background.xml` | Nouveau |
| AC-6 | Tests | `test/app/app_icon_test.dart` | Nouveau |
| doc | — | `README.md` | Note de régénération étendue au mobile |

## Précédents réutilisés

| Mécanisme | Précédent | Réutilisé tel quel / étendu |
|-----------|-----------|------------------------------|
| Dessin du logo (CoreGraphics) | `tool/gen_icon.swift` (FT-042) | Étendu d'un paramètre de mode |
| Downscale par `sips` | `tool/gen_icon.swift` + FT-042 | Abandonné : chaque taille est **rendue** directement (net aux petites tailles) |
| Test qui lit des fichiers de plateforme | `test/app/platform_files_test.dart` (EN-001) | Pattern repris (en-têtes PNG) |

## Scénarios BDD de cadrage

```gherkin
Feature: Icônes d'application mobiles

  Scenario: AC-2 - The iOS icon set matches its catalogue
    Given ios/Runner/Assets.xcassets/AppIcon.appiconset/Contents.json
    Then every declared filename exists and is a square PNG of size × scale
    And the 1024 icon has no alpha channel

  Scenario: AC-3 - Legacy Android launcher icons
    Then mipmap-{m,h,xh,xxh,xxxh}dpi/ic_launcher.png are 48, 72, 96, 144 and 192 px square

  Scenario: AC-4 - Adaptive icon
    Then mipmap-anydpi-v26/ic_launcher.xml declares background, foreground and monochrome
    And ic_launcher_foreground.png and ic_launcher_monochrome.png are 108, 162, 216, 324 and 432 px square

  Scenario: AC-5 - Background colour
    Then values/ic_launcher_background.xml defines #7C5CF0
```

## Tests requis

| Fichier impacté | Couche de test | Fichier de test | Cas minimum |
|-----------------|----------------|-----------------|-------------|
| Assets iOS / Android | App | `test/app/app_icon_test.dart` | AC-2, AC-3, AC-4, AC-5 |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Scénarios BDD | Tests | Code | Preuves |
|----|---------------|-------|------|---------|
| AC-1 | — | — | `gen_icon.swift` | exécution du script |
| AC-2 | iOS icon set | `app_icon_test` | PNG régénérés | `flutter test` |
| AC-3 | Legacy | idem | idem | idem |
| AC-4 | Adaptive | idem | XML + PNG | idem |
| AC-5 | Background | idem | XML | idem |
| AC-6 | — | tous | — | `analyze`, `format`, `test` |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts |
|------|---------------------|-------------------|---------|
| 2026-09-11 | Squircle pour toutes les cibles (FT-042) | iOS et Android legacy en **carré plein** : les deux systèmes appliquent leur propre masque | AC-2, AC-3 |
| 2026-09-11 | Downscale `sips` depuis le 1024 | Chaque taille **rendue** directement | Netteté en 20–48 px |
| 2026-09-11 | Modes `adaptive` et `monochrome` distincts | Un seul mode `logo` : les deux couches ont le **même** dessin (logo blanc, cellules évidées), seul le nom de fichier diffère | AC-1, `gen_icon.swift` |

## Registre des dettes

| Dette | Substitution | Retour | Levée |
|-------|--------------|--------|-------|
| Icône Windows `.ico` | — | Phase 2.2 (dette FT-042) | — |
| Générateur lié à macOS (Swift / CoreGraphics) | La machine de build est un Mac | Réécrire en Dart + `image` si besoin | — |
| Lanceurs Android 21–25 (sans icône adaptative) : carré plein non arrondi | Marginal (Android 8 est de 2017) ; l'icône reste lisible | — | — |

## Validation finale / preuves

- [x] `dart format .`
- [x] `flutter analyze`
- [x] `flutter test`
- [x] Design canonique figé
- [x] QA exécutée
- [x] Rendus inspectés : iOS 1024, aperçu adaptatif masqué à 72/108, macOS 256 (non régressé)

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-11 | **GO** | Aucun. Le test vérifie aussi le **contenu** (pixels) : les icônes Flutter par défaut avaient déjà les bonnes dimensions, une vérification de taille seule n'aurait rien prouvé. | `6711d6c` |

```
$ tool/gen_mobile_icons.sh
(30 PNG mobiles + 7 macOS)

$ dart format .
Formatted 217 files (1 changed)

$ flutter analyze
No issues found! (ran in 4.4s)

$ flutter test
00:13 +493: All tests passed!
```

Nouveau test : `test/app/app_icon_test.dart` (9).
Suite : 484 → 493 tests.

## Hors scope

- Écran de lancement (splash) iOS / Android.
- Icône Windows.

## Artefacts temporaires

- Aucun.
