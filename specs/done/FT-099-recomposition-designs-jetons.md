---
id: FT-099
title: "Recomposition Forge, lot 5b — Aperçu desktop : designs perso et jetons"
status: done
priority: high
assigned_to: "Matéo"
assigned_agent: "Claude"
depends_on: [FT-098]
evolves: "FT-022, FT-024, FT-025, FT-029, FT-077"
created: 2026-12-09
updated: 2026-12-09
started: 2026-12-09
completed: 2026-12-09
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-099 — Recomposition Forge, lot 5b : designs perso et jetons

## Contexte

Suite de FT-098 (lot 5a, grille, panneau, grande carte). Deux pages de la
maquette `refs/maquette/` :

- `forge-3-desktop-artworks.dc.html`, plans **M1** (designs proposés dans
  la bande), **M2** (cadrage), **M3** (Mes designs), **M4** (designs dans
  la grille), **M5** (image manquante) ;
- `forge-4-desktop-jetons.dc.html`, plans **J1** (jetons détectés), **J2**
  (quantité, décoché, impressions ouvertes), **J3** (détection), **J4**
  (paire recto-verso), **J5** (choisir le dos).

Sombre et clair pour chacun.

## Décisions de Matéo (2026-12-09)

- Image manquante (M5) : « **Oui, la barre** » — barre au-dessus du pied,
  « Importer l'image… » et « Garder <code> ».
- Qualité du cadrage (M2) : « **Garder la règle FT-077** » — mêmes seuils
  et mêmes phrases ; seul l'habillage suit la maquette.
- Tuiles du panneau (M1) : « **136 × 190 partout** » — une seule taille,
  avec ou sans designs (M1 dessine 112 × 156).
- Zoom du cadrage (M2) : « **Curseur seul** » — plus de « − 100 % + » ni
  d'« Ajuster ».
- Compteur des jetons (J1, J2) : « **Sous l'image, zones 28 × 36** » — le
  dessin de la maquette (cases de 22), zones de clic invisibles de 28 × 36
  autour de − et + (FT-029 tient).

## Hiérarchie des sources

1. Décisions de Matéo ci-dessus et décisions livrées (règle 2).
2. Maquette, plans M1 à M5 et J1 à J5.
3. Charte `refs/maquette/forge-1-charte.dc.html`, `ForgeColors`,
   `ForgeSize`.
4. Comportements livrés pour tout état non dessiné (règle 1).

## Périmètre

- **Dedans** (desktop) : tuiles « Importer une image » et design de la
  bande, méta du panneau, tuile de grille d'une carte perso et d'une image
  manquante, barre d'image manquante, pied, dialogue de cadrage, dialogue
  Mes designs, section Jetons, tuile de jeton, panneau « Au dos de ».
- **Cubit** : une seule action nouvelle, `keepPrinting(CardKey)` (« Garder
  <code> ») ; le reste ne touche que les widgets et la copy.
- **Dehors** : mobile (lot 7) — `DesignsDialog.showSheet`, `PersoLabel`,
  `ImportDesignTile`, `DesignTile`, `CropCanvas`, `noBackLabel`,
  `backSelectedLabel`, `tokenCodes` restent tels quels pour lui ; section
  « Cartes inventées » et « carte inventée » (M3, M4 : FT-078, règle 3) ;
  web (lot 8 ; le pied web garde « Forger utilisera … »).

## Contrat UI / copy / responsive

Fenêtre 960 × 680. Puce `.chip` : mono `caption`, hauteur 18, marges 5,
fond `sf2` ; `inv` : fond `fg1`, texte `bg` ; `wa` : filet et texte `wa`,
sans fond. Nouveau widget public `ForgeChip`.

### Bande du panneau (M1)

