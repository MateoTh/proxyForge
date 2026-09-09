---
id: FT-016
title: "Feuille coupée en deux — A3 = deux A4, Tabloid = deux Letter : deux blocs, espace central, trait de coupe pour l'imprimeur"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-010, FT-013]
evolves: "FT-010 (PageGrid, traits de marge), FT-012 (indication calculée)"
created: 2026-09-09
updated: 2026-09-09
started: 2026-09-09
completed: 2026-09-09
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-016 : Feuille coupée en deux

## Contexte

Demande utilisateur du 2026-09-09 : chez l'imprimeur, l'A3 est **coupé en deux
A4** (plastifieuse A3, transport) ; il veut donc **deux blocs de 9 cartes** avec
de l'espace au milieu et **un trait de coupe au centre** pour l'imprimeur. Le
6 × 3 contigu de FT-010 (18 cartes) ne s'y prête pas : une colonne chevauche
la coupe.

## Objectif

Pour les papiers qui se coupent en deux (**A3 → A4**, **Tabloid → Letter**),
la feuille est composée de **deux demi-feuilles** mises en page chacune comme
le petit papier (bloc centré dans sa moitié, traits de marge dans sa moitié),
plus un **trait de coupe central** sur toute la feuille. Le sens de la feuille
est celui qui place le plus de cartes : A3 paysage = deux A4 **portrait** côte
à côte (3 × 3 chacun, 18 cartes, à 0–2 mm) ; A3 portrait = deux A4 **paysage**
empilés (4 × 2 chacun, 16 cartes, à 3 mm). A4 et Letter ne changent pas.

## Variantes de domaine

| Entité | Champ | Valeur | Comportement décidé | Preuve |
|--------|-------|--------|---------------------|--------|
| `PaperSize` | `half` | `a3 → a4`, `tabloid → letter`, sinon `null` | papier coupé en deux | AC-1 |
| `PageGrid` | `split` | `none` / `vertical` (moitiés côte à côte, trait à `pageWidth / 2`) / `horizontal` (moitiés empilées, trait à `pageHeight / 2`) | | AC-1 |
| `PageGrid` | `blockColumns`, `blockRows` | grille d'une moitié | `columns` / `rows` = grille entière (`2 × blockColumns` ou `2 × blockRows`) : miroir duplex et `perPage` inchangés | AC-1 |
| `PageGrid` | `originX`, `originY` | **relatifs à la moitié** | `tile(c, r)` ajoute le décalage de la moitié | AC-2 |
| Orientation | candidats | paysage = moitiés portrait ; portrait = moitiés paysage | le plus de cartes ; égalité → paysage (côte à côte) ; `orientation:` forcé respecté | AC-1 |
| Traits de marge | par moitié | verticaux dans les marges haut/bas de la moitié, horizontaux entre le bord de la moitié et son bloc | jamais à travers l'autre bloc | AC-3 |
| Trait central | | `(W/2, 0)→(W/2, H)` ou `(0, H/2)→(W, H/2)`, même style que les traits de marge, dans `cutMarks` | suit le réglage Traits de coupe | AC-3 |
| Indication | | `2 × (3 × 3) → 18 cartes par feuille · paysage` | la maquette FT-012 écrivait `6 × 3 → 18 …` (copy dérivée, écart consigné) | AC-4 |
| Oracle Proxxied (FT-010 AC-1, A3 portrait 4 × 4 contigu) | | **abandonné** : l'A3 portrait est désormais deux A4 paysage empilés (4 × 4 aussi, origines différentes) | AC-1 |

## Critères d'acceptation

- [x] AC-1 Grilles : A3 1 mm → paysage, `split vertical`, `blockColumns 3`, `blockRows 3`, `columns 6`, `rows 3`, 18 cartes, origine (7.5, 13.5) ; A3 3 mm → portrait, `split horizontal`, 4 × 2 par moitié, `columns 4`, `rows 4`, 16 cartes ; Tabloid 1 mm → paysage 2 × (3 × 3) = 18 ; Tabloid 3 mm → paysage 2 × (3 × 2) = 12 ; A4 / Letter → `split none`, inchangés.
- [x] AC-2 Tuiles : A3 1 mm, `tile(0,0) = (7.5, 13.5, 65, 90)`, `tile(3,0) = (217.5, 13.5, 65, 90)` (moitié droite), `card(3,0).x = 218.5` ; A3 3 mm portrait, `tile(0,2).y = 210 + 11 = 221`.
- [x] AC-3 Traits (A3 1 mm, verso) : 24 verticaux (x = 8.5, 71.5, 73.5, 136.5, 138.5, 201.5 et +210) en segments `(x,0)→(x,14.5)`, `(x,282.5)→(x,297)` ; 24 horizontaux (y = 14.5, 102.5, 104.5, 192.5, 194.5, 282.5) en segments `(0,y)→(8.5,y)`, `(201.5,y)→(210,y)`, `(210,y)→(218.5,y)`, `(411.5,y)→(420,y)` ; 1 trait central `(210,0)→(210,297)` ; **49** segments.
- [x] AC-4 Indication : A3 1 mm → `2 × (3 × 3) → 18 cartes par feuille · paysage` ; A3 3 mm → `2 × (4 × 2) → 16 cartes par feuille · portrait` ; A4 inchangé.
- [x] AC-5 PDF réel A3 : deux blocs, gouttière centrale de 15 mm vide, trait à 210 mm.

## Tests requis

| Fichier lib | Test | Cas |
|-------------|------|-----|
| `print_planner.dart`, `print_plan.dart`, `print_settings.dart` | `print_planner_test.dart` | AC-1 ×2, AC-2 ×1, AC-3 ×1 |
| `formats.dart` | `formats_test.dart`, `forge_page_test.dart` | AC-4 |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts |
|------|---------------------|------------------|---------|
| 2026-09-09 | FT-010 : A3 = un bloc 6 × 3 contigu ; oracle Proxxied 4 × 4 | A3 = deux A4 (Tabloid = deux Letter), trait central | grille, traits, indication, tests FT-010/012 |

## Validation finale / preuves

- [x] format / analyze / test
- [x] PDF réel

### Verdicts QA

| Date | Verdict | Points bloquants | HEAD |
|------|---------|------------------|------|
| 2026-09-09 | GO | aucun — 5/5 ACs, 234 tests verts (grille, tuiles, traits et indication réécrits), build macOS vert, PDF réel rendu | `2eb4c86` |

### Preuves collées

```
$ flutter analyze
No issues found!
$ flutter test --timeout 30s
+234: All tests passed!
$ flutter build macos --debug
✓ Built build/macos/Build/Products/Debug/proxyforge.app
```

PDF réel A3 1 mm (27 cartes dont 5 DFC) rendu : deux blocs de 3 × 3, gouttière
centrale de 15 mm vide, trait de coupe à 210 mm sur toute la hauteur, traits
de marge de chaque moitié entre son bord et son bloc (jamais à travers
l'autre bloc), traits de coin FT-013 inchangés. 3 pages (FT-015).

## Hors scope

Réglage pour désactiver la coupe en deux ; autres découpes (A2 → 4 A4).
