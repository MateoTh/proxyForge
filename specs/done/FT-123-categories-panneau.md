---
id: FT-123
title: "Aperçu : panneau du bas en catégories (Cet exemplaire, Importer une image, Designs perso, Déjà appliqués, Impressions), repli pendant la session"
status: done
priority: high
assigned_to: "Matéo"
assigned_agent: "claude"
depends_on: [FT-122, FT-077, FT-080, FT-084, FT-098]
evolves: "FT-065 (impressions portées en tête, ×n), FT-077 (designs avant le séparateur), FT-084 (ordre des arrêts), FT-098 (hauteur du panneau), FT-122 (« Aux N » sur les impressions seules)"
created: 2026-12-14
updated: 2026-12-14
started: 2026-12-14
completed: 2026-12-14
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-123 : Le panneau du bas en catégories

> **Spec validée par Matéo le 2026-12-14**, avec ses cinq écarts à la
> maquette. Arbitrages du 2026-12-14 (hauteur, clic dans « Déjà
> appliqués », « Aux N » sur les designs, ordre des impressions) : voir
> « Décisions ».
>
> Deuxième des cinq specs du chantier « choix des arts », sur
> `ft/choix-des-arts` (exception « une seule spec active » accordée le
> 2026-12-14 pour le chantier ; FT-122 est clos). Pas de fusion dans `main`
> avant FT-126.

## Contexte

Demande n° 3 de Matéo (2026-12-12) : quand un exemplaire a reçu un art
différent, ouvrir un autre exemplaire montre **en tête** les arts déjà donnés
aux autres, pour ne pas avoir à défiler. La maquette
(`refs/choix-des-arts/`) range pour cela le panneau du bas en catégories.

FT-122 a livré l'éventail, le choix par exemplaire et « Appliquer aux N
exemplaires » ; la bande du panneau est restée celle de FT-065 / FT-098
(impressions portées en tête avec `×n`, séparateur, puis les autres).

Écart avec le script Python : aucun (pas d'Aperçu dans le script).

## Décisions de Matéo (à ne pas rouvrir)

Celles de FT-122 restent (éventail, un exemplaire = une tuile, clic =
exemplaire ouvert, vignettes **136 × 190**, repli **pendant la session**,
découpage). S'y ajoutent :

| Date | Décision |
|------|----------|
| 2026-12-14 | **Hauteur** : on garde 136 × 190 ; le panneau grandit (≈ 360 px en FT-123, ≈ 404 px avec la ligne de filtres de FT-124). |
| 2026-12-14 | **Clic dans « Déjà appliqués »** : donne **l'art exact** à l'exemplaire ouvert (impression **et** langue, ou le design). |
| 2026-12-14 | **« Aux N » sur les designs perso**, comme la maquette (FT-122 le limitait aux impressions). |
| 2026-12-14 | **Impressions** dans l'ordre du catalogue, « Sélectionnée » sur l'art de l'exemplaire ouvert, plus de `×n` ni de séparateur ; la vue grande carte suit le même ordre. |

## Objectif

1. Panneau desktop et web large d'une **carte** : bande en catégories, dans
   l'ordre « Cet exemplaire » (fixe), « Importer une image » (fixe),
   « Designs perso », « Déjà appliqués », « Impressions » (repliables) ; une
   catégorie vide n'apparaît pas.
2. « Déjà appliqués » : les arts des autres exemplaires, différents de celui
   de l'exemplaire ouvert, avec leur nombre ; un clic donne l'art exact.
3. Repli des trois catégories, retenu d'une carte à l'autre et d'un deck à
   l'autre, oublié au lancement suivant.
4. Chargement et indisponibilité **dans** la catégorie « Impressions » ;
   « Cet exemplaire » et « Déjà appliqués » restent.

## Hiérarchie des sources

| Rang | Source | Référence |
|------|--------|-----------|
| 1 | Spec active | ce fichier |
| 2 | Demande produit | carte « Refonte du choix des arts » du coffre, décisions ci-dessus |
| 3 | UX / maquette | `refs/choix-des-arts/proxyforge-refonte-arts.html` + `.md` ; prototype pour le comportement |
| 4 | Charte | `refs/maquette/forge-1-charte.dc.html` |
| 5 | Spec précédente | `specs/done/FT-122-exemplaires-eventail.md` |

## Référence design canonique

| Flux / écran | Référence retenue | Usage |
|--------------|-------------------|-------|
| Panneau, un exemplaire ouvert, catégories | B ; K « Panneau » | ordre, titres, copy |
| « Déjà appliqués » | E1 (deuxième exemplaire), E2 (trois arts 4 + 3 + 4) | contenu, comptes |
| Repli | R2 (deux catégories repliées qui se touchent), R3 (carte avec designs perso, trois catégories), R4 | bande de 36 px |
| Chargement | G1 (« Impressions · chargement… ») | |
| Indisponible | H5 (message dans « Impressions ») | copy |
| Un exemplaire | H1 (pas de « Déjà appliqués ») | |
| Design perso | H3 (dans « Designs perso », et dans « Déjà appliqués » depuis un autre exemplaire) | |
| Autre jeu | IB | accent du jeu |
| Ligne de filtres | **hors FT-123** (FT-124) | — |

## Contrat UI / copy / responsive

### Panneau

| Élément | Contrat |
|---------|---------|
| Hauteur | **360** (344 + 16 pour la ligne de titre des catégories), + 42 avec la note de langue (FT-098 L2), inchangée. Même hauteur à 800 × 600. |
| En-tête | Inchangé (FT-122) : nom, « ‹ Exemplaire k sur N › », Langue, « Appliquer aux N exemplaires », fermeture ; « Revenir à Scryfall » reste où il est (FT-077). |
| Ligne de filtres | Absente (FT-124). Le nombre d'impressions est dans le titre de « Impressions ». |
| Bande | Défilement horizontal, marges 28, **4** sous l'en-tête (au lieu de 16) ; 16 entre deux catégories ; 14 entre deux vignettes (comme aujourd'hui). Construite à la demande : seules les vignettes visibles sont construites, même avec des centaines d'impressions. |

