---
id: FT-055
title: "Recto-verso : choix du sens de retournement + axe du miroir déduit de la charnière physique"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-010, FT-016, FT-040, FT-047]
evolves: "FT-040 (axe du miroir), FT-032 (note Impression), FT-047 (Réglages mobile)"
created: 2026-09-13
updated: 2026-09-13
started: 2026-09-13
completed: 2026-09-13
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-055 : Sens de retournement recto-verso choisi, axe déduit de la charnière

## Contexte

Nouvelle impression réelle (A3 1 mm → paysage 6 × 3, recto-verso, dos « Proxy »,
carte recto-verso témoin) : le dos ne tombe pas derrière son recto avec le
réglage `Bord long` tel que FT-040 l'interprète.

FT-040 (2026-09-10) avait rendu l'axe **indépendant** de l'orientation :
`Bord long` = livre = miroir en colonnes, quelle que soit la forme de la
feuille. C'est la sémantique CUPS/IPP brute (`two-sided-long-edge` ⇒
`Tumble=false` ⇒ pas de rotation du verso ⇒ charnière verticale), et elle
collait au copieur de l'imprimeur laissé sur son réglage par défaut.

Elle ne colle pas aux dialogues qui raisonnent sur le **bord physique de la
feuille** (type macOS) : sur une feuille paysage, le bord long est le bord
haut/bas, donc `Bord long` y signifie charnière **horizontale**. Les deux
familles de pilotes existent ; le seul invariant est la géométrie :

> Retourner la feuille = faire le miroir de la grille par rapport à l'axe de
> la charnière. Charnière horizontale (bord haut/bas) → le dos de la carte dont
> le recto est en (r, c) va en (R+1−r, c). Charnière verticale (bord
> gauche/droite) → il va en (r, C+1−c).

Décision du 2026-09-13 : la page des **rectos ne change jamais** ; l'outil
tranche sur l'**axe réel de la charnière**, déduit de l'orientation de la
feuille combinée à l'option, jamais du libellé long/court pris au pied de la
lettre. En paysage : `Bord long` = miroir des lignes, `Bord court` = miroir des
colonnes. En portrait : l'inverse. Et comme les pilotes divergent, l'utilisateur
**choisit** le sens dans les Réglages — desktop (le segmenté existe, sa
sémantique change) et mobile (l'interrupteur FT-047 force `Bord long` sans
aucun choix).

## Objectif

1. Le planificateur déduit l'axe du miroir de la charnière physique
   (orientation de la page × option), pas du libellé.
