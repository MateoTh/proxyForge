---
id: FT-042
title: "Icône d'application macOS : squircle violet + logo (grille 3×3 sans centre), générée à toutes les tailles"
status: done
priority: medium
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-039]
evolves: ""
created: 2026-09-11
updated: 2026-09-11
started: 2026-09-11
completed: 2026-09-11
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-042 : Icône d'application (macOS)

## Contexte

Phase 1.3 de la mise en prod. Design fourni par l'utilisateur (2026-09-11,
capture + `refs/identity/proxyforge-logos.html`) : l'icône reprend le logo
(carré blanc arrondi + grille 3×3 blanche **sans la cellule centrale**) posé sur
une **tuile squircle violette**. Rayon = **22,5 % du côté** (squircle macOS).
L'`AppIcon.appiconset` du projet contient encore l'icône Flutter par défaut.

## Objectif

Générer l'icône aux 7 tailles du catalogue macOS (16/32/64/128/256/512/1024) et
remplacer les PNG par défaut, via un script **sans dépendance** (Swift /
CoreGraphics).

## Référence design canonique

| Élément | Réf | Contrat |
|---------|-----|---------|
| Icône | capture utilisateur 2026-09-11 + `refs/identity/proxyforge-mark.svg` | tuile squircle `--pr` (#7c5cf0), rayon 22,5 % du côté ; carte blanche + grille 3×3 violette sans centre (repère 64×64 : carte `6,5,52,54` r10 ; cellules `9×12` r1) ; carte ≈ 57 % du côté, centrée |

## Critères d'acceptation

- [x] AC-1 : `tool/gen_icon.swift` produit un PNG carré de l'icône (fond violet
      squircle, carte blanche, 8 cellules violettes, centre vide).
- [x] AC-2 : les 7 fichiers `app_icon_{16,32,64,128,256,512,1024}.png` du
      `AppIcon.appiconset` sont régénérés à la bonne taille (carré, dimensions
      exactes).
- [x] AC-3 : `flutter build macos` embarque l'icône dans le `.app`
      (`Assets.car` / `AppIcon`).
- [x] AC-4 : inspection visuelle de l'icône 1024 et d'une petite taille =
      conforme au design (squircle violet, grille blanche sans centre).

## Spécification technique

| AC | Fichier | Action |
|----|---------|--------|
| AC-1 | `tool/gen_icon.swift` | Générateur CoreGraphics (créer) |
| AC-2 | `macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_*.png` | Régénérés (1024 rendu, downscale `sips`) |
| doc | `README.md` | Note « régénérer l'icône » |

## Tests requis

`N/A` (asset). QA = rendu inspecté + build.

## Registre des dettes

| Dette | Substitution | Retour | Levée |
|-------|--------------|--------|-------|
| Squircle = rond arrondi 22,5 % (pas la superellipse Apple exacte) | conforme au design utilisateur (« rayon 22,5 % ») | affiner si besoin | — |
| Icône Windows (`.ico`) | hors scope (chrome Windows reporté) | Phase 2.2 | — |

## Validation finale / preuves

- [x] `swift tool/gen_icon.swift` (exit 0)
- [x] tailles PNG vérifiées (16→1024, carrées)
- [x] `flutter build macos` (exit 0, AppIcon.icns + Assets.car)
- [x] Rendu inspecté (master 1024, 64px, icns du bundle) = conforme
- [x] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-11 | **GO** | Aucun. `gen_icon.swift` exit 0 ; 7 PNG aux bonnes tailles ; `flutter build macos` exit 0 ; icône extraite de l'`AppIcon.icns` du bundle inspectée = squircle violet + grille blanche sans centre, conforme au design. | `bdd3b57` |

## Hors scope

- Icône Windows / Linux.
- Variantes clair/sombre/mono du catalogue (macOS n'a qu'une icône d'app ; les
  variantes de la maquette sont indicatives).
- Marge/ombre façon template Apple (icône pleine cadre, conforme au design).
