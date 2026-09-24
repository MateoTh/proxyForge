---
id: FT-058
title: "Disposition Presse : 2 bandes de 4, gouttière, calage 1 cm, sans traits sur les cartes"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "cursor"
depends_on: [FT-010, FT-011, FT-013, FT-016, FT-032, FT-047, FT-055, FT-056, FT-057]
evolves: "FT-010 (PrintPlanner.grid / traits), FT-011 (trait pointillé), FT-013 (coins carte), FT-016 (demi-feuille), FT-032 / FT-047 (Réglages)"
created: 2026-09-22
updated: 2026-09-24
started: 2026-09-22
completed: 2026-09-24
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-058 : Disposition Presse (bandes pour presse à découper)

## Contexte

L'utilisateur coupe désormais les proxies avec une presse à emporte-pièce
(largeur utile ~105 mm) : il découpe des **bandes** de cartes, aligne le bord
gauche de la bande au bord gauche de la presse, et la lame tombe à **10 mm**
de ce bord.

La disposition actuelle (Massicot, FT-010) place 9 cartes sur A4 (3 × 3
portrait, 1 mm) : 3 bandes de 3, traits de coin **sur** chaque carte
(FT-013). Une coupe un peu décalée laisse ces traits sur le format fini.

Décision produit du 2026-09-22 : **ajouter** un mode, ne pas remplacer le
précédent.

- Mode existant → libellé **Massicot** (`CutLayout.guillotine`, défaut).
- Mode nouveau → libellé **Presse** (`CutLayout.press`).

