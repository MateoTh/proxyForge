---
id: FT-057
title: "Repères d'angle sur les deux faces + planche de calibrage recto-verso"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-010, FT-011, FT-013, FT-015, FT-047, FT-055, FT-056]
evolves: "FT-013 (traits de coupe), FT-032 (note Impression), FT-047 (Réglages mobile)"
created: 2026-09-14
updated: 2026-09-14
started: 2026-09-14
completed: 2026-09-14
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-057 : Repères d'angle sur les deux faces, planche de calibrage

## Contexte

Retour d'atelier du 2026-09-14. L'imprimeur cale son recto-verso ainsi : il
imprime une feuille, **découpe un coin le long des traits de coupe**, et
regarde de combien le verso tombe à côté du recto. S'il y a du décalage, il
recalibre sa machine et recommence.

Deux manques bloquent ce geste :

1. **Les repères d'angle ne sont pas sur les deux faces.** Les traits de marge
   (FT-010, tracés en noir) suivent le réglage `Traits de coupe` : `Recto` les
   met sur la seule page recto, `Verso` sur la seule page verso. Or la mesure
   du décalage suppose de voir **le même repère des deux côtés** de la feuille.
   Avec un seul côté marqué, il n'y a rien à comparer.
2. **Il n'y a pas de feuille d'essai.** Pour caler, l'imprimeur doit lancer le
   tirage réel, donc consommer l'encre de 18 cartes pleine page par feuille,
   alors qu'une feuille **sans aucune carte** — mêmes repères, mêmes cotes —
   suffit à mesurer le décalage.

La demande porte sur les repères **aux angles de la feuille**, pas sur les
traits de coin de chaque carte (FT-013, dans la gouttière de fond perdu) : ce
sont les quatre L noirs qui encadrent la grille, dont le sommet est le coin
de la carte extrême et dont les branches courent jusqu'aux bords de la
feuille. Ils existent déjà — ils font partie du jeu complet des traits de
marge — mais ils disparaissent avec lui sur la face non marquée.

Géométrie vérifiée sur A3 1 mm (paysage 6 × 3, deux A4 côte à côte, FT-016) :
les huit segments concernés sont bien dans le jeu complet actuel — verticaux
en `x ∈ {8,5 ; 411,5}` sur `y 0 → 14,5` et `y 282,5 → 297`, horizontaux en
`y ∈ {14,5 ; 282,5}` sur `x 0 → 8,5` et `x 411,5 → 420`. Les tracer toujours
est donc une **extraction**, pas une nouvelle géométrie : aucun trait ne se
déplace, aucun doublon n'apparaît sur une face déjà entièrement marquée.

Fidélité à `proxyforge.py` : le script de référence ne met rien en page (ZIP
pour Proxxied, dos appariés à la main) ; aucun écart à consigner.

FT-055 listait « Planche de calibrage recto-verso » en **Hors scope** : cette
spec la réalise.

## Objectif

1. Les quatre repères d'angle de la feuille sont tracés sur **toutes** les
   pages d'un plan, quels que soient le réglage `Traits de coupe` et la face.
2. L'outil génère à la demande une **planche de calibrage** : un PDF d'une
   seule feuille recto-verso, aux cotes et aux repères exacts du projet, sans
   aucune image de carte.
3. Le geste de l'imprimeur est possible sans tirage : imprimer la planche,
   découper un coin, mesurer, recalibrer, puis lancer le projet.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec clôturée | `specs/done/FT-057-calibration-sheet.md` | Source de vérité exécutable |
| 2 | Demande produit | Retour d'atelier du 2026-09-14 + arbitrages utilisateur du même jour | Intention + geste de calage |
| 3 | UX / maquette | `refs/reglages-v2/maquette/proxyforge-reglages-v2.dc.html`, `refs/mobile/proxyforge-mobile.html` | Motifs existants, réutilisés tels quels |
| 4 | Précédent métier | FT-010 (traits de marge), FT-013 (traits de coin), FT-011 (écrivain PDF), FT-055 (hors scope « planche de calibrage ») | — |

## Arbitrages utilisateur (2026-09-14)

