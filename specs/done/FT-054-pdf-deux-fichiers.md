---
id: FT-054
title: "Sans dos de carte : deux PDF — un recto-verso (cartes à verso regroupées), un recto seul"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-010, FT-011, FT-012, FT-015, FT-046, FT-053]
evolves: "FT-015 (dette « deux fichiers »), FT-011 (PdfResult / PdfCompleted), FT-012 (bannière Terminé), FT-046 (Terminé mobile), EN-001 (port Sharer)"
created: 2026-09-12
updated: 2026-09-12
started: 2026-09-12
completed: 2026-09-12
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-054 : Deux PDF quand il n'y a pas de dos de carte

## Contexte

Demande utilisateur du 2026-09-12 : « quand l'utilisateur demande **sans dos
de cartes**, analyser si certaines cartes sont recto-verso (jeton ou non), les
rassembler, et générer **deux PDF** : un uniquement recto, un recto-verso ».

L'analyse et le regroupement **existent déjà** (FT-015) : sans image de dos,
les exemplaires qui ont un verso — transform, MDFC, batailles, jetons appariés
recto-verso (FT-023) — sont mis **en tête**, une page verso n'est émise que
pour les planches qui en portent au moins un, et les planches suivantes sont
en simple face. Ce qui manque est la **livraison** : tout part dans **un seul**
fichier, en deux sections (`recto-verso p. 1–4`, puis simple face), que
l'utilisateur doit imprimer en **deux travaux** depuis le même PDF — en
choisissant lui-même les plages de pages et en changeant le réglage duplex
entre les deux. FT-015 l'avait inscrit au registre des dettes : « un seul PDF
à imprimer en deux travaux → **deux fichiers si l'usage le réclame** ».
L'usage le réclame.

