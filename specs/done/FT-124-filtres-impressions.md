---
id: FT-124
title: "Aperçu : filtres des impressions (Pleine illustration, Extension, Artiste / Illustrateur), recherche dans les listes, état vide ; vignettes réduites sous 720 px de haut"
status: done
priority: high
assigned_to: "Matéo"
assigned_agent: "claude"
depends_on: [FT-123, FT-008, FT-112, FT-116, FT-118, FT-119]
evolves: "FT-123 (hauteur du panneau, catégorie « Impressions »), FT-084 (arrêts de la vue grande carte)"
created: 2026-12-14
updated: 2026-12-14
started: 2026-12-14
completed: 2026-12-14
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-124 : Filtrer les impressions

> **Spec validée par Matéo le 2026-12-14**, avec ses six écarts. Arbitrages du
> 2026-12-14 (petites fenêtres, « Pleine illustration » pour Magic et
> Lorcana) déjà pris : voir « Décisions ».
>
> Troisième des cinq specs du chantier « choix des arts », sur
> `ft/choix-des-arts` (exception « une seule spec active » accordée pour le
> chantier ; FT-122 et FT-123 sont clos). Pas de fusion dans `main` avant
> FT-126.

## Contexte

Demande n° 4 de Matéo (2026-12-12) : des filtres sur les arts, trop
nombreux à faire défiler — pleine illustration ou non, par extension,
peut-être par artiste. La maquette (`refs/choix-des-arts/`, écrans F1 à
F6, IF) les place dans une ligne sous l'en-tête du panneau.

FT-123 a rangé le panneau en catégories ; « Impressions » montre tout le
catalogue. FT-123 a laissé deux points à FT-124 : la hauteur à 800 × 600
(~35 px de grille visibles) et « Impressions 0 » sans message.

