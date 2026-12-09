---
id: FT-098
title: "Recomposition Forge, lot 5a — Aperçu desktop : grille, impressions, grande carte"
status: done
priority: high
assigned_to: "Matéo"
assigned_agent: "Claude"
depends_on: [FT-092, FT-097]
evolves: "FT-009, FT-065, FT-079, FT-080, FT-084"
created: 2026-12-09
updated: 2026-12-09
started: 2026-12-09
completed: 2026-12-09
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-098 — Recomposition Forge, lot 5a : Aperçu desktop

## Contexte

Cinquième lot de la maquette unique `refs/maquette/` (lots 1 à 4 : FT-092,
FT-095, FT-096, FT-097). La page 3 (`forge-3-desktop-artworks.dc.html`)
redessine l'écran Aperçu (« Changer les artworks ») :

> Héros : la grille des cartes, une tuile par ligne de decklist ; quand une
> carte est ouverte, la bande de ses impressions. Cliquer une impression
> l'applique tout de suite. […] « Copier la decklist » rend la decklist à
> jour sans passer par Forger.

Plans couverts ici : **A1** grille, **A2** panneau des impressions, **A3**
vue grande carte, **P1** / **P2** répartition, **L1** / **L2** langue
(sombre et clair). Les plans **M1 à M5** (designs perso) et la page 4
(jetons, **J1 à J5**) font le lot 5b, FT-099.

## Décisions de Matéo (2026-12-09)

- Découpage : « **Deux specs** » — FT-098 (grille, panneau, grande carte,
  répartition, langue), FT-099 (designs perso, jetons).
- « Copier la decklist » dans le pied de l'Aperçu : « **Oui, dans
  FT-098** ».
- Grande carte : « **Recomposer, sans Espace** » — la mise en page de la
  maquette ; toujours ouverte par la loupe seule (pivot FT-084 du
  2026-12-07), ←/→ et Échap inchangés.
- Bandeau : « **Suivre la maquette** » — plus d'information d'upscale dans
  l'Aperçu ; l'interrupteur des couleurs d'impression (FT-060, non dessiné)
  reste sur cette ligne quand une couleur est réglée.

## Hiérarchie des sources

