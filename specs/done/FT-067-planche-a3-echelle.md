---
id: FT-067
title: "Planche couleur A3 à l'upscale du réglage Échelle"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-061, FT-066]
evolves: "FT-066 (image de la planche A3 : upscale le plus fort → Échelle)"
created: 2026-09-28
updated: 2026-09-28
started: 2026-09-28
completed: 2026-09-28
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-067 : Planche couleur A3 à l'upscale du réglage Échelle

## Contexte

Retour utilisateur du 2026-09-28 sur FT-066 : la planche A3 est toute en
×4 (l'upscale le plus fort calculé), alors que le réglage `Échelle` vaut ×2
par défaut et que les tirages sont forgés en ×2. Demande : « toute cette
feuille, mais en upscale ×2 ». La case retenue sur la planche doit
correspondre à ce que la forge imprimera ensuite.

Décision : sur A3 / Tabloid, la planche calcule **un seul** upscale, au
facteur du réglage `Échelle` (×2, ×3 ou ×4), et le pose dans les 16 cases.
A4 / Letter (3 × 3 FT-061, lignes Sans · ×2 · ×4) sont inchangés.

Fidélité à `proxyforge.py` : sans objet (pas de planche dans le script).

## Objectif

Échelle ×2 + papier A3 → 16 cases en ×2, pied `upscale ×2 <modèle>`, un seul
passage du moteur (repris du cache s'il y est).

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-067-planche-a3-echelle.md` | Source de vérité exécutable |
| 2 | Demande produit | Échange du 2026-09-28 | Intention |
| 3 | Spec précédente | `specs/done/FT-066-planche-a3.md` | Mise en page A3 (inchangée) |

## Référence design canonique (si UI)

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| Bouton Planche couleur | desktop | `refs/rendu/maquette/proxyforge-rendu.dc.html` | Inchangé ; phrase d'état ajustée |
| Page A3 | PDF | `specs/done/FT-066-planche-a3.md` § Contrat UI | Inchangée |

## Contrat UI / copy / responsive (si UI)

| Flux / écran | Titres / copy figés | Blocs / ordre | Composants partagés | Variantes responsive | Notes |
|--------------|---------------------|---------------|---------------------|----------------------|-------|
| Légende du bouton pendant l'upscale | `Upscale de la carte d’exemple (<facteurs>)…` : `(×2, ×4)` sur A4 / Letter, `(×2)` / `(×3)` / `(×4)` sur A3 / Tabloid | — | `colorSheetNote` | — | Autres phrases inchangées |

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| `Scale` | x2, x3, x4 | papier A3 / Tabloid | lignes `Sans` + `×n` (un upscale) → 16 cases en `×n` | AC-1 |
| `Scale` | tous | papier A4 / Letter | lignes `Sans`, `×2`, `×4` (FT-061) | AC-2 |
| Upscale | désactivé / indisponible / impossible | A3 | ligne `×n` absente → cases en `Sans`, pied `sans upscale` (FT-066 AC-3) | AC-1 |

## Critères d'acceptation

- [x] AC-1 Cubit — papier A3, `Échelle` ×2, moteur prêt : `buildColorSheet()`
  lance **un** upscale, au facteur 2 ; le plan écrit a 16 cases à l'image ×2
  et le pied `upscale ×2 realesrgan-x4plus`. Avec ×3 : un upscale au facteur 3.
- [x] AC-2 Cubit — papier A4 : deux upscales ×2 puis ×4 (FT-061, inchangé).
- [x] AC-3 Légende — `ColorSheetRunning(upscaling: true, scales: '×2')` →
  `Upscale de la carte d’exemple (×2)…` ; défaut `×2, ×4`.

## Spécification technique

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| AC-1, AC-2 | présentation | `forge_cubit.dart` | facteurs de la planche selon le papier |
| AC-3 | présentation | `forge_state.dart`, `formats.dart` | `ColorSheetRunning.scales` |

## Précédents réutilisés

| Mécanisme | Précédent | Réutilisé tel quel / étendu / aucun |
|-----------|-----------|--------------------------------------|
| Upscales de la carte d'exemple | FT-061 `_sheetUpscales` | étendu (liste de facteurs) |
| Image la plus upscalée de la planche A3 | FT-066 `_largeColorSheet` | tel quel |

## Scénarios BDD de cadrage

```gherkin
Feature: ForgeCubit — planche A3 à l'échelle réglée

  Scenario: AC-1 - Échelle ×2 sur A3
    Given le papier A3, l'échelle ×2 et le moteur prêt
    When je demande la planche couleur
    Then le moteur tourne une fois, au facteur 2
    And les 16 cases portent l'image ×2

  Scenario: AC-2 - A4 inchangé
    Given le papier A4
    When je demande la planche couleur
    Then le moteur tourne au facteur 2 puis 4
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `forge_cubit.dart` | présentation | `forge_cubit_color_test.dart` | A3 ×2, A3 ×3, A4 |
| `formats.dart` | présentation | `forge_page_render_test.dart` | légende `(×2)` |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests unitaires | Code | Preuves |
|----|------------|---------------|-----------------|------|---------|
| AC-1 | page | AC-1 | `forge_cubit_color_test` | cubit | — |
| AC-2 | — | AC-2 | `forge_cubit_color_test` | cubit | — |
| AC-3 | légende | — | `forge_page_render_test` | state, formats | — |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-09-28 | A3 : upscale le plus fort disponible, ×4 en pratique (FT-066) | A3 : upscale du réglage `Échelle` | test Cubit FT-066 (×4 → échelle par défaut ×2) |

## Validation finale / preuves

- [x] `dart format .` — 0 fichier modifié
- [x] `flutter analyze` — No issues found!
- [x] `flutter test` — `+687 -1` : seul échec `process_upscale_runner_test.dart: AC-7 - Kill`, instable et préexistant, hors périmètre
- [x] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-28 | **GO** — 3/3 AC | aucun (AC-7 Kill instable, hors périmètre) | `bfdb7a7` |

## Hors scope

- Changer les lignes de la planche A4.