| Élément | Rendu |
|---|---|
| Tuile Importer | 136 × 190, tirets 1 px `fg3`, sans fond ; icône import, « Importer une image » `body` gras centré ; sous la tuile « PNG ou JPEG, ou déposez-la ici » `caption` `fg3` ; survol : tirets `fg1` |
| Tuile design | 136 × 190, l'image, rien posé dessus ; pas de filet au repos, filet 2 `fg1` à 4 px autour si choisie ; dessous : nom mono `caption` ; puis « Sélectionnée » (choisie) ou la taille « 1200 × 900 » `caption` `fg3` ; puis puces : « Perso » `inv`, `×n` si portée |
| Séparateur | 1 px `bd` entre designs et impressions (inchangé) |
| Méta de l'en-tête | « 2 designs · 4 impressions » si la carte a des designs, sinon « 4 impressions » |

### Grille (M4, M5)

| Élément | Rendu |
|---|---|
| Carte perso | l'image du design, `×n` ; ligne de code : puce « Perso » `inv` puis nom du design `caption` `fg3` (plus de code) |
| Image manquante | tirets 1 `wa` autour de la carte (2 px d'écart), icône image barrée `wa` au centre, `×n` ; ligne de code : puce `wa` icône alerte + « Image manquante » ; plus de « Déposez-la ici ou ouvrez la carte » |
| Barre manquante | au-dessus du pied, hauteur 48 min, fond `sf`, filet gauche 3 `wa`, marges 12 : icône alerte `wa`, « « Bolt alter » n'est plus dans Mes designs. », puis à droite « Importer l'image… » (icône import) et « Garder 2ED 162 », secondaires 32 ; une seule barre, pour la première carte manquante |
| Pied, gauche | « 2 cartes modifiées · 1 image manquante » (« · N images manquantes ») ; plus de « — Forger utilisera … » sur desktop |

« Importer l'image… » ouvre la carte puis le sélecteur d'images (le nom
proposé reste celui du design manquant, FT-077). « Garder 2ED 162 » retire
le suffixe de design de la ligne : la carte garde son impression, sans
ouvrir le panneau.

### Cadrage (M2)

| Élément | Rendu |
|---|---|
| Dialogue | 700 × 500, filet 1 `fg1`, ombre Forge, fond `sf` |
| En-tête | 54, marges 24 / 10, filet bas `bd` : « Cadrer l'image » `title` gras, croix |
| Gauche | 340 de large, fond `bg`, le cadre centré (`CropCanvas`, coupe 216 de large) ; recto / verso en `ForgeSegmented` au-dessus du cadre pour une carte double face (règle 1) |
| Droite | marges 20 / 24, `spacing` 12 : « Nom dans Mes designs » `body` gras, champ, « bolt-alter.png · 1200 × 900 · paysage » mono `caption` `fg3`, filet `bd`, ligne « Zoom » gras + « 100 % » mono `caption`, curseur (piste 2 `bd`, poignée carrée 16 `paper` filet 2 `fg1`), « Faites glisser l'image dans le cadre. Trait plein : la coupe. Pointillé : la marge de sécurité. » `caption` `fg3`, encart du statut (fond `sf2`, filet gauche 3 `ok` ou `wa`, icône, texte FT-077 `caption`) |
| Pied | 68, filet haut `bd` : « Annuler » secondaire 40, « Enregistrer et appliquer à 4 » primaire 40, sans icône |

Retirés du dialogue : « Pour », nom et code de la carte, légendes « Coupe
— … » et « Marge de sécurité — … », « Glisser pour déplacer · molette pour
zoomer », « − 100 % + », « Ajuster ». La molette et le glisser restent.
Le curseur va de 100 % au zoom maximal (×8), sur une échelle
logarithmique.

### Mes designs (M3)

| Élément | Rendu |
|---|---|
| Dialogue | 700 × 500, filet 1 `fg1`, ombre Forge, fond `sf` |
| En-tête | 54 : « Mes designs » `title` gras, croix (plus de compteur) |
| Corps | marges 16 / 24 : « Images de cartes » `body` gras, puis une ligne par design, triée par carte puis par nom, sans titre de carte |
| Ligne | 76, filet bas `bd` : vignette 44 × 61, nom gras + « Lightning Bolt · 1200 × 900 » mono `caption` `fg3`, usage (« Dans ce deck · ×4 » puce `inv`, ou « Pas dans ce deck » `caption` `fg3`), trois icônes 32 : Renommer, Remplacer l'image, Supprimer (infobulles) |
| Pied | 68, filet haut `bd` : « Les images importées restent ici pour tous vos decks. » `caption` `fg3`, « Fermer » secondaire 40 |

Vide : l'état actuel (icône, « Aucun design pour l'instant », texte), règle
1. Renommer, Remplacer, Supprimer : mêmes dialogues qu'aujourd'hui.

