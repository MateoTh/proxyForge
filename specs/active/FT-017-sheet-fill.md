---
id: FT-017
title: "Conseil de remplissage — places libres sur la dernière feuille, à l'Aperçu et à Terminé"
status: done
priority: medium
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-009, FT-015, FT-016]
evolves: "FT-002 / FT-009 (ForgeWarnings, panneau et barre d'avertissements)"
created: 2026-09-09
updated: 2026-09-09
started: 2026-09-09
completed: 2026-09-09
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-017 : Conseil de remplissage de la dernière feuille

## Contexte

Demande utilisateur du 2026-09-09 : l'outil connaît le nombre de cartes par
feuille pour le papier choisi (A3 : 18) ; si la decklist en donne 100, il doit
**prévenir** qu'en ajouter 8 remplirait la dernière feuille. Le calcul existe
déjà (`PrintPlanner.plan`) : on l'expose comme un **avertissement** dans les
composants existants (barre à l'Aperçu, panneau à Terminé), sans nouvel
élément d'écran — même patron que la section « Upscale ignoré ».

## Variantes de domaine

| Entité | Champ | Valeur | Comportement décidé | Preuve |
|--------|-------|--------|---------------------|--------|
| `SheetFill` | `cards`, `perSheet`, `sheets`, `free`, `paper` | depuis `PrintPlan` | `sheets = duplexPageCount / 2 + pages simple face` ; `free = perSheet − emplacements de la dernière page recto` ; plan vide → tout à 0 | AC-1 |
| `PrintPlan.fill` | | getter pur | | AC-1 |
| `PdfCompleted.fill` | `SheetFill?` | rempli par l'orchestrateur depuis le plan (`null` : inconnu, ex. fakes) | | AC-2 |
| Aperçu | après résolution, `output` ∈ {pdf, both} | plan calculé avec des chemins d'image factices (seule la présence des faces compte) | `preview.warnings.sheetFill` si `free > 0` | AC-3 |
| Aperçu | `output == zip` | | pas de conseil (le ZIP n'a pas de feuilles) | AC-3 |
| Terminé | `PdfCompleted.fill.free > 0` | | `warnings.sheetFill` | AC-3 |
| `ForgeWarnings.count` | `sheetFill != null` | +1 | | AC-3 |
| Panneau | section | titre **« Dernière feuille incomplète »**, texte `100 cartes, 6 feuilles A3 de 18 places : 8 places libres sur la dernière. Ajoutez 8 cartes pour la remplir.` ; une seule feuille : `5 cartes, 1 feuille A3 de 18 places : 13 places libres. Ajoutez 13 cartes pour la remplir.` ; singuliers `1 place libre`, `1 carte` | | AC-4 |
| Barre (Aperçu) | résumé | `… , 8 places libres` ajouté aux parties existantes | | AC-4 |
| Recto-verso désactivé | | les places comptent des **faces** (une DFC en prend deux) ; le texte parle de « cartes » — approximation consignée | | dette |

## Critères d'acceptation

- [x] AC-1 `PrintPlan.fill` : 10 cartes A4 1 mm sans dos (3 pages, 2 recto-verso) → `SheetFill(cards 10, perSheet 9, sheets 2, free 8, paper 'A4')` ; 9 cartes → `free 0` ; plan vide → zéros.
- [x] AC-2 Orchestrateur : `PdfCompleted.fill` = fill du plan (4 Bolt A3 → `cards 4, perSheet 18, sheets 1, free 14`) ; rien à imprimer → `free 0`.
- [x] AC-3 Cubit : Aperçu de `4 Lightning Bolt (2ED) 162` + `1 Sol Ring (C21) 263` (A3 par défaut) → `preview.warnings.sheetFill == SheetFill(5, 18, 1, 13, 'A3')`, `count` +1 ; en sortie ZIP seule → `null` ; à Terminé, `PdfCompleted(fill: free 8)` → `warnings.sheetFill` renseigné, `free 0` → `null`.
- [x] AC-4 Formats et UI : `sheetFillText` (pluriel, une feuille, singuliers), `warningsSummary(freeSlots:)` ; le panneau Terminé montre la section et son texte ; la barre Aperçu résume « 8 places libres ».

## Tests requis

| Fichier lib | Test | Cas |
|-------------|------|-----|
| `print_plan.dart` | `print_planner_test.dart` | AC-1 ×1 |
| `forge_orchestrator.dart`, `forge_event.dart` | `forge_orchestrator_test.dart` | AC-2 |
| `forge_cubit.dart`, `forge_state.dart` | `forge_cubit_test.dart` | AC-3 ×2 |
| `formats.dart`, `warnings_panel.dart`, `warnings_bar.dart` | `formats_test.dart`, `forge_page_test.dart` | AC-4 ×2 |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts |
|------|---------------------|------------------|---------|
| — | | | |

## Registre des dettes

| Dette | Substitution | Retour |
|-------|--------------|--------|
| Sans recto-verso, « cartes » compte des faces | texte approximatif d'une unité au plus par DFC | libeller « faces » si l'utilisateur imprime en simple face |
| Conseil absent de l'écran Repos (avant résolution) | Aperçu suffit : un clic | si demandé, calcul depuis le parsing seul |

## Validation finale / preuves

- [x] format / analyze / test

### Verdicts QA

| Date | Verdict | Points bloquants | HEAD |
|------|---------|------------------|------|
| 2026-09-09 | GO | aucun — 4/4 ACs, 242 tests verts (+8), build macOS vert, capture Terminé en vraies polices | `0a2bba7` |

### Preuves collées

```
$ flutter analyze
No issues found!
$ flutter test --timeout 30s
+242: All tests passed!
$ flutter build macos --debug
✓ Built build/macos/Build/Products/Debug/proxyforge.app
```

Capture Terminé (harnais jetable, Inter / Menlo / Material Icons) avec 100
cartes A3 : panneau « Avertissements (3) », section « Dernière feuille
incomplète » — « 100 cartes, 6 feuilles A3 de 18 places : 8 places libres sur
la dernière. Ajoutez 8 cartes pour la remplir. » — sous les sections FT-002,
même gabarit ; détail PDF « 6 feuilles · A3 · recto-verso p. 1–2 ».

## Hors scope

Suggestion de cartes à ajouter ; remplissage automatique par des jetons.