2. Les deux sens sont atteignables depuis les Réglages sur les deux plateformes.
3. La note des Réglages annonce l'axe **réellement appliqué** pour le papier
   courant, pour que l'utilisateur puisse basculer si son pilote fait l'autre
   convention.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-055-duplex-flip-axis.md` | Source de vérité exécutable |
| 2 | Demande produit | Retour utilisateur du 2026-09-13 (impression A3 témoin) | Intention + règle géométrique |
| 3 | UX / maquette | `refs/reglages-v2/maquette/…`, `refs/mobile/proxyforge-mobile.html` | Motifs existants, réutilisés tels quels |
| 4 | Précédent métier | FT-010 (miroir), FT-040 (pivot annulé) | Journal de pivot |

## Référence design canonique (si UI)

Aucun écran nouveau : deux motifs déjà figés, réutilisés tels quels.

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| Réglages · onglet Deck · groupe Impression | desktop | `refs/reglages-v2/maquette/proxyforge-reglages-v2.dc.html` | Segmenté `Duplex` + note du groupe : **structure inchangée**, seule la copy de la note évolue |
| Réglages mobile · groupe IMPRESSION | mobile (rangée 8) | `refs/mobile/proxyforge-mobile.html` | Rangée `MobileNavRow` + feuille d'options (motif « Papier » / « Fond perdu »), réutilisé tel quel pour « Sens de retournement » |

## Contrat UI / copy / responsive (si UI)

| Flux / écran | Titres / copy figés | Blocs / ordre | Composants partagés | Variantes responsive | Notes |
|--------------|---------------------|---------------|---------------------|----------------------|-------|
| Réglages desktop · Impression | Segments inchangés : `Désactivé` · `Bord long` · `court`. Note = partie recto-verso **calculée** + partie traits de coupe inchangée | Segmenté, puis note | `ForgeSegmented<Duplex>`, `_Note` | — | La note dit l'axe appliqué au papier courant |
| Réglages mobile · IMPRESSION | Rangée `Sens de retournement`, valeur `Bord long` / `Bord court` ; feuille titrée `Sens de retournement`, options `Bord long` · `Bord court` | Papier · Fond perdu · Recto-verso (switch) · **Sens de retournement** (si activé), puis note | `MobileNavRow`, `showMobileOptionSheet`, `MobileRowGroup` | — | Rangée **absente** quand le recto-verso est désactivé |

Copy recto-verso (partagée desktop / mobile, calculée) :

| Charnière | Phrase (`duplexFlipPhrase`, sans point final) |
|-----------|--------|
| horizontale | `Bord long : retournement par le haut (calendrier), versos en miroir haut/bas` |
| verticale | `Bord long : retournement par le côté (livre), versos en miroir gauche/droite` |

`Bord court` remplace `Bord long` à l'identique. Desktop : `printNote` y joint
` · ` + la partie traits de coupe. Mobile : `duplexNote` ajoute le point final.
Recto-verso désactivé : desktop `Désactivé : le verso occupe l’emplacement
suivant.`, mobile `Sans recto-verso, aucun verso n’est imprimé.`

### Copy interdite

| Libellé à proscrire | Pourquoi | Libellé retenu |
|---------------------|----------|----------------|
| `Bord long : la feuille se tourne comme un livre` (FT-040) | faux en paysage depuis FT-055 : l'axe dépend de l'orientation | phrase calculée ci-dessus |
| `en miroir horizontal pour l’alignement` (`duplexOnNote`, mobile) | décrit un axe fixe, et « horizontal » y désignait l'axe du miroir, pas la charnière | phrase calculée ci-dessus |

## Invariants de cohérence (si UI)

- La page des rectos est identique quel que soit le sens choisi : seul l'ordre
  des emplacements de la page verso change.
- La note du groupe Impression et le rendu du plan lisent la **même** fonction
  d'axe : pas de duplication de la règle dans la présentation.
- Mobile : changer le papier ou le fond perdu peut changer l'orientation, donc
  la note ; elle est recalculée à chaque rendu.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| `Duplex` | option | `off` | pas de page verso, pas de charnière (`hinge` → `null`) | AC-2 |
| `Duplex` × `PageOrientation` | `longEdge` × `portrait` | bord long = gauche/droite | charnière `vertical` → miroir colonnes (inchangé) | AC-1, AC-2 |
| `Duplex` × `PageOrientation` | `longEdge` × `landscape` | bord long = haut/bas | charnière `horizontal` → miroir **lignes** (inversé vs FT-040) | AC-1, AC-2 |
| `Duplex` × `PageOrientation` | `shortEdge` × `portrait` | bord court = haut/bas | charnière `horizontal` → miroir lignes (inchangé) | AC-1, AC-2 |
| `Duplex` × `PageOrientation` | `shortEdge` × `landscape` | bord court = gauche/droite | charnière `vertical` → miroir **colonnes** (inversé vs FT-040) | AC-1, AC-2 |
| `FlipHinge` | nouvel enum | `horizontal` / `vertical` | `mirrorsColumns` vrai pour `vertical` uniquement | AC-2 |
| Feuille coupée en deux (FT-016) | `SheetSplit` | `vertical` / `horizontal` | le miroir porte sur la **feuille entière** (`g.columns` / `g.rows`) : l'imprimante retourne la feuille, pas la demi-feuille | AC-1 (A3 6 × 3) |

## Persistance / offline (si applicable)

`N/A` — `PrintSettings.duplex` existe déjà et suit le cycle de vie des réglages.

## Critères d'acceptation

- [x] AC-1 Planificateur — l'axe suit la charnière physique. A4 1 mm portrait
  3 × 3, DFC au 1ᵉʳ rang : `longEdge` → verso en (c = 2, r = 0), `shortEdge` →
  (c = 0, r = 2) *(inchangé)*. A4 3 mm paysage 4 × 2 : `longEdge` → verso en
  (c = 0, r = **1**), `shortEdge` → (c = **3**, r = 0) *(inversé vs FT-040)*.
  A3 1 mm paysage 6 × 3, Bolt puis DFC au 1ᵉʳ rang, `longEdge` → dos par défaut
  en (0, **2**), verso de la DFC en (1, **2**). Les pages recto sont identiques
  dans les quatre cas.
- [x] AC-2 `PrintPlanner.hinge(PageOrientation, Duplex)` rend `null` pour
  `Duplex.off`, `FlipHinge.vertical` pour (portrait, `longEdge`) et
  (paysage, `shortEdge`), `FlipHinge.horizontal` pour les deux autres ;
  `FlipHinge.vertical.mirrorsColumns` est vrai, `horizontal` faux.
- [x] AC-3 Desktop — `printNote(PrintSettings)` compose la phrase de charnière
  calculée pour le papier courant puis la partie traits de coupe : A3 (paysage)
  + `Bord long` → « … par le haut, comme un calendrier — versos en miroir
  haut/bas. · Recto : on découpe côté image. » ; A4 1 mm (portrait) + `Bord
  long` → « … par le côté, comme un livre — versos en miroir gauche/droite. » ;
  `Désactivé` → phrase inchangée, sans partie traits. Le panneau Réglages
  affiche cette note.
- [x] AC-4 Mobile — recto-verso activé : une rangée « Sens de retournement »
  affiche `Bord long` / `Bord court`, l'appui ouvre la feuille d'options à deux
  entrées et le choix appelle `setDuplex` avec la valeur ; recto-verso
  désactivé : la rangée est absente et la note reste « Sans recto-verso, aucun
  verso n’est imprimé. »

## Cible de convergence

### Architecture cible

- Une seule définition de la règle d'axe : `FlipHinge` (domaine, `print_settings.dart`)
  + `PrintPlanner.hinge(...)`. Planificateur et copy (desktop + mobile) la lisent.
- La copy recto-verso calculée vit dans `formats.dart` (desktop) et est
  réexportée / réutilisée par `mobile_formats.dart`, comme `backImageHelpNoDuplex`.

### Reliquats / dépréciations

- `duplexOnNote` (const, mobile) → remplacée par la phrase calculée.
- `duplexHelp` (const, aide v1 du segmenté) → **supprimée** : morte depuis FT-032 (`printNote` la remplace), aucun appel dans `lib/`.
- Commentaire FT-040 dans `print_planner.dart` → remplacé par la règle FT-055.

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| AC-2 | domaine | `lib/features/forge/domain/models/print_settings.dart` | ajouter `enum FlipHinge` + `mirrorsColumns` |
| AC-1, AC-2 | domaine | `lib/features/forge/domain/print_planner.dart` | `static FlipHinge? hinge(...)` ; `_duplex` lit la charnière au lieu de `duplex == longEdge` |
| AC-3 | présentation | `lib/features/forge/presentation/formats.dart` | `duplexEdgeLabel`, `duplexFlipPhrase`, `printNote(PrintSettings)`, retrait de `duplexHelp` |
| AC-3 | présentation | `lib/features/forge/presentation/widgets/settings_panel.dart` | appel `printNote(print)` |
| AC-4 | présentation | `lib/features/forge/presentation/mobile/mobile_formats.dart` | `duplexNote(PrintSettings)`, `duplexEdgeRowLabel`, retrait de `duplexOnNote` |
| AC-4 | présentation | `lib/features/forge/presentation/mobile/mobile_keys.dart` | `rowDuplexEdge`, `duplexEdgeOption(Duplex)` |
| AC-4 | présentation | `lib/features/forge/presentation/mobile/screens/mobile_settings_screen.dart` | rangée « Sens de retournement » conditionnelle |

## Précédents réutilisés

| Mécanisme | Précédent (fichier:lignes) | Réutilisé tel quel / étendu / aucun |
|-----------|----------------------------|--------------------------------------|
| Miroir des emplacements verso | `print_planner.dart` `_duplex` (FT-010 / FT-040) | étendu (source de l'axe) |
| Rangée + feuille d'options mobile | `mobile_settings_screen.dart` rangées Papier / Fond perdu (FT-047) | tel quel |
| Note calculée d'un groupe de réglages | `formats.dart` `printNote` / `backNote` (FT-032) | étendu |
| Orientation courante pour la copy | `formats.dart` `gridIndication` → `PrintPlanner.grid` | tel quel |

## Scénarios BDD de cadrage

### Couche domaine

```gherkin
Feature: PrintPlanner — axe du miroir recto-verso

  Scenario: AC-1 - Feuille paysage, bord long : miroir des lignes
    Given un deck dont la 1ʳᵉ carte est recto-verso
    And des réglages A4 3 mm recto-verso "bord long"
    When je planifie l'impression
    Then la grille est paysage 4 × 2
    And le recto de la carte est en (colonne 0, ligne 0)
    And son verso est en (colonne 0, ligne 1)

  Scenario: AC-1 - Feuille paysage, bord court : miroir des colonnes
    Given un deck dont la 1ʳᵉ carte est recto-verso
    And des réglages A4 3 mm recto-verso "bord court"
    When je planifie l'impression
    Then son verso est en (colonne 3, ligne 0)

  Scenario: AC-1 - Feuille portrait : le bord long reste le miroir des colonnes
    Given un deck dont la 1ʳᵉ carte est recto-verso
    And des réglages A4 1 mm recto-verso "bord long"
    When je planifie l'impression
    Then la grille est portrait 3 × 3
    And son verso est en (colonne 2, ligne 0)

  Scenario: AC-1 - A3 paysage : la page des rectos ne change pas
    Given un deck "Bolt" puis une carte recto-verso
    And des réglages A3 1 mm recto-verso, dos par défaut
    When je planifie en "bord long" puis en "bord court"
    Then les deux pages recto portent les mêmes images aux mêmes emplacements
    And en "bord long" le verso de la carte recto-verso est en (colonne 1, ligne 2)

  Scenario: AC-2 - La charnière se déduit de l'orientation et de l'option
    Given une page paysage
    When l'option est "bord long"
    Then la charnière est horizontale
    And elle ne fait pas le miroir des colonnes