### Section Jetons (J1, J3, J4)

| Élément | Rendu |
|---|---|
| En-tête | 16 au-dessus, filet haut `bd`, hauteur 36, `spacing` 12 : « Jetons » `body` gras, méta `body` `fg3`, segmenté Simple face · Recto-verso (28), « Tout cocher », « Tout décocher » (liens soulignés, sans « · » entre eux) |
| Méta | simple face : « 2 détectés · 2 à imprimer » (jetons cochés) ; recto-verso : « 2 jetons · 1 carte recto-verso » (inchangé) |
| Détection (J3) | icône de chargement + « Détection… » ; ni segmenté ni liens ; deux squelettes ; pas d'aide |
| Grille | 10 sous l'en-tête, mêmes colonnes et écarts que la grille des cartes |
| Aide | 12 sous la grille, `caption` `fg3` : « Ajoutez vos propres jetons dans la decklist sous une ligne `// Jetons`, par exemple `2 Treasure (TAFR) 15`. Les jetons restent en anglais. » (passages en mono) ; toujours affichée hors détection |

### Tuile de jeton (J1, J2, J4)

| Élément | Rendu |
|---|---|
| Image | pas de filet au repos ; filet orange autour du jeton ouvert (comme la tuile de carte) ; `×n` encre sur papier si n > 1 ; case 18 à 6 / 6 (filet 1,5 `ink`, fond `paper`, cochée : fond `ink`, coche `paper`), cible 32 × 32 (FT-029) ; décoché : image à 40 % |
| Paire (J4) | vignette du dos en bas à droite, 40 %, débord 8, filet 2 `bg` ; un clic la retourne (FT-025) |
| Nom | `body` normal, ellipse ; paire : « Treasure / Soldier » |
| Ligne de code | codes mono `caption` `fg3` (paire : « TAFR 15 » et « TMKC 3 » l'un sous l'autre, lignes serrées — pivot), point modifiée, puis à droite le compteur `− n +` (22 de haut, filet `bd`, cases de 22, `−` grisé à 1) ; jeton décoché : compteur grisé, sans action |
| Action | « Changer le dos » / « Ajouter un dos » en lien souligné 22 sous la ligne ; « Déjà recto-verso » `caption` `fg3` (règle 1) |
| Nature | puce `.chip` « Emblème », etc., dans la ligne de code (règle 1) |

Plus de compteur posé sur l'image.

### Au dos de (J5)

| Élément | Rendu |
|---|---|
| Panneau | hauteur du panneau des impressions (344), filet haut `fg1`, sans ombre |
| En-tête | 54, marges 28 / 10, filet bas `bd` : « Au dos de Treasure » `title` gras, croix ; plus de « × 1 carte » |
| Bande | marges 16 / 28, `spacing` 14 |
| Aucun | 136 × 190, tirets 1 `fg3`, « Aucun » `body` gras centré ; dessous « simple face » `caption` `fg3` |
| Choix | 136 × 190, filet 2 `fg1` à 4 px si choisi ; dessous : nom mono `caption`, « Sélectionnée » si choisi, code mono `caption` `fg3`, « Déjà au dos de … » si pris (règle 1) |

### Copy figée