La scission est **propre** : la frontière entre les deux sections est déjà une
frontière de page (une planche est recto-verso dès qu'elle porte un verso), et
`PrintPlan.duplexPageCount` dit exactement où couper. Aucune page n'est
recomposée : les mêmes pages, dans le même ordre, partent dans deux fichiers.

Portée : **desktop et mobile** (arbitrage du 2026-09-12). Le domaine est
commun ; les deux écrans Terminé montrent les deux fichiers.

## Objectif

- Sans image de dos et avec des cartes à verso **et** des cartes sans verso :
  écrire `<base>-recto-verso.pdf` (planches recto-verso) et `<base>-recto.pdf`
  (planches simple face), chacun imprimable d'un seul travail.
- Tous les autres cas : **un seul** fichier `<base>.pdf`, comme aujourd'hui.
- Terminé (desktop et mobile) montre les deux fichiers, chacun avec son propre
  détail et sa propre action ; le partage mobile envoie les deux d'un coup.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/done/FT-054-pdf-deux-fichiers.md` | Source de vérité exécutable |
| 2 | Demande produit | Retour utilisateur du 2026-09-12 + arbitrages (périmètre desktop + mobile, suffixes `-recto-verso` / `-recto`) | Intention |
| 3 | Précédent produit | FT-015 (regroupement, `duplexPageCount`), FT-012 (bannière C1 deux fichiers), FT-046 (carte de succès + section Aperçu mobile) | Mécanique et copy déjà figées |
| 4 | UX / maquette | `refs/forge-ui/maquette/proxyforge.dc.html` planche 3 « Terminé » ; `refs/mobile/proxyforge-mobile.html` rangée 5 | Composants et tokens figés |

## Référence design canonique (si UI)

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| Terminé desktop — bannière | 1100 × 760 | `refs/forge-ui/maquette/proxyforge.dc.html`, planche 3, **cas C1** (deux lignes de fichier : icône 20 `ok`, nom mono 15/500, détail 13 `fg3`, bouton secondaire à droite ; séparateur `hl` ; pied dossier + actions) | Une ligne de fichier **de plus** dans la structure C1 ; aucun composant, token ni dimension nouveaux |
| Terminé mobile — carte de succès | 402 × 874 | `refs/mobile/proxyforge-mobile.html` rangée 5 (`termine-*`), carte `okbg` / `ok` | La **même** carte, répétée une fois par fichier, `gap 16` déjà en place |
| Terminé mobile — section Aperçu | 402 × 874 | `refs/mobile/proxyforge-mobile.html` rangée 5, en-tête « APERÇU » + liste horizontale de vignettes | La **même** section, répétée une fois par fichier ; seul le libellé de gauche change |

Aucun dessin nouveau : les trois blocs sont des **répétitions** de blocs figés.

## Contrat UI / copy / responsive (si UI)

| Flux / écran | Titres / copy figés | Blocs / ordre | Composants partagés | Variantes responsive | Notes |
|--------------|---------------------|---------------|---------------------|----------------------|-------|
| Bannière Terminé — **un** PDF (± ZIP) | inchangée | C1 / C2 / C3 de FT-012 | `SuccessBanner` | — | Aucun changement visible |
| Bannière Terminé — **deux** PDF (cas C4) | Nom : `PdfOutcome.name` (`deck-recto-verso.pdf`, `deck-recto.pdf`) · Détail : `pdfOutcomeDetail` (« — 2 feuilles · A3 · recto-verso, 8 Mo » / « — 3 feuilles · A3, 12 Mo ») · Bouton de ligne : « Ouvrir » · Pied : `revealLabel` (« Révéler dans le Finder » / « …l'Explorateur ») + « Nouvelle decklist » | Une ligne `_fileLine` par fichier (ZIP d'abord s'il existe, puis recto-verso, puis recto), séparées par le filet `hl` ; pied : dossier de sortie (mono 12 `fg3`) + primaire + « Nouvelle decklist » ; puis la ligne « Copier la decklist actualisée » (FT-052) | `ForgeSecondaryButton`, `ForgePrimaryButton`, `_fileLine`, `_nameLine` | — | La ligne ZIP garde « Révéler » (C1) ; **chaque PDF** porte « Ouvrir » — avec deux fichiers, un unique « Ouvrir le PDF » serait ambigu ; le dossier reste atteignable par le primaire |
| Terminé mobile — cartes de succès | `PdfOutcome.name` (mono 15/500 `fg1`) · `pdfSummary` (13 `fg3`) | Une carte par fichier, dans l'ordre recto-verso puis recto, `gap 16` | `_SuccessCard` | — | Copy inchangée |
| Terminé mobile — sections Aperçu | En-tête gauche : « APERÇU » (un seul fichier) ou `pdfSectionLabel` — « RECTO-VERSO » / « RECTO » (deux fichiers) ; droite : `pageCountLabel` du fichier | Une section par fichier ayant un plan et ≥ 1 page, dans le même ordre | `_PagesSection`, `PageThumbnail` | — | Les vignettes sont numérotées **dans leur fichier** (`pageLabel` sur le plan du document) : « Recto 1 / Verso 1 / Recto 2 » puis, dans l'autre fichier, « Recto 1 / Recto 2 » |
| Terminé mobile — pied | `sharePdfLabel` « Partager le PDF » (un fichier) / `sharePdfsLabel` « Partager les PDF » (deux) | inchangé | `MobilePrimaryButton` | — | Désactivé si aucun fichier n'a de page |
| Réglages — note du groupe Dos de carte, choix « Aucune » | `backImageHelp` : « Aucune — les cartes à verso partent dans un second PDF, recto-verso. » | inchangé | `settings_panel.dart`, réglages mobiles | — | Remplace « Aucune — les emplacements sans verso restent vides. », qui ne décrit plus la sortie |

### Copy interdite

| Libellé à proscrire | Pourquoi | Libellé retenu |
|---------------------|----------|----------------|
| « Ouvrir le PDF » dans le cas à deux fichiers | Deux PDF : lequel ? | « Ouvrir » sur chaque ligne |
| « Partager le PDF » avec deux fichiers | Deux fichiers partent ensemble | « Partager les PDF » |
| « PDF recto » / « PDF verso » | « verso » désigne la face d'une planche (FT-010), pas un fichier | « recto-verso » / « recto » |
| « Aucune — les emplacements sans verso restent vides. » | Ne décrit plus la sortie : les planches sans verso forment un fichier à part | « Aucune — les cartes à verso partent dans un second PDF, recto-verso. » |

## Invariants de cohérence (si UI)

- Les deux fichiers sont **le même plan** : concaténés dans l'ordre, leurs pages sont exactement celles du `PrintPlan` du run — rien n'est dupliqué, rien n'est perdu.
- Le conseil « dernière feuille incomplète » (FT-017) reste **unique** et se calcule sur le plan complet : il porte sur la dernière feuille réellement imprimée, celle du fichier recto.
- Les vignettes mobiles se rendent depuis le plan **du fichier** qu'elles illustrent : la légende « Recto 3 » désigne la page 3 de ce fichier.
- Tant qu'il n'y a qu'un fichier, l'utilisateur ne voit **aucune** différence avec FT-053.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| `PrintPlan` | `duplexPageCount` | `0` | Un document `single` : `<base>.pdf` (tout simple face, ou `Duplex.off`) | AC-1, AC-2 |
| `PrintPlan` | `duplexPageCount` | `== pages.length` | Un document `single` : `<base>.pdf` (tout recto-verso — image de dos, ou que des cartes à verso) | AC-1, AC-2 |
| `PrintPlan` | `duplexPageCount` | `0 < n < pages.length` | Deux documents : `duplex` (pages `0..n`, `duplexPageCount = n`) puis `simplex` (pages `n..`, `duplexPageCount = 0`) | AC-1, AC-2 |
| `PrintPlan` | `pages` | vide | Un document `single`, zéro page : **aucun fichier écrit** (inchangé FT-011) | AC-1, AC-4 |
| `PdfDocumentKind` | `single` / `duplex` / `simplex` | | Suffixe de fichier `''` / `'-recto-verso'` / `'-recto'` | AC-2 |
| `PrintDocument` | `plan.cardCount` | | Exemplaires physiques **du document** : somme des emplacements de ses pages recto | AC-1 |
| `PdfResult` | `kind`, `plan` | | `kind` dans `props` ; `plan` **hors** `props` (charge utile, FT-046) | AC-4 |
| `PdfCompleted` | `documents` | 1 ou 2 | Un seul événement par run, quel que soit le nombre de fichiers : l'étape 5 ne se termine qu'une fois | AC-3, AC-4 |
| `PdfProgress` | `done` / `total` | deux documents | Total = somme des images uniques des documents ; `done` cumulé — le compteur ne repart **jamais** de zéro | AC-3 |
| `ForgeOutcome` | `pdfs` | `[]` / 1 / 2 | `pdf` = premier fichier (révélation du dossier, compat) ; `revealPath` = ZIP sinon premier PDF | AC-4 |
| `Sharer` | `shareFiles` | 1 ou 2 chemins | Une seule feuille de partage pour les deux fichiers | AC-6 |

## Persistance / offline (si applicable)

`N/A` — aucun nouveau réglage persistant. Les deux fichiers sont écrits dans
le dossier de sortie existant, à côté de `<base>.decklist.txt`.

## Critères d'acceptation

- [x] AC-1 Scission du plan (domaine pur) : `PrintPlan.documents` rend `[single(this)]` quand `duplexPageCount` vaut `0`, `pages.length`, ou que `pages` est vide ; sinon deux `PrintDocument` — `duplex` (les `duplexPageCount` premières pages, `duplexPageCount` recopié) puis `simplex` (les suivantes, `duplexPageCount = 0`) — même `grid`, ordre des pages conservé, `cardCount` de chacun = somme des emplacements de ses pages recto (la somme des deux = `cardCount` du plan).
- [x] AC-2 Nommage : l'orchestrateur écrit un fichier par document — `<base>.pdf` pour `single`, `<base>-recto-verso.pdf` puis `<base>-recto.pdf` pour la paire (suffixes portés par `PdfDocumentKind.fileSuffix`) — dans le dossier de sortie, et chaque écriture passe par le port `PdfWriter` avec le plan **du document**.
- [x] AC-3 Progression : avec deux documents, `PdfProgress.total` est la somme des images uniques des deux plans (`PrintPlan.uniqueImageCount`) et `done` est cumulé (jamais décroissant, jamais remis à zéro) ; un seul `PdfCompleted` est émis en fin d'étape, portant `fill` calculé sur le **plan complet**.
- [x] AC-4 Événement et état : `PdfCompleted.documents` est une liste de `PdfResult` (`path`, `pageCount`, `bytes`, `duplexPages`, `kind`, `plan` hors égalité) ; `ForgeCubit` la range dans `ForgeOutcome.pdfs` (`PdfOutcome.kind`, `plan`) ; plan vide → un `PdfResult` à zéro page, aucun fichier écrit, Terminé atteint quand même ; échec d'écriture d'un document → `OutputWriteFailed` sur le chemin fautif (le run s'arrête, comme aujourd'hui).
- [x] AC-5 Terminé desktop : deux PDF → une ligne par fichier (icône imprimante, nom, `pdfOutcomeDetail`) avec « Ouvrir » (`openPdf(index)`), ZIP en tête avec « Révéler » s'il existe, pied = dossier + `revealLabel` + « Nouvelle decklist », ligne « Copier la decklist actualisée » intacte ; un seul PDF → bannière strictement inchangée (C1 / C2 / C3).
- [x] AC-6 Terminé mobile : une carte de succès par fichier (nom + `pdfSummary`) ; une section Aperçu par fichier, en-tête « APERÇU » (un fichier) ou « RECTO-VERSO » / « RECTO » (deux), vignettes légendées depuis le plan du fichier ; bouton « Partager les PDF » à deux fichiers, « Partager le PDF » à un, qui appelle `Sharer.shareFiles` avec tous les chemins ayant au moins une page.
- [x] AC-7 Copy du réglage : la note du groupe « Dos de carte » pour « Aucune » annonce le second PDF (desktop et mobile) ; les autres notes (ZIP seul, recto-verso désactivé, dos intégré) sont inchangées.
- [x] AC-8 Qualité et preuve réelle : `dart format .` sans diff, `flutter analyze` propre, `flutter test` vert, et deux PDF réels régénérés depuis le cache (deck avec DFC et jetons appariés, A3, sans dos) — pages, tailles et noms collés dans la spec.

## Cible de convergence

### Architecture cible

- Domaine (modèles) : `models/pdf_document.dart` — `PdfDocumentKind` (suffixe de fichier) et `PrintDocument` (`kind` + `plan`) ; `PrintPlan.documents` et `PrintPlan.uniqueImageCount` (getters purs) ; `PdfResult` gagne `kind` et `plan`.
- Domaine (pipeline) : `PdfCompleted.documents` remplace les champs scalaires ; `ForgeOrchestrator._pdf` boucle sur `plan.documents`, décale la progression, agrège les résultats.
- Domaine (port) : `Sharer.shareFiles(List<String>)` remplace `shareFile(String)`.
- Présentation : `ForgeOutcome.pdfs` (+ getter `pdf`), `PdfOutcome.kind` ; `ForgeCubit.openPdf([index])`, `revealPdf([index])`, `sharePdf()` sur tous les fichiers ; `SuccessBanner` cas C4 ; `MobileDoneScreen` cartes et sections répétées ; `formats.dart` (`backImageHelp`), `mobile_formats.dart` (`pdfSectionLabel`, `sharePdfsLabel`).
- Data : `SharePlusSharer.shareFiles` (un `ShareParams(files: [...])`).

### Reliquats / dépréciations

- `Sharer.shareFile(String)` disparaît (un seul appelant, le mobile).
- `PdfCompleted(path:, pageCount:, bytes:, duplexPages:)` disparaît au profit de `documents:` — tous les tests qui construisent l'événement sont adaptés.
- Le desktop ne rend toujours pas de vignettes (FT-046) : sans objet ici.

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| AC-1/2 | Domaine (modèle) | `lib/features/forge/domain/models/pdf_document.dart` | Nouveau : `PdfDocumentKind`, `PrintDocument` |
| AC-1/3 | Domaine (modèle) | `lib/features/forge/domain/models/print_plan.dart` | `documents`, `uniqueImageCount` |
| AC-4 | Domaine (modèle) | `lib/features/forge/domain/models/pdf_result.dart` | `kind`, `plan` (hors props) |
| AC-3/4 | Domaine (pipeline) | `lib/features/forge/domain/pipeline/forge_event.dart` | `PdfCompleted.documents` |
| AC-2/3/4 | Domaine | `lib/features/forge/domain/forge_orchestrator.dart` | Boucle d'écriture, suffixes, progression cumulée |
| AC-6 | Domaine (port) | `lib/features/forge/domain/ports/sharer.dart` | `shareFiles` |
| AC-6 | Data | `lib/features/forge/data/share_plus_sharer.dart` | `shareFiles` |
| AC-4/5/6 | Présentation (état) | `lib/features/forge/presentation/cubit/forge_state.dart` | `ForgeOutcome.pdfs`, `PdfOutcome.kind` |
| AC-4/5/6 | Présentation (Cubit) | `lib/features/forge/presentation/cubit/forge_cubit.dart` | Liste rangée, `openPdf`/`revealPdf` indexés, `sharePdf` multi-fichiers |
| AC-5 | Présentation desktop | `lib/features/forge/presentation/widgets/success_banner.dart`, `forge_page.dart`, `forge_keys.dart` | Cas C4, clés `openPdfAt` |
| AC-6 | Présentation mobile | `lib/features/forge/presentation/mobile/screens/mobile_done_screen.dart`, `mobile_formats.dart`, `mobile_keys.dart` | Cartes / sections répétées, `pdfSectionLabel`, `sharePdfsLabel`, clés |
| AC-5/7 | Présentation | `lib/features/forge/presentation/formats.dart` | `pdfSectionLabel`, `backImageHelp` |

## Précédents réutilisés

| Mécanisme | Précédent (fichier:lignes) | Réutilisé tel quel / étendu / aucun |
|-----------|----------------------------|--------------------------------------|
| Regroupement des cartes à verso, `duplexPageCount` | `print_planner.dart` `_duplex` | **Tel quel** — la scission n'en est que la lecture |
| Ligne de fichier + « Révéler » + pied dossier | `success_banner.dart` `_twoFiles` / `_fileLine` | Étendu à N lignes |
| Carte de succès, section Aperçu, vignettes | `mobile_done_screen.dart` `_SuccessCard` / `_PagesSection` | Répétés par fichier |
| Détail « — N feuilles · A3 · recto-verso, X Mo » | `formats.dart` `pdfOutcomeDetail` | **Tel quel** : `duplexPages == pageCount` pour le fichier recto-verso, `0` pour le fichier recto |
| Numérotation « Recto n / Verso n » | `mobile_formats.dart` `pageLabel` | **Tel quel**, appliqué au plan du document |
| Partage multi-fichiers | `share_plus` `ShareParams(files: [...])` | Étendu (liste) |

## Scénarios BDD de cadrage

### Couche domaine

```gherkin
Feature: Scission du plan d'impression en documents

  Scenario: AC-1 - plan mixte scindé en deux documents
    Given un plan A4 1 mm bord long sans image de dos
    And 20 cartes dont 3 à verso
    And le plan porte 4 pages dont 2 en section recto-verso
    When on lit "documents"
    Then il y a deux documents
    And le premier est de nature "duplex", porte les pages 1 et 2 et "duplexPageCount" 2
    And le second est de nature "simplex", porte les pages 3 et 4 et "duplexPageCount" 0
    And la somme de leurs "cardCount" vaut celui du plan

  Scenario: AC-1 - plan entièrement recto-verso : un seul document
    Given un plan dont toutes les pages sont en section recto-verso
    When on lit "documents"
    Then il y a un document de nature "single" portant le plan entier

  Scenario: AC-1 - plan sans section recto-verso : un seul document
    Given un plan dont "duplexPageCount" vaut 0
    When on lit "documents"
    Then il y a un document de nature "single" portant le plan entier

  Scenario: AC-2 - deux fichiers nommés par leur nature
    Given une decklist "deck.txt" et des réglages sans image de dos
    And le plan du run est mixte
    When l'orchestrateur écrit le PDF
    Then il écrit "deck-recto-verso.pdf" avec le plan du premier document
    And il écrit "deck-recto.pdf" avec le plan du second
    And aucun fichier "deck.pdf" n'est écrit

  Scenario: AC-2 - un seul fichier quand le plan n'est pas scindé
    Given un plan entièrement simple face
    When l'orchestrateur écrit le PDF
    Then il écrit "deck.pdf" et rien d'autre

  Scenario: AC-3 - progression cumulée sur les deux fichiers
    Given un plan mixte dont les documents portent 6 et 9 images uniques
    When l'orchestrateur écrit les deux fichiers
    Then tous les "PdfProgress" annoncent un total de 15
    And la suite des "done" est croissante et finit à 15
    And un seul "PdfCompleted" est émis, portant les deux documents
```

### Couche présentation

```gherkin
Feature: Terminé — deux fichiers PDF

  Scenario: AC-5 - bannière desktop à deux PDF
    Given un run terminé avec "deck-recto-verso.pdf" et "deck-recto.pdf"
    When la bannière Terminé s'affiche
    Then elle montre une ligne par fichier avec son nom et son détail
    And chaque ligne porte un bouton "Ouvrir" qui ouvre ce fichier-là
    And le pied porte le dossier de sortie et "Révéler dans le Finder"

  Scenario: AC-5 - bannière inchangée à un seul PDF
    Given un run terminé avec le seul "deck.pdf"
    When la bannière Terminé s'affiche
    Then elle montre le cas C3 : un fichier, "Ouvrir le PDF", "Nouvelle decklist"

  Scenario: AC-6 - Terminé mobile à deux PDF
    Given un run mobile terminé avec deux fichiers PDF de 2 et 3 pages
    When l'écran Terminé s'affiche
    Then il montre deux cartes de succès, une par fichier
    And une section "RECTO-VERSO" de 2 vignettes et une section "RECTO" de 3 vignettes
    And le bouton principal est "Partager les PDF"
    When on touche "Partager les PDF"
    Then les deux chemins partent dans une seule feuille de partage
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `print_plan.dart`, `pdf_document.dart` | Domaine | `test/features/forge/domain/print_plan_documents_test.dart` | AC-1 ×4 (mixte, tout duplex, tout simplex, vide) + `uniqueImageCount` |
| `forge_orchestrator.dart` | Domaine | `test/features/forge/domain/forge_orchestrator_test.dart` | AC-2 ×2, AC-3 ×1, AC-4 ×2 (plan vide, échec d'écriture) |
| `forge_cubit.dart`, `forge_state.dart` | Présentation | `test/features/forge/presentation/cubit/forge_cubit_test.dart`, `..._plan_test.dart`, `..._share_test.dart` | AC-4 ×1, AC-6 (partage des deux chemins) ×1 |
| `success_banner.dart` | Présentation | `test/features/forge/presentation/forge_page_test.dart` | AC-5 ×2 (deux PDF, un PDF) |
| `mobile_done_screen.dart` | Présentation | `test/features/forge/presentation/mobile/mobile_done_test.dart` | AC-6 ×2 |
| `formats.dart`, `mobile_formats.dart` | Présentation (pur) | `formats_test.dart`, `mobile_formats_test.dart` | AC-5/6/7 : `pdfSectionLabel`, `sharePdfsLabel`, `backNote` |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests unitaires | Code | Preuves |
|----|------------|---------------|-----------------|------|---------|
| AC-1 | — | Scission ×3 | `print_plan_documents_test.dart` | `print_plan.dart`, `pdf_document.dart` | suite |
| AC-2 | — | Nommage ×2 | `forge_orchestrator_test.dart` | `forge_orchestrator.dart` | suite + PDF réels |
| AC-3 | — | Progression | `forge_orchestrator_test.dart` | `forge_orchestrator.dart` | suite |
| AC-4 | — | — | orchestrateur + Cubit | `forge_event.dart`, `pdf_result.dart`, `forge_state.dart`, `forge_cubit.dart` | suite |
| AC-5 | Bannière C4 | Bannière ×2 | `forge_page_test.dart` | `success_banner.dart` | suite |
| AC-6 | Mobile cartes / sections / pied | Mobile ×1 | `mobile_done_test.dart`, `forge_cubit_share_test.dart` | `mobile_done_screen.dart`, `sharer.dart` | suite |
| AC-7 | Note « Aucune » | — | `formats_test.dart` | `formats.dart` | suite |
| AC-8 | — | — | toute la suite | — | sorties collées |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-09-12 | FT-015 : « un seul PDF, deux sections annoncées dans le détail (`recto-verso p. 1–4`) » | Deux fichiers quand le plan porte les deux sections ; le détail par fichier redevient « recto-verso » ou rien | `pdf_result`, `forge_event`, orchestrateur, `ForgeOutcome`, bannière, Terminé mobile |
| 2026-09-12 | FT-012 : « Ouvrir le PDF » comme primaire de la bannière | Conservé à un fichier ; à deux fichiers, « Ouvrir » par ligne et primaire « Révéler dans le Finder » | `success_banner.dart`, `forge_keys.dart` |
| 2026-09-12 | EN-001 : `Sharer.shareFile(String)` | `Sharer.shareFiles(List<String>)` | port, `SharePlusSharer`, Cubit, tests de partage |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| Le détail par fichier ne rappelle pas la contrepartie (« à imprimer en recto-verso ») autrement que par le nom du fichier et le suffixe « · recto-verso » | `pdfOutcomeDetail` + nom de fichier explicite | Copy dédiée si un retour utilisateur la réclame | |
| Pas de sélecteur « quel fichier ouvrir » dans le résumé de run (`settingsSummary`) | Terminé montre les deux | — | |
| Un `<base>.pdf` écrit par un **run précédent** reste sur le disque quand le run suivant écrit deux fichiers suffixés (et inversement) : l'orchestrateur n'efface aucun fichier qu'il n'écrit pas | Les noms sont explicites et Terminé montre les fichiers **de ce run** | Nettoyage du dossier de sortie si un retour le réclame (port de suppression, confirmation) | |

## Validation finale / preuves

- [x] `dart format .`
- [x] `flutter analyze`
- [x] `flutter test`
- [x] Design canonique figé (répétition de blocs figés, tableau ci-dessus)
- [x] QA exécutée
- [x] PDF réels (deux fichiers, et un seul avec image de dos)

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-12 | **GO** | Aucun — 8/8 ACs, 518 tests verts (+20), analyze propre, build macOS vert, PDF réels scindés et rendus. Conséquences à connaître (voulues) : sans dos et avec des DFC, le dossier de sortie reçoit **deux** fichiers au lieu d'un, et la bannière Terminé passe au cas C4 (« Ouvrir » par ligne, dossier au primaire). | `3ea4018` |

### Preuves collées

```
$ dart format .
Formatted 219 files (1 changed) in 0.56 seconds.
$ flutter analyze
No issues found! (ran in 4.1s)
$ flutter test
00:09 +518: All tests passed!
$ flutter build macos --debug
✓ Built build/macos/Build/Products/Debug/proxyforge.app
```

PDF réels (`plans/pdf-writer/real_pdf.dart`, 27 exemplaires du cache dont
5 DFC, A3 1 mm, bord long) :

```
a3-duplex: 27 cartes, 3 pages dont 2 recto-verso, sides=fbf
  → a3-duplex-recto-verso.pdf : 18 cartes, 2 pages dont 2 recto-verso, 8.9 Mo
  → a3-duplex-recto.pdf       :  9 cartes, 1 page  dont 0 recto-verso, 2.7 Mo
a3-both  : idem, traits sur les deux faces
a3-dos   : 27 cartes, 4 pages dont 4 recto-verso, sides=fbfb
  → a3-dos.pdf                : 27 cartes, 4 pages dont 4 recto-verso, 11.6 Mo
```

Rendus (`qlmanage`) : le fichier recto-verso porte les 5 DFC en tête de sa
page 1 et leurs dos en miroir page 2 ; le fichier recto porte les 9 cartes
restantes sur son unique page, traits de coupe au recto (FT-015). Avec une
image de dos, **un seul** fichier, au nom historique.

## Hors scope

- Choisir le découpage à la main (plages de pages, un fichier par planche).
- Scinder le ZIP, ou nommer les images du ZIP par section.
- Vignettes desktop, aperçu du PDF avant écriture.
- Changer le regroupement lui-même (FT-015) ou l'imposition recto-verso (FT-040).

## Artefacts temporaires

Aucun : pas de `refs/<slug>/` (les deux maquettes citées sont permanentes),
pas de `plans/<slug>/`.
