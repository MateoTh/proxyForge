---
id: FT-029
title: "Tuile de jeton : zones de clic élargies pour la case, le − et le +"
status: approved
priority: medium
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-022]
evolves: "FT-022 (TokenTile)"
created: 2026-09-09
updated: 2026-09-09
started: 2026-09-09
completed:
sdd_pipeline: proxyforge-sdd
phase: P2
---

# FT-029 : Zones de clic élargies sur la tuile de jeton

## Contexte

Demande utilisateur du 2026-09-09 : les `+`, `−` (20 × 22) et la case (18 × 18)
sont trop petits à viser. **Sans changer leur aspect**, élargir la zone de clic.
Niveau 1 : la maquette est inchangée visuellement.

## Variantes

| Contrôle | Visuel (inchangé) | Zone de clic | Preuve |
|----------|-------------------|--------------|--------|
| Case | 18 × 18 à 6 / 6 du coin haut-gauche | du coin de la tuile (0 / 0) jusqu'à 8 px au-delà de la case : **32 × 32** | AC-1 |
| `−` | 20 × 22 dans la pastille | de la pastille jusqu'à 8 px à gauche et 8 px sous elle, et jusqu'au bord haut de la tuile : ≥ 28 × 36 | AC-1 |
| `+` | 20 × 22 | idem vers la droite, jusqu'au coin haut-droit de la tuile | AC-1 |
| Quantité | mono 12 | non cliquable | — |
| Image | | le reste de la tuile ouvre les impressions, comme avant | AC-1 |

## Critères d'acceptation

- [ ] AC-1 Un clic au coin haut-gauche exact de l'image (tuile paire) appelle `toggleTile` ; un clic au coin haut-droit exact appelle `setPairQty(+1)` ; un clic 6 px sous la pastille, à l'aplomb du `−`, appelle `setPairQty(−1)` ; les cibles `tokenCheckbox`, `tokenMinus`, `tokenPlus` mesurent au moins 32 × 32, 28 × 36 et 28 × 36 ; le centre de l'image appelle toujours `openCard`.

## Validation finale / preuves

- [ ] `dart format .` / `flutter analyze` / `flutter test` (codes de sortie vérifiés)
- [ ] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| | | | |
