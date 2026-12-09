---
id: FT-102
title: "Recomposition Forge, lot 7b — mobile : Aperçu des cartes et feuilles"
status: done
priority: high
assigned_to: "Matéo"
assigned_agent: "Claude"
depends_on: [FT-101]
evolves: "FT-045, FT-049, FT-065, FT-077, FT-079, FT-080"
created: 2026-12-09
updated: 2026-12-09
started: 2026-12-09
completed: 2026-12-09
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-102 — Recomposition Forge, lot 7b : Aperçu mobile

## Contexte

C'est le deuxième des quatre lots mobiles (FT-101 à FT-104).

Il porte sur la page `forge-6-mobile.dc.html`, plans :
- **MB5** : grille ;
- **MB6** : feuille des impressions ;
- **MB8** : répartition ;
- **MB9** : langue et basse définition ;
- **MB10** : feuille « Importer une image ».

Les plans sont en sombre et en clair, sur un téléphone de 390 × 844.

## Décisions de Matéo (2026-12-09)

- **MB7 (carte en plein écran)** : « **Spec à part, FT-085** ». C'est une
  fonction nouvelle sur mobile (règle 3). Ce lot ne pose ni loupe ni plein
  écran.
- **Choix d'une impression (MB6)** : « **Toucher = choisir** ». Le bouton
  « Conserver / Utiliser CODE » disparaît. Toucher une impression la choisit,
  comme aujourd'hui (`selectVariant`), et la feuille reste ouverte. On la
  ferme avec ×, le voile ou en la glissant vers le bas.
- **Import (MB10)** : « **Tuile gardée, ouvre MB10** ». La bande garde sa
  tuile « Importer » en tête, et cette tuile ouvre la feuille « Importer une
  image » recomposée.

## Hiérarchie des sources

1. Décisions de Matéo ci-dessus et décisions livrées (règle 2).
2. Maquette, plans MB5, MB6, MB8, MB9 et MB10.
3. Charte, `ForgeColors`, `ForgeSize`, et les widgets desktop recomposés
   en FT-098 et FT-099 (`PrintingTile`, `QtyBadge`, `LowResBadge`,
   `DesignTile`, `ImportDesignTile`).
4. Comportements livrés pour tout état non dessiné (règle 1) :
   - chargement et échec des impressions ;
   - liste des langues ;
   - cadrage ;
   - jetons ;
   - bannières d'annulation et d'avis ;
   - groupes répartis.

## Périmètre

- **Dedans :**
  - `MobilePreviewScreen` : barre, grille, pied ;
  - `MobileCardTile` : texte et badges ;
  - `PrintingsSheet` : en-tête, langue, répartition, bande, aide,
    encart basse définition, retour à Scryfall ;
  - `showImportSheet` (MB10).
- **Cubit :** rien ne change.
- **Dehors :**
  - MB7 (FT-085) ;
  - écran Jetons et Réglages (FT-103) ;
  - jetons thermiques (FT-104) ;
  - feuille de cadrage `MobileCropSheet` (non dessinée) ;
  - liste des langues (non dessinée, restylée au minimum).

## Contrat UI / copy / responsive

### MB5 — Grille

