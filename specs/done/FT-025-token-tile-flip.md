---
id: FT-025
title: "Tuile paire : retournement recto / verso pour changer l'impression du dos"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-022, FT-024]
evolves: "FT-022 (TokenTile : survol du verso remplacé par le retournement)"
created: 2026-09-09
updated: 2026-09-09
started: 2026-09-09
completed: 2026-09-09
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-025 : Retournement de la tuile paire

## Contexte

Retour utilisateur du 2026-09-09 après FT-022 : sur une paire, seul le recto
est cliquable, l'impression du **dos** ne peut pas être changée. Décision :
**retirer** l'agrandissement du verso au survol (planche A2 de la maquette,
abandonnée) ; la vignette du dos reste en bas à droite ; au **survol**, une
icône de retournement apparaît sur la vignette ; un **clic** échange les deux
faces (la petite devient la grande) ; le clic sur la **grande** image ouvre le
panneau d'impressions de la face affichée en grand.

## Objectif

`TokenTile` : état local `flipped` ; vignette 40 % fixe ; bouton de
retournement sur la vignette (icône recto/verso 22 × 22, style `DfcBadge`,
visible au survol) ; noms permutés pour suivre l'affichage ; `onOpen` reçoit
la clé de la face en grand.

## Référence design canonique

`refs/jetons/` (planche A1) pour tout le reste ; la planche A2 (survol) est
**abandonnée** (journal de pivot). Le bouton de retournement reprend le
gabarit du badge recto/verso (22 × 22, `sf` / `hl`, radius 6, icône 13).

## Variantes de domaine

| Entité | Cas | Comportement | Preuve |
|--------|-----|--------------|--------|
| Tuile paire | repos | recto en grand, vignette du dos 40 % en bas à droite, sans icône | AC-1 |
| Tuile paire | survol | icône de retournement centrée sur la vignette | AC-1 (structure) |
| Tuile paire | clic vignette | `flipped` : dos en grand, recto en vignette ; ligne 1 = nom de la face en grand, ligne 2 = ⇄ l'autre ; codes inchangés (ordre de la ligne de decklist) | AC-1 |
| Tuile paire | clic grande image | `onOpen(face en grand)` : impressions du dos une fois retournée | AC-1 |
| Tuile paire | case, compteur, « Changer le dos » | inchangés (recto de la paire) | AC-1 |
| Tuile seule | | aucun bouton de retournement | AC-2 |
| Changement d'impression du dos | | la clé de la tuile change → état local réinitialisé (recto en grand) — accepté | dette |

## Critères d'acceptation

- [x] AC-1 Tuile `Treasure // Soldier` : `Soldier` en ligne 2 ; clic sur la vignette (`ForgeKeys.tokenFlip`) → `Soldier` devient le nom principal et `Treasure` la ligne 2, codes `TAFR 15 · TMKC 3` inchangés ; clic sur la grande image → `openCard(tmkc-3)` ; second clic sur la vignette → retour, clic image → `openCard(tafr-15)` ; « Changer le dos » toujours → `openBackPicker(tafr-15)`.
- [x] AC-2 Tuile seule : pas de `tokenFlip`.

## Tests requis

| Fichier | Test | Cas |
|---------|------|-----|
| `token_section.dart` | `forge_page_test.dart` | AC-1, AC-2 |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts |
|------|---------------------|-------------------|---------|
| 2026-09-09 | planche A2 : vignette à 60 % et recto réduit au survol | retournement au clic sur la vignette, icône au survol | `TokenTile`, spec FT-022 (contrat « Vignette verso ») |

## Registre des dettes

| Dette | Substitution | Retour |
|-------|--------------|--------|
| `flipped` local, perdu quand la clé du dos change | l'utilisateur re-retourne | état dans le Cubit si gênant |

## Validation finale / preuves

- [x] `dart format .` / `flutter analyze` / `flutter test`
- [x] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-09 | GO | aucun — 2/2 ACs, 341 tests verts (+1), analyze clean, build macOS vert, capture `FLIP-light` (première tuile retournée, icône au survol de la seconde) | `514134c` |

### Preuves collées

```
$ flutter analyze
No issues found! (ran in 3.5s)
$ flutter test --timeout 30s
00:09 +341: All tests passed!
$ flutter build macos --debug
✓ Built build/macos/Build/Products/Debug/proxyforge.app
```
