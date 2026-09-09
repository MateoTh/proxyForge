---
id: FT-010
title: "Moteur de mise en page d'impression — PrintPlanner pur : papier, grille calculée, fond perdu, recto-verso miroir, traits de coupe"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-006, FT-007]
evolves: ""
created: 2026-09-08
updated: 2026-09-08
started: 2026-09-08
completed: 2026-09-08
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-010 : Moteur de mise en page d'impression (pur)

## Contexte

Le brief supposait Proxxied pour la mise en page. Proxxied n'a pas d'API et
apparie les versos à la main (mémoire `proxxied-integration`). Décision
produit du 2026-09-08 : proxyforge produit **lui-même un PDF imprimable**, à
côté du ZIP Proxxied qui reste un export parmi deux. C'est un **pivot** sur une
supposition du brief, pas sur l'une de ses trois décisions figées (Dart pur,
Upscayl détecté, pas de Chromium).

Référence de chantier : le PDF Proxxied A3 de l'utilisateur, mesuré dans
`refs/print-layout/proxxied-a3-anatomie.md` (tuiles 65 × 90 mm contiguës =
carte 63 × 88 + 1 mm de fond perdu, verso miroir en colonnes, dos officiel sur
les emplacements sans verso, traits de coupe au verso seulement, images
partagées).

Ce chantier livre la partie **pure** : réglages d'impression, calcul de grille,
plan de pages avec positions en millimètres, miroir duplex, traits de coupe.
L'écriture du PDF est FT-011 (dépendance `image` **validée** le 2026-09-08,
écrivain PDF **maison** — pas de package `pdf`) ; les Réglages et l'écran
Terminé à deux fichiers sont FT-012 (**maquette requise**).

Arbitrages utilisateur du 2026-09-08 (ne pas rouvrir) : fond perdu réglable
0–3 mm ; recto-verso réglable (désactivé / bord long / bord court) ; papier
A4 / A3 / Letter / Tabloid, grille calculée ; dos = image choisie par
l'utilisateur, sinon vide ; traits réglables (verso / deux faces / aucun) ;
sortie ZIP / PDF / les deux, défaut « les deux ».

## Objectif

`PrintPlanner.plan(...)` (pur) : decklist parsée + cartes résolues + images +
réglages → `PrintPlan` : papier, orientation, grille, pages ordonnées, chaque
page portant ses emplacements (tuile, carte, image, couleur de fond perdu),
ses traits de coupe et son libellé. Le résultat est **entièrement décrit en
mm**, origine en haut à gauche, y vers le bas : FT-011 ne fait que convertir
en points et dessiner.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec | `specs/done/FT-010-print-layout.md` | Source de vérité |
| 2 | Décision produit | échange du 2026-09-08 (7 arbitrages ci-dessus) | Intention |
| 3 | UX / maquette | `N/A` ici ; FT-012 | |
| 4 | Ref de chantier | `refs/print-layout/proxxied-a3-anatomie.md` + 2 pages rendues | mesures, pas de code |

## Référence design canonique / Contrat UI