Écart avec le script Python : aucun (pas d'Aperçu dans le script).

## Décisions de Matéo (à ne pas rouvrir)

Celles de FT-122 et FT-123 restent. S'y ajoutent :

| Date | Décision |
|------|----------|
| 2026-12-14 | **Petites fenêtres** : sous **720 px de haut**, les vignettes du panneau passent en **100 × 140** (comme la maquette) ; à 720 et au-delà, 136 × 190. |
| 2026-12-14 | **Pleine illustration, Magic** : `full_art` de Scryfall **ou** sans bordure (`border_color: borderless`). |
| 2026-12-14 | **Pleine illustration, Lorcana** : les cartes « Enchantée » comptent. Pokémon, Yu-Gi-Oh! et Riftbound n'ont pas la donnée : le filtre ne s'affiche pas. |

## Objectif

1. Ligne de filtres (desktop, web large, cartes) : « Pleine illustration »,
   « Extension », « Artiste » (« Illustrateur » pour Pokémon), « Tout
   retirer », nombre de résultats.
2. Un filtre sans valeur utile ne s'affiche pas (par jeu, par carte).
3. Les filtres ne touchent que « Impressions » ; ils restent en changeant
   d'exemplaire de la même carte, repartent de zéro sur une autre carte.
4. État vide avec « Retirer les filtres ».
5. Petites fenêtres : vignettes 100 × 140 sous 720 px de haut.

## Hiérarchie des sources

| Rang | Source | Référence |
|------|--------|-----------|
| 1 | Spec active | ce fichier |
| 2 | Demande produit | carte « Refonte du choix des arts » du coffre, décisions ci-dessus |
| 3 | UX / maquette | `refs/choix-des-arts/proxyforge-refonte-arts.html` + `.md` ; prototype pour le comportement |
| 4 | Charte | `refs/maquette/forge-1-charte.dc.html` |
| 5 | Specs précédentes | `specs/done/FT-122-…`, `specs/done/FT-123-…` |

## Référence design canonique

| Flux / écran | Référence retenue | Usage |
|--------------|-------------------|-------|
| Filtres au repos | F1 ; K « Filtres » | ligne, copy |
| Liste des extensions ouverte | F2 (« Rechercher une extension », « DSK · Duskmourn », ordre de sortie) | liste |
| Liste des artistes ouverte | F3 (« Rechercher un artiste », ordre alphabétique) | liste |
| Trois filtres combinés | F5 (« Extension : DSK », « Dan Mumford », « Tout retirer », « 1 impression sur 12 ») | filtres actifs |
| Aucun résultat | F6 | état vide |
| Autre jeu | IF (Pokémon : « Extension : PAF », « Illustrateur », pas de « Pleine illustration ») | par jeu |
| 800 × 600 | `.md` : panneau de 310 avec vignettes 100 × 140 | petites fenêtres |
| Comportement | prototype (filtres gardés sur la même carte, remis à zéro sur une autre) | |

## Contrat UI / copy / responsive

### Ligne de filtres

| Élément | Contrat |
|---------|---------|
| Place | Sous l'en-tête, **44** de haut, marges 28 ; icône filtre (16, `fg2`) à gauche ; à droite le nombre de résultats. Le panneau d'une carte gagne 44 (voir « Hauteurs »). |
| Pleine illustration | Case à cocher (`role: checkbox`), carré de 14 ; cochée : pastille inversée avec ✓. Présente si au moins une impression de la carte est en pleine illustration. |
| Extension | Liste déroulante « Extension ▾ ». Présente si la carte a au moins **2** extensions **nommées** (Yu-Gi-Oh! : aucune). Active : « Extension : DSK » inversée + croix « Retirer ce filtre ». |
| Artiste | « Artiste ▾ » (« Illustrateur ▾ » pour Pokémon). Présente si au moins **2** artistes connus (Yu-Gi-Oh! : aucun). Active : le nom, inversé, + croix. |
| Tout retirer | Lien, présent dès qu'un filtre est actif. |
| Nombre | « 12 impressions » sans filtre ; « 6 impressions sur 12 », « 1 impression sur 12 », « 0 impression sur 12 » avec filtres. N = impressions de la carte (sans les designs). |
| Moins de 2 impressions | Ni case ni liste ; le nombre reste. |
| Un filtre à la fois par liste | Choisir une valeur remplace la précédente (prototype). Les trois se combinent (ET). |

### Listes

| Élément | Contrat |
|---------|---------|
| Ouverture | Sous le bouton, 280 de large, fond `sf`, bordure `fg1`, ombre ; une seule liste ouverte à la fois ; clic ailleurs ou Échap la ferme (Échap ne ferme alors **pas** le panneau). |
| Recherche | Au-dessus de la liste quand elle a **plus de 10** valeurs : champ de 36 de haut, icône loupe, indication « Rechercher une extension » / « Rechercher un artiste » / « Rechercher un illustrateur » ; filtre sur le code ou le nom, sans tenir compte de la casse. |
| Valeurs | Extensions « DSK · Duskmourn », **par ordre de sortie** (récentes d'abord) ; artistes par ordre alphabétique. Hauteur max. 250, défilement. La valeur active est marquée. |
| Choix | Un clic applique la valeur et ferme la liste. |

### Catégorie « Impressions »

| Élément | Contrat |
|---------|---------|
| Contenu | Les impressions qui passent les filtres, ordre du catalogue (FT-123) ; nombre du titre = résultats. |
| Aucun résultat | Dans la catégorie : « Aucune impression ne correspond » (gras), « Aucune impression de Plains ne réunit ces 2 filtres. » (1 filtre : « Aucune impression de Plains ne correspond à ce filtre. »), bouton secondaire « Retirer les filtres ». |
| Catalogue vide | Sans filtre et sans impression : la catégorie n'apparaît pas (dette de FT-123). |
| Autres catégories | « Cet exemplaire », « Designs perso », « Déjà appliqués » ne sont **jamais** filtrées. |
| Vue grande carte | ← → parcourent les impressions **affichées** (filtrées). |

### Hauteurs

| Fenêtre | Vignettes du panneau | Panneau d'une carte |
|---------|----------------------|---------------------|
| hauteur ≥ 720 | 136 × 190 | **404** (360 + 44) |
| hauteur < 720 | **100 × 140** (impressions, arts portés, designs, « Importer une image », squelettes) | **354** (404 − 50) |

+ 42 avec la note de langue (FT-098). Jeton et « Au dos de » : 344,
inchangés (FT-125).

### Étiquette « Pleine illustration »

Une impression Magic `full_art` sans autre étiquette de cadre affiche
« Pleine illustration » sous sa vignette (maquette), comme « Sans bordure »
ou « Cadre inversé » aujourd'hui.

### Copy

| Élément | Texte |
|---------|-------|
| Filtres | Pleine illustration · Extension · Artiste · Illustrateur (Pokémon) · Extension : DSK · Tout retirer |
| Recherche | Rechercher une extension · Rechercher un artiste · Rechercher un illustrateur |
| Nombre | 12 impressions · 6 impressions sur 12 · 1 impression sur 12 · 0 impression sur 12 |
| Vide | Aucune impression ne correspond · Aucune impression de Plains ne réunit ces 2 filtres. · Aucune impression de Plains ne correspond à ce filtre. · Retirer les filtres |
| Accessibilité | Retirer ce filtre |

Copy interdite : « Full art », « Set », « Illustrator ».

## Invariants de cohérence

- Les filtres ne changent ni la decklist ni l'art d'un exemplaire.
- Un filtre affiché a au moins deux valeurs possibles (ou, pour « Pleine
  illustration », au moins une impression concernée).
- Le nombre « n sur N » compte les impressions de « Impressions ».
- Ouvrir un autre exemplaire de la même carte garde les filtres ; fermer le
  panneau ou ouvrir une autre carte les retire.

## Domaine et état

| Élément | Où | Contrat |
|---------|----|---------|
| `Printing.fullArt` | `domain/models/printing.dart` | `bool`, faux par défaut ; Scryfall : `full_art` |
| `ArtFilters` | `domain/art_filters.dart` (pur) | `fullArt` (bool), `set` (code ou null), `artist` (nom ou null) ; `active` (nombre de filtres actifs) |
| `ArtFilterOptions.of(variants)` | idem | `fullArt` proposé ; extensions (code, nom, date) uniques par date décroissante, nommées seulement ; artistes uniques triés ; vides sous 2 valeurs |
| `isFullArt(Printing)` | idem | `fullArt` **ou** `borderColor == 'borderless'` **ou** effet de cadre `enchanted` |
| `ArtFilters.apply(variants)` | idem | ET des trois, sur l'impression principale de chaque variante |
| `PreviewState.filters` | état | `ArtFilters`, remis à zéro par `openCard` / `openCopy` d'une autre carte et `closeCard` |
| `PreviewState.shownPrintings` | dérivé | `apply(openVariants)` pour une carte ; `zoomPrintings` en découle |

Cubit : `setFullArtFilter(bool)`, `setSetFilter(String?)`,
`setArtistFilter(String?)`, `clearFilters()`.

## Critères d'acceptation

- [x] AC-1 Domaine : `isFullArt` (full_art, sans bordure, Enchantée) ;
      `ArtFilterOptions` (extensions nommées par date décroissante, artistes
      triés, listes vides sous 2 valeurs, Yu-Gi-Oh! sans extension ni
      artiste) ; `apply` (ET des trois).
- [x] AC-2 Données : Scryfall `full_art: true` → `Printing.fullArt` ; les
      autres sources laissent `false`.
- [x] AC-3 État : les trois filtres se posent et se retirent ; gardés en
      changeant d'exemplaire de la même carte ; retirés en ouvrant une autre
      carte et en fermant le panneau ; `shownPrintings` et `zoomPrintings`
      suivent.
- [x] AC-4 Ligne : case et listes présentes ou absentes selon les données ;
      « Illustrateur » pour Pokémon ; rien de tout cela sous 2 impressions ;
      nombre « 12 impressions » / « 6 impressions sur 12 ».
- [x] AC-5 Filtres actifs : « Extension : DSK » inversée avec croix ;
      croix → `setSetFilter(null)` ; « Tout retirer » → `clearFilters`.
- [x] AC-6 Listes : ouverture, ordre, valeur active marquée, recherche
      au-delà de 10 valeurs, clic → filtre posé et liste fermée ; Échap
      ferme la liste sans fermer le panneau.
- [x] AC-7 Catégories : « Cet exemplaire », « Designs perso » et « Déjà
      appliqués » inchangés par les filtres ; titre de « Impressions » =
      résultats.
- [x] AC-8 État vide : message (1 filtre / n filtres) et « Retirer les
      filtres » → `clearFilters` ; catalogue vide sans filtre : catégorie
      absente.
- [x] AC-9 Hauteurs : 404 à 1280 × 720 et 960 × 720 ; 354 avec vignettes
      100 × 140 à 960 × 680 et 800 × 600 ; +42 avec la note ; jeton 344 ;
      rien ne déborde.
- [x] AC-10 Étiquette : une impression `full_art` sans autre cadre affiche
      « Pleine illustration ».
- [x] AC-11 Jetons, mobile et web étroit : inchangés (tests existants).
- [x] AC-12 Captures (QA) : cinq jeux × deux thèmes à 1280 × 720 (F1, F2,
      F5, F6, et la ligne propre à chaque jeu), plus 960 × 680 et 800 × 600
      (Magic sombre).
- [x] AC-13 Essai réel par Matéo : macOS et web.
- [x] AC-14 Pureté : `domain/` sans Flutter, `dart:io` ni `http`.

## Cible de convergence

```
domain/models/printing.dart       fullArt
domain/art_filters.dart           ArtFilters, ArtFilterOptions, isFullArt (nouveau, pur)
data/magic/scryfall_printing.dart full_art → fullArt
presentation/cubit/forge_state    PreviewState.filters, shownPrintings ;
                                  zoomPrintings filtrés
presentation/cubit/forge_cubit    set…Filter, clearFilters ; remise à zéro
presentation/widgets/art_filters_bar  ligne, listes, recherche (nouveau)
presentation/widgets/printings_panel  ligne + état vide + hauteurs ;
                                  vignettes compactes sous 720
presentation/widgets/printing_tile, art_category, design_tiles, skeleton
                                  taille 100 × 140 en compact
presentation/formats.dart          copy ; « Pleine illustration »
```

### Reliquats

Aucun nouveau. Ceux de FT-123 (ancienne bande des jetons) restent jusqu'à
FT-125.

## Fichiers impactés (prévision)

| AC | Fichier | Action |
|----|---------|--------|
| 1, 14 | `lib/features/forge/domain/art_filters.dart` | créer |
| 2 | `domain/models/printing.dart`, `data/magic/scryfall_printing.dart` | `fullArt` |
| 3 | `presentation/cubit/forge_state.dart`, `forge_cubit.dart` | état, méthodes |
| 4–9 | `presentation/widgets/art_filters_bar.dart` (créer), `printings_panel.dart`, `art_category.dart`, `printing_tile.dart`, `design_tiles.dart`, `skeleton.dart`, `formats.dart`, `forge_keys.dart`, `forge_page.dart`, `preview_view.dart` | ligne, listes, hauteurs |
| 10 | `formats.dart` (`frameLabelOf`) | étiquette |

## Précédents réutilisés

`LanguageSelector` (menu déroulant du panneau, FT-080) pour la liste ;
`ForgeChip` (pastille inversée) ; `ForgeSecondaryButton` ; `HorizontalStrip`
en slivers (FT-123) ; `PrintingsUnavailable` (bloc de message, FT-123).

## Scénarios BDD de cadrage

```gherkin
Scénario: filtrer par extension puis par artiste
  Étant donné Plains ouverte, 12 impressions
  Quand je choisis « Extension : DSK » puis l'artiste « Dan Mumford »
  Alors « Impressions » montre DSK 272 seule et « 1 impression sur 12 »
  Et « Déjà appliqués » est inchangé

Scénario: les filtres suivent l'exemplaire, pas la carte
  Étant donné « Pleine illustration » cochée sur l'exemplaire 3 de Plains
  Quand je passe à l'exemplaire 4
  Alors la case est toujours cochée
  Quand j'ouvre Lightning Bolt
  Alors aucun filtre n'est actif

Scénario: aucune impression ne correspond
  Étant donné « Extension : OTJ » et « Dan Mumford »
  Alors « Aucune impression de Plains ne réunit ces 2 filtres. »
  Quand je clique « Retirer les filtres »
  Alors les 12 impressions reviennent

Scénario: Yu-Gi-Oh! sans filtre
  Étant donné une carte Yu-Gi-Oh! à trois artworks
  Alors la ligne ne montre que « 3 impressions »
```

## Tests requis

| Fichier lib | Fichier de test | Cas |
|-------------|-----------------|-----|
| `art_filters.dart` | `test/features/forge/domain/art_filters_test.dart` | AC-1 |
| `scryfall_printing.dart` | `test/features/forge/data/scryfall_printing_full_art_test.dart` | AC-2 |
| état, Cubit | `test/features/forge/presentation/cubit/forge_cubit_filters_test.dart` | AC-3 |
| ligne, listes, panneau | `test/features/forge/presentation/filters_view_test.dart` | AC-4 à AC-10 |
| jetons, mobile | tests existants | AC-11 |

## Matrice AC → tests → preuves

| AC | Tests | Preuves |
|----|-------|---------|
| 1, 14 | `art_filters_test`, pureté | P6 |
| 2 | `scryfall_printing_full_art_test` | P6 |
| 3 | `forge_cubit_filters_test` | P6 |
| 4–10 | `filters_view_test` | P6 |
| 11 | suite existante | P6 |
| 12 | `tool/qa/ft124_filtres_captures_test.dart` | `refs/choix-des-arts/qa/ft124/` |
| 13 | — | mot de Matéo |

## Écarts à la maquette (validés par Matéo le 2026-12-14)

1. **Vignettes 136 × 190** à partir de 720 px de haut, **100 × 140** en
   dessous (maquette : 100 × 140 partout) — décision du 2026-12-14 ; panneau
   de 404 / 354 (maquette : 344 / 310).
2. **Pleine illustration** = `full_art` ou sans bordure (Magic), Enchantée
   (Lorcana) — décisions du 2026-12-14 (la maquette ne définit pas la
   donnée).
3. Message d'état vide **au singulier** pour un seul filtre (« ne
   correspond à ce filtre ») : le prototype écrit « ces 1 filtres ».
4. **Échap** ferme d'abord une liste ouverte, puis le panneau (la maquette
   ne dit rien).
