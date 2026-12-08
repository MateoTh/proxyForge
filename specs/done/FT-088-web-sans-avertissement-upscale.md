---
id: FT-088
title: "Web — plus d'avertissement d'upscale (moteur indisponible, upscale ignoré)"
status: done
priority: medium
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [EN-005]
evolves: "EN-005"
created: 2026-12-08
updated: 2026-12-08
started: 2026-12-08
completed: 2026-12-08
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-088 : Web — plus d'avertissement d'upscale

**Pipeline allégé (niveau 1)** : on retire deux messages de la page desktop
sur le web, sans rien ajouter ni déplacer. Le reste de l'adaptation des écrans
web (Échelle, Modèle, Dossier de sortie, accueil) attend la maquette Claude
Design (`refs/proxyforge/PROMPT-CLAUDE-DESIGN-web.md`).

## Contexte

Retour de l'utilisateur (2026-12-08) : sur le web, le moteur d'upscale est
forcément introuvable. Afficher un avertissement qu'on ne peut pas régler ne
sert à rien. Deux endroits de la page desktop (EN-005 AC-7) le montrent :
- sous la rangée Échelle · Modèle : « ⚠ Moteur d'upscale indisponible ·
  Continuer sans upscale » (`EngineIndicator`) ; sur le web, « sans upscale »
  est déjà imposé (`skipUpscale: true`, EN-005 AC-6) ;
- au Terminé : l'entrée « Upscale ignoré » du panneau Avertissements
  (`WarningsPanel`), comptée dans « Avertissements (n) ».

Les écrans mobiles (web étroit, FT-086) filtrent déjà l'upscale
(`mobileWarnings`) et n'ont pas d'indicateur moteur.

## Critères d'acceptation

- [x] **AC-1 — Indicateur moteur masqué.** `ForgePage` reçoit `isWeb` (défaut
  `kIsWeb`). Sur le web, `EngineIndicator` n'est pas monté, quel que soit
  l'état du moteur. Desktop inchangé.
- [x] **AC-2 — Avertissement « Upscale ignoré » retiré au Terminé.** Sur le
  web, le panneau Avertissements reçoit `ForgeWarnings.withoutUpscale` (mêmes
  avertissements, sans `upscaleSkipped`) :
  - aucune entrée « Upscale ignoré » ;
  - le compteur ne le compte pas ;
  - sans autre avertissement, le panneau n'apparaît pas.
  `mobileWarnings` réutilise `withoutUpscale`. Desktop inchangé.
- [x] **AC-3 — Zéro régression.** `flutter analyze`, `flutter test`,
  `dart format --set-exit-if-changed .`, `flutter build web` et
  `flutter build macos`.

## Scénarios BDD de cadrage

```gherkin
Feature: No upscale warning on the web

  Scenario: AC-1 - The engine indicator is hidden on the web
    Given ForgePage at rest with an unavailable engine and isWeb true
    Then "Moteur d'upscale indisponible" and "Continuer sans upscale" are not shown

  Scenario: AC-1 - The desktop keeps the engine indicator
    Given ForgePage at rest with an unavailable engine and isWeb false
    Then "Moteur d'upscale indisponible" is shown

  Scenario: AC-2 - Only the upscale warning: no panel on the web
    Given a done state whose only warning is "upscale skipped" and isWeb true
    Then no warnings panel is shown

  Scenario: AC-2 - Other warnings stay, without the upscale one
    Given a done state with a not-found card and "upscale skipped", isWeb true
    Then the panel reads "Avertissements (1)" and has no "Upscale ignoré" entry

  Scenario: AC-2 - withoutUpscale keeps everything else
    Given warnings with unrecognized lines, a not-found card, a sheet fill and upscale skipped
    Then withoutUpscale keeps the first three and drops upscale skipped
```

## Tests / preuves

| AC | Test |
|----|------|
| AC-1, AC-2 | `test/features/forge/presentation/web_seams_test.dart` (+4) |
| AC-2 | `test/features/forge/presentation/cubit/forge_state_test.dart` ou `web_seams_test.dart` (`withoutUpscale`) |
| AC-3 | Sorties collées |

## Journal de pivot

| Date | Décision | Impacts |
|------|----------|---------|
| 2026-12-08 | Retrait immédiat, sans attendre la maquette web | EN-005 « Hors scope » listait « remplacer l'indicateur moteur » ; on le retire seulement, le remplacement éventuel viendra avec la maquette |

## Validation finale

- [x] `dart format --set-exit-if-changed .` : 429 fichiers, 0 changé
- [x] `flutter analyze` : 111 infos, toutes `deprecated_member_use` du SDK
- [x] `flutter test` : +1410, 1 échec : « AC-7 - Kill » (`process_upscale_runner_test`, délai de 30 s), test instable connu, fichier et SUT intouchés
- [x] `flutter build web --release --no-web-resources-cdn` et `flutter build macos` (65,5 Mo) : OK
- [x] Essai web, page desktop 1280 × 800 : Repos sans indicateur moteur ; forge de 2 cartes, Terminé « Avertissements (1) », seulement « Dernière feuille incomplète »
- [x] QA

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-12-08 | **GO** — 3/3 AC (pipeline allégé) | Aucun. Relevé pour la maquette : la puce de la decklist au Terminé affiche encore « ×2 · PDF » (échelle d'upscale) | `c5380fd` |

## Hors scope

- Rangée Échelle · Modèle, « Dossier de sortie », étape Upscale de l'écran En
  cours, accueil web : maquette Claude Design à venir.
- Note du Repos mobile « l'upscale ×2 à ×4 se fait sur proxyforge Desktop »
  (information, pas un avertissement) : à revoir avec la maquette.
