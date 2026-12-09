---
id: FT-101
title: "Recomposition Forge, lot 7a — mobile : accueil, decklist, en cours, terminé"
status: done
priority: high
assigned_to: "Matéo"
assigned_agent: "Claude"
depends_on: [FT-100]
evolves: "FT-044, FT-046, FT-049, FT-054, FT-070, FT-086"
created: 2026-12-09
updated: 2026-12-09
started: 2026-12-09
completed: 2026-12-09
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-101 — Recomposition Forge, lot 7a : flux mobile

## Contexte

Le lot 7 (mobile) est découpé en quatre specs (décision de Matéo) :

| Spec | Écrans |
|---|---|
| FT-101 | flux, MB1 à MB4 |
| FT-102 | artworks, MB5 à MB10 |
| FT-103 | jetons du deck et réglages, MB11 et MB12 |
| FT-104 | jetons thermiques, TH1 à TH5 |

Cette spec porte sur la page `forge-6-mobile.dc.html`, plans **MB1** (accueil
à deux entrées), **MB2** (decklist collée), **MB3** (en cours) et **MB4**
(terminé), sombre et clair, téléphone de 390 × 844.

## Décisions de Matéo (2026-12-09)

- Découpage : « **Quatre specs** ».
- Options du Repos (MB2) : « **Suivre la maquette** ».
  - Les trois lignes Sortie, Recto-verso et Jetons, avec leurs feuilles,
    laissent la place à des puces en lecture seule.
  - Un toucher sur les puces ouvre la page Réglages.
- Ligne Jetons (MB2) : « **Garder la ligne jusqu'à FT-103** ». C'est
  aujourd'hui le seul chemin vers l'écran des jetons sur mobile. Elle reste
  sous les puces, restylée, et FT-103 la retire quand les jetons passent
  dans la grille (MB11).

## Hiérarchie des sources

1. Décisions de Matéo ci-dessus et décisions livrées (règle 2) :
   - pas d'engrenage sur l'accueil (FT-073) ;
   - aide d'En cours « Gardez l'application ouverte… » (la forge ne
     continue pas en arrière-plan) ;
   - « Copier la decklist » toujours là (FT-097).
2. Maquette, plans MB1 à MB4.
3. Charte `refs/maquette/forge-1-charte.dc.html`, `ForgeColors`,
   `ForgeSize`.
4. Comportements livrés pour tout état non dessiné (règle 1) : erreur
   bloquante, aucune carte reconnue, deux PDF.

## Périmètre

- **Dedans :**
  - mobile : `MobileTopBar`, `MobileWelcomeScreen` et `MobileHomeEntry`
    (MB1) ;
  - `MobileHomeScreen` hors web (MB2) ;
  - `MobileRunningScreen` (MB3) et `MobileDoneScreen` (MB4) ;
  - l'en-tête de `MobileWarningsCard`.
- **Web étroit :** il hérite de la barre du haut, d'En cours et de
  Terminé, qui sont des widgets partagés. Il garde ses libellés
  « Télécharger » et toutes ses branches du Repos (accroche, exemple,
  vignettes, mention) jusqu'au lot 8.
- **Cubit :** rien ne change.
- **Dehors :**
  - « Imprimer » de MB4 (impression directe mobile, règle 3) ;
  - les écrans MB5 à MB12 et TH1 à TH5 (FT-102 à FT-104) ;
  - la carte d'erreur bloquante (règle 1, inchangée).

## Contrat UI / copy / responsive

Téléphone de 390 de large. Les cibles tactiles font au moins 44, les
boutons d'écran 48 en bas.

### Commun

| Élément | Rendu |
|---|---|
| Barre du haut | hauteur 56 ; titre `title` gras `fg1` ; boutons 44 × 44 (chevron, engrenage) en `fg1` ; filet bas `bd` dès qu'elle porte un titre (MB2, MB3, MB4) |
| Barre marque (MB1) | marque 24 + « proxyforge » `title` gras, marges 16, sans filet, sans engrenage (règle 2) |
| Titre seul (MB3, MB4) | nom du deck (`deck-test`, sans extension) après 16 de marge, sans chevron ni engrenage |
| Pied | fond `bg`, filet haut `bd`, marges 12 / 16 ; boutons de 48 pleine largeur, `spacing` 10, sans icône |

### MB1 — Accueil

| Élément | Rendu |
|---|---|
| Entrée | fond `sf`, filet `bd`, rayon 0, marges 18 / 14 / 18 / 16, `spacing` 14 : icône 22 `fg3` (sans pastille), titre `title` gras, sous-titre `body` `fg3`, chevron `fg3` |
| Imprimante | dans l'entrée « Jetons thermiques », sous le sous-titre (4 de marge) : mono `caption` `fg3` « GB03 · dernière utilisée » ; sans imprimante : « Aucune imprimante associée » |

