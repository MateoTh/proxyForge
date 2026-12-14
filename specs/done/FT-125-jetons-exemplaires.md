---
id: FT-125
title: "Aperçu : les jetons dans la logique des exemplaires — éventail en simple face, panneau en catégories avec filtres, « Appliquer aux N exemplaires » ; retrait du compteur « Appliquer à n sur N » des jetons"
status: done
priority: high
assigned_to: "Matéo"
assigned_agent: "claude"
depends_on: [FT-122, FT-123, FT-124, FT-113, FT-023]
evolves: "FT-113 (AC-9 compteur des jetons), FT-099 (tuiles de jetons), FT-123 / FT-124 (panneau)"
created: 2026-12-14
updated: 2026-12-14
started: 2026-12-14
completed: 2026-12-14
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-125 : Les jetons, exemplaire par exemplaire

> **Spec validée par Matéo le 2026-12-14**, avec ses quatre écarts. Arbitrages du
> 2026-12-14 (éventail en simple face seulement, un compteur et une case
> par éventail, « Au dos de » inchangé) déjà pris : voir « Décisions ».
>
> Quatrième des cinq specs du chantier « choix des arts », sur
> `ft/choix-des-arts` (FT-122 à FT-124 clos). Pas de fusion dans `main`
> avant FT-126.

## Contexte

La maquette dit « Jetons : même logique que les cartes » (cas limite H6 :
« Jeton en trois exemplaires »). Aujourd'hui (FT-113, FT-099) :

- en **Simple face**, chaque art d'un jeton est une tuile `×n` avec sa case
  « imprimer » et son compteur − n + ;
- en **Recto-verso**, chaque tuile est une **paire** (FT-023) : `n` cartes
  physiques, un jeton au recto, un autre au dos ;
- ouvrir un jeton montre l'ancienne bande (sans catégories ni filtres) et le
  compteur « Appliquer à n sur N » (FT-113 AC-9), que la refonte retire.