| Question | Décision | Conséquence |
|----------|----------|-------------|
| Repères d'angle quand `Traits de coupe` = `Aucun` ? | **Toujours présents** | Les repères deviennent un outil de calage indépendant du réglage : le réglage pilote les traits de marge et les traits de coin, jamais les quatre repères |
| Contenu de la planche de calibrage | **Tous les traits du projet** | Traits de marge, repères d'angle et traits de coin aux positions exactes ; l'encre économisée vient des images absentes, pas des filets (0,25 pt) |
| Portée | **Desktop et mobile** | Bouton dans le groupe Impression des deux écrans Réglages |

## Référence design canonique (si UI)

Aucun écran nouveau : deux motifs déjà figés, réutilisés tels quels.

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| Réglages · onglet Deck · groupe Impression | desktop | `refs/reglages-v2/maquette/proxyforge-reglages-v2.dc.html` | `ForgeSecondaryButton` + ligne de légende : **exactement** les motifs déjà présents dans ce panneau (bouton « Vider le cache » du groupe Cache, ligne `gridIndication` du groupe Impression) |
| Réglages mobile · groupe IMPRESSION | mobile (rangée 8) | `refs/mobile/proxyforge-mobile.html` | `MobileSecondaryButton` + légende : motif du bouton « Vider le cache » du groupe Cache, réutilisé tel quel |

## Contrat UI / copy / responsive (si UI)

| Flux / écran | Titres / copy figés | Blocs / ordre | Composants partagés | Variantes responsive | Notes |
|--------------|---------------------|---------------|---------------------|----------------------|-------|
| Réglages desktop · Impression | Bouton `Planche de calibrage` (icône imprimante). Note du groupe = phrase de charnière (FT-055) · traits de coupe · **`Repères d'angle sur les deux faces.`** — ce 3ᵉ segment n'apparaît **que** si le recto-verso est actif (sans deux faces, la phrase serait fausse ; la branche `Désactivé` de `printNote` reste mot pour mot celle de FT-055). Légende d'état sous le bouton | Papier · Fond perdu · indication de grille · Recto-verso · Traits de coupe · **bouton + légende** · note | `ForgeSecondaryButton`, `_Note` | — | Le bouton suit le grisé du groupe (sortie ZIP seule) |
| Réglages mobile · IMPRESSION | Bouton `Planche de calibrage`, même légende d'état | Papier · Fond perdu · Recto-verso · Sens de retournement · note · **bouton + légende** | `MobileSecondaryButton` | — | Placé après la note, hors du `MobileRowGroup` (c'est une action, pas un réglage) |

Légende d'état (partagée desktop / mobile, calculée — `calibrationNote`) :

| État | Phrase |
|------|--------|
| au repos | `Feuille d’essai recto-verso, sans carte : à imprimer pour caler la machine.` |
| en cours | `Écriture de la planche…` |
| écrite | `Planche écrite : <nom de fichier>` |
| échec | `Planche impossible : <raison>` |

### Copy interdite

| Libellé à proscrire | Pourquoi | Libellé retenu |
|---------------------|----------|----------------|
| Note Impression sans la partie repères (FT-032 / FT-055) | depuis FT-057 les repères d'angle sont sur les deux faces quel que soit le réglage ; une note qui n'annonce que « Recto : on découpe côté image. » laisse croire que le verso est vierge | note à trois segments, le dernier fixe : `Repères d’angle sur les deux faces.` |
| `Page de test`, `Feuille de test` | le vocabulaire d'atelier est « calibrage » ; le fichier lui-même s'appelle `proxyforge-calibrage.pdf` | `Planche de calibrage` |

## Invariants de cohérence (si UI)

- Une seule définition de la règle : `PrintPlanner.registrationMarks(grid)`.
  Le planificateur l'applique à **toutes** les pages qu'il construit (simplex,
  recto-verso, planche de calibrage) ; aucun rendu ne la rejoue.
- La planche de calibrage et le tirage réel lisent les **mêmes** `PrintSettings`
  et la **même** grille : ce qui est calé est ce qui sera imprimé.