### MB2 — Decklist collée

| Élément | Rendu |
|---|---|
| Barre | chevron, « Proxies d'un deck », engrenage |
| Champ | prend la hauteur libre (au moins 180), fond `sf`, filet 1 `fg1`, mono `body` interligne 1,7, marges 12 / 14 |
| Ligne compteur | « 23 cartes reconnues » `body` gras, puis à droite les liens « Coller » et « Effacer » (hauteur 44, `body` souligné) |
| Ligne non reconnue | icône alerte `wa` + « Ligne 20 non reconnue » (« N lignes non reconnues ») `body` |
| Puces | `ForgeChip` 26 de haut, marges 8 : « Massicot · A4 », « Recto-verso » (sans recto-verso : « Recto seul »), « Dos Classique » (avec recto-verso), « EN » ; la rangée entière (hauteur ≥ 44) ouvre les Réglages |
| Ligne Jetons | sous les puces (décision) : fond `sf`, filet `bd`, hauteur 52, icône carte `fg3`, « Jetons » `body`, valeur « Détection auto » `body` `fg3`, chevron ; ouvre l'écran Jetons (inchangé, FT-048) |
| Note | « Impression en 745 × 1040. L'upscale ×2 à ×4 se fait sur proxyforge Desktop. » `caption` `fg3` |
| Pied | « Changer les artworks » secondaire 48, « Forger » primaire 48 |

Sans decklist, la ligne compteur ne montre que les liens. Sans carte
reconnue, elle dit « Aucune carte reconnue » en `er`. L'erreur bloquante
garde sa carte (règle 1).

### MB3 — En cours

| Élément | Rendu |
|---|---|
| Héros | « 11 / 19 » `display` 96 + « images » `display` 32, sur la ligne de base, réduit si besoin, jamais coupé ; puis les cartes de la decklist avant le comptage des images (`runCounter`, FT-096) |
| Barre | 6 de haut, `pr` sur `sf2` |
| Étapes | les quatre étapes sans l'upscale, lignes de 38 sous un filet : numéro mono `caption` `fg3`, icône, titre (actif : gras `pr`), détail mono `caption` `fg3` (`runStepDetail`) |
| Vignettes | grille de 5 colonnes, `spacing` 8 : images téléchargées, l'image en cours avec un filet 2 `pr`, les suivantes en tirets (`runTiles`, FT-096) |
| Aide | « Gardez l'application ouverte jusqu'à la fin de la forge. » `caption` `fg3` (règle 2) |
| Pied | « Annuler » secondaire 48 ; plus de bandeau de progression |

### MB4 — Terminé