### Catégories

| Catégorie | Contenu | Repliable | Absente quand |
|-----------|---------|-----------|---------------|
| Cet exemplaire | titre en gras (pas de chevron) ; la vignette de l'art de l'exemplaire ouvert, marquée « Sélectionnée » ; clic sans effet, loupe gardée | non | jamais |
| Importer une image | tuile « Importer une image » + « PNG ou JPEG, ou déposez-la ici » (FT-077), à droite de la vignette, sous le même titre | non | pas de « Mes designs » (comme aujourd'hui) |
| Designs perso | les designs de la carte (plus récent d'abord, FT-077) ; « Sélectionnée » sur celui de l'exemplaire ouvert ; « Aux N » au survol (sauf sur l'art que tous portent) | oui | la carte n'a aucun design |
| Déjà appliqués | les arts portés par les **autres** exemplaires, différents de celui de l'exemplaire ouvert, dans l'ordre des places ; titre + nombre d'arts + « aux autres exemplaires » ; sous la vignette : code et année, puis « 1 exemplaire » / « 4 exemplaires » (à la place de l'artiste), puis la langue si elle est explicite (« FR ») ; pas de « Aux N » | oui | carte à 1 exemplaire, ou tous les exemplaires portent l'art de l'ouvert |
| Impressions | toutes les impressions, **ordre du catalogue** ; « Sélectionnée » sur l'art de l'exemplaire ouvert ; « Aux N » au survol (FT-122) ; titre + nombre d'impressions | oui | jamais |

| État | Contrat |
|------|---------|
| Dépliée | En tête : chevron vers la gauche (16), titre en gras, nombre en mono `s1` `fg2`, précision éventuelle en `s1` `fg2` ; 8 au-dessus des vignettes. Le titre est un bouton « Replier Déjà appliqués ». |
| Repliée | Bande verticale de **36** de large, fond `sf2`, toute la hauteur de la bande moins 12 : chevron vers la droite en haut (16), titre à la verticale (lu de bas en haut), nombre. Bouton « Déplier Impressions ». Le chevron garde la même place que déplié. |
| Repliées voisines | Se touchent, séparées par un filet de 1. |
| Retenu | L'état replié vaut pour toutes les cartes et tous les decks **jusqu'à la fermeture de l'app** ; rien n'est enregistré. |
| Chargement | « Cet exemplaire » et « Déjà appliqués » s'affichent tout de suite (image et code tirés du deck ; année et cadre quand le catalogue arrive) ; « Impressions » montre son titre, « chargement… » et quatre squelettes. |
| Indisponible | Dans « Impressions » : « Impressions indisponibles » (gras), « Vérifiez la connexion. La carte garde son impression actuelle. », bouton « Réessayer ». |

### Comportement

| Action | Effet |
|--------|-------|
| Clic sur une vignette de « Déjà appliqués » | L'exemplaire ouvert reçoit **l'art exact** (impression et langue, ou design). Pas de message (comme un clic d'impression, FT-122). |
| Clic sur une impression ou un design | Inchangé (FT-122) : l'exemplaire ouvert seul. |
| « Aux N » sur un design perso | Le design passe aux N exemplaires ; contour 300 ms et message « Bolt alter appliquée aux 4 exemplaires de Lightning Bolt » + « Annuler » (FT-122). |
| Repli / dépli | Immédiat, sans animation. |
| Vue grande carte (loupe d'une impression) | ← → parcourent les impressions dans l'ordre de « Impressions » (catalogue). |
| Jeton | **Inchangé** jusqu'à FT-125 : bande actuelle, compteur, `×n`. |
| Mobile, web étroit | **Inchangés** jusqu'à FT-126. |

### Copy

| Élément | Texte |
|---------|-------|
| Titres | Cet exemplaire · Designs perso · Déjà appliqués · Impressions |
| Précision | aux autres exemplaires |
| Compte d'un art déjà appliqué | 1 exemplaire · 4 exemplaires |
| Chargement | chargement… |
| Indisponible | Impressions indisponibles · Vérifiez la connexion. La carte garde son impression actuelle. · Réessayer |
| Accessibilité | Replier <titre> · Déplier <titre> |

Copy interdite : « Impressions portées », « Arts utilisés », « ×4 » sur une
vignette de « Impressions » d'une carte.

## Invariants de cohérence

- Une catégorie vide n'apparaît pas ; « Cet exemplaire » et « Impressions »
  sont toujours là pour une carte.
- « Déjà appliqués » ne contient jamais l'art de l'exemplaire ouvert, et son
  total d'exemplaires = N − (exemplaires qui portent l'art de l'ouvert).
- Le repli ne change ni la decklist ni l'Aperçu.
- Aucune catégorie ne disparaît à cause du repli : repliée, elle garde sa
  bande et son nombre.

## Domaine et état

| Élément | Où | Contrat |
|---------|----|---------|
| « Déjà appliqués » | `CopySlots.others(i)` (FT-122, pur) | arts ≠ place i avec leur nombre, ordre des places : réutilisé tel quel |
| `ArtCategory` | `presentation/cubit/forge_state.dart` | `designs`, `applied`, `printings` |
| `ForgeState.collapsed` | état du Cubit (pas `PreviewState`) | `Set<ArtCategory>`, vide au lancement, jamais enregistré |
| `PreviewState.appliedArts` | dérivé | `[(CopyArt, qty)]` de l'exemplaire ouvert |
| Ordre des impressions | `PreviewState.openVariants` | catalogue (le tri de l'app), sans « courante d'abord » ni « portées » ni séparateur ; `zoomPrintings` idem pour une carte (FT-084). `PrintingStrip.order` reste tel quel pour un jeton (FT-125). |

Cubit :

- `toggleCategory(ArtCategory)` : ajoute / retire de `collapsed`.
- `applyArtToCopy(CopyArt)` : donne l'art exact à l'exemplaire ouvert
  (impression + langue explicite, ou design) ; une seule écriture de la
  decklist ; pas de message ; sans effet si l'exemplaire le porte déjà.
- `applyDesignToAll(Design)` : comme `applyVariantToAll` (FT-122) pour un
  design ; message `appliedToAll`.

## Critères d'acceptation

- [x] AC-1 Ordre : impressions dans l'ordre du catalogue, sans séparateur ni
      « courante d'abord » ; `stops` identique (vue grande carte).
- [x] AC-2 Déjà appliqués (état) : exemplaire 1 de `BLB×4 DSK×3 OTJ×4`
      ouvert → `[(DSK, 3), (OTJ, 4)]` ; avec un design perso porté par un
      exemplaire → le design y figure ; tous identiques ou N = 1 → vide.
- [x] AC-3 Art exact : depuis l'exemplaire 1 (BLB, anglais), cliquer
      « OTJ 272 · FR » → l'exemplaire 1 porte OTJ 272 en français, les autres
      ne bougent pas, la decklist garde le total ; un design → l'exemplaire
      porte le design ; l'art déjà porté → rien.
- [x] AC-4 « Aux N » sur un design : les N exemplaires portent le design ;
      message, contour, « Annuler » rétablit tout.
- [x] AC-5 Repli : `toggleCategory` ; l'état reste en changeant
      d'exemplaire, de carte et de deck (nouvelle decklist) ; vide au
      démarrage du Cubit.
- [x] AC-6 Bande : titres et ordre (Cet exemplaire, Importer, Designs
      perso, Déjà appliqués, Impressions) ; catégories vides absentes ;
      « Sélectionnée » dans « Cet exemplaire » et sur la vignette de
      « Impressions » ; pas de `×n` sur « Impressions ».
- [x] AC-7 « Déjà appliqués » (vue) : « 4 exemplaires », « 3 exemplaires »,
      la langue explicite ; pas de « Aux N » ; un clic appelle
      `applyArtToCopy` avec l'art exact.
- [x] AC-8 Repli (vue) : bande de 36, titre à la verticale, nombre ; deux
      repliées voisines se touchent (filet de 1) ; « Replier … » /
      « Déplier … » appellent `toggleCategory`.
- [x] AC-9 Chargement et indisponible : « Cet exemplaire » et « Déjà
      appliqués » visibles ; « chargement… » et squelettes, ou message +
      « Réessayer » dans « Impressions ».
- [x] AC-10 Hauteur : 360 (402 avec la note de langue) ; rien ne déborde à
      1280 × 720, 960 × 680 et 800 × 600 ; la grille garde sa marge du bas
      égale à la hauteur du panneau (FT-122).
- [x] AC-11 Construction à la demande : une carte à 400 impressions ne
      construit que les vignettes visibles (+ marge du défilement).
- [x] AC-12 Jetons, mobile et web étroit : inchangés (tests existants verts).
- [x] AC-13 Captures (QA) : cinq jeux × deux thèmes à 1280 × 720 (B, E2, R2,
      G1, H5), plus 800 × 600 et 960 × 680 en Magic sombre.
- [x] AC-14 Essai réel par Matéo : macOS et web.
- [x] AC-15 Pureté : `domain/` sans Flutter, `dart:io` ni `http`.

## Cible de convergence

```
domain/printing_strip.dart        order / stops : ordre du catalogue
presentation/cubit/forge_state    ArtCategory, ForgeState.collapsed,
                                  PreviewState.appliedArts, zoomPrintings
presentation/cubit/forge_cubit    toggleCategory, applyArtToCopy,
                                  applyDesignToAll
presentation/widgets/art_category  titre déplié, bande repliée (nouveau)
presentation/widgets/printings_panel  bande en catégories (cartes) ;
                                  ancienne bande gardée pour les jetons
presentation/widgets/design_tiles, printing_tile  « Aux N » sur un
                                  design ; compte « n exemplaires »
```

### Reliquats

- Ancienne bande (`×n`, séparateurs `printingsSeparator`,
  `designsSeparator`, `carriedLabels`, `PrintingStrip.order` « courante
  d'abord ») : gardée pour les **jetons** jusqu'à FT-125, plus utilisée pour
  une carte.
- Hauteur : `PrintingsPanel.height` = 360 pour une carte ;
  `PrintingsPanel.tokenHeight` = 344 pour un jeton et « Au dos de »
  (`BackPickerPanel`) jusqu'à FT-125.

### Réalisation (P5)

- Bande en slivers (`HorizontalStrip.slivers`, même défilement à la
  souris) : « Cet exemplaire », « Designs perso » et « Déjà appliqués » sont
  des blocs ; « Impressions » est un `SliverMainAxisGroup` (titre au-dessus
  des deux premières vignettes, les suivantes en `SliverList.builder`).
- `CopyArtTile` (`art_category.dart`) : vignette d'un art porté, tirée du
  groupe du deck ; `CategoryTitle`, `CollapsedCategory`,
  `PrintingsUnavailable`.
- `ApplyAllButton` rendu public (`printing_tile.dart`) et repris par
  `BandDesignTile` (devenu `StatefulWidget` pour le survol).
- `applyArtToCopy` déplace un exemplaire vers le groupe qui porte déjà
  l'art (`CardSplit.move`, `_writeGroups`) ; `applyDesignToAll` passe par
  `_applyToAll` (FT-122).

## Fichiers impactés (prévision)

| AC | Fichier | Action |
|----|---------|--------|
| 1 | `lib/features/forge/domain/printing_strip.dart` | ordre du catalogue |
| 2, 5 | `presentation/cubit/forge_state.dart` | `ArtCategory`, `collapsed`, `appliedArts`, `zoomPrintings` |
| 3, 4, 5 | `presentation/cubit/forge_cubit.dart` | méthodes ci-dessus |
| 6–11 | `presentation/widgets/printings_panel.dart`, `art_category.dart` (créer), `printing_tile.dart`, `design_tiles.dart`, `formats.dart` | bande, repli, copy |
| 6–8 | `presentation/forge_keys.dart` | `category(k)`, `categoryToggle(k)`, `appliedArt(i)` |
| 10 | `presentation/forge_page.dart` | hauteur via `PrintingsPanel.heightOf` (inchangé) |

## Précédents réutilisés

`HorizontalStrip` (bande paresseuse), `PrintingTile`, `BandDesignTile`,
`BandImportTile`, `SkeletonTile.printing` (FT-098) ; `CopySlots.others`,
`CopyArt`, `applyVariantToAll`, message `appliedToAll` (FT-122) ;
`PrintingStrip.shownLanguage` (FT-080).

## Scénarios BDD de cadrage

```gherkin
Scénario: les arts des autres exemplaires en tête
  Étant donné « 11 Plains » répartis en 4 × BLB 262, 3 × DSK 272, 4 × OTJ 272
  Quand j'ouvre l'exemplaire 1 (BLB 262)
  Alors « Déjà appliqués » montre DSK 272 « 3 exemplaires » et OTJ 272 « 4 exemplaires »
  Et « Impressions » suit l'ordre du catalogue, BLB 262 marquée « Sélectionnée »

Scénario: reprendre l'art exact d'un autre exemplaire
  Étant donné l'exemplaire 5 en OTJ 272 français
  Quand j'ouvre l'exemplaire 1 et clique OTJ 272 · FR dans « Déjà appliqués »
  Alors l'exemplaire 1 porte OTJ 272 en français et les autres ne bougent pas

Scénario: le repli suit d'une carte à l'autre
  Étant donné « Impressions » repliée sur Plains
  Quand j'ouvre Lightning Bolt
  Alors « Impressions » est repliée
  Et après un redémarrage de l'app, elle est dépliée
```

## Tests requis

| Fichier lib | Fichier de test | Cas |
|-------------|-----------------|-----|
| `printing_strip.dart` | `test/features/forge/domain/printing_strip_test.dart` (adapté) | AC-1 |
| état, Cubit | `test/features/forge/presentation/cubit/forge_cubit_categories_test.dart` | AC-2 à AC-5 |
| panneau | `test/features/forge/presentation/categories_view_test.dart` | AC-6 à AC-11 |
| jetons, mobile | tests existants | AC-12 |

## Matrice AC → tests → preuves

| AC | Tests | Preuves |
|----|-------|---------|
| 1 | `printing_strip_test`, `forge_cubit_zoom_test` | P6 |
| 2–5 | `forge_cubit_categories_test` | P6 |
| 6–11 | `categories_view_test` | P6 |
| 12 | suite existante | P6 |
| 13 | `tool/qa/ft123_categories_captures_test.dart` | `refs/choix-des-arts/qa/ft123/` |
| 14 | — | mot de Matéo |
| 15 | pureté | P6 |

## Écarts à la maquette (validés par Matéo le 2026-12-14)

1. **Vignettes 136 × 190** et panneau de **360** (maquette : 100 × 140,
   344) — décisions du 2026-12-14.
2. **Pas de ligne de filtres** avant FT-124 ; le nombre d'impressions est
   dans le titre de « Impressions » (la maquette le met aussi à droite des
   filtres).
3. « Revenir à Scryfall » (FT-077) reste dans l'en-tête quand l'exemplaire
   porte un design (la maquette ne le dessine pas).
4. Jetons inchangés jusqu'à FT-125 (la maquette H6 les montre déjà en
   catégories).
5. Pendant le chargement, « Cet exemplaire » et « Déjà appliqués » montrent
   image et code sans année ni cadre tant que le catalogue n'est pas là (la
   maquette G1 les montre complets).

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts annoncés |
|------|---------------------|-------------------|------------------|
| 2026-12-14 | FT-065 : impressions portées en tête de bande avec `×n`, séparateur | catégorie « Déjà appliqués », « Impressions » dans l'ordre du catalogue | `forge_page_test` (séparateur), `card_language_panel_test` (« ×6 FR »), `printing_strip_test` (« carried », « current first ») : adaptés et commentés « FT-123 » |
| 2026-12-14 | FT-084 : ← → de la vue grande carte, courante d'abord | ordre du catalogue | `forge_cubit_zoom_test` adapté |
| 2026-12-14 | FT-077 : designs, séparateur, puis Scryfall | catégorie « Designs perso » | `designs_widgets_test` (séparateur) adapté |
| 2026-12-14 | FT-098 A2 : panneau de 344, bande à 16 sous l'en-tête | 360, bande à 4 | tests de hauteur adaptés |
| 2026-12-14 | FT-122 : « Aux N » sur les impressions seules | aussi sur les designs perso | `copies_view_test` adapté |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| Jetons, mobile et web étroit sans catégories | tests existants verts | FT-125, FT-126 | |
| À 800 × 600, le panneau de 360 ne laisse que ~35 px de grille au-dessus de lui ; avec la ligne de filtres de FT-124 (+ 44), il couvrirait toute la grille | `copies_view_test` (FT-122 AC-13 adapté), captures 800 × 600 | à trancher dans FT-124 (par exemple une hauteur réduite sous 720 de haut, comme la maquette : 310 à 800 × 600) | |
| Une carte dont le catalogue est vide montre « Impressions 0 » sans message | capture H3 (jeu de données sans catalogue pour Lightning Bolt) | à reprendre avec l'état vide de FT-124 | |
| Le test « AC-7 Kill » échoue déjà sur `main` | constat avant FT-122 | hors chantier | |

## Validation finale / preuves

- [x] `dart format .` : `Formatted 652 files (0 changed)`
- [x] `flutter analyze` : `182 issues found`, 0 erreur, 0 avertissement
      (180 avant FT-123, +1 `art_category.dart`, +1
      `categories_view_test.dart` : import `material.dart` déprécié)
- [x] `flutter test` : `+2678 -1`, seul échec
      `process_upscale_runner_test.dart: AC-7 - Kill`, déjà rouge sur `main`
      ; dont `forge_cubit_categories_test` 12, `categories_view_test` 16
- [x] Design canonique figé (`refs/choix-des-arts/`)
- [x] QA exécutée : 52 captures `refs/choix-des-arts/qa/ft123/` (cinq jeux ×
      deux thèmes × B / E2 « Déjà appliqués », R2 deux repliées, G1
      chargement, H5 indisponibles, H3 designs perso, en 1280 × 720 ; B en
      800 × 600 et 960 × 680, Magic sombre) ; aucune exception de rendu.
- [x] AC-14 : essai réel par Matéo le 2026-12-14 (« ça fonctionne », puis « Oui, clos FT-123 ») ; app macOS en debug et web local lancés par l'agent sur `3029735` ; parcours déclarés, non observés. Lenteur ressentie sur 30 Forêts : mesurée, sans lien avec FT-123 (mêmes appels Scryfall, +40 ms de rendu dus à l'éventail de FT-122, app en mode debug) ; amélioration notée pour plus tard (affichage progressif des impressions, carte « À trier » du coffre)

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-12-14 | en attente de l'essai réel de Matéo (AC-14) | aucun côté code ; limite 800 × 600 notée pour FT-124 | `0d8edf8` (P5) |
| 2026-12-14 | **GO** de Matéo après l'essai réel (macOS debug, web local) | aucun ; limite 800 × 600 à trancher dans FT-124 | `3029735` |

## Hors scope

Filtres, recherche dans les listes, « Pleine illustration », état « aucune
impression ne correspond » (FT-124) ; jetons (FT-125) ; mobile et web étroit
(FT-126) ; animation du repli ; tri ; enregistrement du repli entre deux
lancements.

## Artefacts temporaires

- `refs/choix-des-arts/` : maquette canonique, reste jusqu'à la fin du
  chantier ; captures sous `refs/choix-des-arts/qa/ft123/`.
