---
id: FT-024
title: "Paires de jetons à l'Aperçu — logique (mode Simple face · Recto-verso, appariement automatique, choix du dos, section « A // B »)"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-022, FT-023]
evolves: "FT-022 (état des jetons de l'Aperçu : mode, pins, paires)"
created: 2026-09-09
updated: 2026-09-09
started: 2026-09-09
completed: 2026-09-09
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-024 : Paires de jetons à l'Aperçu (logique)

## Contexte

FT-023 apparie les jetons à Forger ; l'Aperçu (FT-022 temps 1) écrit encore
des lignes simples et défait l'appariement à la première action. Ce chantier
donne à l'Aperçu le **mode** (`Simple face` · `Recto-verso`, défaut
recto-verso), l'**appariement automatique** de FT-023 sur les jetons cochés,
le **choix du dos** par l'utilisateur (pins) et l'écriture de lignes paires
dans la section. Logique seule : les widgets attendent les deux maquettes
(FT-022 temps 2).

## Objectif

`PreviewState.tokenDuplex`, `tokenPins`, `tokenPairings` (dérivé),
`tokenPairCount` ; `PreviewToken.creators` ; `ForgeCubit.setTokenDuplex`,
`setTokenBack` ; relecture d'une section contenant des paires ; section
réécrite en lignes `A (SET) n // B (SET) n` ; remplissage qui compte une paire
pour une carte.

## Référence design canonique (si UI)

`N/A` (logique) — UI : maquettes « Jetons » et « Jetons recto-verso » à figer.

## Variantes de domaine

| Entité | Champ | Valeur | Comportement décidé | Preuve |
|--------|-------|--------|---------------------|--------|
| `tokenPairings` | `tokenDuplex` | `true` | `pairTokens(jetons cochés, pinned: tokenPins)` — créateurs par nom (`TokenDetector.creators`) | AC-1 |
| `tokenPairings` | `tokenDuplex` | `false` | un `TokenPairing` simple face par jeton coché | AC-2 |
| Ouverture | section absente | | `tokenDuplex = true`, pins vides | AC-1 |
| Ouverture | section présente | ≥ 1 ligne paire | `tokenDuplex = true` ; chaque ligne paire → quantités ajoutées au recto **et** au dos, pin `recto → dos` (première ligne gagne) | AC-4 |
| Ouverture | section présente | lignes simples seules | `tokenDuplex = false` (l'utilisateur avait choisi simple face) | AC-5 |
| `setTokenBack(front, back)` | `back` | autre jeton coché | pin ; appliqué même si créateur commun ou nature non appariable (choix explicite) | AC-3 |
| `setTokenBack(front, back)` | `back` | `== front`, inconnu, ou déjà double face | ignoré | AC-3 |
| `setTokenBack(front, null)` | | | recto verrouillé simple face | AC-3 |
| `setTokenDuplex` | | | mode ; section réécrite | AC-2 |
| Toute action | | | section = lignes des `tokenPairings` (`qté A (SET) n // B (SET) n` ou `qté A (SET) n`) | AC-2, AC-3 |
| `selectVariant` sur un jeton | | | pins remappés sur la nouvelle clé (recto ou dos) | AC-6 |
| Remplissage | | | une paire = une carte à deux faces (planche recto-verso) | AC-7 |
| `tokenCount` | | | exemplaires de jetons cochés (inchangé) ; `tokenPairCount` = cartes recto-verso | AC-1 |

## Critères d'acceptation

- [x] AC-1 Sans section, Bolt cite Treasure et Sol Ring cite Soldier → `tokenDuplex`, `tokenPairings == [T//S ×1]`, `tokenPairCount == 1`, `tokenCount == 2`, texte inchangé.
- [x] AC-2 `toggleToken(S)` → section `1 Treasure (TAFR) 15` ; `setTokenDuplex(false)` puis `toggleToken(S)` → `1 Treasure (TAFR) 15\n1 Soldier (TMKC) 3` ; `setTokenDuplex(true)` → `1 Treasure (TAFR) 15 // Soldier (TMKC) 3`.
- [x] AC-3 Bolt cite Treasure **et** Food (même créateur), Sol Ring cite Soldier : auto → `T//S`, `F` ; `setTokenBack(T, F)` → `1 Treasure (TAFR) 15 // Food (TPIP) 14\n1 Soldier (TMKC) 3` ; `setTokenBack(T, null)` → trois lignes simples, S et F restant appariés entre eux (`1 Treasure…\n1 Soldier (TMKC) 3 // Food (TPIP) 14`) ; `setTokenBack(T, T)` et `setTokenBack(T, inconnu)` ignorés.
- [x] AC-4 Section `2 Treasure (TAFR) 15 // Soldier (TMKC) 3\n1 Treasure (TAFR) 15` → Treasure ×3, Soldier ×2 cochés, `tokenPins == {T: S}`, `tokenDuplex`, `tokenPairings == [T//S ×2, T ×1]` ; `setTokenQty(T, 4)` → `2 Treasure (TAFR) 15 // Soldier (TMKC) 3\n2 Treasure (TAFR) 15`.
- [x] AC-5 Section `1 Treasure (TAFR) 15\n1 Soldier (TMKC) 3` → `tokenDuplex == false`, deux simples.
- [x] AC-6 AC-4 puis `selectVariant` Treasure → TXLN 7 → `2 Treasure (TXLN) 7 // Soldier (TMKC) 3\n2 Treasure (TXLN) 7`… (quantité 3 : `2 … // …\n1 Treasure (TXLN) 7`), `tokenPins == {txln-7: tmkc-3}`.
- [x] AC-7 A3 : 4 Bolt + Sol Ring + T//S → `sheetFill.cards == 6` ; `setTokenDuplex(false)` → `7`.

## Cible de convergence

- `forge_state.dart` : `PreviewToken.creators`, `PreviewState.tokenDuplex / tokenPins / tokenPairings / tokenPairCount`.
- `forge_cubit.dart` : construction des jetons depuis les entrées (paires, pins, mode), `setTokenDuplex`, `setTokenBack`, `_tokenLines`, remappage des pins, remplissage.

## Tests requis

| Fichier lib | Test | Cas |
|-------------|------|-----|
| `forge_cubit.dart`, `forge_state.dart` | `forge_cubit_test.dart` | AC-1 … AC-7 |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts |
|------|---------------------|-------------------|---------|
| | | | |

## Registre des dettes

| Dette | Substitution | Retour |
|-------|--------------|--------|
| Un jeton explicitement remis simple face n'est pas mémorisé dans la section (relu comme libre) | l'automatique ne le réapparie que si un partenaire est libre | à voir à l'usage |
| Retour à l'automatique après un pin (pas d'action `clearTokenPin`) | rouvrir l'Aperçu | maquette temps 2 |

## Validation finale / preuves

- [x] `dart format .` / `flutter analyze` / `flutter test`
- [x] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-09 | GO | aucun — 7/7 ACs, 329 tests verts (+7), analyze clean, build macOS vert | `72d47dc` |

### Preuves collées

```
$ dart format lib test
Formatted 143 files (1 changed) in 0.38 seconds.
$ flutter analyze
No issues found! (ran in 3.6s)
$ flutter test --timeout 30s
00:06 +329: All tests passed!
$ flutter build macos --debug
✓ Built build/macos/Build/Products/Debug/proxyforge.app
```

## Hors scope

Widgets (FT-022 temps 2 avec les deux maquettes) ; dos par exemplaire.
