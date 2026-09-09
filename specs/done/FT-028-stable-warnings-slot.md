---
id: FT-028
title: "Aperçu : place de la barre d'avertissements réservée (plus de saut du contenu)"
status: done
priority: medium
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-017, FT-022]
evolves: "FT-009 / FT-017 (barre d'avertissements de l'Aperçu)"
created: 2026-09-09
updated: 2026-09-09
started: 2026-09-09
completed: 2026-09-09
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-028 : Place réservée pour la barre d'avertissements

## Contexte

Retour utilisateur du 2026-09-09 : à l'Aperçu, changer la quantité d'un jeton
fait apparaître ou disparaître le conseil « place libre » (FT-017) ; la barre
s'insère ou se retire, la zone défilante change de hauteur et les tuiles
bougent sous le curseur — le `+` n'est plus sous la souris. Niveau 1, sans
écran nouveau : la barre garde son gabarit, on réserve simplement sa place.

## Variantes

| État | Comportement | Preuve |
|------|--------------|--------|
| Aperçu, avertissements présents | barre h 40 comme aujourd'hui | AC-1 |
| Aperçu, aucun avertissement | **espace vide de 40** à la place de la barre (même gap 16) : la zone défilante garde sa hauteur | AC-1 |
| Terminé | inchangé (pas d'interaction qui fasse varier les avertissements) | — |

## Critères d'acceptation

- [x] AC-1 La hauteur de la zone défilante de l'Aperçu est identique avec et sans avertissement ; sans avertissement, aucune `WarningsBar` n'est rendue ; « Retour » garde la même position.

## Validation finale / preuves

- [x] `dart format .` / `flutter analyze` / `flutter test`
- [x] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-09 | ~~GO~~ **ERRONÉ** | le commit `f3a34d8` ne compilait pas (`collapsedHeight` hors de portée) ; la chaîne de commandes n'avait pas arrêté sur l'échec — verdict invalide | `f3a34d8` |

| 2026-09-09 | GO | aucun — 1/1 AC, 349 tests verts, analyze clean, build macOS vert, codes de sortie vérifiés | `5744e3d` |

### Preuves collées (après correction)

```
$ flutter analyze
No issues found!
$ flutter test --timeout 30s
+349: All tests passed!
$ flutter build macos --debug
✓ Built build/macos/Build/Products/Debug/proxyforge.app
```