5. La vue grande carte parcourt les impressions **filtrées** (la maquette
   ne la branche pas).
6. Catalogue vide sans filtre : « Impressions » n'apparaît pas (règle « une
   catégorie vide n'apparaît pas »).

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts annoncés |
|------|---------------------|-------------------|------------------|
| 2026-12-14 | FT-123 : panneau d'une carte de 360 à toutes les tailles, « Impressions » toujours présente | 404 / 354 selon la hauteur de la fenêtre ; catégorie absente si le catalogue est vide | tests de hauteur de FT-123 (`categories_view_test` AC-10, `preview_view_test` FT-098 AC-5 / AC-7, `copies_view_test` FT-122 AC-13) adaptés et commentés « FT-124 » |
| 2026-12-14 | FT-084 : ← → sur toutes les impressions | sur les impressions affichées (filtrées) | tests de la vue grande carte gardés (sans filtre, inchangés) |
| 2026-12-14 | FT-099 : méta « 2 designs · 4 impressions » dans l'en-tête | une fois les impressions chargées, le nombre est dans la ligne de filtres (maquette F1) ; la méta reste pendant le chargement | `designs_tokens_view_test` FT-099 AC-1 lit le nombre de « Designs perso » ; commenté « FT-124 » |
| 2026-12-14 | Vignettes 136 × 190 à toutes les tailles | 100 × 140 sous 720 px de haut | tests aux fenêtres de test sous 720 (`designs_tokens_view_test` 800 × 600, `forge_page_test` FT-009 AC-3 à 960 × 718, `preview_view_test` à 960 × 680) adaptés et commentés « FT-124 » |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| Jetons, mobile et web étroit sans filtres | tests existants verts | FT-125, FT-126 | |
| Affichage progressif des impressions (idée de Matéo du 2026-12-14) | carte « À trier » du coffre | hors chantier | |
| Le test « AC-7 Kill » échoue déjà sur `main` | constat avant FT-122 | hors chantier | |
| FT-123 : ~35 px de grille à 800 × 600 | panneau 354 et vignettes 100 × 140 : ~45 px (capture `800x600-f1-repos-magic-dark`) | — | 2026-12-14 |
| FT-123 : « Impressions 0 » sans message | catégorie absente sans filtre, état vide avec filtres (AC-8) | — | 2026-12-14 |

