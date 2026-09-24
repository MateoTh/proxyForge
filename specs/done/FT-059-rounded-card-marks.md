---
id: FT-059
title: "Traits aux cartes : Aucun / Droits / Arrondis, en Massicot comme en Presse"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-013, FT-052, FT-057, FT-058]
evolves: "FT-013 (traits de coin), FT-052 (trait hors du format fini), FT-058 (pas de traits de coin en Presse)"
created: 2026-09-24
updated: 2026-09-24
started: 2026-09-24
completed: 2026-09-24
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-059 : Traits aux cartes arrondis, au choix dans les deux découpes

## Contexte

Les traits de coin FT-013 sont deux traits **droits** de 2,5 mm par coin,
le long des bords, poussés juste hors du format fini (FT-052). Les cartes
Magic ont des coins **arrondis** : l'utilisateur veut un trait qui épouse le
bord réel de la carte au coin, juste à l'extérieur, pour guider
l'arrondisseur ou les ciseaux.

FT-058 supprimait d'office les traits de coin en Presse. Demande du
2026-09-24 : **en Presse comme en Massicot**, proposer de mettre ou non les
traits sur les cartes.

Arbitrages utilisateur du 2026-09-24 :

- Nouveau choix, défaut **Droits** (rien ne change pour l'existant Massicot).
- Forme arrondie = **quart de cercle + courtes amorces droites** le long
  des deux bords.
- Un seul réglage à trois valeurs **Aucun / Droits / Arrondis**, valable
  dans les deux découpes.

Rayon réel : mesuré le 2026-09-24 sur le PNG Scryfall de *Lightning Bolt*
(744 × 1040 px, coins transparents, 11,81 px/mm) : ajustement d'un cercle
tangent aux deux bords → **31,5 px ≈ 2,67 mm**. Retenu : **2,7 mm**
(et non 3,18 mm = 1/8", souvent cité mais plus grand que le coin imprimé).

Écart avec le script Python : aucun (pas de PDF dans le script). Écart avec
FT-058 : consigné au § Journal de pivot.

## Objectif

1. `PrintSettings.cardMarks` (`CardMarks { none, straight, rounded }`,
   défaut `straight`) décide des traits posés **sur les cartes**, dans les
   deux découpes. `CutMarks` (Recto / Verso / Les deux / Aucun) décide
   toujours **sur quelles faces**.
2. `rounded` : par coin, un arc de rayon 2,7 mm centré à 2,7 mm des deux
   bords, plus deux amorces droites de 1,5 mm prolongeant l'arc le long des
   bords. Tracé juste hors du format fini, même halo blanc + cœur noir que
   FT-052.
3. Réglages desktop et mobile : rangée « Traits aux cartes ».

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec clôturée | `specs/done/FT-059-rounded-card-marks.md` | Source de vérité |
| 2 | Demande produit | échange du 2026-09-24 | Intention + arbitrages ci-dessus |
| 3 | UX / maquette | motifs Réglages existants (`refs/reglages-v2/…`, `refs/mobile/…`) | Pas d'écran nouveau ; l'utilisateur a levé l'exigence de maquette |
| 4 | Précédent métier | FT-013, FT-052, FT-057, FT-058 | Traits de coin, décalage, calibrage, Presse |

## Référence design canonique (si UI)

Aucun écran nouveau. L'utilisateur a indiqué le 2026-09-24 qu'aucune maquette
n'était nécessaire : une rangée de plus, mêmes composants que ses voisines.

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| Réglages · Impression | desktop | `refs/reglages-v2/maquette/proxyforge-reglages-v2.dc.html` | `_Row` + `ForgeSegmented` (3 valeurs), sous « Traits de coupe » |
| Réglages mobile · IMPRESSION | mobile | `refs/mobile/proxyforge-mobile.html` | `MobileNavRow` + `showMobileOptionSheet`, après « Découpe » |

## Contrat UI / copy / responsive (si UI)

| Flux / écran | Titres / copy figés | Blocs / ordre | Composants partagés | Variantes responsive | Notes |
|--------------|---------------------|---------------|---------------------|----------------------|-------|
| Desktop Impression | Rangée **« Traits aux cartes »** ; segments **« Aucun »** / **« Droits »** / **« Arrondis »** | Juste après « Traits de coupe » | `_Row`, `ForgeSegmented` | — | Grisée (`_greyed`) quand Traits de coupe = Aucun |
| Mobile IMPRESSION | Rangée **« Traits aux cartes »** ; valeur = libellé ; feuille titre « Traits aux cartes », mêmes 3 options | Après « Découpe », avant « Recto-verso » | `MobileNavRow`, `SheetOption` | — | Icône `ForgeIcons.card` |
| Tooltip Massicot (FT-058) | **« Grille serrée. Pour couper au massicot. »** | — | — | — | « traits aux cartes » retiré : ce n'est plus propre au Massicot |
| Cubit | `setCardMarks` | — | `ForgeCubit` | desktop + mobile | `copyWith` sur `print` |

### Copy interdite

| Libellé à proscrire | Pourquoi | Libellé retenu |
|---------------------|----------|----------------|
| Coins arrondis / Arrondi (singulier) | on parle des traits | Arrondis |
| Traits de coin | jargon interne FT-013 | Traits aux cartes |

### Invariants de cohérence (si UI)

- `CutMarks.none` → ni traits de marge ni traits aux cartes, quel que soit
  `cardMarks` ; les repères d'angle FT-057 restent.
- `cardMarks` n'influe ni sur la grille, ni sur `gridIndication`, ni sur la
  charnière.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| `CardMarks` | `straight` | défaut | traits FT-013 / FT-052 inchangés, **aussi en Presse** | AC-1, AC-4 |
| `CardMarks` | `rounded` | | arcs + amorces, pas de traits droits FT-013 | AC-2, AC-3 |
| `CardMarks` | `none` | | ni `cornerMarks` ni `cornerArcs` | AC-4 |
| `CutLayout` | `guillotine` / `press` | | suivent tous deux `cardMarks` | AC-4 |
| `CutMarks` | `none` | | coupe tout, `cardMarks` ignoré | AC-4 |
| `CutMarks` | front / back / both | | faces porteuses, comme FT-013 | AC-4 |
| `Bleed` | 0 mm | `rounded` | cartes contiguës : arcs distincts (quadrants opposés), amorces dédoublonnées comme FT-013 | AC-2 |
| Page | calibrage FT-057 | | suit `cardMarks` | AC-4 |
| Écrivain PDF | arc | | 1 Bézier cubique par quart, κ = 0,5523 ; rayon + décalage du halo | AC-3 |

## Persistance / offline

Réglages en mémoire comme les autres champs de `PrintSettings`.

## Critères d'acceptation

- [x] AC-1 Défaut : `PrintSettings().cardMarks == CardMarks.straight` ;
      `copyWith(cardMarks:)` le propage ; en Massicot, les tests FT-013 /
      FT-052 restent verts sans modification ; `cornerArcs` vide.

- [x] AC-2 Géométrie `rounded` (A4 1 mm, simplex, `CutMarks.back`, une
      carte : carte (0, 0) = (8.5, 14.5)–(71.5, 102.5)) : `cornerArcs` porte
      4 arcs de rayon 2.7 ; coin haut-gauche : centre (11.2, 17.2), coin
      `topLeft` ; bas-droit : centre (68.8, 99.8), `bottomRight`.
      `cornerMarks` porte 8 amorces de 1,5 mm, par ex. (8.5, 17.2)→(8.5,
      18.7) normale (−1, 0) et (11.2, 14.5)→(12.7, 14.5) normale (0, −1) ;
      aucun des traits droits FT-013 de 2,5 mm. À 0 mm, 3 cartes contiguës :
      12 arcs, amorces dédoublonnées (pas de doublon exact).

- [x] AC-3 PDF : un arc est tracé deux fois (halo blanc 0,5 pt, puis cœur
      noir 0,25 pt) en courbes `c`, avec un rayon en points égal à
      `2.7 × 72 / 25.4 + décalage` (0,25 pt pour le halo, 0,125 pt pour le
      cœur), vers l'extérieur de la carte ; les amorces suivent `_stroke`
      FT-052.

- [x] AC-4 Combinaisons : en Presse (A4 1 mm), `straight` → traits de coin
      FT-013 présents, calages FT-058 inchangés ; `rounded` → arcs ; `none`
      → aucun trait aux cartes. `CutMarks.none` + `rounded` → aucun arc.
      `CutMarks.back` en duplex : arcs seulement sur la page verso.
      `calibrationPlan` suit `cardMarks`.

- [x] AC-5 Réglages : desktop, rangée « Traits aux cartes », 3 segments,
      grisée quand Traits de coupe = Aucun ; mobile, rangée + feuille à 3
      options ; `setCardMarks` met à jour l'état ; tooltip Massicot mis à
      jour.

- [x] AC-6 Pureté : `domain/` sans Flutter / `dart:io` / `http`.

## Cible de convergence

### Architecture cible

```
print_settings.dart     + CardMarks { none, straight, rounded } ; champ cardMarks
print_plan.dart         + CardCorner, CornerArc ; PrintPage.cornerArcs
print_planner.dart      _page(corners: CardMarks?) ; _roundedMarks ; Presse suit cardMarks
native_pdf_writer.dart  _arcs (Bézier, halo + cœur)
formats.dart            cardMarksRowLabel, cardMarksLabel ; tooltip Massicot
settings_panel.dart     rangée Traits aux cartes
mobile_settings_screen  rangée + feuille
forge_cubit.dart        setCardMarks
forge_page / mobile_forge_page, clés
```

### Reliquats / dépréciations

- Aucun.

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| 1,4 | domaine | `models/print_settings.dart` | enum + champ |
| 2 | domaine | `models/print_plan.dart` | `CornerArc`, `cornerArcs` |
| 1,2,4,6 | domaine | `print_planner.dart` | traits aux cartes selon `cardMarks` |
| 3 | data | `native_pdf_writer.dart` | arcs |
| 5 | présentation | `formats.dart`, réglages desktop / mobile, Cubit, pages, clés | rangée |

### Formules

```
R = 2.7 (cardCornerRadius), t = 1.5 (roundedTailLength)
coin (sx, sy) ∈ {(-1,-1) topLeft, (1,-1) topRight, (1,1) bottomRight, (-1,1) bottomLeft}
sommet du coin (X, Y) ; centre = (X − sx·R, Y − sy·R)
amorce le long du bord vertical : (X, Cy) → (X, Cy − sy·t), normale (sx, 0)
amorce le long du bord horizontal : (Cx, Y) → (Cx − sx·t, Y), normale (0, sy)
PDF (y vers le haut), r = R·k + off, (cx, cy) = centre en points, s = −sy :
  m (cx + sx·r, cy)
  c (cx + sx·r, cy + s·κr) (cx + sx·κr, cy + s·r) (cx, cy + s·r)
```

## Précédents réutilisés

| Mécanisme | Précédent (fichier:lignes) | Réutilisé tel quel / étendu / aucun |
|-----------|----------------------------|--------------------------------------|
| Traits de coin | `print_planner.dart` `_cornerMarks` (FT-013) | tel quel pour `straight` ; dédoublonnage réutilisé |
| Tracé hors format | `native_pdf_writer.dart` `_stroke` + halo (FT-052) | étendu : arcs, mêmes épaisseurs / décalages |
| Faces porteuses | `CutMarks.onFront/onBack` | tel quel |
| Segmenté / feuille | `ForgeSegmented`, `showMobileOptionSheet` | tels quels |
| Script Python | `refs/proxyforge/proxyforge.py` | aucun |

## Scénarios BDD de cadrage

### Couche domaine

```gherkin
Feature: Card marks shape

  Scenario: AC-1 - Straight by default
    Given default print settings
    Then card marks are straight and a Massicot plan has no corner arcs

  Scenario: AC-2 - Rounded marks follow the card corner
    Given A4 1 mm, simplex, card marks rounded, one card
    When the planner plans
    Then there are 4 arcs of radius 2.7 centred 2.7 mm inside each corner
    And 8 tails of 1.5 mm continue the arcs along the edges

  Scenario: AC-4 - Press follows the card marks setting
    Given cut layout press, A4 1 mm
    When card marks are straight, rounded, then none
    Then corner marks, arcs, then nothing are drawn on the cards
    And strip guides are unchanged
```

### Couche data

```gherkin
Feature: Rounded marks in the PDF

  Scenario: AC-3 - Arcs are Bézier curves with halo and core
    Given a page with one corner arc
    When the native writer builds the content stream
    Then it draws the arc twice with "c" operators, white 0.5 then black 0.25
```

### Couche présentation

```gherkin
Feature: Traits aux cartes setting

  Scenario: AC-5 - Desktop row
    Given the desktop settings panel
    Then a "Traits aux cartes" row offers Aucun, Droits and Arrondis

  Scenario: AC-5 - Mobile row
    Given the mobile settings screen
    Then a "Traits aux cartes" row opens a sheet with the three options
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `print_planner.dart` | domaine | `print_planner_test.dart` | AC-1, AC-2, AC-4 |
| `print_settings.dart` | domaine | `print_settings_test.dart` | AC-1 |
| `native_pdf_writer.dart` | data | `native_pdf_writer_test.dart` | AC-3 |
| `formats.dart` | présentation | `formats_test.dart` | libellés + tooltip |
| réglages desktop / mobile | widget | `forge_page_test.dart`, `mobile_settings_test.dart` | AC-5 |
| `forge_cubit.dart` | cubit | `forge_cubit_test.dart` | `setCardMarks` |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests unitaires | Code | Preuves |
|----|------------|---------------|-----------------|------|---------|
| 1 | — | Straight by default | settings + planner | `print_settings.dart` | `flutter test` |
| 2 | — | Rounded geometry | planner | `_roundedMarks` | idem |
| 3 | — | PDF arcs | writer | `_arcs` | idem |
| 4 | — | Press / CutMarks / calibrage | planner | `_page` | idem |
| 5 | rangée Traits aux cartes | desktop / mobile | widgets + cubit + formats | réglages | idem |
| 6 | — | — | analyse | pas d'import Flutter | `flutter analyze` |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-09-24 | FT-058 : pas de traits de coin en Presse (imposé) | Presse suit `cardMarks` ; défaut `straight` → une feuille Presse par défaut **porte** les traits de coin | test FT-058 « no card corners » réécrit avec `cardMarks: none` ; tooltip Massicot |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| Rayon mesuré sur une seule image Scryfall | Cadre moderne, gabarit de coin commun aux PNG Scryfall | Ajuster la constante si l'impression montre un écart | |

## Validation finale / preuves

- [x] `dart format .` — 223 files (2026-09-24)
- [x] `flutter analyze` — No issues found (4.1s)
- [x] `flutter test` — 579 verts, 1 rouge hors périmètre : `process_upscale_runner_test.dart` « AC-7 - Kill » (vrai `sleep 30` tué après 100 ms ; **intermittent, y compris lancé seul** (≈ 1 échec sur 2–3 le 2026-09-24) ; fichier inchangé depuis FT-031, sans lien avec l'impression)
- [x] Rendu PDF réel (Lightning Bolt, A4 1 mm, Arrondis) rasterisé au coin : le filet suit l'arrondi de l'image, juste à l'extérieur ; amorces dans le prolongement
- [ ] QA manuelle (impression + arrondisseur) — à l'utilisateur

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-24 | GO (automatisé) | Impression réelle à faire par l'utilisateur | `e830008` |

## Hors scope

- Rayon réglable par l'utilisateur.
- Traits aux cartes dans les vignettes de pages mobile (`ImagePageRenderer` n'en dessine aucun aujourd'hui).
- Rangée « Traits de coupe » (faces) sur mobile.

## Artefacts temporaires

- Aucun.
