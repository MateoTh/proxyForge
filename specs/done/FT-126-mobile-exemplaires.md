---
id: FT-126
title: "Aperçu mobile et web étroit : exemplaires en éventail, feuille du choix des arts refaite (rangée des exemplaires, filtres, catégories empilées, « Appliquer aux N exemplaires »), jetons en éventail ; retrait du compteur « Appliquer à n sur N » et de « Tout regrouper »"
status: done
priority: high
assigned_to: "Matéo"
assigned_agent: "claude"
depends_on: [FT-122, FT-123, FT-124, FT-125, FT-102, FT-103, FT-086]
evolves: "FT-102 (feuille des impressions mobile), FT-103 (jetons mobiles), FT-065 (répartition mobile : compteur, cadre de carte répartie)"
created: 2026-12-14
updated: 2026-12-14
started: 2026-12-14
completed: 2026-12-14
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-126 : Le choix des arts sur téléphone

> **Spec validée par Matéo le 2026-12-14**, avec ses cinq écarts. Arbitrages
> du 2026-12-14 (feuille à 83 %, Langue en tête de la partie qui défile,
> case vide gardée) : voir « Décisions ».
>
> Cinquième et dernière spec du chantier « choix des arts », sur
> `ft/choix-des-arts` (FT-122 à FT-125 clos). La fusion dans `main` vient
> après FT-126, sur le mot de Matéo.

## Contexte

FT-122 à FT-125 ont refait le choix des arts sur desktop et web large. Le
téléphone et le web étroit (mêmes écrans, FT-086) gardent l'ancien
fonctionnement (FT-102, FT-103, FT-065) :

- la grille montre une carte en plusieurs exemplaires comme une tuile `×N`,
  ou, si elle est répartie, un cadre de carte répartie (`MobileCardGroupFrame`) ;
- toucher une carte l'ouvre **en entier** dans une feuille basse : ligne
  Langue, compteur « Appliquer à n sur N », « Tout regrouper », puis une
  bande horizontale (designs, impressions) ;
- les jetons ont une tuile par art avec sa case et son compteur, et
  s'ouvrent en entier (scission `_replaceToken`, FT-113 AC-9).