« Importer une image », « PNG ou JPEG, ou déposez-la ici », « Perso »,
« Sélectionnée », « N designs · M impressions », « Image manquante »,
« « X » n'est plus dans Mes designs. », « Importer l'image… », « Garder
CODE », « · N image(s) manquante(s) », « Cadrer l'image », « Nom dans Mes
designs », « fichier · L × H · paysage / portrait / carré », « Zoom »,
« Faites glisser l'image dans le cadre. Trait plein : la coupe. Pointillé :
la marge de sécurité. », « Annuler », « Enregistrer et appliquer à N »,
« Mes designs », « Images de cartes », « Carte · L × H », « Dans ce deck ·
×N », « Pas dans ce deck », « Renommer », « Remplacer l'image… »,
« Supprimer », « Les images importées restent ici pour tous vos decks. »,
« Fermer », « Jetons », « N détecté(s) · M à imprimer », « Détection… »,
« Tout cocher », « Tout décocher », « Changer le dos », « Ajoutez vos
propres jetons … Les jetons restent en anglais. », « A / B » (noms d'une
paire), « Au dos de X », « Aucun », « simple face ».

### Copy interdite (desktop)

« Déposez-la ici ou ouvrez la carte », « — Forger utilisera … », « Pour »
(cadrage), « Coupe — bord de la carte, 63 × 88 mm », « Marge de sécurité —
gardez-y le texte », « Glisser pour déplacer · molette pour zoomer »,
« Ajuster », « · en anglais », « Aucun — simple face », « Sélectionné »
(sans e), « × 1 carte » (Au dos de).

## Invariants de cohérence

- La decklist reste la source : « Garder CODE » réécrit la ligne sans
  suffixe de design, comme « Revenir à Scryfall » (FT-077).
- L'orange (`pr`) ne sert qu'à Forger, « Utiliser cette impression » et au
  filet de la carte ou du jeton ouvert.
- `ink` et `paper` seulement posés sur une image (`×n`, case du jeton).
- Le mobile ne change pas.

## Critères d'acceptation

- [x] AC-1 Bande : tuile Importer (tirets, texte dedans, aide dessous),
      tuile design (image nue, nom mono, taille ou « Sélectionnée », puces
      « Perso » et `×n`), 136 × 190 ; méta « 2 designs · 4 impressions ».
- [x] AC-2 Grille : carte perso (« Perso » `inv` + nom), image manquante
      (tirets `wa`, icône, puce « Image manquante ») ; plus de
      « Déposez-la ici… ».
- [x] AC-3 Barre manquante : texte, « Importer l'image… » ouvre la carte et
      le sélecteur, « Garder CODE » retire le design de la ligne
      (`input.text` réécrit, la carte n'est plus manquante, panneau
      fermé) ; pied « N cartes modifiées · 1 image manquante ».
- [x] AC-4 Cadrage : 700 × 500, deux colonnes, curseur de zoom (glisser →
      `onChanged` avec un zoom > 1 ; à gauche → 100 %), statut FT-077 en
      encart ; copy retirée absente ; « Enregistrer et appliquer à N » sans
      icône ; recto / verso conservé.
- [x] AC-5 Mes designs : 700 × 500, liste plate triée, ligne 76 (vignette,
      nom, « Carte · taille », usage, trois icônes qui renomment,
      remplacent, suppriment), pied « Les images importées… » + « Fermer » ;
      vide inchangé ; la feuille mobile inchangée.
- [x] AC-6 Section Jetons : en-tête (méta « détectés · à imprimer » en
      simple face, recto-verso inchangé), liens sans « · », détection sans
      contrôles, aide en bas ; plus de « · en anglais ».
- [x] AC-7 Tuile de jeton : case `ink` / `paper`, `×n` si n > 1, compteur
      sous l'image (− + agissent, `−` grisé à 1), décoché grisé ; paire
      « A / B » et codes « A / B », retournement FT-025, « Changer le
      dos » ; filet orange sur le jeton ouvert.
- [x] AC-8 Au dos de : 344, en-tête sans « × n carte », tuile « Aucun » +
      « simple face », choix 136 × 190 avec « Sélectionnée ».
- [x] AC-9 Non-régressions : mobile (tuiles, feuille Mes designs, cadrage
      mobile), web (pied « Forger utilisera »), FT-022/024/025 (jetons),
      FT-065 (designs portés), FT-077 (dépôt, revenir à Scryfall, noms).