1. Décisions de Matéo ci-dessus et décisions livrées (règle 2 : une
   décision livrée tient contre la maquette jusqu'à arbitrage).
2. Maquette `refs/maquette/forge-3-desktop-artworks.dc.html`, plans A1, A2,
   A3, P1, P2, L1, L2.
3. Charte `refs/maquette/forge-1-charte.dc.html` et jetons `ForgeColors`.
4. Comportements livrés pour tout état non dessiné (règle 1).

## Périmètre

- **Dedans** (desktop, `!isWeb` pour le bandeau et le pied) : bandeau,
  tuile de grille, carte répartie, pied avec « Copier la decklist »,
  panneau des impressions (en-tête et bande), note de langue du panneau,
  vue grande carte.
- **Partagé avec le web large** : la tuile, la carte répartie, le panneau et
  la grande carte sont les mêmes widgets ; le web hérite de leur
  recomposition (lot 8 pour le reste du web). Le bandeau et le pied web ne
  changent pas.
- **Dehors** : mobile (lot 7, widgets à part) ; designs perso et tuile
  « Importer une image » (FT-099) ; section Jetons (FT-099) ; toast L1
  « 16 cartes en français, 2 restées en anglais » (règle 2 : le pied FT-079
  « N restées en anglais · Voir » tient) ; Réglages (lot 6).

## Contrat UI / copy / responsive

Fenêtre 960 × 680 (barre de marque 38 comprise). Contenu : marges 28,
haut 18, colonne `spacing` 16.

### Bandeau (A1)

| Élément | Rendu |
|---|---|
| Ligne | pas de cadre ni de fond ; `Row` gap 10, centrée verticalement |
| Icône | `ForgeIcons.file` 16 `fg3` |
| Nom | mono 12 `fg1` (`FileDecklist.name`, « Decklist collée » sinon) |
| Résumé | ui 14 `fg3` « — 20 lignes, 22 cartes » + suffixe jetons + progression de langue, comme aujourd'hui |
| Couleurs d'impression | `ForgeSwitch` FT-060 inchangé, quand le préréglage n'est pas neutre |
| Mes designs | `ForgeSecondaryButton` hauteur 28, marge 10, icône Mes designs, libellé « **Mes designs** » (plus de compteur) ; ouvre la bibliothèque |
| Langue | « **Langue préférée** » ui 12 `fg3` (marge gauche 6) + puce mono 12 du code (`EN`, `FR`…) |

Disparaît : le cadre, « ×2 · upscayl-standard-4x », le bouton icône + nombre.

### Tuile de grille (A1, L1)

| Élément | Rendu |
|---|---|
| Grille | gouttières 16 (lignes) × 12 (colonnes) ; 6 colonnes à 960 |
| Image | rayon `ForgeRadius.card`, **sans filet au repos** ; carte ouverte : filet 2 `pr` à 2 px **autour** de l'image |
| Nom | ui 14 `fg1`, graisse normale, une ligne avec ellipse |
| Code | mono 12 `fg3`, ligne de 18 min, remontée de 4 |
| `×n` | mono 12 w500, hauteur 18, marge 7, pilule, fond `ink`, texte `paper` |
| ⧉ double face | 22 × 22 fond `paper`, icône `ink` 13 ; verso affiché : fond `ink`, icône `paper` |
| Modifiée | carré 6 × 6 `fg1` |
| Langue | puce mono 12, hauteur 18, marge 5, fond `sf2`, texte `fg1` (`FR`) ; carte restée en anglais : puce sans fond, texte et filet 1 `wa`, icône alerte 12 + `EN` |

Inchangés : loupe au survol, badges basse définition et cadre inconnu,
indicateur Mes designs, dépôt d'image, infobulle d'une carte sans
impression connue.

### Carte répartie (P2)

| Élément | Rendu |
|---|---|
| Cadre | filet 1 `fg3` à 5 px autour du groupe, **sans fond** ; ouverte : filet 2 `fg1` (inchangé) |
| Tuiles | gouttière 12, chacune avec son `×n`, sans nom ni code |
| Nom | ui 14 `fg1`, une fois |
| Légende | mono 12 `fg3` « **2 × 2ED 162 · 2 × STA 42** » (qté × code par groupe, séparés par « · ») + point « modifiée » si un groupe l'est |

### Pied (A1)

| Élément | Rendu |
|---|---|
| Barre | filet haut `bd`, marges 14 haut / 18 bas, gap 10 |
| Gauche | « 1 carte modifiée » ui 14 `fg3` ; puis, comme aujourd'hui, « N restées en anglais » + « Voir » et l'alerte des designs manquants ; variante couleurs d'impression FT-060 inchangée |
| Droite | « **Copier la decklist** » (`ForgeSecondaryButton.screen`, icône copie), « **Retour** » (`.screen`), « **Forger** » (`ForgePrimaryButton.screen`, icône) |
| Copier | met `input.text` (la decklist réécrite au fil des choix) dans le presse-papiers ; libellé « **Decklist copiée** » 2 s ; toast « **Decklist copiée — collez-la dans Moxfield, Archidekt…** » 2 s au-dessus du pied, centré (même toast que Terminé T3) |

La barre d'avertissements et sa réservation (FT-028) restent au-dessus du pied.

### Panneau des impressions (A2, P1, L2)

| Élément | Rendu |
|---|---|
| Panneau | au-dessus du pied, fond `sf`, **filet haut 1 `fg1`**, sans ombre ; hauteur **344** (pivot : 330 dans la maquette), **+ 42** quand la note est affichée (ci-dessous) |
| En-tête | hauteur 54, marges 28 / 10, filet bas `bd`, gap 12, sans séparateurs verticaux |
| Nom | ui 20 w700 `fg1` (nom anglais) ; nom imprimé d'une carte localisée à droite, ui 14 `fg3` |
| Compteur (qté > 1) | « **Appliquer à** » ui 14 `fg3`, segment 32 (− n +), « **sur 4** » ui 14 `fg3` |
| Langue | « **Langue** » ui 14 `fg3` + sélecteur FT-080 en champ 32, contenu inchangé (« EN Anglais · préférée ») |
| Méta | « **6 impressions** » ui 14 `fg3` |
| Fermer | bouton icône 32, croix 18 `fg1` |
| Bande | marges 16 / 28, gap 14 ; impressions portées d'abord (FT-065, inchangé) |
| Tuile | image 136 × 190, rayon `card` ; sélectionnée : filet 2 `fg1` à 2 px autour |
| Légende | code mono 12 `fg1` et année mono 12 `fg3`, aux deux bouts |
| 2ᵉ ligne | artiste ui 12 `fg3` (ellipse) ; sélectionnée : étiquette « **Sélectionnée** » ui 12 w700, marge 1 × 7, fond `fg1`, texte `bg`, à la place de l'artiste |
| Puces | gap 4, à la ligne : `×n` portés (FT-065/080), langue (`FR` / « **EN seulement** »), cadre (« Cadre inversé »…), « **Basse déf.** » (puce `wa`) |
| Note (L2) | condition FT-080 inchangée (l'impression choisie n'existe qu'en anglais, langue du groupe non anglaise) : icône alerte `wa` + « **CMM 641 n'existe pas en français : la carte reste en anglais. Les impressions marquées FR existent en français.** » ui 14, au pied du panneau, marge 28 ; elle quitte la fin de la bande |

Disparaissent : « 1 exemplaire », les séparateurs verticaux, l'étiquette
« Sélectionnée » posée sur l'image, les `×n` posés sur l'image, le badge
basse définition posé sur l'image. Inchangés : « Revenir à Scryfall »,
« Tout regrouper », états chargement / échec, dépôt d'image, loupe au
survol de l'image.

### Vue grande carte (A3)

| Élément | Rendu |
|---|---|
| Voile | `scrim` sur toute la page sous la barre de marque ; un clic ferme |
| Groupe | `Row` centrée, gap 28 : flèche ← (40 × 40, fond `sf`), image, colonne, flèche → ; réduit à la fenêtre (`FittedBox`) |
| Image | 400 × 559, rayon `ForgeRadius.card` (pivot : 18 dans la maquette), ombre `ForgeShadow` ; chargement / échec / basse déf. inchangés |
| Colonne | 250 de large, marge 18, fond `sf`, filet 1 `fg1`, gap 10 |
| Titre | ui 20 w700, interligne 1,2 ; autre face ui 14 `fg3` dessous (double face) |
| Code | mono 12 `fg1` « **MH3 275 · 2024 · EN** » (code · année · langue) ; puce de cadre si cadre spécial |
| Faces | segment Recto / Verso + touches ↑ ↓, si la carte a un verso (inchangé) |
| Illustration | « **Illustration : Randy Vargas** » ui 14 `fg3` ; design perso : « Perso · nom » |
| Image | ui 14 `fg3` : « **Image haute définition** » ; basse déf. : « **Image basse définition** » + note `wa` FT-079 ; design : « Design perso · 1200 × 1680 » |
| Filet | 1 `bd` |
| Compteur | mono 12 `fg3` « **impression 3 / 6** » ; mode cartes « **carte 3 / 18** » |
| Actions (impressions) | « **Utiliser cette impression** » (`ForgePrimaryButton.screen`, pleine largeur) si elle n'est pas la sélectionnée, sinon étiquette « Sélectionnée » ; « **Retour aux impressions** » (`.screen`, pleine largeur) |
| Action (cartes) | « **Changer d'impression** » (`.screen`, icône) si la carte a des impressions |
| Touches | ui 12 `fg3` : ← → « **changer d'impression** » (cartes : « **changer de carte** ») ; Échap « **fermer, sans rien appliquer** » (cartes : « **fermer** ») |

Disparaissent : la boîte 760 × 571, la croix, la pastille « Non appliquée »,
le tableau Impression / Langue / Artiste / Exemplaires / Image, la source et
la taille Scryfall. Clavier inchangé : ← →, ↑ ↓, Échap, Entrée ; **Espace
n'ouvre pas la vue**.

### Copy figée

« Mes designs », « Langue préférée », « Copier la decklist », « Decklist
copiée », « Decklist copiée — collez-la dans Moxfield, Archidekt… »,
« Appliquer à », « sur N », « Langue », « N impressions », « Sélectionnée »,
« EN seulement », « Basse déf. », « X n'existe pas en <langue> : la carte
reste en anglais. Les impressions marquées <TAG> existent en <langue>. »,
« Illustration : … », « Image haute définition », « Image basse
définition », « impression i / n », « carte i / n », « changer
d'impression », « changer de carte », « fermer, sans rien appliquer »,
« fermer », « Utiliser cette impression », « Retour aux impressions »,
« Changer d'impression », « n × CODE · m × CODE ».

### Copy interdite (desktop, Aperçu)

« ×2 · upscayl-standard-4x » (bandeau), « 1 exemplaire », « pas en FR »
(desktop), « Non appliquée », « Exemplaires », « Artiste », « Scryfall png »,
« Impression 3 / 6 », « Carte 3 / 18 », « Impression voisine », « Carte
voisine », « 4 = 2 + 2 ».

## Invariants de cohérence

- La decklist copiée est exactement `state.input.text`, celle que Forger
  lira et que Terminé copiera.
- Le cubit ne change pas : la recomposition ne touche que les widgets et
  la copy.
- L'orange (`pr`) ne sert qu'à Forger, « Utiliser cette impression » et au
  filet de la carte ouverte dans la grille.
- Le mobile ne change pas (widgets `Mobile*`, `notInLanguage` gardé pour
  lui).

## Critères d'acceptation

- [x] AC-1 Bandeau : ligne sans cadre, nom mono, « — 20 lignes, 22
      cartes », « Mes designs » (28, sans compteur), « Langue préférée » +
      puce ; plus de « upscayl-standard-4x » ; l'interrupteur FT-060 reste.
- [x] AC-2 Tuile : nom 14 normal, `×n` encre sur papier, ⧉ papier, carré
      modifiée 6 × 6, puce de langue (`FR`, `EN` ambre), pas de filet au
      repos, filet orange autour de la carte ouverte ; grille 16 × 12.
- [x] AC-3 Carte répartie : filet `fg3` sans fond, légende « 2 × 2ED 162 ·
      2 × STA 42 » + point modifiée.
- [x] AC-4 Pied : « Copier la decklist », « Retour », « Forger » en 40 ;
      un clic copie `input.text` (après un changement d'impression, la
      decklist réécrite), libellé « Decklist copiée » et toast 2 s ; web
      inchangé.
- [x] AC-5 En-tête du panneau : 54, nom 20 gras, nom imprimé à côté,
      compteur « Appliquer à · sur N » si qté > 1, sélecteur de langue en
      champ, « 6 impressions », croix ; plus de « 1 exemplaire » ni de
      séparateurs ; filet haut `fg1`, hauteur 344 (pivot).
- [x] AC-6 Bande : 136 × 190, légende code + année, artiste ou
      « Sélectionnée » sous la légende, puces (`×n`, `FR` / « EN
      seulement », cadre, « Basse déf. ») ; rien posé sur l'image hors
      loupe.
- [x] AC-7 Note de langue : impression choisie seulement en anglais sous
      préférence française → note au pied du panneau, panneau en 386 ;
      sinon pas de note, 344.
- [x] AC-8 Grande carte : voile, image 400 × 559, colonne 250 (titre, code
      · année · langue, illustration, image, compteur « impression 3 / 6 »,
      actions, touches) ; mode cartes et faces conservés ; pas de croix ni
      de tableau ; ← → Échap Entrée inchangés, Espace n'ouvre rien.
- [x] AC-9 Non-régressions : web (bandeau et pied web), mobile, FT-065
      (portées en tête, regrouper), FT-077 (revenir à Scryfall, dépôt),
      FT-079/080 (langue), FT-084 (loupe), FT-060 (couleurs d'impression).
- [x] AC-10 Garde-fous et captures : fichiers recomposés dans
      `_recomposed` (échelle) et listes de jetons ; captures A1, A2, A3,
      P2, L2 sombre et clair dans `refs/maquette/qa/ft098/`.
- [x] AC-11 Qualité : format sans changement, analyse au niveau de base,
      suite verte (hors dette « Kill »), builds macOS debug et web.

## Cible de convergence

Captures de `tool/qa/ft098_apercu_captures_test.dart` comparées aux plans
A1, A2, A3, P2, L2 : même structure, mêmes textes, mêmes tailles de texte et
d'éléments ; écarts tolérés : images de cartes (fixtures), barre de
défilement native, données non dessinées.

## Arbitrages de l'agent (validés par Matéo le 2026-12-09)

1. Le sélecteur de langue reste dans l'en-tête même sous une préférence
   anglaise (A2 ne le dessine pas) : la langue par carte (FT-080) est une
   décision livrée.
2. Hauteur + 42 seulement avec la note (L2) ; P1 dessine 372 sans note
   visible : 344 suffit à trois lignes sous l'image.
3. Pas de croix dans la grande carte : Échap, clic sur le voile et « Retour
   aux impressions » ferment (en mode cartes : Échap et le voile).
4. Impression déjà sélectionnée dans la grande carte : étiquette
   « Sélectionnée » à la place de « Utiliser cette impression ».
5. « Image haute définition » remplace la source et la taille (Scryfall png,
   Gatherer) : la maquette ne nomme pas la source.
6. Le toast L1 (« 16 cartes en français, 2 restées en anglais ») n'est pas
   fait : le pied FT-079 donne déjà le compte et « Voir ».
7. « Mes designs » perd son compteur (la maquette n'en a pas) ; la
   bibliothèque l'affiche.
8. Le nom et l'année de l'extension (« Outlaws of Thunder Junction
   2024 ») quittent la grande carte : seule l'année reste, sur la ligne de
   code.
9. Les tuiles d'une carte répartie n'ont plus leur code (P2) : la légende
   « 2 × 2ED 162 · 2 × STA 42 » les nomme.

## Preuve du rouge (P3, 2026-12-09)

`flutter test test/features/forge/presentation/preview_view_test.dart`
(commit 66996e0) : compilation en échec, 23 symboles absents —
`ForgeKeys.previewBar`, `previewLanguage`, `previewBack`, `printingsPanel`,
`printingsHeader`, `zoomColumn`, `cardQty`, `cardGroupOutline`,
`printingImage` ; `splitCodesLegend`, `notInLanguageChip`, `lowResChip`,
`fallbackPanelNote`, `zoomIllustration`, `zoomHighRes`, `zoomLowRes`,
`zoomPrintingCount`, `zoomCardCount`, `zoomStepPrinting`, `zoomStepCard`,
`zoomEscapePrinting`, `zoomEscapeCard`, `zoomCodeLine`. Le garde-fou
d'échelle, étendu aux six fichiers, échoue sur `preview_view.dart` absent.

## Journal de pivot

| Date | Écart | Raison |
|---|---|---|
| 2026-12-09 | Panneau 344 au lieu de 330 (386 avec la note) | à 330, la 3ᵉ ligne sous l'image (puces) est coupée et la barre de défilement la recouvre ; la maquette déborde aussi (259 de place pour 263) |
| 2026-12-09 | Note de langue : condition FT-080 gardée (impression seulement en anglais), texte de la maquette, au pied du panneau | règle 2 ; l'ancienne note en fin de bande et sa phrase « X existe en français — cliquez-la » disparaissent (`onlyEnglishNote` retiré) |
| 2026-12-09 | Sélecteur de langue : contenu FT-080 inchangé (« EN Anglais · préférée ») au lieu de « Français (préférée) » | règle 2 ; seul l'habillage (libellé « Langue », champ 32) suit la maquette |
| 2026-12-09 | Grande carte : rayon `card` (4) au lieu de 18 | la charte FT-091 n'a que trois rayons (0, 4, pilule) ; le garde-fou refuse un rayon littéral |
| 2026-12-09 | `ForgeSecondaryButton.bar` (28, marges 10) ajouté | « Mes designs » de A1 ; le bouton libre restait à 48 (cible Material) |
| 2026-12-09 | `CopiedToast` sorti de `done_view.dart` | partagé par Terminé et l'Aperçu |
| 2026-12-09 | Tuiles d'une carte répartie sans code | P2 ; légende du cadre |
| 2026-12-09 | Tests resynchronisés : `card_zoom_test` (compteurs en minuscules, plus de ✕ ni de tableau, 400 × 559, réduction au plus petit facteur), `card_language_panel_test` (« Langue préférée » aussi dans le bandeau, « EN seulement », note), `language_widgets_test` (recherche dans `SettingsPanel`), `forge_page_test` (légende répartie, plus de « 1 exemplaire », clic sur la tuile) | copy et mise en page figées par la spec |
| 2026-12-09 | Lignes souples (`Flexible`) dans le pied, le bandeau, les puces et les faces de la grande carte ; marge de 4 dans le calcul de largeur de l'en-tête | la police de test (Ahem) est plus large ; aucun débordement en rendu réel |

## Validation finale / preuves

- Tests FT-098 : `preview_view_test.dart`, 14 tests verts (2 de format, 12
  d'écran).
- Suite : `flutter test` → « +1693 -1 », le seul échec est la dette connue
  « AC-7 - Kill » (`process_upscale_runner_test.dart`, échoue aussi sur
  main).
- Format : « Formatted 462 files (0 changed) ».
- Analyse : « 141 issues found », toutes `deprecated_member_use` (base 137
  + 4 fichiers qui importent material : `preview_view.dart`,
  `copied_toast.dart`, `preview_view_test.dart`, le banc de captures).
- Builds : `flutter build macos --debug` et `flutter build web` OK.
- Captures (`tool/qa/ft098_apercu_captures_test.dart`, 960 × 680, polices
  embarquées) : `refs/maquette/qa/ft098/{a1-grille,a2-impressions,
  a3-grande-carte,p2-repartie,l2-langue}-{dark,light}.png`, comparées aux
  plans A1, A2, A3, P2, L2 : structure, textes et tailles conformes ; écarts
  du journal seulement.

| Date | Verdict | Par | Réserves |
|---|---|---|---|
| 2026-12-09 | **GO** (AC-1 à AC-11) | agent | Fenêtre réelle non vue |

### Clôture (P7, 2026-12-09)

Matéo a validé les neuf arbitrages (« Yes, FT-099 »). Lot suivant : FT-099,
designs perso et jetons desktop. Non fusionné dans main : la branche
`ft/maquette-forge` porte les lots à la suite.