Écarts avec le script Python : aucun (le script n'a pas de PDF / grille) ;
écart avec FT-010 : grille non plus « le plus de cartes possible » en mode
Presse — consigné ici, pas silencieux.

## Objectif

1. `PrintSettings.cutLayout` : Massicot inchangé ; Presse = 8 cartes / A4
   (2 bandes de 4 cartes **debout**, jointives dans la bande), 16 / A3.
2. En Presse : pas de traits FT-013 sur les cartes ; repères d'angle de
   feuille (FT-057) conservés ; trait de demi-feuille A3 / Tabloid en
   **pointillés** ; un trait de calage à 10 mm de chaque bande, dans la
   gouttière.
3. Le verso (DFC / dos) suit **la même** charnière FT-055 / FT-056 calculée
   sur **cette** grille (orientation Presse ≠ orientation Massicot sur A3).
4. Réglages desktop et mobile : choix Massicot / Presse + copy d'aide.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec clôturée | `specs/done/FT-058-presse-layout.md` | Source de vérité |
| 2 | Demande produit | échange du 2026-09-22 + photo 4 × 2 | Intention |
| 3 | UX / maquette | `refs/reglages-v2/…`, `refs/mobile/…` | Motifs existants, pas d'écran nouveau |
| 4 | Précédent métier | FT-010, FT-013, FT-016, FT-055, FT-056, FT-057 | Grille, traits, charnière, repères |

## Référence design canonique (si UI)

Aucun écran nouveau : une rangée de plus dans le groupe Impression, mêmes
composants que Papier / Fond perdu / Recto-verso.

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| Réglages · Deck · Impression | desktop | `refs/reglages-v2/maquette/proxyforge-reglages-v2.dc.html` | `_Row` + `ForgeSegmented` (2 valeurs, `expand` + `equal`) ; `Tooltip` natif sur chaque segment (pas de chrome nouveau) ; `gridIndication` et `_Note` inchangés en structure |
| Réglages mobile · IMPRESSION | mobile | `refs/mobile/proxyforge-mobile.html` | `MobileNavRow` + `showMobileOptionSheet` (motif Papier / Fond perdu) |

## Contrat UI / copy / responsive (si UI)

| Flux / écran | Titres / copy figés | Blocs / ordre | Composants partagés | Variantes responsive | Notes |
|--------------|---------------------|---------------|---------------------|----------------------|-------|
| Desktop Impression | Rangée **« Découpe »** ; segments **« Massicot »** / **« Presse »** ; tooltips ci-dessous | Après « Fond perdu », avant `gridIndication` | `ForgeSegmented`, `_Row`, `Tooltip` | — | ZIP only : le groupe reste grisé (FT-032) |
| Desktop tooltips | Massicot : « Grille serrée, traits aux cartes. Pour couper au massicot. » · Presse : « Deux bandes de quatre, écartées. Trait à 1 cm pour aligner la presse. » | Survol du segment | `Tooltip` | — | Copy figée, pas les `print()` du script |
| Desktop `gridIndication` | Même phrase : `N × M → K cartes par feuille · orientation` ; A3 Presse : `2 × (4 × 2)` | Sous Découpe | `gridIndication(print)` | — | Doit passer `cutLayout` au planificateur |
| Mobile IMPRESSION | Rangée **« Découpe »** ; valeur = libellé du mode ; feuille titre « Découpe », options Massicot / Presse | Après Fond perdu, avant Recto-verso | `MobileNavRow`, `SheetOption` | — | Note du groupe : phrase tooltip du mode **courant**, puis `duplexNote` (point) |
| Cubit | `setCutLayout` | — | `ForgeCubit` | desktop + mobile | `copyWith` sur `print` |

### Copy interdite

| Libellé à proscrire | Pourquoi | Libellé retenu |
|---------------------|----------|----------------|
| Pesse | faute | Presse |
| Guillotine (UI) | jargon | Massicot |
| Disposition / Layout (UI) | moins parlant que l'outil | Découpe |

### Invariants de cohérence (si UI)

- Changer Découpe met à jour `gridIndication` et la phrase de charnière
  (`duplexFlipPhrase`) : A3 Massicot est paysage, A3 Presse est portrait.
- `CutMarks` / fond perdu / papier / recto-verso restent indépendants.
- Mobile n'invente pas de tooltip au survol : la phrase d'aide est dans la
  note du groupe.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| `CutLayout` | `guillotine` | défaut | `PrintPlanner.grid` actuel (FT-010 / FT-016) ; traits de marge + coins carte | AC-1 |
| `CutLayout` | `press` | | Grille Presse ci-dessous ; pas de `cornerMarks` ; traits Presse | AC-2, AC-3 |
| Carte | orientation dessin | debout 63 × 88 | jamais tournée 90° dans la case | AC-2 |
| Bande | colonnes | 4 tuiles jointives | `columnGap = 0` | AC-2 |
| Bande | lignes / A4 | 2, gouttière verticale max | `rowGap` > 0 | AC-2 |
| `PaperSize` | `a4` / `letter` | Presse | **paysage** forcé, 4 × 2, `split = none` | AC-2 |
| `PaperSize` | `a3` / `tabloid` | Presse | **portrait** forcé, deux demi-feuilles empilées = deux A4/Letter Presse, `split = horizontal`, 4 × 4 | AC-2 |
| `Bleed` | 0–3 mm | Presse | tuile = carte + 2b ; jointif dans la bande | AC-2 |
| Marge | Massicot | 4 mm min | inchangé | AC-1 |
| Marge | Presse, vertical | 4 mm haut / bas | `rowGap = pageH − 2×tileH − 8` (demi-feuille) | AC-2 |
| Marge | Presse, horizontal | centrage `(W − 4×tileW) / 2` | **peut être < 4 mm** sur Letter / Tabloid à 3 mm (1,7 mm) — exclusion du plancher FT-010, explicite | AC-2 |
| Trait | coins carte FT-013 | Presse | liste vide | AC-3 |
| Trait | repères feuille FT-057 | Presse | inchangés (extrêmes de la grille, toujours) | AC-3 |
| Trait | marge aux bords de carte FT-010 | Presse | **absents** (plus de filets de colonne / ligne dans les marges) | AC-3 |
| Trait | calage bande | 10 mm du **bord de carte** vers la gouttière | horizontal, de `x = 0` à `x = pageWidth` ; un par bande ; dédoublonnés si coincidents (A4 3 mm) | AC-3 |
| Trait | milieu A3 / Tabloid | Presse | même géométrie FT-016 (`y = pageH / 2`), `dashed: true` | AC-3 |
| Trait | milieu A3 | Massicot | solide, inchangé | AC-1 |
| `CutMarks` | `none` | Presse | pas de calage bande ni de milieu ; repères FT-057 restent | AC-3 |
| `CutMarks` | front / back / both | Presse | calage + milieu suivent `onFront` / `onBack` comme les traits FT-010 | AC-3 |
| `CutSegment` | `dashed` | `false` défaut | Massicot tout solide ; Presse milieu seul en pointillés | AC-4 |
| `Duplex` | off / long / short | Presse | `hinge(orientation, duplex)` **inchangé** ; l'orientation Presse change l'axe | AC-5 |
| `PrintSettings` | `cutLayout` | `guillotine` défaut | `copyWith` ; hors égalité actuelle → ajouté aux `props` | AC-6 |
| ZIP | — | | inchangé | hors scope |
| Calibrage FT-057 | planche | | `calibrationPlan` lit `cutLayout` (même grille et traits que le tirage) | AC-3 |

## Persistance / offline

`N/A` — session, comme les autres champs de `PrintSettings`.

## Critères d'acceptation

- [x] AC-1 Massicot : `PrintPlanner.grid(paper, bleed)` (défaut
      `CutLayout.guillotine`) et `plan` sans `cutLayout` reproduisent les
      oracles FT-010 / FT-016 (A4 1 mm → 3 × 3 portrait 9 cartes ; A3 1 mm →
      6 × 3 paysage 18 ; coins carte et trait central **solide**). Aucun test
      Massicot existant n'est affaibli.

- [x] AC-2 Grille Presse : `grid(..., layout: CutLayout.press)` :

  | Papier | Fond perdu | Page (mm) | Grille | origin (mm) | rowGap (mm) | cartes / page |
  |---|---|---|---|---|---|---|
  | A4 | 0 mm | 297 × 210 paysage | 4 × 2 | (22.5, 4) | 26 | 8 |
  | A4 | 1 mm | 297 × 210 | 4 × 2 | (18.5, 4) | 22 | 8 |
  | A4 | 2 mm | 297 × 210 | 4 × 2 | (14.5, 4) | 18 | 8 |
  | A4 | 3 mm | 297 × 210 | 4 × 2 | (10.5, 4) | 14 | 8 |
  | A3 | 1 mm | 297 × 420 portrait | 4 × 4, `split` horizontal, blocs 4 × 2 | origin de demi-feuille (18.5, 4), rowGap 22 | 16 |
  | Letter | 1 mm | 279.4 × 215.9 paysage | 4 × 2 | ((279.4−260)/2, 4) = (9.7, 4) | 215.9−180−8 = 27.9 | 8 |
  | Letter | 3 mm | 279.4 × 215.9 | 4 × 2 | ((279.4−276)/2, 4) = (1.7, 4) | 215.9−188−8 = 19.9 | 8 |
  | Tabloid | 1 mm | 279.4 × 431.8 portrait | 4 × 4 split horizontal | origin / rowGap du Letter 1 mm | 16 |

  Tuile (c, r) : `x = originX + c × tileW` (sur la demi-feuille si split) ;
  `y = originY + localRow × (tileH + rowGap)`. A4 1 mm, (0, 0) → tuile
  (18.5, 4, 65, 90), carte (19.5, 5, 63, 88) ; (0, 1) → tuile
  (18.5, 116, 65, 90), carte (19.5, 117, 63, 88).

- [x] AC-3 Traits Presse (A4 1 mm, `CutMarks.front`, simplex) : `cornerMarks`
      vide ; `cutMarks` contient les 8 segments de `registrationMarks` plus
      deux horizontaux pleine largeur à **y = 103** (bande du haut : 5+88+10)
      et **y = 107** (bande du bas : 117−10), `dashed: false`. A4 3 mm : un
      seul calage à **y = 105** (les deux 10 mm coïncident). A3 1 mm :
      calages dans chaque demi-feuille (y = 103, 107 et y = 210+103, 210+107)
      plus le milieu `(0, 210)→(297, 210)` avec `dashed: true`. `CutMarks.none`
      : uniquement les 8 repères. `calibrationPlan` avec Presse A4 1 mm porte
      la même grille et les mêmes y de calage.

- [x] AC-4 PDF : un `CutSegment(dashed: true)` est tracé avec le motif
      `[3 2] 0 d` (points) puis réinitialisé `[] 0 d` ; un segment non
      `dashed` reste un trait continu (régression Massicot : le milieu A3
      Massicot n'émet pas ` d`).

- [x] AC-5 Duplex Presse : A4 1 mm paysage, `Bord long` →
      `FlipHinge.horizontal`, verso de (0, 0) en **(0, 1)**, `upsideDown:
      true` (FT-056). `Bord court` → `FlipHinge.vertical`, verso de (0, 0) en
      **(3, 0)**, `upsideDown: false`. A3 1 mm Presse portrait, `Bord long` →
      charnière verticale, verso de (0, 0) en **(3, 0)** ; `Bord court` →
      charnière horizontale, verso de (0, 0) en **(0, 3)**. Simplex : faces
      dans l'ordre ligne par ligne, 8 puis reste.

- [x] AC-6 Réglages : `PrintSettings()` a `cutLayout == guillotine` ;
      `copyWith(cutLayout: CutLayout.press)` le propage. Desktop : rangée
      Découpe, segments Massicot / Presse, tooltips figés. Mobile : rangée
      Découpe, feuille à deux options. `setCutLayout` met à jour l'état.
      `gridIndication` A4 1 mm Presse = `4 × 2 → 8 cartes par feuille ·
      paysage` ; A3 1 mm Presse = `2 × (4 × 2) → 16 cartes par feuille ·
      portrait`. `duplexFlipPhrase` A3 1 mm Presse + bord long mentionne le
      retournement **livre** (charnière verticale), pas le calendrier du
      Massicot A3 paysage.

- [x] AC-7 Pureté : `domain/` sans Flutter / `dart:io` / `http`.

## Cible de convergence

### Architecture cible

```
print_settings.dart     + CutLayout { guillotine, press }
print_plan.dart         + PageGrid.rowGap ; CutSegment.dashed
print_planner.dart      grid(..., layout:) ; _pressGrid ; traits Presse
native_pdf_writer.dart  motif pointillé si dashed
formats.dart            grid() lit print.cutLayout ; copy Découpe / tooltips
mobile_formats.dart     cutLayoutRowLabel + note
settings_panel.dart     rangée Découpe
mobile_settings_screen  rangée + feuille
forge_cubit.dart        setCutLayout
forge_keys / mobile_keys
```

`PrintPlanner.grid(paper, bleed)` sans `layout` reste Massicot : tous les
appels existants sont valides.

### Reliquats / dépréciations

- Aucun.

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| 1,2,5,6 | domaine | `models/print_settings.dart` | `CutLayout` + champ |
| 2,3,4 | domaine | `models/print_plan.dart` | `rowGap`, `dashed` |
| 1–5,7 | domaine | `print_planner.dart` | grille / traits / plan / calibrage |
| 4 | data | `native_pdf_writer.dart` | dash PDF |
| 6 | présentation | `formats.dart`, `mobile_formats.dart` | copy + `grid` avec layout |
| 6 | présentation | `settings_panel.dart`, `mobile_settings_screen.dart`, `forge_cubit.dart`, clés | rangée |
| 6 | présentation | `forge_segmented.dart` | `tooltip:` optionnel par valeur |

### Formules Presse (demi-feuille paysage)

```
tileW = 63 + 2b
tileH = 88 + 2b
pageW, pageH = dimensions paysage du petit papier (A4 297×210, Letter 279.4×215.9)
originX = (pageW − 4 × tileW) / 2
originY = 4
rowGap = pageH − 2 × tileH − 8
guideY_top    = originY + b + 88 + 10
guideY_bottom = originY + tileH + rowGap + b − 10
```

Demi-feuille du bas (A3 / Tabloid) : ajouter `pageHeight / 2` aux y.

Pointillés PDF : `3 2` (unités du user space = points).

## Précédents réutilisés

| Mécanisme | Précédent (fichier:lignes) | Réutilisé tel quel / étendu / aucun |
|-----------|----------------------------|--------------------------------------|
| Grille / tuile / carte | `print_planner.dart` `grid` / `_grid` / `_split` | étendu : branche `CutLayout.press` |
| Demi-feuille | FT-016 `_split` + `PageGrid.tile` | étendu : `rowGap` dans `tile()` |
| Charnière | `PrintPlanner.hinge` FT-055 / `_duplex` FT-056 | **tel quel** (orientation Presse en entrée) |
| Repères d'angle feuille | `registrationMarks` FT-057 L485+ | tel quel |
| Traits de coin carte | `_cornerMarks` FT-013 | non appelés en Presse |
| Segmenté Réglages | `ForgeSegmented` + `_Row` FT-032 | étendu tooltip optionnel |
| Feuille d'options mobile | `showMobileOptionSheet` FT-047 / FT-055 | tel quel |
| Écrivain PDF | `native_pdf_writer.dart` `_stroke` | étendu dash |
| Script Python | `refs/proxyforge/proxyforge.py` | **aucun** (pas de mise en page PDF) |

## Scénarios BDD de cadrage

### Couche domaine

```gherkin
Feature: Presse cut layout

  Scenario: AC-1 - Guillotine A4 1 mm stays 3 x 3 portrait
    Given cut layout guillotine
    When the planner grids A4 at 1 mm
    Then the grid is 3 columns by 3 rows, portrait, 9 slots, rowGap 0

  Scenario: AC-2 - Press A4 1 mm is 4 x 2 landscape with gutter
    Given cut layout press
    When the planner grids A4 at 1 mm
    Then the page is 297 by 210, 4 by 2, origin (18.5, 4), rowGap 22
    And tile (0, 1) is at y 116

  Scenario: AC-2 - Press A3 1 mm is two stacked A4 press sheets
    Given cut layout press
    When the planner grids A3 at 1 mm
    Then the page is 297 by 420 portrait, 4 by 4, horizontal split, 16 slots

  Scenario: AC-3 - Press A4 1 mm has strip guides and no card corners
    Given cut layout press, A4 1 mm, cut marks on the front, simplex
    When the planner plans one card
    Then cornerMarks is empty
    And cutMarks include full-width horizontals at y 103 and y 107

  Scenario: AC-3 - Press A4 3 mm collapses both guides
    Given cut layout press, A4 3 mm
    When strip guides are built
    Then there is a single full-width guide at y 105

  Scenario: AC-3 - Press A3 midline is dashed
    Given cut layout press, A3 1 mm
    When cut marks are built
    Then the segment from (0, 210) to (297, 210) is dashed

  Scenario: AC-5 - Press A4 long edge mirrors to the other strip
    Given cut layout press, A4 1 mm, duplex longEdge, a DFC in slot (0, 0)
    When the planner plans
    Then the back occupies (0, 1) and is upside down

  Scenario: AC-5 - Press A4 short edge mirrors in the same strip
    Given cut layout press, A4 1 mm, duplex shortEdge, a DFC in slot (0, 0)
    When the planner plans
    Then the back occupies (3, 0) and is not upside down

  Scenario: AC-5 - Press A3 long edge mirrors columns
    Given cut layout press, A3 1 mm, duplex longEdge, a DFC in slot (0, 0)
    When the planner plans
    Then the back occupies (3, 0)
```

### Couche présentation

```gherkin
Feature: Découpe setting

  Scenario: AC-6 - Default label and press indication
    Given default print settings
    Then cut layout is Massicot
    And gridIndication for A4 1 mm press is "4 × 2 → 8 cartes par feuille · paysage"

  Scenario: AC-6 - Desktop segmented control
    Given the desktop settings panel
    Then a Découpe row offers Massicot and Presse
    And each segment has its frozen tooltip

  Scenario: AC-6 - Mobile row
    Given the mobile settings screen
    Then a Découpe row shows the current layout label
    And the option sheet lists Massicot and Presse
```

### Couche data

```gherkin
Feature: Dashed cut marks in the PDF

  Scenario: AC-4 - Dashed segment emits a dash pattern
    Given a page whose cutMarks include one dashed segment
    When the native writer builds the content stream
    Then the stream contains "3 2" dash and a reset
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `print_planner.dart` | domaine | `test/features/forge/domain/print_planner_test.dart` | AC-1 régression + AC-2/3/5 |
| `print_settings.dart` | domaine | `print_settings_test.dart` | AC-6 défaut / copyWith |
| `native_pdf_writer.dart` | data | `native_pdf_writer_test.dart` | AC-4 |
| `formats.dart` | présentation | `formats_test.dart` | AC-6 indication + phrase charnière |
| `settings_panel.dart` | widget | test Réglages desktop existant (étendre) | AC-6 rangée |
| `mobile_settings_screen.dart` | widget | `mobile_settings` test existant | AC-6 rangée |
| `forge_cubit.dart` | cubit | `forge_cubit_test.dart` | `setCutLayout` |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests unitaires | Code | Preuves |
|----|------------|---------------|-----------------|------|---------|
| 1 | — | Guillotine A4 1 mm | `print_planner_test` existants verts | `print_planner.dart` | `flutter test` |
| 2 | — | Grilles A4/A3/Letter | nouveaux cas `print_planner_test` | `PageGrid.tile` + `_pressGrid` | idem |
| 3 | — | Guides / coins / A3 dash / none / calibrage | idem | `_pressCutMarks` | idem |
| 4 | — | Stream PDF | `native_pdf_writer_test` | `_stroke` | idem |
| 5 | — | Duplex A4/A3 | `print_planner_test` | `_duplex` + hinge | idem |
| 6 | rangée Découpe + tooltips | desktop / mobile / formats | formats + widgets + cubit | settings + formats | idem |
| 7 | — | — | analyse domaine | pas d'import Flutter | `flutter analyze` |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-09-22 | Grille = toujours le max de cartes (FT-010) | En Presse, 8 / 16 volontairement (2 bandes) | `grid(..., layout:)` |
| 2026-09-22 | Traits de coin sur chaque carte (FT-013) | Absents en Presse (lame de presse) | `cornerMarks` vide |
| 2026-09-22 | Marge min 4 mm partout | Letter/Tabloid 3 mm Presse : originX 1,7 mm | variante Letter |
| 2026-09-22 | Trait milieu A3 toujours solide | Pointillé en Presse seulement | `CutSegment.dashed` |
| 2026-09-24 | Pas de traits de coin en Presse (imposé) | Suite demandée par l'utilisateur : « Traits aux cartes » Aucun / Droits / Arrondis au choix dans **les deux** modes — reprise par FT-059, pas ici | FT-059 |
| 2026-09-24 | Bandes Impressions / Dos : `ListView` horizontale nue (molette et ascenseur absents sur desktop, pad seul) | Hors périmètre Presse, remontée utilisateur : `HorizontalStrip` partagé (molette verticale → horizontal, ascenseur toujours visible, glisser souris) ; marges 16/8 → 14/10 ; sans maquette, accord utilisateur | commit `[FIX]` séparé ; `printings_panel.dart`, `back_picker_panel.dart`, `horizontal_strip_test.dart` |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| Test d'impression Presse (A4 / A3, passage en presse) non fait | 7/7 AC automatisés, 568 tests verts | Retour utilisateur après impression | |
| Maquette Réglages v2 sans rangée Découpe | Contrat = motif `_Row` / `MobileNavRow` déjà figé (FT-055) | Recapturer la maquette si un prochain chantier Réglages | |

## Validation finale / preuves

- [x] `dart format .` — 221 files, 0 changed (2026-09-22)
- [x] `flutter analyze` — No issues found (4.9s)
- [x] `flutter test` — **565** tests passed (14s)
- [x] Design canonique : motifs Réglages v2 / mobile existants
- [ ] QA manuelle (impression + presse) — à l'utilisateur

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-22 | en attente test manuel | Imprimer un A4/A3 Presse et passer une bande dans la presse | — |
| 2026-09-24 | GO (automatisé) — clôture à la demande de l'utilisateur ; test d'impression reporté en dette | — | voir commit de clôture |

## Hors scope

- Largeur de presse ou offset 10 mm configurables
- Tourner les cartes de 90° dans la case
- Changer le ZIP, le massicot, ou le papier par défaut
- Recalage automatique du pilote d'impression
- Nouvelle planche de calibrage distincte (la planche existante suit `cutLayout`)

## Artefacts temporaires

- `refs/presse/` : non requis (pas de nouvelle maquette)
- `plans/presse-layout/` : gitignored