Écart avec le script Python : aucun (pas d'Aperçu dans le script).

## Décisions de Matéo (à ne pas rouvrir)

Celles de FT-122 à FT-124 restent. S'y ajoutent :

| Date | Décision |
|------|----------|
| 2026-12-14 | **Éventail en simple face seulement** : un éventail par jeton (tous les exemplaires de Treasure, quel que soit l'art), comme les cartes. En recto-verso, les paires restent des tuiles `×n` ; l'appariement se recalcule seul. Le panneau a partout « Exemplaire k sur N ». |
| 2026-12-14 | **Un compteur et une case par éventail** : « + » ajoute un exemplaire avec l'art du dernier ; « − » retire le dernier exemplaire ; la case coche ou décoche tous les exemplaires du jeton. |
| 2026-12-14 | **« Au dos de … » inchangé** : liste actuelle, hauteur 344, sans catégories ni filtres. |

## Objectif

1. Le panneau d'un jeton = celui d'une carte : « Exemplaire k sur N »,
   « Appliquer aux N exemplaires », catégories (Cet exemplaire, Importer une
   image, Designs perso, Déjà appliqués, Impressions), « Aux N » au
   survol, ligne de filtres, « Annuler » 6 s, hauteurs 404 / 354.
2. En simple face, un jeton en plusieurs exemplaires est un éventail
   (maquette H6), avec un seul compteur et une seule case.
3. En recto-verso, les tuiles de paires ne changent pas ; ouvrir une paire
   ouvre le jeton du recto sur son premier exemplaire portant cet art.
4. Le compteur « Appliquer à n sur N » disparaît pour les jetons.

## Hiérarchie des sources

| Rang | Source | Référence |
|------|--------|-----------|
| 1 | Spec active | ce fichier |
| 2 | Demande produit | carte « Refonte du choix des arts » du coffre, décisions ci-dessus |
| 3 | UX / maquette | `refs/choix-des-arts/` : H6, et B, E, F pour le panneau ; prototype pour le comportement |
| 4 | Specs précédentes | `specs/done/FT-122-…`, `FT-123-…`, `FT-124-…` ; FT-113, FT-099, FT-023 pour les jetons |

## Référence design canonique

| Flux / écran | Référence retenue | Usage |
|--------------|-------------------|-------|
| Jeton en trois exemplaires | H6 (sombre, clair) : éventail « TAFR 15 ×3 », légende « Treasure · 3 exemplaires · TAFR 15 », panneau « Exemplaire 2 sur 3 », « Appliquer aux 3 exemplaires », filtres, « Impressions 2 » | grille et panneau |
| Panneau | B, E2, F1–F6 (FT-122 à FT-124) | même contrat |
| Compteur, case | tuile de jeton FT-099 (J1) | sous l'éventail |

## Contrat UI / copy / responsive

### Section « Jetons », simple face

| Élément | Contrat |
|---------|---------|
| Éventail | Un par jeton (`groupId` = identité Scryfall, sinon la clé) dès 2 exemplaires : même éventail que les cartes (FT-122 : tranches cliquables, ouvert cerné, point « modifiée », badge double face, dépôt d'une image sur une tranche). 1 exemplaire : tuile simple. |
| Légende | Nom du jeton ; ligne de code « TAFR 15 » (art du premier exemplaire), ou « 3 exemplaires · TAFR 15 » comme une carte (FT-122). |
| Case | Une, en haut à gauche de l'éventail (place actuelle sur la tuile) ; cochée si au moins un exemplaire est coché ; un clic coche ou décoche tous les exemplaires du jeton. Décoché : éventail grisé, placé après les jetons cochés (règle actuelle). |
| Compteur | Un, sous l'éventail (− n +, zones de clic FT-029). « + » : un exemplaire de plus, avec l'art du dernier exemplaire. « − » : retire le dernier exemplaire ; désactivé à 1. Décoché : grisé, sans action (règle actuelle). |
| Ordre | Ordre actuel des jetons ; les exemplaires d'un éventail dans l'ordre des places (FT-122). |

### Section « Jetons », recto-verso

Inchangée : une tuile par paire `×n`, sa case, son compteur, « Au dos
de ». Après un changement d'art, l'appariement automatique et les dos
choisis se recalculent comme aujourd'hui (FT-023, FT-113).

### Panneau d'un jeton

Contrat de FT-122 à FT-124, sans différence :

| Élément | Contrat |
|---------|---------|
| En-tête | Nom, « ‹ Exemplaire k sur N › » (N = exemplaires du jeton, cochés ou non), Langue (FT-080, inchangé), « Appliquer aux N exemplaires », × ; pas de « Tout regrouper » ni de compteur. |
| Bande | Cet exemplaire + Importer une image, Designs perso, Déjà appliqués, Impressions ; repli, chargement, indisponibilité (FT-123). |
| Filtres | Ligne de FT-124 (valeurs tirées des impressions du jeton). |
| Clic | Une impression ou un design change l'exemplaire ouvert seul ; « Aux N » ou « Appliquer aux N exemplaires » les change tous, avec « Annuler » 6 s. |
| Clavier | ← → changent d'exemplaire ; Échap ferme (FT-122). |
| Hauteur | 404, 354 sous 720 px de haut ; + 42 avec la note de langue. |
| Ouverture depuis une paire (recto-verso) | Le jeton du recto, sur son premier exemplaire portant cet art. |

`BackPickerPanel` (« Au dos de … ») : inchangé, 344.

### Copy

Aucun texte nouveau : textes de FT-122 à FT-124 (« Exemplaire 2 sur 3 »,
« Appliquer aux 3 exemplaires », « Aux 3 », « Déjà appliqués »,
« 3 exemplaires · TAFR 15 », filtres). Disparaît pour les jetons :
« Appliquer à n sur N ».

## Invariants de cohérence

- Le nombre d'exemplaires d'un jeton ne change que par son compteur.
- Changer l'art d'un exemplaire ne change ni la case ni le total ; le
  nouvel art hérite de la case du jeton.
- La section `// Jetons` de la decklist a une ligne par art (comme
  aujourd'hui) ; deux exemplaires du même art n'en font qu'une.
- En recto-verso, les dos choisis (`tokenPins`) d'un art restent à cet art
  tant qu'il garde des exemplaires.

## Domaine et état

| Élément | Contrat |
|---------|---------|
| `PreviewState.groupOf(groupId)` | couvre aussi les jetons (leurs `PreviewCard`) ; `slotsOf`, `appliedArts`, `allCopiesSame`, `groupForArt`, `copyTotal` valent pour un jeton |
| `zoomPrintings` | jeton : impressions filtrées, comme une carte (fin de `PrintingStrip.stops` pour la bande) |
| Écriture | les déplacements d'exemplaires d'un jeton passent par la liste `tokens` (case, nature, créateurs gardés ; dos suivis) puis la section `// Jetons` |
| Cubit | `openCopy`, `stepCopy`, `selectVariant`, `selectDesign`, `applyArtToCopy`, `applyToAllCopies`, `applyVariantToAll`, `applyDesignToAll`, `revertToScryfall` valent pour un jeton ; nouveaux : `setTokenGroupEnabled(groupId, bool)`, `stepTokenGroup(groupId, int delta)` |

## Critères d'acceptation

- [x] AC-1 État : un jeton en 3 exemplaires a 3 places ; `appliedArts`,
      `allCopiesSame`, « Exemplaire k sur N » comme une carte ; 1
      exemplaire : pas de places.
- [x] AC-2 Choix : une impression ou un design donné à un exemplaire de
      jeton ne change que lui (le jeton se scinde en deux arts, case et
      créateurs gardés) ; « Appliquer aux N » et « Aux N » les changent
      tous ; « Annuler » rétablit ; la section `// Jetons` suit.
- [x] AC-3 Recto-verso : après un changement d'art, l'appariement se
      recalcule ; les dos choisis restent à l'art qui garde des
      exemplaires.
- [x] AC-4 Éventail (simple face) : un éventail par jeton dès 2
      exemplaires ; tranche → `openCopy` ; ouvert cerné ; 1 exemplaire :
      tuile simple ; recto-verso : tuiles de paires inchangées.
- [x] AC-5 Case : cochée si un exemplaire l'est ; un clic coche ou décoche
      tous ; décoché grisé et placé après.
- [x] AC-6 Compteur : « + » ajoute un exemplaire de l'art du dernier ;
      « − » retire le dernier, désactivé à 1.
- [x] AC-7 Panneau : catégories, filtres, « Exemplaire k sur N »,
      « Appliquer aux N exemplaires », pas de « Appliquer à n sur N » ;
      hauteur 404 / 354 ; ← → et Échap.
- [x] AC-8 Ouverture depuis une paire : jeton du recto, premier
      exemplaire de cet art.
- [x] AC-9 « Au dos de » : inchangé (344, liste actuelle).
- [x] AC-10 Vue grande carte depuis le panneau d'un jeton : impressions
      affichées (filtrées).
- [x] AC-11 Mobile et web étroit : inchangés (tests existants), jusqu'à
      FT-126.
- [x] AC-12 Captures (QA) : cinq jeux × deux thèmes à 1280 × 720 (H6 :
      éventail + panneau ouvert ; recto-verso avec paires) ; 800 × 600
      (Magic sombre).
- [x] AC-13 Essai réel par Matéo : macOS et web.

## Cible de convergence

```
presentation/cubit/forge_state    groupOf / slotsOf pour les jetons ;
                                  zoomPrintings filtrés pour un jeton
presentation/cubit/forge_cubit    écriture des exemplaires de jetons ;
                                  setTokenGroupEnabled, stepTokenGroup ;
                                  openCopy sur un jeton
presentation/widgets/token_section  éventail en simple face (CardFan),
                                  case et compteur par jeton
presentation/widgets/printings_panel  le jeton en mode catégories ;
                                  ancienne bande retirée
```

### Reliquats

| Reliquat | Sort |
|----------|------|
| Ancienne bande du panneau desktop (`_body` hors catégories, `_stripPadding`, `tokenHeight` pour un jeton) | retirés ; `tokenHeight` reste pour « Au dos de » |
| `setApplyCount`, `regroupOpen`, `applyCount` | gardés : la feuille mobile s'en sert jusqu'à FT-126 |
| `PrintingStrip.stops` pour les jetons | retiré si plus rien ne s'en sert |

## Fichiers impactés (prévision)

| AC | Fichier | Action |
|----|---------|--------|
| 1, 10 | `presentation/cubit/forge_state.dart` | groupes et places des jetons |
| 2, 3, 5, 6, 8 | `presentation/cubit/forge_cubit.dart` | écriture, case, compteur, ouverture |
| 4–6 | `presentation/widgets/token_section.dart` | éventail, case, compteur |
| 7, 9 | `presentation/widgets/printings_panel.dart`, `forge_page.dart` | panneau |

## Précédents réutilisés

`CardFan` (FT-122), `CopySlots` (FT-122), panneau en catégories (FT-123),
`ArtFiltersBar` (FT-124), `_replaceToken` (FT-113 AC-9 : scission d'un
jeton), `_Checkbox` et `_Stepper` de la tuile de jeton (FT-099, FT-029).

## Scénarios BDD de cadrage

```gherkin
Scénario: un exemplaire de Treasure change d'art
  Étant donné 3 Treasure (TAFR) 15 en simple face
  Quand j'ouvre l'exemplaire 2 et clique TXLN 7
  Alors l'éventail montre TAFR 15, TXLN 7, TAFR 15
  Et la section // Jetons dit 2 Treasure (TAFR) 15 et 1 Treasure (TXLN) 7

Scénario: appliquer aux trois
  Quand je clique « Appliquer aux 3 exemplaires »
  Alors les trois portent TXLN 7 et « Annuler » est proposé 6 s

Scénario: compteur de l'éventail
  Étant donné l'éventail TAFR 15, TXLN 7
  Quand je clique « + »
  Alors un troisième exemplaire TXLN 7 s'ajoute

Scénario: recto-verso
  Étant donné le mode Recto-verso avec Treasure au recto et Soldier au dos
  Alors la paire reste une tuile ×n
  Quand je l'ouvre
  Alors le panneau montre « Exemplaire 1 sur 3 » de Treasure
```

## Tests requis

| Fichier lib | Fichier de test | Cas |
|-------------|-----------------|-----|
| état, Cubit | `test/features/forge/presentation/cubit/forge_cubit_token_copies_test.dart` | AC-1 à AC-3, AC-5, AC-6, AC-8 |
| section, panneau | `test/features/forge/presentation/token_copies_view_test.dart` | AC-4 à AC-10 |
| mobile | tests existants | AC-11 |

## Matrice AC → tests → preuves

| AC | Tests | Preuves |
|----|-------|---------|
| 1–3, 5, 6, 8 | `forge_cubit_token_copies_test` | P6 |
| 4–10 | `token_copies_view_test` | P6 |
| 11 | suite existante | P6 |
| 12 | `tool/qa/ft125_jetons_captures_test.dart` | `refs/choix-des-arts/qa/ft125/` |
| 13 | — | mot de Matéo |

## Écarts à la maquette (validés par Matéo le 2026-12-14)

1. **Recto-verso sans éventail** : les paires restent des tuiles `×n`
   (décision du 2026-12-14) ; la maquette ne montre que la simple face.
2. **Case et compteur par éventail** (décision du 2026-12-14) ; la
   maquette H6 ne les montre pas.
3. **« Au dos de » inchangé** (décision du 2026-12-14).
4. Un éventail décoché reste **après** les jetons cochés (règle actuelle) ;
   la maquette ne montre pas de jeton décoché.

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts annoncés |
|------|---------------------|-------------------|------------------|
| 2026-12-14 | FT-113 AC-9 : compteur « Appliquer à n sur N » pour un jeton, scission par le compteur | choix par exemplaire, « Appliquer aux N exemplaires » | tests FT-113 AC-9 (compteur des jetons) réécrits ou retirés, commentés « FT-125 » |
| 2026-12-14 | FT-099 / FT-113 : en simple face, une tuile par art avec sa case et son compteur | un éventail par jeton, une case et un compteur | tests de la section Jetons en simple face (`designs_tokens_view_test`, `token_section` des FT-022 / FT-099) adaptés, commentés « FT-125 » |
| 2026-12-14 | FT-123 : panneau d'un jeton sans catégories (344) | catégories et filtres (404 / 354) | tests de hauteur des jetons adaptés |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| Mobile et web étroit : jetons et cartes sans la nouvelle logique | tests existants verts | FT-126 | |
| Affichage progressif des impressions | carte « À trier » du coffre | hors chantier | |
| Le test « AC-7 Kill » échoue déjà sur `main` | constat avant FT-122 | hors chantier | |

## Validation finale / preuves

- [x] `dart format .` — `Formatted 664 files (0 changed)`
- [x] `flutter analyze` — `188 issues found`, toutes des infos (import
      `material.dart` déprécié), 0 erreur, 0 avertissement
- [x] `flutter test` — `+2730 -1: Some tests failed` ; le seul échec est
      « AC-7 - Kill » (`process_upscale_runner_test`), déjà rouge sur `main`
- [x] Design canonique figé (`refs/choix-des-arts/`)
- [x] QA exécutée — 32 captures (`tool/qa/ft125_jetons_captures_test.dart`,
      `+32: All tests passed!`, aucune exception de rendu)

### Captures (`refs/choix-des-arts/qa/ft125/`)

| Écran | Jeux × thèmes | Constat |
|-------|---------------|---------|
| H6 éventail (simple face) | 5 × 2 | Treasure : éventail de 3 (×3, deux arts), case, « 2 × TAFR 15 · 1 × TCLB 2 », compteur 3 ; Soldier : tuile simple ; Food décoché : éventail grisé, après |
| H6 panneau ouvert | 5 × 2 | « Treasure ‹ Exemplaire 3 sur 3 › », « Appliquer aux 3 exemplaires », filtres Extension / Artiste (pas de case : aucune pleine illustration), Cet exemplaire TCLB 2, Déjà appliqués TAFR 15 · 2 exemplaires, Impressions 3 ; l'exemplaire ouvert cerné dans l'éventail |
| Recto-verso | 5 × 2 | tuiles de paires inchangées (« Treasure / Soldier », « Changer le dos »), Food décoché |
| 800 × 600, 960 × 680 | Magic sombre | panneau 354, vignettes 100 × 140, rien ne déborde |

Observation (comportement existant, inchangé) : en recto-verso, l'appariement
automatique (FT-023) peut mettre deux arts d'un même jeton dos à dos
(« Treasure / Treasure »), comme après une répartition FT-113 AC-9.

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-12-14 | En attente de l'essai réel (AC-13) | aucun | 0485b8e (code) |
| 2026-12-14 | **GO** — essai réel validé par Matéo (macOS et web), après le retour d'essai (grille en flux, légende en code seul) | aucun | 3eb5454 |

## Retour d'essai (Matéo, 2026-12-14)

Sur une vraie decklist, un éventail de 2 exemplaires occupait deux cases et
laissait un grand trou. Trois grilles capturées sur la même decklist
(cases, flux, éventail tenu dans une case) ; Matéo retient :

- **Grille en flux** (pivot de FT-122 AC-9, « k cases calé à gauche ») : un
  éventail prend sa largeur réelle (`tuile + 30 × (N − 1)`), la tuile
  suivante le suit à 12 px ; une rangée passe à la ligne quand la suivante
  ne tient plus. Les colonnes ne sont plus alignées d'une rangée à l'autre.
  Vaut pour les cartes et les jetons (desktop et web large).
- **Légende en code seul** pour un éventail d'un seul art : « OTJ 272 » au
  lieu de « 11 exemplaires · OTJ 272 » (le badge ×N dit le nombre). Arts
  mélangés : « 4 × BLB 262 · 3 × DSK 272 », coupé s'il ne tient pas.

Tests adaptés, commentés « FT-125 (retour d'essai) » : FT-122 AC-8 / AC-9
(`copies_view_test`), FT-009 AC-2, FT-022 AC-11. Suite : `+2730 -1` (AC-7
Kill) ; analyze 0 erreur, 0 avertissement ; captures refaites.

## Réalisation (P5)

- `groupOf` couvre les jetons ; `slotsOf`, `appliedArts`, `copyTotal`,
  `groupForArt` valent pour eux. `zoomPrintings` / `shownPrintings` filtrés
  pour un jeton.
- `_writeGroups` délègue à `_writeTokenGroups` pour un jeton : liste
  `tokens` réécrite à la place du jeton (case, nature, créateurs gardés ; un
  nouvel art les prend du jeton ouvert), dos choisis gardés ou suivis
  quand un art disparaît au profit d'un seul nouveau, section `// Jetons`
  réécrite.
- Un jeton ouvert **en entier** (mobile : `openCard`, compteur) garde
  `_replaceToken` jusqu'à FT-126 ; un exemplaire ouvert suit le chemin des
  cartes.
- Section Jetons en simple face : `Wrap` de cases (un éventail occupe les
  cases de sa largeur, comme dans la grille), `CardFan` sans légende, case
  et compteur posés par `_TokenFan`, légende sur toute la largeur.
- Panneau : la bande en catégories dès qu'une carte ou un jeton est ouvert ;
  l'ancienne bande et le compteur « Appliquer à n sur N » sont retirés du
  panneau desktop ; `PrintingStrip.order` / `stops` retirés (plus
  d'usage).

## Hors scope

Éventail en recto-verso, « Au dos de » en catégories, mobile et web étroit
(FT-126), nouveaux jetons, appariement manuel nouveau.

## Artefacts temporaires

- Captures sous `refs/choix-des-arts/qa/ft125/`.
