---
id: FT-056
title: "Recto-verso : rotation 180° des images de dos quand la charnière est horizontale"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-010, FT-011, FT-046, FT-055]
evolves: "FT-055 (journal de pivot « rotation 180° non retenue » — infirmé par impression témoin)"
created: 2026-09-14
updated: 2026-09-14
started: 2026-09-14
completed: 2026-09-14
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-056 : Rotation 180° des images de dos (charnière horizontale)

## Contexte

Impression témoin du 2026-09-14 (A3 1 mm → paysage 6 × 3, recto-verso `Bord
long`, dos « Proxy », carte recto-verso témoin) : chaque dos tombe **dans la
bonne case** derrière son recto, mais **tête-bêche**. C'est exactement le cas
que FT-055 avait laissé en « Hors scope » : « si une impression témoin sortait
tête-bêche avec les dos dans la bonne case, rouvrir la ligne rotation 180° ».

FT-055 avait raisonné : « pour chaque charnière, le pilote conforme image le
verso via `(x, y) → (x, H − y)` (horizontale) ou `(W − x, y)` (verticale) ;
miroir de grille + image à l'endroit suffit ». La correspondance des
**positions** est juste, mais elle oublie l'**orientation** de l'image dans sa
case. Preuve géométrique :

- Une vraie carte a le haut de son dos sur le **même bord physique** que le
  haut de son recto (on la retourne par le côté, comme un livre, et le dos est
  à l'endroit ; retournée par le haut, le dos apparaît à l'envers).
- Charnière **verticale** (livre) : la feuille pivote autour de l'axe
  gauche/droite, son bord haut reste en haut. Le pilote pose la page verso à
  l'endroit dans cette vue ; le point `(x, y)` du verso est derrière
  `(W − x, y)` du recto. Miroir des colonnes, image à l'endroit → haut du dos
  sur le bord haut = haut du recto. **Correct, inchangé.**
- Charnière **horizontale** (calendrier) : la feuille pivote autour de l'axe
  haut/bas, son bord haut passe **en bas**. Le pilote pose la page verso à
  l'endroit dans cette vue ; le point `(x, y)` du verso est derrière
  `(x, H − y)` du recto — d'où le miroir des lignes, juste. Mais « à l'endroit
  dans la vue calendrier » signifie que le haut de l'image du dos est sur le
  bord **bas** du recto : le dos sort tête-bêche. Pour que le haut du dos
  retombe sur le bord haut du recto, il faut **tourner l'image de 180°** dans
  sa case.