- [x] AC-10 Garde-fous et captures : fichiers recomposés dans
      `_recomposed` et listes de jetons ; captures M1 à M5 et J1 à J5,
      sombre et clair, dans `refs/maquette/qa/ft099/`.
- [x] AC-11 Qualité : format sans changement, analyse au niveau de base,
      suite verte (hors dette « Kill »), builds macOS debug et web.

## Cible de convergence

Captures de `tool/qa/ft099_designs_jetons_captures_test.dart` comparées aux
plans M1 à M5 et J1 à J5 : même structure, mêmes textes, mêmes tailles ;
écarts tolérés : images (fixtures, la maquette hachure les designs), barre
de défilement native, données non dessinées, taille des tuiles du panneau
(décision).

## Arbitrages de l'agent (validés par Matéo le 2026-12-09)

1. M5 n'a pas « Copier la decklist » dans le pied : gardé (décision FT-098).
2. M1 n'a pas le sélecteur « Langue » : gardé (FT-080, arbitrage 1 de
   FT-098).
3. Jeton décoché : J2 dessine son compteur ; il reste affiché mais grisé et
   inerte (un jeton décoché n'a pas de quantité à imprimer).
4. Indicateur « designs disponibles » de la tuile de grille (FT-077 A6) :
   gardé, non dessiné par M4.
5. Barre manquante : une seule, pour la première carte manquante ; la
   suivante prend sa place.
6. Au dos de : hauteur du panneau des impressions (344) au lieu de 330.
7. Codes d'une paire l'un sous l'autre (« TAFR 15 » / « TMKC 3 ») au lieu
   de « TAFR 15 / TMKC 3 » sur une ligne : à 960, la ligne de J4 ne tient
   pas à côté du compteur (la maquette déborde aussi), « Changer le dos »
   garde sa ligne.
8. Puces longues (« Image manquante » avec son icône) ellipsées sur une
   tuile de 960 : notre mono n'est pas condensée comme celle de la maquette
   (`font-stretch: 75%`).
9. Bug FT-098 corrigé en passant : la puce `×n` d'une impression portée
   s'étirait sur toute la tuile ; la tuile d'impression prend `ForgeChip`.

## Preuve du rouge (P3, 2026-12-09)

`test/features/forge/presentation/designs_tokens_view_test.dart` (3 tests
de copy, 15 d'écran) et le groupe « FT-099 AC-3 — Garder CODE » de
`forge_cubit_designs_test.dart` (2 tests) ne compilent pas :
`dart analyze` signale 32 symboles absents et un fichier manquant
(`widgets/forge_chip.dart`) — `ForgeChip`, `ForgeChipTone`,
`keepPrinting`, `designsPrintingsMeta`, `missingDesignBarText`,
`missingDesignImportLabel`, `keepPrintingLabel`, `missingDesignsCount`,
`cropFileLine`, `cropDragHint`, `designRowCaption`, `designsFooterNote`,
`designsCloseLabel`, `tokenDetectedMeta`, `tokenHintText`,
`tokenPairText`, `backPickerNoneLabel`, `backPickerNoneCaption`, et les
clés `missingDesignBar`, `missingDesignImport`, `missingDesignKeep`,
`cropZoomSlider`, `designImage`, `designRename`, `designReplace`,
`designDelete`, `designsClose`, `tokenSection`, `tokenHint`, `tokenQty`,
`tokenStepper`, `backNoneFrame`.

## Journal de pivot

| Date | Écart | Raison |
|---|---|---|
| 2026-12-09 | Méta du panneau bornée à 240 (ellipse) | « 2 designs · 4 impressions » poussait le compteur hors de l'en-tête avec la police de test ; rien ne change en rendu réel |
| 2026-12-09 | Cadrage : colonne droite défilante si besoin ; verso sans image en 244 × 322 | la colonne de 376 de haut (500 − en-tête − pied) ne tenait pas l'ancien encart 278 × 380 |
| 2026-12-09 | Image manquante : la carte vide, sans la vignette Scryfall | M5 ; l'impression gardée reste nommée par « Garder CODE » |
| 2026-12-09 | Tuile de jeton : légende posée à plat (nom, ligne de code, lien), hauteur 80 ; zones − et + au-dessus du lien | décision Matéo (FT-029) : les zones de 36 débordent de la ligne de 22 sans agrandir la tuile |
| 2026-12-09 | Paire retournée : le nom suit (« Soldier / Treasure »), les codes restent recto / verso | FT-025 (« codes inchangés »), règle 2 |
| 2026-12-09 | Mes designs : le `Dialog` est posé par `show()`, le widget fait 700 × 500 ; feuille mobile inchangée | la feuille mobile (lot 7) garde son contenu |
| 2026-12-09 | `design_tiles.dart` et `design_dialogs.dart` hors de `_recomposed` | ils portent encore les classes du mobile (`ImportDesignTile`, `DesignTile`, `PersoLabel`, feuille Mes designs) en 13 / 11 ; les nouvelles classes desktop n'utilisent que `ForgeSize` |
| 2026-12-09 | Web large : bande, jetons et « Au dos de » recomposés aussi | widgets partagés (comme FT-098) ; le pied web garde « Forger utilisera … » et n'a pas la barre |
| 2026-12-09 | Tests resynchronisés : `designs_widgets_test` (image manquante, cadrage, Mes designs à icônes), `forge_page_test` (paire « A / B », « détectés · à imprimer », compteur sous l'image et sous le pli, « Au dos de » sans compteur) ; garde-fous : `token_section` en liste A, trois fichiers dans `_recomposed` | copy et mise en page figées par la spec |
| 2026-12-09 | Codes d'une paire l'un sous l'autre, lignes serrées, à côté du compteur | à 960 la ligne « TAFR 15 / TMKC 3 » + compteur ne tient pas (la maquette déborde) ; arbitrage 7 |
| 2026-12-09 | `PrintingTile` : `ForgeChip` au lieu de sa puce privée | la puce `×n` d'une impression portée s'étirait (alignement du conteneur) ; arbitrage 9 |
| 2026-12-09 | Banc de test FT-099 : `pump` au lieu de `pumpAndSettle` (squelettes animés), repli `CropFrame` pour mocktail, retour à 100 % testé depuis un cadre zoomé | l'état du mock ne bouge pas |

## Validation finale / preuves

- Tests FT-099 : `designs_tokens_view_test.dart`, 18 tests verts (3 de
  copy, 15 d'écran) ; `forge_cubit_designs_test.dart`, groupe « Garder
  CODE », 2 tests verts.
- Suite : `flutter test` → « +1712 -1 », le seul échec est la dette connue
  « AC-7 - Kill » (`process_upscale_runner_test.dart`).
- Format : « Formatted 465 files (0 changed) ».
- Analyse : « 143 issues found », toutes `deprecated_member_use` (141 + le
  test FT-099 et le banc de captures, qui importent material).
- Builds : `flutter build macos --debug` et `flutter build web` OK.
- Captures (`tool/qa/ft099_designs_jetons_captures_test.dart`, 960 × 680,
  polices embarquées) : `refs/maquette/qa/ft099/{m1-bande,m2-cadrage,
  m3-mes-designs,m4-grille,m5-manquante,j1-jetons,j2-jetons-quantite,
  j2b-jetons-impressions,j3-detection,j4-recto-verso,j5-dos}-{dark,light}.png`,
  comparées aux plans M1 à M5 et J1 à J5 : structure, textes et tailles
  conformes ; écarts du journal et des décisions seulement (tuiles du
  panneau en 136 × 190, images des fixtures au lieu des hachures).

| Date | Verdict | Par | Réserves |
|---|---|---|---|
| 2026-12-09 | **GO** (AC-1 à AC-11) | agent | Fenêtre réelle non vue |

### Clôture (P7, 2026-12-09)

Matéo a validé les neuf arbitrages (« Oui, lot 6 »). Lot suivant : lot 6,
Réglages desktop. Non fusionné dans main : la branche `ft/maquette-forge`
porte les lots à la suite.
