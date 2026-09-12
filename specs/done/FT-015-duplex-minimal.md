---
id: FT-015
title: "Planches recto-verso minimales — cartes à verso regroupées, pas de page verso vide, détail « recto-verso p. 1–N »"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-010, FT-011, FT-012]
evolves: "FT-010 (duplex), FT-011 (PdfResult), FT-012 (détail PDF)"
created: 2026-09-09
updated: 2026-09-09
started: 2026-09-09
completed: 2026-09-09
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-015 : Planches recto-verso minimales

## Contexte

Demande utilisateur du 2026-09-09, PDF à l'appui (12 pages A3 : 6 planches,
**4 versos vides**, 2 versos portant chacun un seul dos de DFC) : sans image
de dos, la plupart des pages verso n'impriment rien. FT-010 émettait une page
verso par planche pour préserver l'appariement duplex. Nouvelle règle : les
cartes **qui ont un verso** (transform, MDFC, batailles, jetons double face)
sont **regroupées sur les premières planches**, et une page verso n'est émise
que pour les planches qui en portent au moins un. Les planches suivantes sont
en simple face.

Conséquence assumée : le PDF a deux sections — pages `1–2k` à imprimer en
**recto-verso**, pages `2k+1–N` en **simple face**. Le détail Terminé le dit
explicitement (`recto-verso p. 1–4`). Avec une image de dos, toutes les
planches ont un verso : rien ne change.

## Variantes de domaine

| Entité | Champ | Valeur | Comportement décidé | Preuve |
|--------|-------|--------|---------------------|--------|
| `Duplex` | `off` | | inchangé (chaque face un emplacement) | AC-1 |
| `Duplex` | `longEdge` / `shortEdge`, `backImagePath != null` | | inchangé : ordre de la decklist, une page verso par planche (dos par défaut partout) | AC-1 |
| `Duplex` | `longEdge` / `shortEdge`, `backImagePath == null` | | exemplaires **à verso d'abord** (partition stable, ordre de la decklist conservé dans chaque groupe), puis les autres ; page verso émise **seulement** si la planche porte ≥ 1 verso ; ses emplacements = les versos présents (mirroir), rien d'autre | AC-1, AC-2 |
| Planche sans page verso | traits de coupe | `back` → sur le recto (c'est l'unique face) ; `both` → recto ; `none` → aucun | AC-3 |
| Planche avec page verso | traits | inchangé FT-010/013 | AC-3 |
| `PrintPlan` | `duplexPageCount` | pages de la section recto-verso (2 × planches avec verso) ; en `off` : 0 | AC-1 |
| `PdfResult` / `PdfCompleted` / `PdfOutcome` | `duplexPages` | recopié du plan | AC-4 |
| `PdfOutcome` | `sheets` | `duplexPages / 2 + (pageCount − duplexPages)` | AC-4 |
| Détail PDF | `duplexPages == 0` | `— N feuilles · A3, X Mo` | AC-4 |
| Détail PDF | `duplexPages == pageCount` | `— N feuilles · A3 · recto-verso, X Mo` | AC-4 |
| Détail PDF | sinon | `— N feuilles · A3 · recto-verso p. 1–{duplexPages}, X Mo` | AC-4 |

## Critères d'acceptation

- [x] AC-1 Planificateur : A4 1 mm bord long, sans dos, 10 cartes dont une DFC au 6ᵉ rang → **3 pages** [recto 9 emplacements (DFC en (0,0)), verso 1 emplacement (dos DFC en (2,0)), recto 1 emplacement], `duplexPageCount = 2` ; avec dos `/b.png` → 4 pages comme avant ; 10 cartes sans DFC → 2 pages recto, `duplexPageCount = 0` ; `off` → `duplexPageCount = 0`.
- [x] AC-2 Regroupement : 20 cartes A4 1 mm dont DFC aux rangs 3, 12, 19 → page 1 = les 3 DFC puis 6 simples, page 2 (verso) 3 dos, pages 3–4 recto seul ; `cardCount` 20 ; les simples gardent leur ordre relatif.
- [x] AC-3 Traits : réglage `back`, planche sans verso → traits de marge et de coin sur son recto ; planche avec verso → recto sans trait ; `none` → aucun.
- [x] AC-4 Sortie : `PdfCompleted.duplexPages`, `PdfOutcome.sheets` (3 pages dont 2 recto-verso → 2 feuilles) ; détails `— 2 feuilles · A4 · recto-verso p. 1–2, 1 Mo`, `— 4 feuilles · A3 · recto-verso, 10 Mo`, `— 6 feuilles · A4, 1 Mo`.
- [x] AC-5 PDF réel régénéré depuis le cache (27 cartes dont 3 DFC, A3) : 3 pages au lieu de 4, versos supprimés.

## Tests requis

| Fichier lib | Test | Cas |
|-------------|------|-----|
| `print_planner.dart`, `print_plan.dart` | `print_planner_test.dart` | AC-1 ×2, AC-2 ×1, AC-3 ×1 |
| `native_pdf_writer.dart`, orchestrateur, Cubit, formats | tests existants étendus | AC-4 |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts |
|------|---------------------|------------------|---------|
| 2026-09-09 | FT-010 : « page verso toujours émise, l'appariement duplex l'exige » | page verso seulement si nécessaire, cartes à verso regroupées ; le PDF se lit en deux sections annoncées dans le détail | planner, PdfResult/Outcome, formats, tests FT-011 « Without a back image… » |
| 2026-09-09 | FT-012 : `PdfOutcome.duplex` (booléen) | `PdfOutcome.duplexPages` (entier) | state, Cubit, bannière |

## Registre des dettes

| Dette | Substitution | Retour |
|-------|--------------|--------|
| Un seul PDF à imprimer en deux travaux (pages 1–2k recto-verso, reste simple face) | détail explicite | **levée le 2026-09-12 par FT-054** : deux fichiers `-recto-verso` / `-recto` |

## Validation finale / preuves

- [x] format / analyze / test
- [x] PDF réel

### Verdicts QA

| Date | Verdict | Points bloquants | HEAD |
|------|---------|------------------|------|
| 2026-09-09 | GO | aucun — 5/5 ACs, 234 tests verts (+3 planificateur ; fakes, orchestrateur, Cubit, page, formats, writer adaptés), build macOS vert, PDF réel 4 → 3 pages | `643a2d4` |

### Preuves collées

```
$ dart format .
Formatted 121 files (0 changed)
$ flutter analyze
No issues found!
$ flutter test --timeout 30s
+234: All tests passed!
$ flutter build macos --debug
✓ Built build/macos/Build/Products/Debug/proxyforge.app
```

PDF réel (27 cartes du cache dont 5 DFC, A3 1 mm, bord long, sans dos) :
**3 pages** au lieu de 4 — page 1 recto (18 cartes, les 5 DFC en tête), page 2
verso (5 dos, 324 segments de traits), page 3 recto simple face (9 cartes,
180 segments : traits de marge + coins sur le recto) ; `duplexPages = 2`.
Détail attendu à Terminé : « — 2 feuilles · A3 · recto-verso p. 1–2, 11 Mo ».
Le PDF de l'utilisateur (6 planches, 4 versos vides) tomberait à 6 + 2 pages
au lieu de 12.

## Hors scope

Deux fichiers PDF ; imposition recto/verso par imprimante spécifique.