`N/A` — aucune UI dans ce chantier.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve |
|--------|--------------|--------|---------------------|--------|
| Carte | dimensions | **63 × 88 mm** | constante `PrintPlanner.cardWidth/Height` (taille officielle Magic, celle de Proxxied ; pas 63.5 × 88.9 = poker) | AC-1 |
| `PaperSize` | `a4` | 210 × 297 | | AC-1 |
| `PaperSize` | `a3` | 297 × 420 | **défaut** (l'utilisateur imprime en A3) | AC-1 |
| `PaperSize` | `letter` | 215.9 × 279.4 | | AC-1 |
| `PaperSize` | `tabloid` | 279.4 × 431.8 | | AC-1 |
| `Bleed` | `none` / `mm1` / `mm2` / `mm3` | 0 / 1 / 2 / 3 mm | tuile = carte + 2 × b ; **défaut `mm1`** (Proxxied) | AC-1, AC-2 |
| Marge | minimale | **4 mm** | constante ; tout ce qui ne tient pas dans `papier − 2 × 4 mm` réduit la grille (Letter + 1 mm laisse 4.7 mm : passe) | AC-1 |
| `PageOrientation` | `portrait` / `landscape` | | **calculée** (A3 et Tabloid : voir FT-016, feuille coupée en deux) : celle qui place le plus de cartes ; `portrait` à égalité. Ex. A4 à 3 mm : portrait 2 × 3 = 6, paysage 4 × 2 = 8 → paysage ; **A3 à 0–2 mm : paysage 6 × 3 = 18** (Proxxied : 4 × 4 = 16). `grid(..., orientation:)` permet de forcer le sens (oracle Proxxied en test ; pas exposé en V1) | AC-1 |
| `PageGrid` | `columns`, `rows` | `floor((L − 8) / tuile)` | bloc **centré** : `originX = (L − columns × tuile) / 2`, idem y | AC-1 |
| `PageGrid` | grille nulle | `columns == 0 \|\| rows == 0` | impossible avec les 4 papiers et les 4 fonds perdus (min : Letter 3 mm paysage 3 × 2) ; le planificateur lève `ArgumentError` par sécurité | AC-1 |
| `PrintSlot` | `tile` / `card` | `card = tile` inset de `b` | | AC-2 |
| `PrintSlot` | `imagePath` | `null` | emplacement **vide** : rien n'est dessiné, ni image ni fond perdu | AC-4 |
| `PrintSlot` | `bleedColor` | `BorderColor.fromScryfall(border_color)` | `black` → noir, `white` → blanc, `silver` → C0C0C0, `gold` → D4AF37, `borderless` / absent / inconnu → **noir** ; le dos par défaut → noir | AC-6 |
| `ResolvedCard` | `borderColor` | `card['border_color']` | nouveau champ (racine Scryfall, y compris DFC) ; absent → `black` | AC-6 |
| Séquence | quantités | fusion par clé, ordre de première apparition, exemplaires consécutifs | **même règle que `ZipPlanner`**, extraite dans `mergedQuantities` | AC-3 |
| Séquence | carte sans image dans `images` | | ignorée (comme `ZipPlanner`) | AC-3 |
| `Duplex` | `off` | | chaque face occupe un emplacement : recto puis verso adjacents ; toutes les pages sont `PageSide.front`, sans libellé | AC-3 |
| `Duplex` | `longEdge` | **défaut** | pages **entrelacées** recto, verso ; le verso est le **miroir** du recto autour du **bord long** : portrait → colonnes `(columns − 1 − c, r)`, paysage → lignes `(c, rows − 1 − r)` | AC-4 |
| `Duplex` | `shortEdge` | | miroir autour du **bord court** : portrait → lignes, paysage → colonnes | AC-4 |
| Page verso | emplacement dont la carte a un verso | | image du verso de la carte, `bleedColor` de la carte | AC-4 |
| Page verso | emplacement dont la carte n'a pas de verso | `backImagePath != null` | image de dos choisie, `bleedColor` noir | AC-4 |
| Page verso | idem | `backImagePath == null` | emplacement vide | AC-4 |
| Page verso | aucun verso ni dos sur la page | | ~~page verso quand même émise~~ → **FT-015 (2026-09-09)** : page verso émise seulement si la planche porte ≥ 1 verso ; les cartes à verso sont regroupées en tête ; le PDF a une section recto-verso puis une section simple face | AC-4 → FT-015 |
| Page verso | `label` | `« Verso »` | FT-011 le dessine en pied ; recto : `null` | AC-4 |
| Dernière page | partiellement remplie | | emplacements absents (pas de slot vide en fin de page) ; **jamais** de page vide | AC-3 |
| `CutMarks` | `back` | | duplex : traits sur les pages verso seulement (recto propre, on découpe côté dos) ; simplex : traits sur toutes les pages (l'unique face) | AC-5 |
| `CutMarks` | `front` | **défaut** (2026-09-09 : l'utilisateur coupe côté image et ne veut rien au verso) | traits (marge + coins) sur les pages recto seulement | AC-5 |
| `CutMarks` | `both` | défaut du 2026-09-08 au 2026-09-09 (`back` était le défaut Proxxied à l'origine) | traits sur toutes les pages | AC-5 |
| `CutMarks` | `none` | | aucun trait | AC-5 |
| Trait | position | aux **bords de carte** (pas de tuile) | `b > 0` : deux traits à `2b` d'écart entre deux cartes ; `b == 0` : un trait partagé (dédoublonné) | AC-5 |
| Trait | étendue | **dans les marges seulement** | verticaux : `(x, 0) → (x, originY + b)` et `(x, H − originY − b) → (x, H)` ; horizontaux symétriques ; jamais à travers le bloc | AC-5 |
| `OutputKind` | `zip` / `pdf` / `both` | | `ForgeSettings.output`, **défaut `both`** ; inerte jusqu'à FT-011 (l'orchestrateur l'y lira) | AC-7 |
| `PrintSettings` | champs | `paper`, `bleed`, `duplex`, `cutMarks`, `backImagePath` | valeur immuable, `copyWith`, portée par `ForgeSettings.print` ; défauts ci-dessus | AC-7 |

## Persistance / offline

`N/A` — réglages en mémoire pour la session, comme `ForgeSettings` (FT-002).

## Critères d'acceptation

- [x] AC-1 Grille : `PrintPlanner.grid(paper, bleed)` donne, avec orientation et origine centrée :
  A4 0 mm → 3 × 3 portrait, origine (10.5, 16.5) ; A4 3 mm → 4 × 2 **paysage** (page 297 × 210), 8 cartes ;
  A3 1 mm → **6 × 3 paysage** (page 420 × 297), 18 cartes, origine (15, 13.5) ; A3 3 mm → 4 × 4 portrait ;
  A3 1 mm **forcé portrait** → 4 × 4, origine **(18.5, 30)** et abscisses de tuiles 18.5 / 83.5 / 148.5 / 213.5 (= Proxxied 52.44 / 236.70 / 420.96 / 605.22 pt) ;
  Letter 1 mm → 3 × 3 portrait ; Letter 2 mm → 4 × 2 paysage ; Letter 3 mm → 3 × 2 portrait (égalité 6/6 → portrait) ;
  Tabloid 0–1 mm → 6 × 3 paysage ; Tabloid 2 mm → 4 × 4 ; Tabloid 3 mm → 3 × 4 portrait (égalité 12/12 → portrait).
  Table complète des 16 combinaisons (calculée, vérifiée par les tests) :

  | Papier | Fond perdu | Grille | Cartes / page |
  |---|---|---|---|
  | A4 | 0 mm | 3 × 3 portrait | **9** |
  | A4 | 1 mm | 3 × 3 portrait | **9** |
  | A4 | 2 mm | 3 × 3 portrait | **9** |
  | A4 | 3 mm | 4 × 2 paysage | **8** |
  | A3 | 0 mm | 6 × 3 paysage | **18** |
  | A3 | 1 mm | 6 × 3 paysage | **18** |
  | A3 | 2 mm | 6 × 3 paysage | **18** |
  | A3 | 3 mm | 4 × 4 portrait | **16** |
  | Letter | 0 mm | 3 × 3 portrait | **9** |
  | Letter | 1 mm | 3 × 3 portrait | **9** |
  | Letter | 2 mm | 4 × 2 paysage | **8** |
  | Letter | 3 mm | 3 × 2 portrait | **6** |
  | Tabloid | 0 mm | 6 × 3 paysage | **18** |
  | Tabloid | 1 mm | 6 × 3 paysage | **18** |
  | Tabloid | 2 mm | 4 × 4 portrait | **16** |
  | Tabloid | 3 mm | 3 × 4 portrait | **12** |

- [x] AC-2 Tuile et carte : A3 1 mm forcé portrait, emplacement (c = 1, r = 0) → tuile (83.5, 30, 65, 90), carte (84.5, 31, 63, 88) ; à 0 mm tuile == carte.
- [x] AC-3 Séquence simplex : `4 Bolt + 1 DFC + 1 Ring` sur A4 0 mm → une page de 7 emplacements dans l'ordre Bolt ×4, DFC recto, DFC verso, Ring (ligne par ligne) ; 13 cartes simples → 2 pages (9 + 4), aucune page vide ; deux lignes `Bolt` (3 + 1) → 4 exemplaires consécutifs ; une carte résolue sans image est ignorée ; `cardCount` = exemplaires physiques.
- [x] AC-4 Duplex : A4 1 mm (3 × 3 portrait) bord long, 10 cartes dont une DFC au 1ᵉʳ rang (c = 0, r = 0) → 4 pages [recto, verso, recto, verso], le verso de la DFC en (c = **2**, r = 0) de la page 2, les 8 autres emplacements de la page 2 portent `backImagePath` quand il est fourni et sont vides sinon ; la page 4 (verso de la 10ᵉ carte seule) est émise avec 1 emplacement en (2, 0) ; `label` = « Verso » sur les pages 2 et 4, `null` sur 1 et 3. Bord court sur le même cas → verso en (c = 0, r = **2**). A4 3 mm (paysage 4 × 2) bord long → verso en (c = 0, r = **1**) ; bord court → (c = **3**, r = 0).
- [x] AC-5 Traits : A3 1 mm (paysage 6 × 3, origine (15, 13.5)), réglage `back`, duplex → page recto sans trait, page verso avec verticaux en x = 16, 79, 81, 144, 146, 209, 211, 274, 276, 339, 341, 404, chacun en deux segments `(x, 0)→(x, 14.5)` et `(x, 282.5)→(x, 297)`, et horizontaux en y = 14.5, 102.5, 104.5, 192.5, 194.5, 282.5 en segments `(0, y)→(16, y)` et `(404, y)→(420, y)` — **36 segments** ; A4 0 mm simplex `back` → traits sur l'unique page, verticaux **dédoublonnés** en x = 10.5, 73.5, 136.5, 199.5 et horizontaux en y = 16.5, 104.5, 192.5, 280.5 (16 segments) ; `both` → sur toutes les pages ; `none` → aucun.
- [x] AC-6 Couleur de fond perdu : carte `border_color: white` → `BorderColor.white` ; `borderless` → `black` ; absent → `black` ; dos par défaut → `black` ; `ScryfallResolver` renseigne `ResolvedCard.borderColor` depuis la fixture (`collection_with_not_found.json` porte un `white`).
- [x] AC-7 Réglages : `PrintSettings()` = A3, 1 mm, bord long, traits `both` (défaut `back` jusqu'au 2026-09-08 soir), pas de dos ; `ForgeSettings` porte `output = both` et `print` par défaut, `copyWith` les propage ; `ZipPlanner` inchangé après extraction de `mergedQuantities` (suite FT-006 verte).
- [x] AC-8 Pureté : `domain/` sans `http` / `dart:io` / Flutter (garde FT-001).

## Cible de convergence

### Architecture cible

```
lib/features/forge/domain/
├── models/
│   ├── print_settings.dart      # PaperSize, Bleed, Duplex, CutMarks, OutputKind, PrintSettings
│   ├── print_plan.dart          # Orientation, PageGrid, RectMm, Segment, PageSide, PrintSlot, PrintPage, PrintPlan
│   ├── border_color.dart        # BorderColor (+ fromScryfall)
│   ├── forge_settings.dart      # + output, print
│   └── resolved_card.dart       # + borderColor
├── deck_quantities.dart         # mergedQuantities(entries, resolved) — extrait de ZipPlanner
├── zip_planner.dart             # utilise mergedQuantities
├── print_planner.dart           # PrintPlanner.grid(paper, bleed) ; PrintPlanner.plan(...)
└── scryfall_resolver.dart       # borderColor
```

### Reliquats / dépréciations

- Aucun.

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| 1,2,3,4,5 | domaine | `print_planner.dart`, `models/print_plan.dart` | créer |
| 7 | domaine | `models/print_settings.dart` | créer |
| 7 | domaine | `models/forge_settings.dart` | étendre (`output`, `print`) |
| 6 | domaine | `models/border_color.dart`, `models/resolved_card.dart`, `scryfall_resolver.dart` | créer / étendre |
| 3,7 | domaine | `deck_quantities.dart`, `zip_planner.dart` | extraire / refactorer |

### Signature

```dart
PrintPlan plan({
  required List<DeckEntry> entries,
  required Map<CardKey, ResolvedCard> resolved,
  required Map<(CardKey, FaceSide), String> images,
  required PrintSettings settings,
});
static PageGrid grid(PaperSize paper, Bleed bleed, {PageOrientation? orientation});
```

### Repère

Millimètres, origine en **haut à gauche**, y vers le **bas** (comme l'UI).
FT-011 convertit (`pt = mm × 72 / 25.4`) et renverse y (PDF : origine en bas).

## Précédents réutilisés

| Mécanisme | Précédent (fichier:lignes) | Réutilisé tel quel / étendu / aucun |
|-----------|----------------------------|--------------------------------------|
| Fusion des quantités par clé, ordre de première apparition, exemplaires consécutifs, carte sans image ignorée | `ZipPlanner.plan` (FT-006) | **extrait** dans `mergedQuantities`, partagé |
| Faces : `card.faces` décide des versos (`layout`, meld = face unique) | `FaceExtractor` (FT-001) | tel quel via `ResolvedCard.faces` |
| Décodage d'un champ racine Scryfall (`oracle_id`) | `ScryfallResolver` (FT-008) | même geste pour `border_color` |
| Mise en page | `refs/proxyforge/proxyforge.py` | **aucun précédent** : le script délègue la mise en page à Proxxied |
| Géométrie de référence | PDF Proxxied mesuré (`refs/print-layout/`) | valeurs reprises comme oracle de test (A3 1 mm) |

## Scénarios BDD de cadrage

```gherkin
Feature: PrintPlanner.grid
  Scenario: AC-1 - A3 with 1 mm bleed matches the Proxxied sheet
    When grid(a3, mm1) runs
    Then columns 4, rows 4, portrait, origin (18.5, 30), tile x at 18.5 83.5 148.5 213.5
  Scenario: AC-1 - Orientation picks the larger grid, portrait on ties
    Then grid(a4, mm3) is landscape 4×2, grid(letter, mm2) is landscape 4×2,
      grid(letter, mm3) is portrait 3×2, grid(tabloid, mm3) is portrait 3×4

Feature: PrintPlanner.plan (simplex)
  Scenario: AC-3 - Faces fill the page in decklist order
    Given 4 Bolt, 1 DFC, 1 Ring on a4 with bleed none and duplex off
    Then one front page with 7 slots: Bolt Bolt Bolt Bolt DFC-front DFC-back Ring
  Scenario: AC-3 - Pages are filled without empty pages
    Given 13 single cards on a4 with bleed none
    Then 2 pages of 9 and 4 slots

Feature: PrintPlanner.plan (duplex)
  Scenario: AC-4 - Long-edge back page mirrors columns and carries the default back
    Given 17 cards on a3 mm1, DFC at rank 6, backImagePath /b.png, duplex longEdge
    Then pages are [front, back, front, back]
    And page 2 slot (2,1) is the DFC back, its 15 other slots are /b.png
    And page 4 has 1 slot; pages 2 and 4 are labelled "Verso"
  Scenario: AC-4 - Without a back image the back slots are empty but the page exists
    Given the same deck with backImagePath null
    Then page 2 has 16 slots, 15 with imagePath null
  Scenario: AC-4 - Short edge mirrors rows; landscape long edge mirrors rows
    Then a3 shortEdge puts the DFC back at (1,2); a4 mm3 longEdge puts a (0,0) back at (0,1)

Feature: Cut marks
  Scenario: AC-5 - Back-only marks in the margins at the card edges
    Given a3 mm1 duplex longEdge with cutMarks back
    Then the front page has no segment and the back page has 32 segments
      with vertical x in [19.5, 82.5, 84.5, 147.5, 149.5, 212.5, 214.5, 277.5]
  Scenario: AC-5 - Zero bleed shares one line per boundary
    Given a4 none simplex with cutMarks back
    Then vertical x are [10.5, 73.5, 136.5, 199.5]

Feature: Bleed colour
  Scenario: AC-6 - Border colour comes from Scryfall, defaults to black
    Then white → white, borderless → black, missing → black, default back → black
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `print_planner.dart`, `models/print_plan.dart` | domaine | `test/features/forge/domain/print_planner_test.dart` | AC-1 ×2, AC-2 ×1, AC-3 ×3, AC-4 ×3, AC-5 ×3 |
| `models/print_settings.dart`, `models/forge_settings.dart` | domaine | `test/features/forge/domain/models/print_settings_test.dart` | AC-7 ×2 |
| `models/border_color.dart`, `scryfall_resolver.dart` | domaine | `print_planner_test.dart` (couleur), `scryfall_resolver_test.dart` (+1) | AC-6 ×2 |
| `deck_quantities.dart`, `zip_planner.dart` | domaine | `zip_planner_test.dart` (existant) | AC-7 (non-régression) |
| `domain/**` | garde | `domain_purity_test.dart` | AC-8 |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests | Code | Preuves |
|----|------------|---------------|-------|------|---------|
| 1,2 | — | grid ×2 | `print_planner_test` | `print_planner.dart`, `print_plan.dart` | QA GO |
| 3 | — | simplex ×2 | `print_planner_test` | `print_planner.dart`, `deck_quantities.dart` | QA GO |
| 4 | — | duplex ×3 | `print_planner_test` | `print_planner.dart` | QA GO |
| 5 | — | cut marks ×2 | `print_planner_test` | `print_planner.dart` | QA GO |
| 6 | — | colour ×1 | `print_planner_test`, `scryfall_resolver_test` | `border_color.dart`, `resolved_card.dart`, `scryfall_resolver.dart` | QA GO |
| 7 | — | — | `print_settings_test`, `zip_planner_test` | `print_settings.dart`, `forge_settings.dart`, `zip_planner.dart` | QA GO |
| 8 | — | garde | `domain_purity_test` | — | QA GO |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|------------------|------------------------|
| 2026-09-08 | Brief : mise en page par Proxxied | PDF interne, ZIP Proxxied conservé comme second export | SoT architecture (§ Décisions produit) |
| 2026-09-08 | Mémoire : carte 63.5 × 88.9 mm, marge 5 mm, grille 3 × 3 fixe | 63 × 88 (officielle, Proxxied), marge 4 mm, grille **calculée** avec orientation automatique | variantes, AC-1 |
| 2026-09-08 | Mémoire : fond perdu « par extension de bordure » dans le bitmap | rectangle de la couleur de bordure Scryfall **sous** l'image (pur, sans traitement d'image) ; corners transparents composés sur cette couleur en FT-011 | variantes, AC-6 |
| 2026-09-08 | Mémoire : package `pdf` | écrivain PDF maison, `image` seule (FT-011) | Hors scope |
| 2026-09-08 | Spec P2 : « A3 → 4 × 4 portrait comme Proxxied » | la règle « le plus de cartes » donne **6 × 3 paysage = 18** sur A3 à 0–2 mm et Tabloid à 0–1 mm (vu au premier passage des tests) ; règle conservée (12,5 % de papier en moins), Proxxied reproductible via `orientation:` forcé ; un réglage d'orientation reste possible en FT-012 si l'usage le réclame | AC-1, AC-4, AC-5, tests |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| Fond perdu plat (couleur unie) sur les cartes `borderless` et à bordure blanche | valeurs arbitrées AC-6 | si visible à l'impression : extension des pixels de bord en FT-011 (`image` disponible) | |

## Validation finale / preuves

- [x] `dart format .`
- [x] `flutter analyze`
- [x] `flutter test`
- [x] Design canonique figé ou `N/A`
- [x] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-08 | GO | aucun — 8/8 ACs, 195 tests verts (+20 : 14 planificateur, 5 réglages, 1 résolveur), garde de pureté verte, `ZipPlanner` inchangé après extraction, build macOS vert | `a98ac5b` |

### Preuves collées

```
$ dart format .
Formatted 112 files (0 changed) in 0.29 seconds.
$ flutter analyze
No issues found! (ran in 3.2s)
$ flutter test
00:04 +195: All tests passed!
$ flutter build macos --debug
✓ Built build/macos/Build/Products/Debug/proxyforge.app
```

Oracle externe : la grille A3 1 mm **forcée portrait** reproduit les
positions du PDF Proxxied mesuré (origine 18.5 / 30 mm, tuiles à 18.5 / 83.5 /
148.5 / 213.5 mm = 52.44 / 236.70 / 420.96 / 605.22 pt ; premier trait de
coupe à 19.5 mm = 55.14 pt). Aucun appel réseau ni fichier : moteur pur.

**Fait pour FT-012** : le premier passage des tests a montré que la règle
« le plus de cartes » met l'A3 en paysage 6 × 3 (18 cartes) au lieu du 4 × 4
de Proxxied ; si l'utilisateur préfère le 4 × 4 à l'usage, un réglage
d'orientation (auto / portrait / paysage) est à un paramètre près
(`grid(..., orientation:)` existe déjà).

## Hors scope

- **FT-011 — écrivain PDF maison** : port `PdfWriter`, dépendance `image` (validée), PNG → JPEG q92 en isolate avec composition des coins transparents sur `bleedColor`, un objet image par chemin distinct, libellé Helvetica base-14, événements `PdfStarted` / `PdfCompleted`, `OutputKind` lu par l'orchestrateur, nom `<base>.pdf` à côté du ZIP.
- **FT-012 — UI** : Réglages (sortie, papier, fond perdu, recto-verso, traits, image de dos, indication « N × M = K cartes par page » via `PrintPlanner.grid`), écran Terminé à deux fichiers ; **maquette requise**.
- Aperçu de la première page dans l'app ; repères Silhouette / Cricut ; format de papier personnalisé ; dos Scryfall (`backs.scryfall.io`, hôte et droits).

## Artefacts temporaires

- `plans/print-layout/` : gitignored.