## Validation finale / preuves

- [x] `dart format .` — `Formatted 660 files (0 changed)`
- [x] `flutter analyze` — `185 issues found`, toutes des infos (import
      `material.dart` déprécié, comme le reste du code), 0 erreur, 0
      avertissement
- [x] `flutter test` — `+2711 -1: Some tests failed` ; le seul échec est
      « AC-7 - Kill » (`process_upscale_runner_test`), déjà rouge sur `main`
- [x] Design canonique figé (`refs/choix-des-arts/`)
- [x] QA exécutée — 40 captures (`tool/qa/ft124_filtres_captures_test.dart`,
      `+40: All tests passed!`, aucune exception de rendu)

### Captures (`refs/choix-des-arts/qa/ft124/`)

| Écran | Jeux × thèmes | Constat |
|-------|---------------|---------|
| F1 au repos | 5 × 2 | Magic et Lorcana : case + Extension + Artiste ; Pokémon : Extension + « Illustrateur », sans case ; Riftbound : Extension + Artiste, sans case ; Yu-Gi-Oh! : icône et « 6 impressions » seuls |
| F2 liste des extensions | 4 × 2 (sans Yu-Gi-Oh!) | « PLST · The List » … « CMR · Commander Legends », récentes d'abord, sous le bouton |
| F3 artistes + recherche | Magic × 2 | 12 artistes : champ « Rechercher un artiste », ordre alphabétique |
| F5 filtres combinés | 4 × 2 | « Extension : CMM », « Douglas Shuler » inversés avec croix, case cochée (Magic, Lorcana), « Tout retirer », « 1 impression sur 6 » ; Déjà appliqués intact ; Lorcana : étiquette « Enchantée » |
| F6 aucun résultat | 4 × 2 | « Aucune impression de Nadier’s Nightblade ne réunit ces 2 filtres. », « Retirer les filtres », « 0 impression sur 6 », « Impressions 0 » |
| 960 × 680, 800 × 600 | Magic sombre (F1, F5) | panneau 354, vignettes 100 × 140, ~45 px de grille à 800 × 600 ; légendes ellipsées, rien ne déborde |

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-12-14 | En attente de l'essai réel (AC-13) | aucun | 6d44dd4 (code) |
| 2026-12-14 | **GO** — essai réel macOS et web par Matéo (« je valide ») ; écart 7 accepté | aucun | c8965b6 |