- Desktop et mobile partagent la copy de la légende (`calibrationNote`), comme
  `duplexFlipPhrase` (FT-055).

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| `CutMarks` | `front` | recto | page recto : jeu complet ; page verso : **les 8 repères** | AC-2 |
| `CutMarks` | `back` | verso | page recto : **les 8 repères** ; page verso : jeu complet | AC-2 |
| `CutMarks` | `both` | les deux | jeu complet des deux côtés, repères compris, **sans doublon** | AC-2 |
| `CutMarks` | `none` | aucun | **les 8 repères** sur chaque page ; aucun trait de marge, aucun trait de coin | AC-2 |
| `PageSide` | `front` / `back` | — | la règle des repères ne distingue pas les faces | AC-2 |
| `Duplex` | `off` | simplex | l'unique page porte aussi les repères | AC-2 |
| `Duplex` | `off` pour la planche | — | la planche reste à **2 pages** : elle cale la machine, pas le projet ; un utilisateur doit pouvoir caler avant d'activer le recto-verso | AC-3 |
| `SheetSplit` (FT-016) | `vertical` / `horizontal` | — | les repères sont aux angles de la **feuille entière**, pas de chaque demi-feuille ; le trait central reste dans le jeu complet seulement | AC-1 |
| `PageGrid` | `columns == 1` ou `rows == 1` | — | les deux coins d'un même bord restent distincts (bord gauche `card.x`, bord droit `card.right`) : 8 segments dans tous les cas | AC-1 |
| `OutputKind` | ZIP seule | — | pas de PDF : le groupe Impression entier est grisé (FT-032), bouton compris | AC-6 |
| Écriture de la planche | échec disque | — | `CalibrationFailed(raison)` affiché, **aucune** ouverture ni partage ; pas de valeur de repli | AC-5 |
| Plateforme | desktop / mobile | — | après écriture : `FileRevealer.open` (desktop), `Sharer.shareFiles` (mobile) — même partage que les PDF du run (FT-054) | AC-5 |

## Persistance / offline (si applicable)

`N/A` — aucun réglage nouveau. La planche s'écrit dans le dossier de sortie
déjà réglé, sous un nom fixe (`proxyforge-calibrage.pdf`), écrasé à chaque
appui. Aucun réseau : la planche ne porte aucune image.

## Critères d'acceptation

- [x] AC-1 Repères (domaine) — `PrintPlanner.registrationMarks(grid)` rend 8
  segments : aux quatre angles extrêmes de la grille, le trait vertical qui
  joint le bord haut (ou bas) de la feuille au bord de la carte extrême, et le
  trait horizontal qui joint le bord gauche (ou droit) de la feuille au même
  coin. A3 1 mm : verticaux `x ∈ {8.5, 411.5}` sur `(0 → 14.5)` et
  `(282.5 → 297)`, horizontaux `y ∈ {14.5, 282.5}` sur `(0 → 8.5)` et
  `(411.5 → 420)`. Chacun des 8 appartient déjà au jeu complet des traits de
  marge du même papier.
- [x] AC-2 Planificateur — toute page porte les repères, quelle que soit la
  face et quel que soit `CutMarks`. A3 1 mm recto-verso : `Verso` → recto 8 /
  verso 49 ; `Recto` → 49 / 8 ; `Les deux` → 49 / 49 (aucun doublon) ;
  `Aucun` → 8 / 8. A4 sans fond perdu en simplex : l'unique page porte 16
  traits avec `Recto`, 8 avec `Aucun`. Les traits de coin de carte (FT-013)
  restent pilotés par le réglage seul.
- [x] AC-3 Planche (domaine) — `PrintPlanner.calibrationPlan(PrintSettings)`
  rend un plan d'une feuille : même grille que `plan` pour ces réglages,
  exactement 2 pages (`front` puis `back` étiquetée « Verso »),
  `duplexPageCount == 2`, `cardCount == 0`, un emplacement par case de la
  grille avec `imagePath == null`, `uniqueImageCount == 0`, et les mêmes
  traits qu'un tirage réel (jeu complet selon `CutMarks` face par face,
  repères d'angle sur les deux, traits de coin sur les faces concernées).
  A3 1 mm `Verso` : 8 traits au recto, 49 au verso, traits de coin au verso
  seulement.
