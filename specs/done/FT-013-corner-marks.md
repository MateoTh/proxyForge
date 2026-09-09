---
id: FT-013
title: "Traits de coupe aux coins de chaque carte (gouttière de fond perdu, halo blanc)"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-010, FT-011]
evolves: "FT-010 (PrintPage.cutMarks), FT-011 (writer)"
created: 2026-09-08
updated: 2026-09-09
started: 2026-09-08
completed: 2026-09-08
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-013 : Traits de coupe aux coins de chaque carte

## Contexte

Demande utilisateur du 2026-09-08 (image de référence : traits courts dans le
fond perdu, alignés sur le format fini) : les traits FT-010 ne sont que dans
les **marges de la feuille** ; entre deux cartes, rien ne guide la lame. On
ajoute, pour chaque carte, **deux traits courts à chaque coin**, dans la
gouttière de fond perdu, sans jamais mordre sur une image.

## Objectif

`PrintPage.cornerMarks` (pur) : pour chaque emplacement, aux quatre coins de
la **carte** (pas de la tuile), un trait horizontal et un vertical partant du
coin **vers l'intérieur de la carte**, le long de ses bords, longs de
**2,5 mm** (constante `PrintPlanner.cornerMarkLength`) — sous le rayon des
arrondisseurs d'angle courants (3 mm) : l'utilisateur arrondit ses coins, le
trait disparaît avec la chute. Indépendant du fond perdu (présent aussi à
0 mm) ; dédoublonnés quand deux cartes contiguës partagent un bord. Le writer
les dessine **au-dessus** des images : **halo blanc 0.75 pt** puis **noir
0.25 pt**, visibles sur une bordure noire comme blanche. Les traits de marge
FT-010 restent.

> Pivot du 2026-09-09 : la première version (traits vers l'**extérieur**, longs
> de 2 × fond perdu) dessinait un carré fermé à chaque intersection de quatre
> cartes (les traits des voisines se rejoignent dans une gouttière de 2 mm) —
> vu par l'utilisateur sur son PDF. Retour utilisateur : « petit dans le coin
> de la carte, j'ai un arrondisseur d'angle ».

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve |
|--------|--------------|--------|---------------------|--------|
| `Bleed` | toute valeur | | traits **intérieurs** de 2,5 mm, indépendants du fond perdu ; à 0 mm, deux cartes contiguës partagent le trait vertical / horizontal de leur bord commun (dédoublonné) | AC-1 |
| Emplacement | tout slot de la page (image ou vide) | | un slot existe là où une carte physique existe sur la feuille ; au verso, un slot vide en face d'un recto se coupe aussi | AC-1 |
| Coin | longueur | 2,5 mm | ≤ rayon d'un arrondisseur 3 mm : le trait part avec la chute | AC-1 |
| `CutMarks` | `back` / `both` / `none` | | mêmes pages que les traits de marge | AC-2 |
| Coin | deux voisines contiguës (0 mm) | | segment identique → une seule occurrence | AC-1 |
| Writer | style | halo `1 G 0.75 w` puis `0 G 0.25 w`, après les images | | AC-3 |

## Critères d'acceptation

- [x] AC-1 A4 1 mm, 4 cartes (3 + 1), simplex : **32** traits de coin (4 × 8, aucun partagé) ; carte (0,0) = (8.5, 14.5)-(71.5, 102.5) : coin haut-gauche `(8.5, 14.5)→(11, 14.5)` et `(8.5, 14.5)→(8.5, 17)`, coin haut-droit `(69, 14.5)→(71.5, 14.5)` et `(71.5, 14.5)→(71.5, 17)`, coin bas-gauche `(8.5, 100)→(8.5, 102.5)` ; A4 0 mm, 3 cartes contiguës : 3 × 8 − 4 partagés = **20**.
- [x] AC-2 Duplex A4 1 mm, réglage `back` : recto sans trait de coin, verso avec ; `both` : les deux ; `none` : aucun.
- [x] AC-3 Writer : `1 G`, `0.750 w` puis `0 G`, `0.250 w` ; nombre de segments tracés = marges + 2 × coins (3 cartes : 24 + 48 = 72) ; les coins sont écrits après le dernier `Do`.
- [x] AC-4 PDF réel régénéré et rendu : petits L dans les coins des cartes, lisibles sur bordure noire, plus aucun carré aux intersections.

## Tests requis

| Fichier lib | Test | Cas |
|-------------|------|-----|
| `print_planner.dart`, `print_plan.dart` | `print_planner_test.dart` | AC-1 ×2, AC-2 ×1 |
| `native_pdf_writer.dart` | `native_pdf_writer_test.dart` | AC-3 ×1 |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts |
|------|---------------------|------------------|---------|
| 2026-09-08 | FT-010 : traits dans les marges seulement (Proxxied) | + traits de coin par carte | planner, writer |
| 2026-09-09 | Traits de coin vers l'extérieur, longs de 2 × fond perdu (carré fermé aux intersections) | traits **intérieurs** de 2,5 mm, emportés par l'arrondisseur d'angle | planner, tests, writer inchangé |

## Validation finale / preuves

- [x] format / analyze / test
- [x] PDF réel rendu

### Verdicts QA

| Date | Verdict | Points bloquants | HEAD |
|------|---------|------------------|------|
| 2026-09-08 | GO | aucun — 4/4 ACs, 226 tests verts (+2 planificateur, writer étendu), build macOS vert, PDF réels rendus à 3× | `819a6d3` |
| 2026-09-09 | GO (pivot) | aucun — traits intérieurs, 231 tests verts, PDF réel rendu à 3× : L de 2,5 mm dans chaque coin sur la bordure noire, plus aucun carré | `1da33ab` |

### Preuves collées

Pivot du 2026-09-09 (traits intérieurs) : `flutter test --timeout 30s` →
`+231: All tests passed!`, analyze clean ; `a3-both.pdf` régénéré (27 cartes)
et rendu à 3× : à l'intersection de quatre cartes, quatre petits L blanc/noir
dans les coins des cartes, gouttière noire vierge ; au coin extérieur, le L
prolonge les traits de marge. Ils tombent exactement sur la zone que
l'arrondisseur enlève (le coin arrondi imprimé de Scryfall commence au même
endroit).

```
$ dart format .
Formatted 122 files (0 changed)
$ flutter analyze
No issues found!
$ flutter test
00:05 +226: All tests passed!
$ flutter build macos --debug
✓ Built build/macos/Build/Products/Debug/proxyforge.app
```

PDF réels (`plans/pdf-writer/real_pdf.dart`, 27 cartes du cache) : `a3-duplex`
(réglage « au verso ») → recto sans trait de coin, verso avec ; `a3-both` →
les deux faces. Rendu PDFKit à 3× et recadrage d'une gouttière intérieure : à
chaque intersection de quatre cartes, les huit traits forment un **carré de
2 mm cerné de blanc**, lisible sur le fond perdu noir ; au coin extérieur du
bloc, les traits de coin prolongent les traits de marge FT-010. À 0 mm de
fond perdu : aucun trait de coin (A4 simplex vérifié). Poids : 10,5 Mo
(inchangé à 0,1 Mo près).

## Hors scope

Longueur ou couleur réglables ; repères Silhouette.