Le fichier actuel mélange donc deux conventions : placement « bord long »
(miroir des lignes) et image « bord court » (à l'endroit). Il ne sort
correctement avec aucun réglage du pilote : bord court → bon sens, mauvaise
case ; bord long → bonne case, tête-bêche. Invisible sur un deck sans carte
recto-verso (tous les dos identiques ne trahissent ni la case ni le sens), le
défaut apparaît sur toute vraie double-face.

Décision : conserver le placement FT-055 (miroir déduit de la charnière) et
**tourner de 180° l'image de chaque dos** — dos intégré / personnalisé, verso
des cartes recto-verso, jeton de dos d'une paire (FT-023) — **uniquement quand
la charnière est horizontale**. Charnière verticale : rien ne change (c'est la
variante « colonne-miroir sans rotation » de l'utilisateur, déjà atteignable
via l'autre segment). Le fond perdu (rectangle uni) et les traits de coupe ne
tournent pas : ils sont symétriques par construction.

Fidélité à `proxyforge.py` : le script de référence ne produit **aucun PDF**
(ZIP pour Proxxied, dos appariés à la main) ; aucun écart à consigner.

## Objectif

1. Le plan d'impression porte, par emplacement, l'orientation de l'image
   (`PrintSlot.upsideDown`) ; les emplacements verso la prennent de la
   charnière (`FlipHinge.rotatesBacks`), les rectos jamais.
2. L'écrivain PDF et le rendu des vignettes (FT-046) dessinent l'image tournée
   de 180° dans sa case quand l'emplacement le demande, sans toucher à la tuile,
   au fond perdu ni aux traits.
3. Après impression bord long (charnière horizontale), chaque dos tombe
   derrière son recto **et** à l'endroit ; un dos générique ressort avec son
   texte lisible.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec clôturée | `specs/done/FT-056-duplex-back-rotation.md` | Source de vérité exécutable |
| 2 | Demande produit | Retour utilisateur du 2026-09-14 (impression A3 témoin, diagnostic + correction demandée) | Intention + règle géométrique |
| 3 | Précédent métier | FT-055 (charnière), FT-011 (`cm` du PDF), FT-046 (vignettes) | Journal de pivot |
| 4 | Refs temporaires | aucune | — |

## Référence design canonique (si UI)

`N/A` — aucun écran ni copy ne change (voir Hors scope pour la note).

## Contrat UI / copy / responsive (si UI)

`N/A`

### Copy interdite

`N/A`

## Invariants de cohérence (si UI)

- La page des rectos est identique avec ou sans rotation des dos : seuls les
  emplacements des pages **verso** portent `upsideDown`.
- Une seule définition de la règle : `FlipHinge.rotatesBacks` (domaine),
  lue par le planificateur ; PDF et vignettes ne lisent que `PrintSlot.upsideDown`
  et ne connaissent pas la charnière.
- PDF et vignettes rendent la même géométrie : même case, même fond perdu,
  image tournée dans le même rectangle.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| `FlipHinge` | `rotatesBacks` | `horizontal` | vrai : les images de dos tournent de 180° | AC-1 |
| `FlipHinge` | `rotatesBacks` | `vertical` | faux : dos à l'endroit (inchangé) | AC-1 |
| `Duplex` | option | `off` | pas de charnière, aucune rotation (simplex : le verso d'une DFC occupe l'emplacement suivant, à l'endroit) | AC-2 |
| `PageSide` | `front` | toutes charnières | `upsideDown` toujours faux | AC-2 |
| `PageSide` | `back` | charnière horizontale | `upsideDown` vrai pour **tous** les emplacements : dos par défaut, verso DFC, jeton de dos (FT-023), même fond perdu 0 mm | AC-2 |
| `PageSide` | `back` | charnière verticale | `upsideDown` faux | AC-2 |
| `PrintSlot` | `imagePath` | `null` | rien n'est dessiné, la rotation est sans objet | AC-3, AC-4 |
| `SheetSplit` (FT-016) | `vertical` / `horizontal` | — | la rotation est locale à la case ; le miroir reste celui de la feuille entière | AC-2 (A3 6 × 3) |
| `Bleed` | `none` … `mm3` | — | la tuile de fond perdu ne tourne pas (rectangle uni), l'image tourne dans `card` | AC-3 |

## Persistance / offline (si applicable)

`N/A` — aucun réglage nouveau : la rotation se déduit du réglage `duplex`
existant.

## Critères d'acceptation

- [x] AC-1 Domaine — `FlipHinge.horizontal.rotatesBacks` est vrai,
  `FlipHinge.vertical.rotatesBacks` est faux.
- [x] AC-2 Planificateur — A3 1 mm paysage 6 × 3, `Bolt` puis DFC, dos par
  défaut, `Bord long` (charnière horizontale) : **tous** les emplacements de la
  page verso sont `upsideDown`, aucun emplacement recto ne l'est ; le dos par
  défaut est toujours en (0, 2) et le verso de la DFC en (1, 2) — placement
  FT-055 inchangé. `Bord court` (charnière verticale) : aucun emplacement
  `upsideDown`. A4 1 mm portrait 3 × 3 : c'est `Bord court` qui tourne les
  dos, `Bord long` non. Paire de jetons (FT-023) en charnière horizontale : le
  jeton de dos est `upsideDown`. Recto-verso désactivé : aucun emplacement
  `upsideDown`.
- [x] AC-3 PDF — pour un emplacement `upsideDown`, l'opérateur `cm` de son
  image vaut `-w 0 0 -h (x + w) (y + h)` en points (mêmes bornes que
  l'emplacement à l'endroit `w 0 0 h x y`) ; le rectangle de fond perdu (`re`)
  et les traits sont identiques à ceux d'avant. Sur le plan de test A4 1 mm
  bord long (charnière verticale), **aucun** `cm` négatif ; sur le même plan
  en `Bord court`, les trois images verso sont négatives, les trois recto non.
- [x] AC-4 Vignettes — `renderPageBytes` sur un emplacement `upsideDown` :
  le pixel du coin haut-gauche de l'image source se retrouve au coin bas-droit
  de la carte, le fond perdu reste à sa place ; un emplacement à l'endroit
  garde le comportement FT-046.

## Cible de convergence

### Architecture cible

- `FlipHinge` porte les deux conséquences de la charnière : `mirrorsColumns`
  (FT-055) et `rotatesBacks` (FT-056).
- `PrintSlot.upsideDown` (défaut `false`, dans `props`) : le plan est
  auto-suffisant pour les deux rendus.
- `NativePdfWriter._content` et `renderPageBytes` lisent `upsideDown` ; le
  reste de leur logique ne bouge pas.

### Reliquats / dépréciations

- FT-055 § Journal de pivot (« rotation non retenue ») et § Hors scope :
  infirmés par la présente spec ; la spec `done/` reste telle quelle
  (historique), l'archi pointe vers FT-056.
- Dette FT-055 « grille dégénérée » : inchangée (elle porte sur la case, pas
  sur le sens).

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| AC-1 | domaine | `lib/features/forge/domain/models/print_settings.dart` | `FlipHinge.rotatesBacks` |
| AC-2 | domaine | `lib/features/forge/domain/models/print_plan.dart` | `PrintSlot.upsideDown` (défaut `false`, `props`) |
| AC-2 | domaine | `lib/features/forge/domain/print_planner.dart` | `_slot(..., upsideDown:)` ; `_duplex` lit `hinge.rotatesBacks` pour les emplacements verso |
| AC-3 | data | `lib/features/forge/data/pdf/native_pdf_writer.dart` | matrice `cm` inversée quand `upsideDown` |
| AC-4 | data | `lib/features/forge/data/image_page_renderer.dart` | `img.copyRotate(…, angle: 180)` quand `upsideDown` |

## Précédents réutilisés

| Mécanisme | Précédent (fichier:lignes) | Réutilisé tel quel / étendu / aucun |
|-----------|----------------------------|--------------------------------------|
| Conséquence de la charnière exposée par l'enum | `print_settings.dart` `FlipHinge.mirrorsColumns` (FT-055) | étendu (`rotatesBacks`) |
| Emplacement verso construit dans `_duplex` | `print_planner.dart` `_duplex` / `_slot` (FT-010, FT-055) | étendu (paramètre nommé) |
| Pose de l'image par matrice `cm` | `native_pdf_writer.dart` `_content` (FT-011) | étendu (coefficients négatifs, même rectangle) |
| Composition des vignettes | `image_page_renderer.dart` `renderPageBytes` (FT-046) | étendu (`copyRotate` avant `compositeImage`) |
| Rotation d'image | `proxyforge.py` — aucun (le script ne met pas en page) | aucun précédent |

## Scénarios BDD de cadrage

### Couche domaine

```gherkin
Feature: FlipHinge — conséquences de la charnière

  Scenario: AC-1 - Seule la charnière horizontale tourne les dos
    Given une charnière horizontale
    Then rotatesBacks est vrai
    Given une charnière verticale
    Then rotatesBacks est faux

Feature: PrintPlanner — orientation des images de dos

  Scenario: AC-2 - A3 paysage, bord long : tous les dos tête en bas, même case
    Given un deck "Bolt" puis une carte recto-verso
    And des réglages A3 1 mm recto-verso "bord long", dos par défaut
    When je planifie l'impression
    Then chaque emplacement de la page verso est upsideDown
    And aucun emplacement de la page recto ne l'est
    And le dos par défaut est en (colonne 0, ligne 2) et le verso de la DFC en (colonne 1, ligne 2)

  Scenario: AC-2 - A3 paysage, bord court : dos à l'endroit
    Given le même deck et les mêmes réglages en "bord court"
    When je planifie l'impression
    Then aucun emplacement n'est upsideDown

  Scenario: AC-2 - Feuille portrait : c'est le bord court qui tourne les dos
    Given un deck dont la 1ʳᵉ carte est recto-verso
    And des réglages A4 1 mm recto-verso
    When je planifie en "bord long" puis en "bord court"
    Then en "bord long" aucun emplacement n'est upsideDown
    And en "bord court" chaque emplacement verso est upsideDown

  Scenario: AC-2 - Paire de jetons : le jeton de dos suit la règle
    Given une paire de jetons recto-verso (FT-023)
    And une charnière horizontale
    When je planifie l'impression
    Then l'emplacement du jeton de dos est upsideDown

  Scenario: AC-2 - Sans recto-verso, rien ne tourne
    Given un deck avec une carte recto-verso et le recto-verso désactivé
    When je planifie l'impression
    Then aucun emplacement n'est upsideDown
```

### Couche data

```gherkin
Feature: NativePdfWriter — image tournée dans sa case

  Scenario: AC-3 - Charnière verticale : aucune matrice négative
    Given le plan de test A4 1 mm "bord long" (portrait, charnière verticale)
    When j'écris le PDF
    Then aucun opérateur cm n'a de coefficient négatif

  Scenario: AC-3 - Charnière horizontale : les trois images verso sont retournées
    Given le même plan en "bord court" (charnière horizontale)
    When j'écris le PDF
    Then les trois images verso ont une matrice "-w 0 0 -h (x+w) (y+h)"
    And les trois images recto gardent "w 0 0 h x y"
    And les rectangles de fond perdu et les traits sont inchangés

Feature: renderPageBytes — vignette d'un dos tête en bas

  Scenario: AC-4 - Le coin haut-gauche de la source arrive en bas à droite
    Given un emplacement upsideDown dont l'image a un coin haut-gauche distinct
    When je rends la page
    Then ce coin est au bas-droit du rectangle de la carte
    And le fond perdu et la marge sont inchangés
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `print_settings.dart` | domaine | `test/features/forge/domain/models/print_settings_test.dart` | `rotatesBacks` par valeur |
| `print_plan.dart` | domaine | `test/features/forge/domain/print_planner_test.dart` | `upsideDown` par défaut faux, dans `props` (via égalité des emplacements) |
| `print_planner.dart` | domaine | `test/features/forge/domain/print_planner_test.dart` | AC-2 : A3 long / court, A4 portrait, paire de jetons, simplex |
| `native_pdf_writer.dart` | data | `test/features/forge/data/pdf/native_pdf_writer_test.dart` | AC-3 : `cm` négatifs au verso seulement, structure inchangée |
| `image_page_renderer.dart` | data | `test/features/forge/data/image_page_renderer_test.dart` | AC-4 : pixel du coin déplacé, fond perdu intact |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests unitaires | Code | Preuves |
|----|------------|---------------|-----------------|------|---------|
| AC-1 | — | domaine 1 | `print_settings_test.dart` | `print_settings.dart` | ci-dessous |
| AC-2 | — | domaine 2–6 | `print_planner_test.dart` | `print_plan.dart`, `print_planner.dart` | ci-dessous |
| AC-3 | — | data 1–2 | `native_pdf_writer_test.dart` | `native_pdf_writer.dart` | ci-dessous + rendu PDFKit |
| AC-4 | — | data 3 | `image_page_renderer_test.dart` | `image_page_renderer.dart` | ci-dessous |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-09-14 | FT-055 : « rotation 180° non retenue — miroir de grille + image à l'endroit suffit » | rotation **retenue** pour la charnière horizontale : le pilote pose la page verso à l'endroit dans la vue retournée, donc un dos à l'endroit dans le fichier a son haut sur le bord **bas** du recto ; la charnière verticale reste sans rotation | `print_settings.dart`, `print_plan.dart`, `print_planner.dart`, `native_pdf_writer.dart`, `image_page_renderer.dart`, `agents/architecture/overview.md` |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| Validation physique : la géométrie est prouvée sur papier et par tests, pas encore par une impression après correction | protocole ci-dessous | l'utilisateur réimprime la feuille témoin | — |

## Validation finale / preuves

- [x] `dart format .`
- [x] `flutter analyze`
- [x] `flutter test`
- [x] Design canonique figé ou `N/A`
- [x] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-14 | GO | aucun — 4/4 AC, 531 tests verts (523 + 8), analyze propre, rendu PDFKit conforme (codes de sortie 0/0/0) ; l'alignement physique reste à confirmer par le protocole ci-dessous | `f04194c` |

### Preuves collées

```
$ dart format . ; echo $?
Formatted 219 files (1 changed) in 0.78 seconds.
0
$ flutter analyze ; echo $?
No issues found! (ran in 4.4s)
0
$ flutter test --timeout 60s ; echo $?
00:11 +531: All tests passed!
0
```

Rouge attesté avant l'implémentation : trois fichiers de test ne compilaient
plus (`FlipHinge.rotatesBacks`, `PrintSlot.upsideDown`) et
`native_pdf_writer_test` « FT-056 AC-3 » échouait (`Expected: <3>, Actual:
<6>` matrices `cm` positives en bord court).

Preuve indépendante du code (non versionnée, scratchpad) : plan A3 1 mm,
Bolt + carte recto-verso + dos par défaut, images portant un repère « HAUT »,
PDF écrit par `NativePdfWriter`, pages rendues par PDFKit (script Swift) :

- `Bord long` : recto Bolt (0,0), Norin (1,0) ; verso dos (0,2), verso Norin
  (1,2), **tous deux tête en bas** (repère « HAUT » vers le bas de la feuille).
  Basculement haut-bas → chaque dos retombe derrière son recto, repère en haut.
- `Bord court` : verso dos (5,0), verso Norin (4,0), à l'endroit. Basculement
  gauche-droite → même résultat.
- Les deux pages recto rendues sont identiques octet pour octet (`cmp`).

## Hors scope

- Copy de la note Impression (`duplexFlipPhrase`) : mentionner « dos tête en
  bas dans le PDF » aiderait à ne pas prendre le rendu pour un bug à
  l'écran, mais c'est une copy figée par contrat UI (FT-055) → chantier
  séparé si souhaité.
- Choix explicite de la convention (rotation vs colonne-miroir) indépendant du
  pilote : les deux sont déjà atteignables par le segmenté `Bord long / court`.
- Planche de calibrage recto-verso.

## Protocole de validation physique (utilisateur)

1. Decklist avec une carte recto-verso connue (ex. « Norin the Wary » en
   version double-face) en 1ʳᵉ position, dos intégré sur les autres.
2. A3 1 mm, recto-verso `Bord long`. Le PDF montre les dos **tête en bas** sur
   la page verso : c'est attendu.
3. Imprimer en recto-verso « bord long » côté pilote.
4. Vérifier : le dos de la carte recto-verso est derrière son recto **et à
   l'endroit** ; le texte d'un dos générique est lisible, non inversé.
   - Mauvaise case et tête-bêche → le pilote suit l'autre convention :
     basculer sur `Bord court` (colonnes-miroir, dos à l'endroit).

## Artefacts temporaires

Aucun : pas de `refs/<slug>/`, pas de `plans/`.