| Élément | Rendu |
|---|---|
| Barre | hauteur 56, filet bas `bd` ; chevron 44 `fg1` ; titre « Aperçu des cartes » `title` gras ; sous-titre « 18 cartes · 22 exemplaires » `caption` `fg3` (puis « · FR » ou l'avancement de la langue, FT-079) ; bouton Mes designs 44 `fg1` avec son compteur |
| Grille | 2 colonnes, marges 14 / 16 / 16, colonnes à 12, rangées à 14 ; une carte répartie prend la rangée (FT-065) |
| Tuile | image 63:88 ; nom `body` `fg1` sur une ligne ; code mono `caption` `fg3` + point « modifiée » ; `QtyBadge` (encre sur papier) en haut à droite ; `LowResBadge` en bas à gauche ; carte ouverte : filet `pr` 2 (inchangé) |
| Pied | sur une ligne : aide `body` `fg3` qui prend la place (« 1 carte modifiée », sinon « Toucher une carte pour changer son illustration », puis les cartes restées en anglais), et « Forger » primaire 48, marges 22 |

### MB6 — Feuille des impressions

| Élément | Rendu |
|---|---|
| Voile | `scrim` sur l'écran ; le toucher ferme |
| Feuille | fond `sf`, filet haut 1 `fg1`, sans ombre, angles droits ; poignée 36 × 4 `bd` à 8 du haut |
| En-tête | hauteur 52, filet bas `bd` : nom `title` gras sur une ligne, × 44 `fg1` |
| Bande | `PrintingTile` (136 × 190), `spacing` 12, marges 14 / 16 / 0 ; la tuile « Importer » et les designs en 136 × 190 d'abord (FT-077) ; impressions portées puis les autres (FT-065) |
| Aide | `caption` `fg3`, marges 12 / 16 / 0 : « 6 impressions · balayez pour voir les autres » ; pendant le chargement « Chargement des impressions… » ; en échec, la ligne « Réessayer » actuelle |
| Pied | aucun bouton ; 16 sous la dernière ligne, plus la zone sûre |

### MB8 — Répartition

| Élément | Rendu |
|---|---|
| Compteur | sous l'en-tête, marges 12 / 16 / 0 : « Appliquer à » `body` `fg3`, pas à pas 44 (− n +, `n` mono `body`), « sur 4 » `body` `fg3` ; une seule copie : « 1 exemplaire » |
| Aide | remplace celle de MB6 tant que `n` < total : « Touchez une impression pour y placer 2 exemplaires ; les 2 autres gardent 2ED 162. » |
| Tout regrouper | secondaire 44 sous le compteur si la carte est répartie (inchangé) |

### MB9 — Langue et basse définition

| Élément | Rendu |
|---|---|
| Ligne Langue | sous l'en-tête, marges 12 / 16 / 0 : « Langue » `body` `fg3`, puis un champ 44 (fond `bg`, filet `bd`) « Français (préférée) » `body` + chevron `fg3` ; il ouvre la liste des langues (inchangée) ; langue unique : grisé, inerte |
| Encart | marges 12 / 16 / 0, fond `sf2`, filet gauche 3 `wa`, marges 10 / 12 : alerte `wa` + texte `body` (« Image française de BLC 184 en basse définition. Sans upscale sur mobile, elle sera floue à l'impression. »), puis « Imprimer en anglais » secondaire 44 |
| Tuiles | badges de langue et basse définition de `PrintingTile` |

### MB10 — Importer une image

| Élément | Rendu |
|---|---|
| Feuille | fond `sf`, filet haut `fg1`, poignée ; en-tête 52 « Importer une image » `title` gras + × 44 |
| Lignes | hauteur 60 au moins, marges 0 / 16, filet bas `bd` : icône `fg3`, titre `body` gras, sous-titre `caption` `fg3` |
| Photothèque | « Une photo ou une image enregistrée » |
| Fichiers | « PNG ou JPEG » |
| Mes designs | « 2 designs pour Lightning Bolt » (« 1 design pour… », « Aucun design pour… ») |

### Copy figée

- « Aperçu des cartes » ;
- « N cartes · M exemplaires » ;
- « 1 carte modifiée », « N cartes modifiées » ;
- « Forger » ;
- « N impressions · balayez pour voir les autres » ;
- « Sélectionnée » ;
- « Appliquer à », « sur N », « 1 exemplaire » ;
- « Touchez une impression pour y placer… » ;
- « Langue », « (préférée) » ;
- « Imprimer en anglais » ;
- « Importer une image », « Photothèque », « Une photo ou une image
  enregistrée », « Fichiers », « PNG ou JPEG », « Mes designs », « N designs
  pour CARTE ».

### Copy interdite (mobile)

- « cartes uniques », « au total » ;
- « Forger N cartes » ;
- « toucher une carte pour changer son illustration » après le compte ;
- « Conserver CODE », « Utiliser CODE » ;
- « ligne de la decklist », « CODE choisie » ;
- « Choisir un fichier » ;
- « Image pour CARTE · PNG ou JPEG ».

## Invariants de cohérence

- Les actions et les clés restent :
  - `backButton`, `designsButton`, `previewForgeButton` ;
  - `cardTile(key)`, `cardFlip(key)`, `sheet`, `sheetScrim`, `sheetClose` ;
  - `variantTile(key)`, `applyMinus`, `applyPlus`, `regroupButton` ;
  - `importDesign`, `designTile(id)`, `revertToScryfall` ;
  - `sheetLanguage`, `printInEnglish`, `undoButton`.
- `sheetButton` disparaît.
- L'orange ne sert qu'à « Forger » et à la carte ouverte. La sélection
  dans la feuille est à l'encre (`PrintingTile`, FT-091).
- `ink` et `paper` ne sont posés que sur les badges des cartes.
- Le web étroit hérite de ces écrans (widgets partagés), sans exception.

## Critères d'acceptation

- [x] AC-1 MB5 :
      - barre 56 au titre `title` gras, sous-titre « 18 cartes · 22
        exemplaires » ;
      - tuile : nom `body`, code mono `caption`, `QtyBadge` ;
      - pied sur une ligne, aide + « Forger » 48 ;
      - copy interdite absente.
- [x] AC-2 MB6 :
      - feuille au filet `fg1`, en-tête 52 au nom `title` ;
      - `PrintingTile` de 136 × 190 ;
      - aide « N impressions · balayez… » ;
      - pas de bouton de pied ;
      - toucher une impression appelle `selectVariant` sans fermer.
- [x] AC-3 MB8 : compteur « Appliquer à [n] sur N », aide de répartition,
      « Tout regrouper » inchangé.
- [x] AC-4 MB9 :
      - ligne Langue en champ 44 qui ouvre la liste ;
      - encart au filet `wa` ;
      - « Imprimer en anglais » secondaire 44, qui met la carte en
        anglais.
- [x] AC-5 MB10 :
      - feuille « Importer une image » à trois lignes de 60 ;
      - sous-titres ;
      - nombre de designs de la carte ;
      - chaque ligne rend sa source.
- [x] AC-6 Non-régressions :
      - chargement et échec des impressions ;
      - designs (tuile, sélection, retour à Scryfall) ;
      - jetons ouverts dans la feuille ;
      - cadrage ;
      - annulation ;
      - groupes répartis ;
      - recto-verso ;
      - web étroit.
- [x] AC-7 Garde-fous et captures :
      - fichiers recomposés dans `_recomposed` ;
      - captures MB5, MB6, MB8, MB9 et MB10, sombre et clair, dans
        `refs/maquette/qa/ft102/`.
- [x] AC-8 Qualité :
      - format sans changement ;
      - analyse au niveau de base ;
      - suite verte (hors dette « Kill ») ;
      - builds macOS debug et web.

## Cible de convergence

Les captures de `tool/qa/ft102_mobile_artworks_captures_test.dart` sont
comparées aux plans : même structure, mêmes textes, mêmes tailles.

Écarts tolérés :
- les images des fixtures ;
- la loupe des tuiles (MB7, FT-085) ;
- les états non dessinés.

## Arbitrages de l'agent (validés par Matéo le 2026-12-09, « Oui, lot 7c »)

1. **Nom sur la tuile** en `body` normal, comme la maquette, et non plus en
   13 gras.
2. **Aide du pied sans carte modifiée** : on garde « Toucher une carte pour
   changer son illustration » (non dessiné, règle 1).
3. **Mes designs sans design pour la carte** : « Aucun design pour CARTE »,
   et la ligne reste active (la bibliothèque s'ouvre quand même).
4. **Plus de ligne « Annuler »** dans la feuille d'import, comme la
   maquette : on la ferme avec ×, le voile ou en la glissant.
5. **Méta de l'en-tête de la feuille** (« 6 impressions · CMM 641
   choisie ») : retirée. Le nombre passe dans l'aide sous la bande, et la
   pastille « Sélectionnée » dit le choix.
6. **Tuiles de la bande** : celles du desktop (`PrintingTile`), donc sans
   loupe sur mobile tant que FT-085 n'existe pas.

## Preuve du rouge (P3, 2026-12-09)

`test/features/forge/presentation/mobile/mobile_artworks_test.dart` (1 test
de copy, 5 d'écran) ne compile pas : `dart analyze` signale dix symboles
absents :
- `mobilePreviewSubtitle`, `mobilePreviewFooter`, `printingsSwipeHint` ;
- `importPhotosHint`, `importFilesLabel`, `importFilesHint` ;
- `designsForCardLabel` ;
- le paramètre `designCount` de `showImportSheet` ;
- `MobileKeys.importSource`.

Le garde-fou `forge_scale_guard_test.dart`, étendu aux quatre fichiers de
l'Aperçu mobile, échoue (`ForgeText.ui(12.5` hors échelle).

## Journal de pivot

| Date | Écart | Raison |
|---|---|---|
| 2026-12-09 | Basse définition sur la tuile : puce texte « Basse déf. » (papier, encre), pas `LowResBadge` | MB9 dessine la puce texte ; le badge desktop n'a qu'une icône et une infobulle, inutile au toucher. |
| 2026-12-09 | Puce de langue de la tuile : `LanguageTag` du desktop, rendu public | Même puce que la grille desktop (FT-098) ; « EN » en `wa` pour le repli. |
| 2026-12-09 | La tuile courante de la bande dit « Sélectionnée » à la place de l'artiste ; une impression absente dans la langue porte « EN seulement » au lieu de « pas en FR » | Comportement de `PrintingTile` (FT-098), partagé avec le desktop. |
| 2026-12-09 | Nom imprimé (carte hors anglais) en tête de l'aide sous la bande | L'en-tête de MB6 ne garde que le nom ; FT-080 affiche le nom imprimé. |
| 2026-12-09 | « 1 exemplaire » masqué pour une carte à un seul exemplaire non répartie | MB6 ne le dessine pas ; c'est déjà le cas sur desktop. |
| 2026-12-09 | `BandImportTile` prend une aide réglable : « Photos ou fichiers » sur mobile | L'aide desktop parle de glisser-déposer, absent sur téléphone. |
| 2026-12-09 | Feuille d'import déplacée dans `mobile_import_sheet.dart`, réexportée par `mobile_design_sheets.dart` | Le garde-fou d'échelle vise des fichiers entiers ; la feuille de cadrage (non dessinée) reste hors lot. |
| 2026-12-09 | `MobilePrimaryButton` prend une marge horizontale réglable (22 dans le pied) | MB5. |
| 2026-12-09 | Retrait de `MobileVariantTile` et de `_QtyBadge` (mobile), de `sheetMeta`, `sheetButtonLabel`, `previewSubtitle`, `previewHint`, `importSheetTitle`, `importFromFiles` | Remplacés par les tuiles desktop et la nouvelle copy. |
| 2026-12-09 | Analyse : 147, tout en `deprecated_member_use` (144 + 3 nouveaux fichiers qui importent `material.dart`) | Le « 145 » de FT-101 comptait un import inutilisé (`forge_accent_rule_test`), corrigé ici. |

## Validation finale / preuves (QA, 2026-12-09)

- `mobile_artworks_test.dart` : 6 tests verts (AC-1 à AC-5).
- Suite :
  - 1735 verts ;
  - 1 échec, la dette connue « AC-7 - Kill », qui a aussi passé une fois
    sur deux pendant ce lot (instable).
- Format sans changement.
- Analyse : 147, tout en `deprecated_member_use`, sans avertissement.
- Garde-fous verts : échelle (quatre fichiers de l'Aperçu ajoutés) et
  jetons.
- Builds : macOS debug et web, OK.
- Captures : `tool/qa/ft102_mobile_artworks_captures_test.dart`, 10
  captures dans `refs/maquette/qa/ft102/` (MB5, MB6, MB8, MB9, MB10, sombre
  et clair, 390 × 844 à ×2).
- Comparaison avec la maquette : même structure et mêmes textes. Écarts :
  - pas de loupe sur les tuiles (MB7, FT-085) ;
  - puces de la tuile coupées (« Cadre… », « Basse… ») quand il y en a
    deux sur 136, comme sur desktop ;
  - images des fixtures.
- Restent à vérifier : sur un vrai téléphone (balayage de la bande, glisser
  pour fermer).
