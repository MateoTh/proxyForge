---
id: FT-039
title: "Marque : barre de titre custom (logo + wordmark) — natif macOS sans dépendance, logo en CustomPainter"
status: done
priority: medium
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-038]
evolves: ""
created: 2026-09-10
updated: 2026-09-10
started: 2026-09-10
completed: 2026-09-10
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-039 : Barre de marque (logo + wordmark)

## Contexte

Nouvelle identité (maquette figée `refs/identity/proxyforge-ecrans-principaux.html`,
logo `refs/identity/proxyforge-mark.svg`). Les écrans arborent en tête une
**barre de titre custom de 38 px** : fond `--sf`, bordure basse `--hl`, avec le
**logo** (carré violet arrondi + grille 3×3 blanche sans la cellule centrale) et
le **wordmark** « proxyforge » centrés ; sur macOS les pastilles de fenêtre
restent à gauche. Décisions utilisateur (2026-09-10) : **natif macOS sans
dépendance** (barre de titre transparente), **logo en CustomPainter** (pas
d'asset, pas de `flutter_svg`). Windows : chrome custom **reporté**.

## Objectif

1. Rendre la barre de titre macOS transparente et le contenu plein cadre, en
   gardant les pastilles et la zone de glissement natives.
2. Un widget `ProxyforgeMark` (CustomPainter) reproduisant le logo.
3. Une `BrandBar` de 38 px (logo + « proxyforge » centrés) en tête de l'écran.

## Référence design canonique

| Écran | Réf | Contrat |
|-------|-----|---------|
| Barre de titre | `refs/identity/proxyforge-ecrans-principaux.html` | h 38 ; `background:var(--sf)` ; `border-bottom:1px solid var(--hl)` ; marque centrée, `gap:7px`, wordmark 13px/500 `--fg3` ; logo 15px |
| Logo | `refs/identity/proxyforge-mark.svg` | viewBox 64×64 ; carré `x6 y5 w52 h54 rx10` `--pr` ; 8 cellules `w9 h12 rx1` `--sf` en grille 3×3 sans le centre (27.5,26) |

## Contrat UI

- **BrandBar** : hauteur 38, `background = sf`, bordure basse 1px `hl`. Contenu
  **centré** : `ProxyforgeMark(size 16)` + espace 7 + `Text('proxyforge')`
  (`ForgeText.ui(13, weight w500, color fg3)`). Toujours affichée, en tête de
  l'écran, au-dessus du contenu et des panneaux.
- **ProxyforgeMark** : peint en repère 64×64 mis à l'échelle ; carré arrondi
  couleur `card` (défaut `pr`), cellules couleur `cell` (défaut `sf`).

## Variantes de domaine

| Entité | Champ | Valeur | Comportement |
|--------|-------|--------|--------------|
| Plateforme | macOS | barre de titre transparente + `fullSizeContentView` | pastilles + glissement natifs conservés |
| Plateforme | Windows | inchangé (barre native au-dessus) | chrome custom **hors scope** |

## Critères d'acceptation

- [x] AC-1 : `ProxyforgeMark` peint sans erreur à une taille donnée (carré +
      8 cellules, centre vide) et respecte la taille demandée.
- [x] AC-2 : `BrandBar` mesure 38 px de haut, fond `sf`, et affiche le logo +
      le wordmark « proxyforge » centrés.
- [x] AC-3 : `ForgePage` affiche la `BrandBar` en tête, le contenu existant
      dessous (rien perdu).
- [x] AC-4 : `MainFlutterWindow.swift` rend la barre de titre transparente,
      titre masqué, contenu plein cadre (pastilles conservées).

## Spécification technique

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| AC-1,2 | présentation | `lib/features/forge/presentation/widgets/brand.dart` | `ProxyforgeMark` + `BrandBar` (créer) |
| AC-3 | présentation | `lib/features/forge/presentation/forge_page.dart` | Column [BrandBar, Expanded(contenu)] |
| AC-4 | natif macOS | `macos/Runner/MainFlutterWindow.swift` | titlebar transparente + fullSizeContentView |

## Précédents réutilisés

| Mécanisme | Précédent | Réutilisé |
|-----------|-----------|-----------|
| Tokens couleur | `ForgeColors` (pr/sf/hl/fg3) | tel quel |
| Typo | `ForgeText.ui` | tel quel |

## Scénarios BDD de cadrage

```gherkin
Feature: Barre de marque

  Scenario: AC-2/AC-3 - la barre de marque coiffe l'écran
    Given l'écran d'accueil
    Then une barre de 38 px affiche le logo et « proxyforge »
    And le contenu (decklist, boutons) est dessous
```

## Tests requis

| Fichier | Test | Cas |
|---------|------|-----|
| `brand.dart` | `test/features/forge/presentation/widgets/brand_test.dart` | ProxyforgeMark taille + peinture ; BrandBar h38 + wordmark |
| `forge_page.dart` | `forge_page_test.dart` | BrandBar présente en tête |

## Registre des dettes

| Dette | Substitution | Retour | Levée |
|-------|--------------|--------|-------|
| Chrome Windows custom (marque à gauche + contrôles à droite) | barre native au-dessus, marque centrée en dessous | Phase 2.2/ultérieur | — |
| Zone draggable = bande native du haut (~28px) et non 38px pleins | suffisant (glissement fonctionnel) | affiner si besoin | — |

## Validation finale / preuves

- [x] `dart format .` (exit 0)
- [x] `flutter analyze` (exit 0)
- [x] `flutter test` (exit 0, 361 verts)
- [x] `flutter build macos` (exit 0, natif compilé)
- [x] Design canonique figé (`refs/identity/…`)
- [x] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-10 | **GO** | Aucun. `analyze` exit 0 ; `flutter test` 361 verts (dont brand_test : ProxyforgeMark 24px + BrandBar h38 + wordmark, et FT-039 AC-3 barre en tête) ; `flutter build macos` exit 0 (Swift titlebar compilé). 4 tests d'interaction resynchronisés (+38px de chrome). Preuve visuelle : `.dmg` reconstruit et envoyé. Polish différé : position verticale des pastilles dans la barre 38px. | `b6394fe` |

## Hors scope

- Chrome Windows custom (barre de titre native conservée).
- Icône d'app OS (l'utilisateur s'en charge).
- Rendre les 38px entièrement draggables (dépendrait d'un canal natif).