La maquette (écrans JA à JF2, section « Mobile (390 × 844) ») remplace tout
cela. Écart avec le script Python : aucun (pas d'Aperçu dans le script).

## Décisions de Matéo (à ne pas rouvrir)

Celles de FT-122 à FT-125 restent. S'y ajoutent :

| Date | Décision |
|------|----------|
| 2026-12-14 | **Feuille comme la maquette** : environ 83 % de l'écran (701 px sur 844). Haut fixe : nom, rangée des exemplaires, filtres ; milieu qui défile ; bouton « Appliquer aux N exemplaires » fixe en bas. |
| 2026-12-14 | **Langue et « Revenir à Scryfall » en tête de la partie qui défile**, juste avant « Cet exemplaire » ; le haut fixe reste celui de la maquette. |
| 2026-12-14 | **Grille : la case vide est gardée** (décision du 2026-12-14 confirmée après le retour d'essai de FT-125) : un éventail prend sa propre rangée ; une carte seule placée juste avant reste seule sur la sienne. |

## Objectif

Sur téléphone et web étroit, choisir l'art exemplaire par exemplaire comme
sur desktop : éventail dans la grille, feuille avec la rangée des
exemplaires, les filtres et les catégories, « Appliquer aux N
exemplaires » ; jetons dans la même logique ; puis retirer pour de bon le
compteur « Appliquer à n sur N », « Tout regrouper » et le cadre de carte
répartie, qui ne servent plus nulle part.

## Hiérarchie des sources

| Rang | Source | Référence |
|------|--------|-----------|
| 1 | Spec active | ce fichier |
| 2 | Demande produit | carte « Refonte du choix des arts » du coffre, décisions ci-dessus |
| 3 | UX / maquette | `refs/choix-des-arts/` : JA à JF2 (sombre, clair), section « Mobile (390 × 844) » du `.md` ; prototype pour le comportement |
| 4 | Specs précédentes | `specs/done/FT-122-…` à `FT-125-…` ; FT-102, FT-103, FT-086 pour le mobile |

## Référence design canonique

| Écran | Référence | Usage |
|-------|-----------|-------|
| Grille | JA : Kambal seul (case vide à droite), Plains ×11 en éventail sur toute la largeur, Lightning Bolt ×4 | grille |
| Un exemplaire ouvert | JB : « Exemplaire 1 / 11 », rangée des 11 exemplaires, filtres, Cet exemplaire + Importer une image, Impressions en grille de 3 | feuille |
| Déjà appliqués | JE : « Exemplaire 8 / 11 », Déjà appliqués (BLB 262 ×4, DSK 272 ×3) ; JC : la même catégorie repliée | feuille |
| Appliquer à tous | JD : après « Appliquer aux 11 exemplaires » | feuille |
| Filtres | JF : un filtre coché ; JF2 : aucun résultat | feuille |

Mesures relevées sur la maquette (390 × 844) :

| Zone | Mesure |
|------|--------|
| Feuille | haut à 143 px du haut de l'écran, 701 de haut |
| En-tête | nom 20 gras, fermeture 44 × 44 |
| Ligne des exemplaires | « Exemplaire **8** / 11 » 14, « touchez un exemplaire pour le choisir » 12 `fg3` ; vignettes 28 × 39, écart 4, défilement horizontal ; l'exemplaire ouvert cerné |
| Filtres | boutons de 36 de haut ; nombre « 12 impressions » 12 dessous |
| Partie qui défile | « Cet exemplaire » 14 gras, vignette 64 × 89 + code ; bouton « Importer une image » 44 de haut ; en-têtes de catégorie 36 (chevron, titre 14 gras, nombre 12, précision) ; Déjà appliqués : vignettes 64 × 89 avec `×n` ; Impressions : grille de 3, vignettes 111 × 155, code et année, artiste, cadre |
| Bas | bouton « Appliquer aux 11 exemplaires » pleine largeur, zone de 89 |
| Éventail de la grille | toute la largeur : tuile 173 + décalage `(largeur − tuile) / (N − 1)` (Bolt ×4 : 61,7 ; Plains ×11 : 18,5 ; ×2 : côte à côte) |

## Contrat UI / copy / responsive

### Grille

| Élément | Contrat |
|---------|---------|
| Carte en 1 exemplaire | tuile simple, inchangée (FT-102) |
| Carte en N ≥ 2 exemplaires | éventail (`CardFan` de FT-122) sur sa propre rangée, étalé sur toute la largeur : décalage `(largeur − tuile) / (N − 1)` ; sous 12 px, segments passant à la ligne (règle de FT-122) |
| Légende | nom ; code seul pour un art (« OTJ 272 ») ; « 4 × BLB 262 · 3 × DSK 272 » pour plusieurs arts (FT-125, retour d'essai) ; point « modifiée » |
| Case vide | une carte seule juste avant un éventail reste seule sur sa rangée (décision) |
| Toucher | une tranche ouvre la feuille sur cet exemplaire ; une tuile simple l'ouvre sur son seul exemplaire |
| Cadre de carte répartie | retiré |

### Feuille

| Zone | Contrat |
|------|---------|
| Hauteur | hauteur de l'écran − 143 (701 sur 844) |
| En-tête (fixe) | nom de la carte, × |
| Exemplaires (fixe, N ≥ 2) | « Exemplaire k / N » et « touchez un exemplaire pour le choisir » ; rangée des vignettes de tous les exemplaires (art porté), l'ouvert cerné de l'accent ; toucher une vignette ouvre cet exemplaire ; la rangée défile pour garder l'ouvert visible |
| Filtres (fixe) | barre de FT-124 (Pleine illustration, Extension, Artiste ou Illustrateur, Tout retirer), nombre « n impressions » ou « n impressions sur N » dessous ; listes en menu sous le bouton, recherche au-delà de 10 valeurs |
| Partie qui défile | 1. ligne Langue (FT-102 MB9 : champ, liste qui remplace la feuille) et « Revenir à Scryfall » si un design est porté ; 2. « Cet exemplaire » (vignette 64 × 89, code) + « Importer une image » (feuille Photothèque / Fichier / Mes designs, FT-102) ; 3. Designs perso ; 4. Déjà appliqués (« aux autres exemplaires », vignettes 64 × 89 avec `×n`) ; 5. Impressions (grille de 3, 111 × 155, code et année, artiste, cadre, « Sélectionnée ») |
| Catégories | repliables : dépliée, chevron vers le bas ; repliée, seule la ligne de titre avec chevron vers la droite ; une catégorie vide n'apparaît pas ; l'état replié est celui du desktop (retenu pendant la session) |
| Toucher un art | change l'exemplaire ouvert seul (impression, design, art de « Déjà appliqués » : art exact, FT-123) |
| Bas (fixe, N ≥ 2) | « Appliquer aux N exemplaires » pleine largeur ; désactivé si tous portent déjà l'art de l'exemplaire ouvert |
| Après « Appliquer aux N » | les exemplaires touchés cernés 300 ms (s'ils sont visibles) ; message « … appliquée aux N exemplaires de Plains · Annuler » 6 s, au-dessus du bouton |
| États | chargement, indisponible (« Réessayer »), aucun résultat (« Retirer les filtres ») dans la catégorie Impressions (FT-123, FT-124) |
| Note basse définition | « Imprimer en anglais » (FT-102) gardée, en fin de partie qui défile |
| N = 1 | ni ligne des exemplaires, ni « Déjà appliqués », ni bouton du bas |
| Pas de survol | pas de « Aux N » sur les vignettes (maquette) |

### Jetons (section en fin de grille)

| Mode | Contrat |
|------|---------|
| Simple face | un éventail par jeton dès 2 exemplaires, étalé sur sa rangée comme une carte ; une case (tous les exemplaires) et un compteur (« + » ajoute l'art du dernier, « − » retire le dernier, jamais sous 1) par éventail ; un éventail décoché grisé, après les cochés ; 1 exemplaire : tuile actuelle (FT-103) |
| Recto-verso | paires inchangées (tuiles `×n`, case, compteur, « Au dos de ») ; toucher une paire ouvre le premier exemplaire de son recto qui porte cet art |
| Feuille d'un jeton | la même que pour une carte |
| « Au dos de » | feuille actuelle, inchangée |

### Web étroit

Mêmes écrans que le téléphone (FT-086). Pas de survol, pas de raccourcis
clavier ajoutés.

### Copy

Textes de la maquette (« Exemplaire 8 / 11 », « touchez un exemplaire pour
le choisir », « Appliquer aux 11 exemplaires ») et de FT-122 à FT-125.
Disparaissent du mobile : « Appliquer à n sur N », « Tout regrouper »,
l'aide de la bande (« Faites défiler … ») et la note de répartition
(« n sur N passeront en … »).

## Invariants de cohérence

- Le total d'exemplaires ne change jamais dans la feuille (seul le compteur
  d'un jeton le change).
- Un toucher sur un art ne change que l'exemplaire ouvert.
- Desktop et mobile partagent l'état (`openCopy`, filtres, repli, undo) :
  même cubit, mêmes méthodes.

## Domaine et état

| Élément | Contrat |
|---------|---------|
| Cubit | le mobile appelle `openCopy`, `openFirstCopy`, `selectVariant`, `selectDesign`, `applyArtToCopy`, `applyToAllCopies`, `setFullArtFilter` / `setSetFilter` / `setArtistFilter` / `clearFilters`, `toggleCategory`, `setTokenGroupEnabled`, `stepTokenGroup` (déjà là) |
| Retirés | `setApplyCount`, `regroupOpen`, `PreviewState.applyCount` / `applyTo` s'ils ne servent plus ; `_replaceToken` et la réécriture d'une carte ouverte en entier s'ils ne servent plus ; paramètres `onApplyCount` / `onRegroup` du panneau desktop |

## Critères d'acceptation

- [ ] AC-1 Grille : une carte en N ≥ 2 exemplaires est un éventail sur sa
      rangée, étalé sur toute la largeur ; légende en code seul ou en
      codes répartis ; une carte seule avant lui reste seule.
- [ ] AC-2 Toucher : une tranche ouvre la feuille sur cet exemplaire ; une
      tuile simple sur son exemplaire.
- [ ] AC-3 Haut fixe : nom, ×, « Exemplaire k / N », rangée des
      exemplaires (toucher = changer d'exemplaire), filtres et nombre.
- [ ] AC-4 Partie qui défile : Langue et « Revenir à Scryfall », Cet
      exemplaire + Importer une image, Designs perso, Déjà appliqués,
      Impressions en grille de 3 ; catégories repliables.
- [ ] AC-5 Choix : toucher un art change l'exemplaire ouvert seul.
- [ ] AC-6 « Appliquer aux N exemplaires » : fixe en bas, change tous les
      exemplaires, « Annuler » 6 s ; désactivé si tous pareils ; absent
      pour 1 exemplaire.
- [ ] AC-7 Hauteur : écran − 143 ; la partie du milieu défile.
- [ ] AC-8 États : chargement, indisponible, aucun résultat.
- [ ] AC-9 Jetons : éventail en simple face avec case et compteur ;
      recto-verso inchangé ; feuille d'un jeton identique.
- [ ] AC-10 Retraits : plus de compteur « Appliquer à n sur N », de
      « Tout regrouper » ni de cadre de carte répartie, sur mobile comme
      sur desktop ; code mort retiré.
- [ ] AC-11 Web étroit : mêmes écrans (essai à 390 de large).
- [ ] AC-12 Captures (QA) : cinq jeux × deux thèmes à 390 × 844 (grille,
      un exemplaire ouvert, Déjà appliqués à trois arts, un filtre, jetons
      en éventail) ; plus 360 × 640, Magic sombre.
- [ ] AC-13 Essai réel par Matéo : simulateur iPhone et web étroit.

## Cible de convergence

```
presentation/mobile/screens/mobile_preview_screen   grille en éventails,
                                  ouverture par exemplaire, cadre retiré
presentation/mobile/widgets/printings_sheet         feuille refaite
                                  (haut fixe, catégories, bouton du bas)
presentation/mobile/widgets/mobile_token_section    éventails en simple face
presentation/cubit/forge_cubit, forge_state         compteur et
                                  regroupement retirés
presentation/widgets/printings_panel                onApplyCount / onRegroup
                                  retirés
```

## Fichiers impactés (prévision)

| AC | Fichier | Action |
|----|---------|--------|
| 1, 2 | `mobile/screens/mobile_preview_screen.dart` | éventails, ouverture |
| 1 | `mobile/widgets/mobile_card_tile.dart` | `MobileCardGroupFrame` retiré |
| 3–8 | `mobile/widgets/printings_sheet.dart` (+ widgets de catégorie) | feuille |
| 9 | `mobile/widgets/mobile_token_section.dart` | éventails de jetons |
| 10 | `cubit/forge_cubit.dart`, `cubit/forge_state.dart`, `widgets/printings_panel.dart`, `forge_page.dart`, `mobile/mobile_forge_page.dart` | retraits |
| — | `mobile/mobile_keys.dart`, `mobile/mobile_formats.dart` | clés et textes |

## Précédents réutilisés

`CardFan` (FT-122), `CopySlots`, catégories (FT-123), `ArtFiltersBar`
(FT-124), section Jetons en éventail (FT-125), ligne Langue et feuille
Importer (FT-102), `UndoBanner`.

## Scénarios BDD de cadrage

```gherkin
Scénario: un exemplaire change d'art sur téléphone
  Étant donné 11 Plains (OTJ) 272 sur un écran de 390 × 844
  Quand je touche la 8e tranche de l'éventail
  Alors la feuille s'ouvre sur « Exemplaire 8 / 11 »
  Quand je touche BLB 262 dans Impressions
  Alors seul l'exemplaire 8 passe en BLB 262

Scénario: changer d'exemplaire dans la feuille
  Quand je touche la 3e vignette de la rangée des exemplaires
  Alors la feuille montre « Exemplaire 3 / 11 » sans se fermer

Scénario: appliquer à tous
  Quand je touche « Appliquer aux 11 exemplaires »
  Alors les 11 portent l'art de l'exemplaire ouvert
  Et « Annuler » est proposé 6 s

Scénario: carte seule avant un éventail
  Étant donné Kambal ×1 puis Plains ×11
  Alors Kambal est seul sur sa rangée et l'éventail de Plains sur la suivante
```

## Tests requis

| Fichier lib | Fichier de test | Cas |
|-------------|-----------------|-----|
| grille mobile | `test/features/forge/presentation/mobile/mobile_copies_test.dart` | AC-1, AC-2, AC-9 |
| feuille | `test/features/forge/presentation/mobile/mobile_sheet_copies_test.dart` | AC-3 à AC-8 |
| retraits | tests existants adaptés (FT-065, FT-102, FT-103, FT-113) | AC-10 |
| web étroit | `mobile_sheet_copies_test` à 390 en web | AC-11 |

## Matrice AC → tests → preuves

| AC | Tests | Preuves |
|----|-------|---------|
| 1, 2, 9 | `mobile_copies_test` | P6 |
| 3–8, 11 | `mobile_sheet_copies_test` | P6 |
| 10 | suite adaptée | P6 |
| 12 | `tool/qa/ft126_mobile_captures_test.dart` | `refs/choix-des-arts/qa/ft126/` |
| 13 | — | mot de Matéo |

## Écarts à la maquette (validés par Matéo le 2026-12-14)

1. **Légende en code seul** (« OTJ 272 ») au lieu de « 11 exemplaires ·
   OTJ 272 », comme sur desktop depuis le retour d'essai de FT-125.
2. **Ligne Langue et « Revenir à Scryfall »** en tête de la partie qui
   défile (décision du 2026-12-14) ; la maquette ne les montre pas.
3. **Listes Extension et Artiste** en menu sous le bouton, avec recherche
   (comme sur desktop) ; la maquette ne montre pas une liste ouverte sur
   téléphone.
4. **Message « Annuler »** au-dessus du bouton du bas ; la maquette ne le
   place pas sur téléphone.
5. **Jetons en éventail sur téléphone** avec case et compteur (règles de
   FT-125) ; la maquette ne montre pas de jeton sur téléphone.

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts annoncés |
|------|---------------------|-------------------|------------------|
| 2026-12-14 | FT-065 (mobile) : compteur « Appliquer à n sur N », « Tout regrouper », cadre de carte répartie | choix par exemplaire, « Appliquer aux N exemplaires » | tests mobiles de FT-065 réécrits ou retirés, commentés « FT-126 » |
| 2026-12-14 | FT-102 : feuille basse à bande horizontale, aide de la bande | feuille haute, catégories empilées, impressions en grille de 3 | tests de `mobile_artworks_test`, `mobile_preview_test`, `mobile_card_language_test` adaptés |
| 2026-12-14 | FT-103 / FT-113 AC-9 (mobile) : tuile par art, jeton ouvert en entier | éventail par jeton, ouverture par exemplaire | tests des jetons mobiles adaptés |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| Affichage progressif des impressions | carte « À trier » du coffre | hors chantier | |
| Le test « AC-7 Kill » échoue déjà sur `main` | constat avant FT-122 | hors chantier | |

## Validation finale / preuves

- [x] `dart format .` — `Formatted 667 files (0 changed)`
- [x] `flutter analyze` — `191 issues found`, toutes des infos (import
      `material.dart` déprécié), 0 erreur, 0 avertissement
- [x] `flutter test` — `+2729 -1: Some tests failed` ; le seul échec est
      « AC-7 - Kill » (`process_upscale_runner_test`), déjà rouge sur `main`
- [x] Design canonique figé (`refs/choix-des-arts/`)
- [x] QA exécutée — 51 captures (`tool/qa/ft126_mobile_captures_test.dart`,
      `+51: All tests passed!`, aucune exception de rendu)

### Captures (`refs/choix-des-arts/qa/ft126/`)

| Écran | Jeux × thèmes | Constat |
|-------|---------------|---------|
| JA grille | 5 × 2 | Kambal seul sur sa rangée ; Nadier ×11 en éventail sur toute la largeur (trois arts), badge ×11, « 4 × CMM 641 · 3 × MH3 275 · 4 × CMR 136 » |
| JB exemplaire ouvert | 5 × 2 | feuille 701 de haut ; « Exemplaire 8 / 11 » et sa vignette cernée de l'accent du jeu ; filtres (case, Extension, Artiste ou son nom selon le jeu), « 6 impressions » dessous ; Langue en tête ; Cet exemplaire CMR 136 + Importer une image ; « Appliquer aux 11 exemplaires » fixe en bas |
| JE Déjà appliqués | 5 × 2 | CMM 641 ×4, MH3 275 ×3 (vignettes 64 × 89, code et ×n) ; Impressions en grille de 3 (code, année, artiste) |
| JF filtre | 5 × 2 | artiste actif (« Randy Vargas » sur le bouton), « 5 impressions sur 6 » |
| Jetons | 5 × 2 | simple face : Treasure ×3 en éventail pleine largeur, case, « 2 × TAFR 15 · 1 × TCLB 2 », compteur tactile 3 ; Soldier en tuile simple |
| 360 × 640 | Magic sombre | feuille 497 ; la rangée des exemplaires et celle des filtres défilent à l'horizontale ; rien ne déborde |

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-12-14 | En attente de l'essai réel (AC-13) | aucun | bded72d (code), QA ensuite |
| 2026-12-14 | **GO** — essai réel validé par Matéo (« Je valide FT-126 », simulateur iPhone 17 et web étroit) | aucun | 32f4e6d |

## Réalisation (P5)

- Grille : un éventail (`CardFan`) occupe sa rangée, étalé sur toute la
  largeur (pas `(largeur − tuile) / (N − 1)`) ; sous 12 px les exemplaires
  passent en segments (`PreviewGrid.fanMinStep`). Légende partagée avec le
  desktop (`PreviewGrid.legendOf`). Toucher une tranche ouvre cet
  exemplaire ; une tuile simple s'ouvre sur son premier exemplaire
  (`openFirstCopy`).
- Feuille : `CustomScrollView` ; la grille des impressions est construite
  rangée par rangée (une carte de base en a des centaines). Vignettes de
  64 de large : code seul, ni année ni cadre (`BandTileSize` < 90) ;
  « Déjà appliqués » note « ×n ».
- La rangée des filtres défile à l'horizontale quand elle ne tient pas
  (bouton d'artiste actif long, 360 de large), comme sur desktop.
- Jetons : `TokenFan` (public, option tactile : case 44, compteur
  tactile) ; un jeton d'un exemplaire garde sa tuile tactile. En
  recto-verso, les paires restent des tuiles ; l'image ouvre le premier
  exemplaire du recto.
- Plus de clignotement de 300 ms dans la rangée des exemplaires de la
  feuille ; l'éventail de la grille le garde (FT-122).
- `_replaceToken` ne sert plus que de repli pour un jeton sans
  exemplaire (aucun chemin du téléphone ne l'atteint).
- Retraits : `setApplyCount`, `regroupOpen`, `applyCount`,
  `PreviewUndoKind.regrouped`, `MobileCardGroupFrame`, textes et clés du
  compteur, de « Tout regrouper » et de l'aide « balayez … ».
- Tests retirés ou adaptés, commentés « FT-126 (pivot annoncé) » :
  `forge_cubit_test` (5), `forge_cubit_designs_test` (3),
  `forge_cubit_language_test` (1), `forge_cubit_token_designs_test` (groupe
  FT-113 AC-9, 7), `mobile_preview_test` (groupe FT-065 mobile et 3 tests),
  `forge_page_test` (1), `mobile_artworks_test` (1), `formats_test`
  (textes du compteur) ; `mobile_designs_test`,
  `mobile_jetons_reglages_test`, `token_designs_view_test`,
  `token_copies_view_test`, `copies_view_test` adaptés ;
  `forge_tokens_guard_test` : `printings_sheet.dart` ajouté à la liste A
  (contour de l'exemplaire ouvert).

## Hors scope

Vue grande carte sur téléphone (FT-085, à part), glisser-déposer d'un art,
édition du total hors jetons, affichage progressif des impressions,
animation de pivot du chevron.

## Artefacts temporaires

- `refs/choix-des-arts/` : maquette canonique ; reste jusqu'à la fusion,
  puis à ranger ou retirer avec l'accord de Matéo ; captures sous
  `refs/choix-des-arts/qa/ft126/`.
