---
id: FT-038
title: "Identité : nouvel accent violet (#7c5cf0) — bascule des tokens pr/prt/prbg des deux thèmes"
status: done
priority: medium
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: []
evolves: "Palette de la maquette (accent bleu → violet)"
created: 2026-09-10
updated: 2026-09-10
started: 2026-09-10
completed: 2026-09-10
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-038 : Accent violet

## Contexte

Nouvelle identité fournie par l'utilisateur (logo + accent) le 2026-09-10,
maquettes figées `refs/identity/proxyforge-ecrans-principaux.html` et
`proxyforge-logos.html`. **Seul l'accent change** dans la palette : le bleu
`#3660F4` devient le violet `#7c5cf0`. Tous les autres tokens (bg, sf, fg*, ok,
wa, er…) sont **identiques** à l'actuel (vérifié token par token). La marque en
tête de fenêtre est un chantier distinct (barre de titre custom, FT-039).

## Objectif

Basculer les tokens d'accent `pr` / `prt` / `prbg` des deux thèmes vers le
violet, exactement comme la maquette.

## Référence design canonique

| Écran | Breakpoint | Référence | Usage |
|-------|------------|-----------|-------|
| Tous | — | `refs/identity/proxyforge-ecrans-principaux.html` (variables CSS `--pr/--prt/--prbg`) | Valeurs d'accent |

## Contrat couleurs (valeurs figées)

| Token | Clair (avant → après) | Sombre (avant → après) |
|-------|----------------------|------------------------|
| `pr`  | `#3660F4` → **`#7C5CF0`** | `#3660F4` → **`#7C5CF0`** |
| `prt` | `#3660F4` → **`#7C5CF0`** | `#94B5FC` → **`#C3B5FB`** |
| `prbg`| `#EFF3FF` → **`#F1EEFE`** | `0x383660F4` → **`0x387C5CF0`** (`rgba(124,92,240,.22)`) |

Aucun autre token modifié.

## Critères d'acceptation

- [x] AC-1 : `ForgeColors.light` a `pr = 0xFF7C5CF0`, `prt = 0xFF7C5CF0`,
      `prbg = 0xFFF1EEFE`.
- [x] AC-2 : `ForgeColors.dark` a `pr = 0xFF7C5CF0`, `prt = 0xFFC3B5FB`,
      `prbg = 0x387C5CF0`.
- [x] AC-3 : aucun autre token des deux thèmes n'est modifié (revue diff).

## Spécification technique

| AC | Fichier | Action |
|----|---------|--------|
| AC-1,2 | `lib/features/forge/presentation/theme/forge_colors.dart` | 6 valeurs d'accent |

## Tests requis

| Fichier | Test | Cas |
|---------|------|-----|
| `forge_colors.dart` | `test/features/forge/presentation/theme/forge_colors_test.dart` | valeurs d'accent clair + sombre |

## Registre des dettes

`N/A`.

## Validation finale / preuves

- [x] `dart format .` (exit 0)
- [x] `flutter analyze` (exit 0)
- [x] `flutter test` (exit 0, 358 verts)
- [x] Design canonique figé (`refs/identity/…`)
- [x] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-10 | **GO** | Aucun. Diff limité aux 6 valeurs d'accent (revue) ; `dart format`/`analyze`/`test` exit 0, 358 verts ; test dédié `forge_colors_test` + AC-7 resynchronisé. `colorSchemeSeed` suit `pr` → Material s'aligne. Preuve visuelle : au prochain build (`.dmg`). | `aeb4a80` |

## Hors scope

- Marque / barre de titre (logo + wordmark) → FT-039 (chrome desktop custom).
- Icône d'app OS (l'utilisateur s'en charge).