## Réalisation (P5)

- `domain/art_filters.dart` pur ; la date d'une extension est celle de sa
  plus ancienne impression ; artistes triés sans tenir compte de la casse.
- `BandTileSize` (InheritedWidget) porte la taille des vignettes de la
  bande ; mobile et jetons gardent 136 × 190 (aucun ancêtre, ou valeur
  explicite pour un jeton).
- `PrintingsPanel.heightOf(preview, screen)` prend la fenêtre (cinq
  appels mis à jour).
- Listes en `OverlayPortal`, ouvertes et fermées depuis un geste (jamais
  pendant un build) ; la liste prend le focus pour recevoir Échap avant la
  page ; `DefaultTextEditingShortcuts` garde ← → au champ de recherche.
- La rangée des filtres défile si la fenêtre est étroite ; le nombre reste
  à droite.
- Écart 7 (ajouté en réalisation, conforme à la maquette F1) : une fois les
  impressions chargées, la méta « n designs · n impressions » quitte
  l'en-tête (le nombre est dans la ligne de filtres, celui des designs dans
  « Designs perso »). **Validé par Matéo le 2026-12-14** avec l'essai.

## Hors scope

Filtres à plusieurs valeurs par liste, tri, recherche d'un art par mot-clé,
filtre par langue, enregistrement des filtres, jetons (FT-125), mobile et
web étroit (FT-126), affichage progressif des impressions.

## Artefacts temporaires

- `refs/choix-des-arts/` : maquette canonique, reste jusqu'à la fin du
  chantier ; captures sous `refs/choix-des-arts/qa/ft124/`.