| Élément | Rendu |
|---|---|
| Statut | icône ok + « Terminé » `body` gras `ok` |
| Héros | « 3 planches » `display` 44 |
| Fichier | « deck-test.pdf » mono `caption` `fg1` + « · 22 cartes · 8 Mo » `fg3`, une ligne par PDF |
| Planches | rangée défilante de `DoneSheet` de 110 de petit côté, `spacing` 9, légende « p. 1 » ; un toucher partage le PDF (télécharge sur le web) |
| Avertissements | barre de 44 min, fond `sf`, filet gauche 3 `wa`, icône alerte, « Avertissements » gras, « (2) » mono `caption` `fg3`, chevron ; elle déplie le détail actuel |
| Decklist | « 1 artwork changé : la decklist a été mise à jour. » `body` `fg3` (seulement s'il y en a), bouton « Copier » secondaire 44 toujours là, puis confirmation « Decklist copiée » |
| Pied | « Partager le PDF » primaire 48, « Nouvelle decklist » secondaire 48 |

Deux PDF (FT-054) : une ligne de fichier par PDF, les planches à la suite,
et « Partager les PDF ».

### Copy figée

« proxyforge », « Proxies d'un deck », « Decklist → PDF à imprimer »,
« Jetons thermiques », « Mini imprimante Bluetooth », « · dernière
utilisée », « N cartes reconnues », « Coller », « Effacer », « Ligne N non
reconnue », « Recto-verso », « Recto seul », « Impression en 745 × 1040.
L'upscale ×2 à ×4 se fait sur proxyforge Desktop. », « Changer les
artworks », « Forger », « images », « cartes », « Annuler », « Terminé »,
« N planches », « p. N », « Avertissements », « Copier », « Partager le
PDF », « Nouvelle decklist ».

### Copy interdite (mobile)

- « DECKLIST » ;
- « Sortie » comme ligne du Repos, et la ligne « Recto-verso » ;
- « Visualiser les cartes » ;
- « APERÇU » ;
- « Recto 1 » ;
- « Copier la decklist actualisée » ;
- « 745×1040 — l'upscale… ».

## Invariants de cohérence

- La forge, l'Aperçu, le partage et la copie gardent leurs actions et leurs
  clés : `forgeButton`, `previewCardsButton`, `pasteButton`,
  `sharePdfButton`, `copyDecklistButton`, `newDecklistButton`,
  `settingsButton`, `homeBack`, `deckEntry`, `tokensEntry`,
  `printerStatus`, `rowTokens`.
- L'orange (`pr`) ne sert qu'à Forger, à la barre de progression, à l'étape
  active et à l'image en cours.
- `ink` et `paper` ne sont posés que sur les planches.
- Le web étroit garde ses libellés et ses actions de téléchargement.

## Critères d'acceptation

- [x] AC-1 Barre du haut : 56, titre `title` gras, boutons 44, filet sous
      les barres à titre ; MB3 et MB4 : nom du deck sans engrenage.
- [x] AC-2 MB1 : entrées sans pastille, titre `title`, imprimante dans
      l'entrée (ou « Aucune imprimante associée »), toucher → section.
- [x] AC-3 MB2 :
      - champ à filet `fg1` ;
      - ligne compteur, et « Effacer » vide la decklist ;
      - ligne non reconnue ;
      - puces « Massicot · A4 », « Recto-verso », « Dos Classique »,
        « EN », dont le toucher ouvre les Réglages ;
      - ligne Jetons gardée, qui ouvre l'écran Jetons ;
      - note upscale ;
      - pied « Changer les artworks » / « Forger » ;
      - copy interdite absente.
- [x] AC-4 MB3 :
      - héros « 11 / 19 images » ;
      - barre ;
      - quatre étapes numérotées avec détail ;
      - grille de vignettes ;
      - aide gardée ;
      - « Annuler » 48, qui annule ;
      - plus de bandeau.
- [x] AC-5 MB4 :
      - statut, héros « 3 planches », ligne de fichier ;
      - planches 110 qui partagent ;
      - barre d'avertissements qui déplie ;
      - « Copier » toujours là, phrase seulement si un artwork a changé ;
      - pied « Partager le PDF » / « Nouvelle decklist ».
- [x] AC-6 Non-régressions :
      - erreur bloquante, aucune carte reconnue, deux PDF ;
      - web étroit (Repos web, Télécharger) ;
      - retour système (FT-070).
- [x] AC-7 Garde-fous et captures :
      - fichiers recomposés dans `_recomposed` ;
      - captures MB1 à MB4, sombre et clair, dans
        `refs/maquette/qa/ft101/`.
- [x] AC-8 Qualité :
      - format sans changement ;
      - analyse au niveau de base ;
      - suite verte (hors dette « Kill ») ;
      - builds macOS debug et web.

## Cible de convergence

Les captures de `tool/qa/mobile_flux_captures_test.dart` sont comparées aux
plans MB1 à MB4 : même structure, mêmes textes, mêmes tailles.

Écarts tolérés :
- la barre d'état et la barre d'accueil (simulées par des marges) ;
- les images des fixtures ;
- les données non dessinées ;
- l'aide d'En cours (règle 2) ;
- l'absence d'« Imprimer ».

## Arbitrages de l'agent (validés par Matéo le 2026-12-09, « Oui, lot 7b »)

1. **Engrenage de MB1** : absent, comme livré (FT-073, règle 2). La
   maquette le dessine.
2. **MB3 et MB4 sans engrenage** : comme la maquette. Les Réglages restent
   joignables depuis le Repos.
3. **« Imprimer »** (MB4) : hors lot (règle 3). « Partager le PDF » reste
   le bouton primaire, et « Nouvelle decklist » passe dessous.
4. **Planches de MB4** : dessinées depuis le plan, comme sur desktop
   (`DoneSheet`), au lieu des rendus de pages PDF.
5. **Puce de dos** : le nom du dos de l'app (« Dos Classique »), pas
   « Dos officiel ». Sans recto-verso : « Recto seul ».
6. **Phrase de la decklist** : celle du desktop (« … la decklist a été mise
   à jour. »), pas la version courte de MB4.
7. **Rendu de pages mobile** : il n'est plus utilisé par Terminé. Je propose
   de le retirer (port, deux implémentations, vignette, tests) dans une spec
   de nettoyage, plutôt que dans ce lot.

## Preuve du rouge (P3, 2026-12-09)

`test/features/forge/presentation/mobile/mobile_flux_test.dart` (1 test de
copy, 6 d'écran) ne compile pas : `dart analyze` signale neuf symboles
absents (`mobileUnrecognizedLabel`, `mobileSettingsChips`,
`mobileUpscaleNote`, `clearDecklistLabel`, `copyShortLabel`,
`mobileDeckTitle`, `MobileKeys.settingsChips`, `MobileKeys.clearButton`,
`MobileKeys.runGrid`). Le garde-fou `forge_scale_guard_test.dart`, étendu
aux cinq fichiers du flux mobile, échoue (« 17 hors échelle »).

## Journal de pivot

| Date | Écart | Raison |
|---|---|---|
| 2026-12-09 | Pied : les boutons gardent leur icône (« Changer les artworks », « Forger », « Partager le PDF ») | La spec disait « sans icône » à tort : MB2 et MB4 les dessinent. |
| 2026-12-09 | « images » de MB3 en `screen` (44) au lieu de 32 | 32 est hors de l'échelle de la charte (garde-fou FT-092) ; le groupe rétrécit pour tenir. |
| 2026-12-09 | Ligne Jetons : `MobileNavRow` tel quel (15 / 14), pas `body` | Widget partagé avec les Réglages mobiles, recomposés en FT-103. |
| 2026-12-09 | Barre sans Accueil (web étroit, tests) : la marque, pas le titre | Le web garde son en-tête jusqu'au lot 8 ; dans l'app, le Repos a toujours un Accueil. |
| 2026-12-09 | `RunStepRow` (desktop) rendu public, rang réglable ; le détail se coupe au lieu de déborder | Un détail long (« 64 cartes uniques, lot 1/1 ») débordait sur un téléphone ; titre et détail se partagent la ligne, sur desktop aussi. |
| 2026-12-09 | `DoneSheet` prend un petit côté réglable (110 sur mobile) | Réutiliser les planches du desktop (arbitrage 4). |
| 2026-12-09 | Le rendu de pages (`PageRenderer`, `PageThumbnail`, `ImagePageRenderer`, `WebPageRenderer`) n'est plus utilisé par Terminé, mais il reste en place | À trancher par Matéo : on le retire ou on le garde (arbitrage 7). |
| 2026-12-09 | `MobileShellPage` passe ses vignettes à la page decklist | Elles n'étaient pas transmises (sans effet dans l'app, défaut identique), ce qui bloquait le banc de captures. |
| 2026-12-09 | Avertissements : filet gauche `wa` de 3, plus de cadre | MB4. |
| 2026-12-09 | Champ de MB2 : il prend la place libre et ne compte que pour 180 dans la hauteur du contenu | Sinon le texte collé allongeait la page et repoussait les puces sous le pied. |
| 2026-12-09 | Retrait de `ProgressBand`, `RunSummaryCard`, `MobileStepList`, `bandDetail`, `runSummaryDetail` et des clés `band`, `bandBar`, `stepRow`, `stepBar`, avec leurs tests ; les deux fichiers sortent de la liste A de `forge_tokens_guard_test` | Plus utilisés depuis MB3 (compteur, étapes et vignettes du desktop). |
| 2026-12-09 | Analyse : niveau de base inchangé, 145 | Les fichiers retirés compensent les deux nouveaux imports de `material.dart`. |

## Validation finale / preuves (QA, 2026-12-09)

- `mobile_flux_test.dart` : 7 tests verts (AC-1 à AC-5).
- Suite : 1729 verts, 1 échec, la dette connue « AC-7 - Kill »
  (`process_upscale_runner_test.dart`).
- Format sans changement ; analyse au niveau de base, 145, tout en
  `deprecated_member_use`.
- Garde-fous : échelle (cinq fichiers du flux ajoutés) et jetons, verts.
- Builds : macOS debug et web, OK. L'avertissement « moteur d'upscale
  absent » est connu : ce worktree n'a pas de moteur.
- Captures : `tool/qa/ft101_mobile_flux_captures_test.dart`, 8 captures
  dans `refs/maquette/qa/ft101/` (MB1 à MB4, sombre et clair, 390 × 844
  à ×2).
- Comparaison avec la maquette : même structure et mêmes textes. Écarts :
  - pas d'engrenage sur MB1 (arbitrage 1) ;
  - pas d'« Imprimer » sur MB4 (arbitrage 3) ;
  - « Gardez l'application ouverte… » au lieu de « Vous pouvez quitter… »
    (règle 2) ;
  - puces sur deux lignes : la police mono de l'app est moins condensée que
    celle de la maquette ;
  - « images » en 44 au lieu de 32 (journal).
- Restent à vérifier : sur un vrai téléphone (iOS, Android), et la fenêtre
  macOS réelle.