- [x] AC-4 PDF — le PDF d'une planche de calibrage compte 2 pages, ne contient
  **aucun** objet image (`/Subtype /Image` absent, aucun opérateur `Do`),
  aucun rectangle de fond perdu (` re\nf`), porte `(Verso) Tj` une fois, et
  trace les traits attendus.
- [x] AC-5 Cubit — `buildCalibrationSheet()` émet `CalibrationRunning`, écrit
  `<dossier de sortie>/proxyforge-calibrage.pdf` par le port `PdfWriter` avec
  le plan de `calibrationPlan`, émet `CalibrationReady(chemin)` puis ouvre le
  fichier (`FileRevealer.open`) sur desktop, le partage
  (`Sharer.shareFiles`) quand un `Sharer` est câblé. Une exception d'écriture
  donne `CalibrationFailed(raison)`, sans ouverture ni partage. Un second
  appui pendant l'écriture est ignoré.
- [x] AC-6 Desktop — le groupe Impression porte un bouton « Planche de
  calibrage » et la légende d'état calculée ; l'appui appelle
  `buildCalibrationSheet`. Quand le recto-verso est actif, la note du groupe
  se termine par « Repères d'angle sur les deux faces. » ; recto-verso
  désactivé, elle reste « Désactivé : le verso occupe l'emplacement
  suivant. » (FT-055, inchangée).
- [x] AC-7 Mobile — le groupe IMPRESSION porte le même bouton et la même
  légende ; l'appui appelle `buildCalibrationSheet`.

## Cible de convergence

### Architecture cible

- `PrintPlanner.registrationMarks` (public, statique) = seule définition des
  repères ; `_page` les ajoute à toute page qu'il construit, en écartant les
  doublons quand la page porte déjà le jeu complet.
- `PrintPlanner.calibrationPlan` réutilise `grid`, `_cutMarks`, `_slot` et
  `_page` : aucune géométrie nouvelle, aucun chemin de rendu nouveau.
- `joinOutputPath` (domaine) : jointure de chemin sans `dart:io`, extraite du
  `_Run._join` de `ForgeOrchestrator` et partagée avec le Cubit.