```

### Couche présentation

```gherkin
Feature: Réglages — sens de retournement

  Scenario: AC-3 - La note desktop annonce l'axe appliqué
    Given des réglages A3 recto-verso "bord long", traits au recto
    When j'ouvre le panneau Réglages, onglet Deck
    Then la note du groupe Impression parle d'un retournement "par le haut, comme un calendrier"
    And elle annonce des versos "en miroir haut/bas"

  Scenario: AC-4 - Le mobile expose le choix quand le recto-verso est actif
    Given l'écran Réglages mobile avec le recto-verso activé
    Then une rangée "Sens de retournement" affiche "Bord long"
    When je l'appuie et que je choisis "Bord court"
    Then le cubit reçoit setDuplex(Duplex.shortEdge)

  Scenario: AC-4 - Sans recto-verso, pas de rangée de sens
    Given l'écran Réglages mobile avec le recto-verso désactivé
    Then la rangée "Sens de retournement" est absente
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `print_planner.dart` | domaine | `test/features/forge/domain/print_planner_test.dart` | 4 combinaisons orientation × option ; A3 paysage ; rectos identiques |
| `print_settings.dart` | domaine | `test/features/forge/domain/print_planner_test.dart` (groupe `PrintPlanner.hinge`) | table `hinge` complète + `mirrorsColumns` |
| `formats.dart` | présentation | `test/features/forge/presentation/formats_test.dart` | `printNote` paysage / portrait / off ; `duplexEdgeLabel` |
| `settings_panel.dart` | widget | `test/features/forge/presentation/forge_page_test.dart` | note affichée |
| `mobile_formats.dart` | présentation | `test/features/forge/presentation/mobile/mobile_formats_test.dart` | `duplexNote` selon papier ; libellés |
| `mobile_settings_screen.dart` | widget | `test/features/forge/presentation/mobile/mobile_settings_test.dart` | rangée présente / absente, feuille, `setDuplex` |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests unitaires | Code | Preuves |
|----|------------|---------------|-----------------|------|---------|
| AC-1 | — | domaine 1–4 | `print_planner_test.dart` | `print_planner.dart` | à coller (P6) |
| AC-2 | — | domaine 5 | `print_planner_test.dart` | `print_settings.dart`, `print_planner.dart` | à coller (P6) |
| AC-3 | Réglages desktop | présentation 1 | `formats_test.dart`, `forge_page_test.dart` | `formats.dart`, `settings_panel.dart` | à coller (P6) |
| AC-4 | Réglages mobile | présentation 2–3 | `mobile_formats_test.dart`, `mobile_settings_test.dart` | `mobile_formats.dart`, `mobile_keys.dart`, `mobile_settings_screen.dart` | à coller (P6) |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-09-13 | FT-040 : axe indépendant de l'orientation (`Bord long` = colonnes toujours) | axe = charnière physique (orientation × option) ; l'ancien comportement paysage reste atteignable via `Bord court` | `print_planner.dart`, `formats.dart` (`printNote`, `duplexHelp`), `mobile_formats.dart`, tests FT-040 |
| 2026-09-13 | Rotation 180 ° des images de dos « à valider » | **non retenue** : pour chaque charnière, le pilote conforme image le verso via `(x,y) → (x, H−y)` (horizontale) ou `(W−x, y)` (verticale) ; miroir de grille + image à l'endroit suffit, dans le bon sens. Un pilote qui ferait l'autre convention met les dos dans la **mauvaise case**, pas tête-bêche — sauf grille dégénérée (1 ligne ou 1 colonne), où le miroir est l'identité | consigné ici ; validation par impression témoin |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| Grille dégénérée (1 seule ligne ou 1 seule colonne) : le miroir est l'identité sur cet axe, un pilote à l'autre convention sortirait les dos tête-bêche sans que la case le trahisse | aucun papier proposé ne produit de grille 1 × N ou N × 1 aux fonds perdus offerts (A4/Letter/A3/Tabloid × 0–3 mm) | rouvrir si un papier ou un fond perdu dégénéré est ajouté | — |