- `ForgeCubit` gagne un port `PdfWriter` (déjà câblé dans les deux racines de
  composition pour l'orchestrateur) et l'état `CalibrationStatus`.

### Reliquats / dépréciations

- `_Run._join` (privé, `forge_orchestrator.dart`) → délègue à
  `joinOutputPath`.
- Tests FT-010 « AC-5 » qui attestaient une face **vide** de traits : mis à
  jour pour attester les 8 repères (le comportement change, pas la géométrie).

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| AC-1, AC-2 | domaine | `lib/features/forge/domain/print_planner.dart` | `registrationMarks`, injection dans `_page` |
| AC-3 | domaine | `lib/features/forge/domain/print_planner.dart` | `calibrationPlan`, `calibrationFileName` |
| AC-5 | domaine | `lib/features/forge/domain/output_path.dart` | **nouveau** : `joinOutputPath` |
| AC-5 | domaine | `lib/features/forge/domain/forge_orchestrator.dart` | `_join` délègue |
| AC-5 | présentation | `lib/features/forge/presentation/cubit/forge_state.dart` | `CalibrationStatus` scellé, `ForgeState.calibration` |
| AC-5 | présentation | `lib/features/forge/presentation/cubit/forge_cubit.dart` | port `PdfWriter`, `buildCalibrationSheet()` |
| AC-5 | app | `lib/app/composition_root.dart`, `lib/app/mobile_composition_root.dart` | passer `pdfWriter` au Cubit |
| AC-6 | présentation | `lib/features/forge/presentation/formats.dart` | `calibrationButtonLabel`, `calibrationNote`, `registrationNote` dans `printNote` |
| AC-6 | présentation | `lib/features/forge/presentation/forge_keys.dart` | `calibrationButton` |
| AC-6 | présentation | `lib/features/forge/presentation/widgets/settings_panel.dart` | bouton + légende, callback `onCalibrate` |
| AC-6 | présentation | `lib/features/forge/presentation/forge_page.dart` | câblage `onCalibrate` |
| AC-7 | présentation | `lib/features/forge/presentation/mobile/mobile_keys.dart` | `calibrationButton` |
| AC-7 | présentation | `lib/features/forge/presentation/mobile/screens/mobile_settings_screen.dart` | bouton + légende, callback `onCalibrate` |
| AC-7 | présentation | `lib/features/forge/presentation/mobile/mobile_forge_page.dart` | câblage `onCalibrate` |

## Précédents réutilisés

| Mécanisme | Précédent (fichier:lignes) | Réutilisé tel quel / étendu / aucun |
|-----------|----------------------------|--------------------------------------|
| Traits de marge aux bords de carte | `print_planner.dart` `_cutMarks` (FT-010, FT-016) | étendu (sous-ensemble extrait) |
| Emplacement vide non dessiné | `native_pdf_writer.dart` `_content`, `image_page_renderer.dart` (FT-011, FT-046) | tel quel — la planche s'appuie dessus |
| Plan à pages `front` / `back` étiquetées | `print_planner.dart` `_duplex` / `_page` (FT-015) | tel quel |
| Action asynchrone du panneau Réglages | `forge_cubit.dart` `clearCache` (FT-032) | étendu (état d'issue exposé) |
| Bouton secondaire dans un groupe de réglages | `settings_panel.dart` « Vider le cache », `mobile_settings_screen.dart` idem (FT-032, FT-047) | tel quel |
| Ouvrir / partager un PDF produit | `forge_cubit.dart` `openPdfAt` / `sharePdf` (FT-054) | étendu (même arbitrage desktop / mobile) |
| Jointure de chemin sans `dart:io` | `forge_orchestrator.dart` `_Run._join` (FT-011) | extrait et partagé |
| Copy calculée partagée desktop / mobile | `formats.dart` `duplexFlipPhrase` (FT-055) | tel quel |
| Planche de calibrage | `proxyforge.py` — aucun (le script ne met pas en page) | aucun précédent |

## Scénarios BDD de cadrage

### Couche domaine

```gherkin
Feature: PrintPlanner — repères d'angle de la feuille

  Scenario: AC-1 - Huit segments aux quatre angles de la feuille
    Given une grille A3 à 1 mm de fond perdu
    When je demande les repères d'angle
    Then j'obtiens huit segments
    And chacun joint un bord de la feuille au coin d'une carte extrême
    And chacun appartient déjà au jeu complet des traits de marge

  Scenario: AC-2 - La face non marquée garde ses repères
    Given un deck sur A3 à 1 mm, recto-verso, traits de coupe "Verso"
    When je planifie l'impression
    Then la page recto porte les huit repères
    And la page verso porte le jeu complet, sans doublon

  Scenario: AC-2 - Le réglage "Aucun" garde les repères
    Given le même deck avec les traits de coupe "Aucun"
    When je planifie l'impression
    Then chaque page porte exactement les huit repères
    And aucune page ne porte de trait de coin de carte

Feature: PrintPlanner — planche de calibrage

  Scenario: AC-3 - Une feuille recto-verso sans aucune carte
    Given des réglages A3 à 1 mm, recto-verso, traits de coupe "Verso"
    When je demande la planche de calibrage
    Then le plan porte exactement deux pages
    And la seconde est étiquetée "Verso"
    And chaque case de la grille est un emplacement vide
    And aucune image n'est référencée
    And les traits sont ceux d'un tirage réel pour ces réglages

  Scenario: AC-3 - La planche reste recto-verso sans recto-verso au projet
    Given des réglages sans recto-verso
    When je demande la planche de calibrage
    Then le plan porte quand même deux pages
```

### Couche data

```gherkin
Feature: NativePdfWriter — PDF de la planche de calibrage

  Scenario: AC-4 - Deux pages de traits, aucune encre d'image
    Given le plan d'une planche de calibrage A3 à 1 mm
    When j'écris le PDF
    Then il compte deux pages
    And il ne contient aucun objet image
    And il ne dessine aucun rectangle de fond perdu
    And il porte l'étiquette "Verso" une fois
```

### Couche présentation

```gherkin
Feature: ForgeCubit — planche de calibrage

  Scenario: AC-5 - Écriture puis ouverture sur desktop
    Given un cubit desktop avec un dossier de sortie réglé
    When je demande la planche de calibrage
    Then l'état passe par "en cours" puis "écrite"
    And le PDF est écrit sous "proxyforge-calibrage.pdf" dans le dossier de sortie
    And le fichier est ouvert par le révélateur de fichiers

  Scenario: AC-5 - Partage sur mobile
    Given un cubit mobile avec une feuille de partage
    When je demande la planche de calibrage
    Then le fichier est partagé, pas ouvert

  Scenario: AC-5 - Échec d'écriture
    Given un écrivain PDF qui lève
    When je demande la planche de calibrage
    Then l'état porte l'échec et sa raison
    And rien n'est ouvert ni partagé

Feature: Réglages — planche de calibrage

  Scenario: AC-6 - Le panneau desktop expose le bouton
    Given le panneau Réglages ouvert sur l'onglet Deck
    Then le groupe Impression porte un bouton "Planche de calibrage"
    And la note du groupe se termine par "Repères d'angle sur les deux faces."
    When j'appuie sur le bouton
    Then le cubit reçoit buildCalibrationSheet

  Scenario: AC-7 - L'écran mobile expose le bouton
    Given l'écran Réglages mobile
    Then le groupe IMPRESSION porte un bouton "Planche de calibrage"
    When j'appuie dessus
    Then le cubit reçoit buildCalibrationSheet
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `print_planner.dart` (repères) | domaine | `test/features/forge/domain/print_planner_test.dart` | AC-1, AC-2 ; mise à jour des cas FT-010 « AC-5 » |
| `print_planner.dart` (planche) | domaine | `test/features/forge/domain/print_planner_test.dart` | AC-3 |
| `output_path.dart` | domaine | `test/features/forge/domain/output_path_test.dart` | séparateurs `/` et `\`, dossier déjà terminé par un séparateur |
| `native_pdf_writer.dart` | data | `test/features/forge/data/pdf/native_pdf_writer_test.dart` | AC-4 ; mise à jour du compte de traits |
| `forge_cubit.dart` | présentation | `test/features/forge/presentation/cubit/forge_cubit_test.dart` | AC-5 : succès desktop, partage mobile, échec, second appui |
| `formats.dart` | présentation | `test/features/forge/presentation/formats_test.dart` | `printNote` à trois segments, `calibrationNote` par état |
| `settings_panel.dart` | widget | `test/features/forge/presentation/forge_page_test.dart` | AC-6 : bouton présent, appui |
| `mobile_settings_screen.dart` | widget | `test/features/forge/presentation/mobile/mobile_settings_test.dart` | AC-7 : bouton présent, appui |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests unitaires | Code | Preuves |
|----|------------|---------------|-----------------|------|---------|
| AC-1 | — | domaine 1 | `print_planner_test.dart` | `print_planner.dart` | ci-dessous |
| AC-2 | — | domaine 2–3 | `print_planner_test.dart` | `print_planner.dart` | ci-dessous |
| AC-3 | — | domaine 4–5 | `print_planner_test.dart` | `print_planner.dart` | ci-dessous |
| AC-4 | — | data 1 | `native_pdf_writer_test.dart` | `native_pdf_writer.dart` (inchangé) | ci-dessous |
| AC-5 | — | présentation 1–3 | `forge_cubit_test.dart`, `output_path_test.dart` | `forge_cubit.dart`, `forge_state.dart`, `output_path.dart`, racines de composition | ci-dessous |
| AC-6 | Réglages desktop | présentation 4 | `forge_page_test.dart`, `formats_test.dart` | `settings_panel.dart`, `forge_page.dart`, `formats.dart` | ci-dessous |
| AC-7 | Réglages mobile | présentation 5 | `mobile_settings_test.dart` | `mobile_settings_screen.dart`, `mobile_forge_page.dart`, `mobile_keys.dart` | ci-dessous |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-09-14 | FT-010 / FT-013 : le réglage `Traits de coupe` pilote **tout** ce qui est tracé, face par face | les quatre repères d'angle en sortent : ils sont sur toutes les pages, toujours, parce qu'ils servent à mesurer le décalage recto-verso, pas à guider la lame | `print_planner.dart`, `printNote`, tests FT-010 « AC-5 » |
| 2026-09-14 | FT-055 : « planche de calibrage recto-verso » hors scope | réalisée ici, desktop **et** mobile | `forge_cubit.dart`, les deux écrans Réglages |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| Validation physique : la géométrie est prouvée par tests et par rendu PDF, pas encore par une impression d'atelier | protocole ci-dessous | l'imprimeur imprime la planche et cale | — |
| La planche s'écrit sous un nom fixe, écrasé à chaque appui ; pas d'historique de calage | le fichier est un consommable d'atelier, régénérable en un appui | rouvrir si l'imprimeur demande à conserver ses planches datées | — |

## Validation finale / preuves

- [x] `dart format .`
- [x] `flutter analyze`
- [x] `flutter test`
- [x] Design canonique figé ou `N/A`
- [x] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-14 | GO | aucun — 7/7 AC, 548 tests verts (547 + 1), analyze propre, build macOS vert, planche réelle rendue (codes de sortie 0/0/0/0) ; le calage physique reste à confirmer par le protocole ci-dessus | `dc406fb` |

### Preuves collées

```
$ dart format . ; echo $?
Formatted 221 files (0 changed) in 0.67 seconds.
0
$ flutter analyze ; echo $?
No issues found! (ran in 4.6s)
0
$ flutter test --timeout 60s ; echo $?
00:17 +548: All tests passed!
0
$ flutter build macos --debug ; echo $?
✓ Built build/macos/Build/Products/Debug/proxyforge.app
0
```

Rouge attesté avant l'implémentation : `output_path_test` ne compilait pas
(`joinOutputPath` absent), `print_planner_test` non plus
(`PrintPlanner.registrationMarks`, `calibrationPlan`, `calibrationFileName`),
et les attentes FT-010 « AC-5 » / FT-015 « AC-3 » tombaient sur la face
désormais marquée (`Expected: empty`).

Preuve indépendante du code (non versionnée, scratchpad) : planche de
calibrage A3 1 mm « traits au verso » écrite par `NativePdfWriter`, pages
rendues par PDFKit (script Swift) :

- **Recto** : quatre L noirs aux angles de la feuille, rien d'autre — 18
  emplacements vides, 8 traits de marge, 0 trait de coin.
- **Verso** : les mêmes quatre L, plus la grille complète (49 traits de marge,
  trait central de demi-feuille A3) et 144 traits de coin, étiquette « Verso ».
- Aucun objet image dans le fichier : 13,9 ko pour deux pages A3.
- Un tirage réel aux mêmes réglages passe de 0 à 8 traits au recto ; le verso
  reste à 49.

Propriété attestée par test sur les 20 couples papier × fond perdu : le jeu
des quatre repères est invariant par le miroir haut/bas **et** par le miroir
gauche/droite. C'est ce qui fait que l'angle découpé se superpose à lui-même,
quelle que soit la charnière du pilote (FT-055).
## Hors scope

- Impression directe depuis l'app (dialogue système) : le PDF s'ouvre, c'est
  l'utilisateur qui imprime.
- Mire de calage chiffrée (règle graduée, croix de repérage millimétrées) : la
  demande porte sur les traits de coupe existants, que l'imprimeur découpe.
- Conserver ou dater les planches produites (cf. Registre des dettes).
- Rendre le nom du fichier de calibrage réglable.

## Protocole de validation physique (imprimeur)

1. Régler papier, fond perdu, recto-verso et traits de coupe comme pour le
   tirage.
2. Réglages → Impression → **Planche de calibrage** : le PDF s'ouvre (desktop)
   ou part au partage (mobile).
3. Imprimer cette seule feuille en recto-verso, réglage `Bord long` ou
   `Bord court` selon le pilote (FT-055).
4. Découper un angle le long des deux repères et vérifier que le verso tombe
   juste derrière. Sinon : recalibrer la machine et réimprimer la planche.
5. Une fois le calage bon, lancer le tirage du projet sans rien changer aux
   réglages.

## Artefacts temporaires

Aucun : pas de `refs/<slug>/` (les deux maquettes citées sont permanentes),
pas de `plans/`.