## Validation finale / preuves

- [x] `dart format .`
- [x] `flutter analyze`
- [x] `flutter test`
- [x] Design canonique figé (motifs existants réutilisés, cf. tableau)
- [x] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-13 | GO | aucun — 4/4 AC, 523 tests verts, analyze clean, build macOS vert (codes de sortie 0/0/0/0) ; l’alignement physique reste à confirmer par le protocole ci-dessous | `3da864b` |

### Preuves collées

```
$ dart format . ; echo $?
Formatted 219 files (0 changed) in 0.64 seconds.
0
$ flutter analyze ; echo $?
No issues found! (ran in 4.1s)
0
$ flutter test --timeout 60s ; echo $?
00:10 +523: All tests passed!
0
$ flutter build macos --debug ; echo $?
✓ Built build/macos/Build/Products/Debug/proxyforge.app
0
```

Rouge attesté avant l'implémentation : quatre fichiers de test ne compilaient
plus (`FlipHinge`, `PrintPlanner.hinge`, signatures `printNote` /
`duplexNote`, `MobileKeys.rowDuplexEdge`) et `forge_page_test` « AC-6 -
Settings panel opens » échouait sur la note — `+43 -5` sur la passe ciblée.

## Hors scope

- Rotation 180 ° des images de dos (cf. Journal de pivot) ; si une impression
  témoin sortait tête-bêche **avec les dos dans la bonne case**, rouvrir.
- Choix manuel de l'orientation de la feuille (le planificateur la décide).
- Renommer les segments desktop (« Livre / Calendrier ») : la maquette porte
  « Bord long / court », et c'est le vocabulaire du dialogue d'impression.
- Planche de calibrage recto-verso.

## Protocole de validation physique (utilisateur)

1. Decklist contenant une carte recto-verso connue, en 1ʳᵉ position.
2. A3 1 mm, recto-verso `Bord long`, dos intégré sur les autres.
3. Imprimer en recto-verso « bord long » côté pilote, sur la même feuille.
4. Vérifier que le dos de la carte recto-verso est **derrière son recto**.
   - Mauvaise case → basculer sur `Bord court` (le pilote suit l'autre convention).
   - Bonne case mais tête-bêche → rouvrir la ligne « rotation 180 ° ».

## Artefacts temporaires

Aucun : pas de `refs/<slug>/` (les deux maquettes citées sont permanentes),
pas de `plans/`.
