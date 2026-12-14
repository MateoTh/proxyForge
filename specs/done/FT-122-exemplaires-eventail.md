---
id: FT-122
title: "Aperçu : choisir l'art exemplaire par exemplaire (éventail, « Appliquer aux N exemplaires », Annuler)"
status: done
priority: high
assigned_to: "Matéo"
assigned_agent: "claude"
depends_on: [FT-009, FT-064, FT-065, FT-077, FT-080, FT-084, FT-098]
evolves: "FT-065 (répartition par compteur), FT-080 (langue par groupe), FT-064 (verso par tuile)"
created: 2026-12-14
updated: 2026-12-14
started: 2026-12-14
completed: 2026-12-14
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-122 : Choisir l'art exemplaire par exemplaire

> **Spec validée par Matéo le 2026-12-14** : arbitrages des points 1 à 8
> (ci-dessous) et **écarts 1 à 8** du § « Écarts validés » (langue à
> l'exemplaire ouvert, loupe sur la dernière tuile, 300 ms, pas de message
> à l'unité, hors connexion, compteur des jetons jusqu'à FT-125).
>
> **Exception accordée par Matéo (2026-12-14)** à « une seule spec dans
> `active/` » : FT-083, FT-117 (reporté), FT-120 et FT-121 y sont encore ;
> FT-122 vit sur sa branche `ft/choix-des-arts`.
>
> Première des **cinq specs** du chantier « choix des arts » (découpage
> validé par Matéo le 2026-12-14), toutes sur `ft/choix-des-arts`, une
> ouverte à la fois, **fusion dans `main` seulement après la dernière**.

## Contexte

Demandes de Matéo du 2026-12-12, sur des decks réels :

1. Une carte en plusieurs exemplaires montre **chaque exemplaire**, pour
   choisir un art différent dans un même groupe. Le compteur « Appliquer à n
   sur N » (FT-065) n'est pas compris.
2. Au choix d'un art, un bouton pour l'appliquer à **tous les exemplaires**.
3. Une catégorie « Déjà appliqués » (FT-123).
4. Des filtres sur les impressions (FT-124).

Maquette Claude Design reçue le 2026-12-14, rangée dans
`refs/choix-des-arts/` (README). Claude Design a proposé plusieurs
approches ; Matéo a retenu **l'éventail** (2026-12-14) : à ne pas rouvrir.

Écart avec le script Python : aucun (pas d'Aperçu dans le script).

## Décisions de Matéo (à ne pas rouvrir)

| Date | Décision |
|------|----------|
| 2026-12-13 | Un exemplaire = une tuile. |
| 2026-12-13 | Un clic sur une impression ne change que **l'exemplaire ouvert**. |
| 2026-12-13 | Le compteur « Appliquer à n sur N » et « Tout regrouper » disparaissent (pivot de FT-065 et de l'AC-9 de FT-113). |
| 2026-12-13 | Les jetons et le mobile suivent la même logique (FT-125, FT-126). |
| 2026-12-13 | Les cinq jeux sont couverts ; un filtre sans donnée ne s'affiche pas (FT-124). |
| 2026-12-14 | Présentation des exemplaires : **l'éventail**. |
| 2026-12-14 | **Ordre** : place fixe pendant la session. À l'ouverture de l'Aperçu, les exemplaires sont rangés selon les lignes de la decklist ; changer l'art d'un exemplaire le laisse à sa place (comme le prototype) ; à la prochaine ouverture, l'ordre est recalculé depuis la decklist. |
| 2026-12-14 | **Très nombreux exemplaires** : l'éventail se resserre (30 px, moins si la largeur manque, jusqu'à 12 px par tranche), puis **passe à la ligne** s'il ne tient toujours pas. |
| 2026-12-14 | **Centaines d'impressions** : la bande et les filtres suffisent ; bande construite à la demande, confort mesuré en QA (FT-123, FT-124). |
| 2026-12-14 | **Vignettes d'impression** : on garde **136 × 190** (écart à la maquette, qui dessine 100 × 140). |
| 2026-12-14 | **Clavier** : ← → changent d'exemplaire, Échap ferme ; aucune infobulle. |
| 2026-12-14 | **Limites** : à l'ouverture d'un exemplaire, la grille défile pour que l'éventail reste visible au-dessus du panneau ; sur téléphone, la case vide reste (FT-126). |
| 2026-12-14 | **Repli des catégories** : retenu pendant la session, oublié au lancement suivant (FT-123). |
| 2026-12-14 | **Découpage** : cinq specs sur une branche, fusion après la dernière (ci-dessous). |
| 2026-12-14 | Exception « une seule spec active » accordée pour FT-122. |

## Découpage du chantier (validé 2026-12-14)

| Spec | Contenu | Surfaces |
|------|---------|----------|
| **FT-122** (celle-ci) | modèle des exemplaires, éventail dans la grille, choix par exemplaire, « Appliquer aux N exemplaires » et « Aux N », message « Annuler » 6 s, navigation « Exemplaire k sur N », ← → ; retrait du compteur, de « Tout regrouper » et du cadre de carte répartie | desktop, web large ; cartes |
| FT-123 | panneau en catégories : Cet exemplaire, Importer une image, Designs perso, Déjà appliqués, Impressions ; repli (session) | desktop, web large |
| FT-124 | filtres : pleine illustration (`full_art` ajouté à `Printing`), extension, artiste / illustrateur, recherche dans les listes, état vide ; par jeu | desktop, web large |
| FT-125 | jetons : même logique (pivot de l'AC-9 de FT-113) | desktop, web large |
| FT-126 | mobile et web étroit : feuille, rangée des exemplaires, « Appliquer aux N » fixe | mobile, web étroit |

Ordre : FT-122 → FT-123 → FT-124 → FT-125 → FT-126. Entre deux specs, la
branche peut montrer un état mixte (compteur encore sur mobile et sur les
jetons) : elle n'est **pas fusionnée** avant la fin de FT-126.

## Objectif

1. Domaine pur : les **places des exemplaires** d'une carte (qui porte quel
   art), le passage places → lignes de decklist, et l'inverse.
2. Cubit : ouvrir un exemplaire, naviguer, changer l'art (impression,
   design, retour à Scryfall, langue) **de l'exemplaire ouvert**, appliquer
   à tous, annuler.
3. Grille desktop et web large : l'éventail, à la place de la carte.
4. Panneau desktop et web large : en-tête (navigation, « Appliquer aux N
   exemplaires »), « Aux N » au survol d'une impression, message
   « Annuler » ; plus de compteur pour une carte.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-122-exemplaires-eventail.md` | Source de vérité exécutable |
| 2 | Demande produit | carte « Refonte du choix des arts » du coffre (2026-12-12), décisions ci-dessus | Intention |
| 3 | UX / maquette | `refs/choix-des-arts/proxyforge-refonte-arts.html` + `.md` ; prototype pour le comportement | Figée ci-dessous |
| 4 | Charte | `refs/maquette/forge-1-charte.dc.html` (tokens) ; `refs/maquette/forge-3-desktop-artworks.dc.html` pour ce que la refonte ne redessine pas | Inchangée |
| 5 | Prompt | coffre, `notes/prompt-claude-design-choix-des-arts.md` | Contexte |

## Référence design canonique

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| Grille au repos, éventail | 1280 × 720 (et 960 × 680, 800 × 600) | A ; K « Éventail » | dimensions, copy |
| Un exemplaire ouvert | idem | B ; K « Éventail » (ouvert) | idem |
| Art différent pour un exemplaire | idem | C ; K (« un exemplaire différent, point modifiée ») | idem |
| Appliquer aux N : avant, pendant, après | idem | D1, D2, D3 ; K (« tous cernés », en-tête désactivé) | idem |
| Cas limites | idem | H1 (un exemplaire), H2 (double face), H3 (design perso), H4 (langues) | idem |
| Autre jeu | idem | IB (Pokémon, en-tête et grille) | accent du jeu |
| Comportement | — | prototype cliquable en tête de page | ordre, navigation, Aux N, Annuler |
| Bande d'impressions, catégories, filtres | — | **hors FT-122** (FT-123, FT-124) : la bande actuelle reste (FT-065 / FT-098) | — |

## Contrat UI / copy / responsive

### Grille : l'éventail (A, C, K)

| Élément | Contrat |
|---------|---------|
| Carte à N ≥ 2 exemplaires | Un **éventail** de N tuiles, à la place de la carte dans la grille. Exemplaire 1 à gauche, dessous ; exemplaire N à droite, dessus, seul entièrement visible. Décalage **30 px** entre deux tuiles. |
| Largeur | `largeur de tuile + 30 × (N − 1)`. L'éventail occupe `k` cases de la grille, le plus petit `k` dont la largeur le contient ; il est calé à gauche dans ces `k` cases. |
| Resserrement | Si `k` dépasse le nombre de colonnes : l'éventail prend la rangée entière et le décalage devient `(largeur de rangée − largeur de tuile) / (N − 1)`, **jamais sous 12 px**. |
| Passage à la ligne | Si même 12 px ne suffisent pas : l'éventail se coupe en **segments** d'une rangée chacun (décalage ≥ 12 px dans chaque segment, le dernier reprend 30 px s'il a la place). Les exemplaires gardent leur numéro d'un segment à l'autre. Badge `×N` sur le premier segment ; nom et légende sous le dernier. *(Écart : non dessiné, décision de Matéo du 2026-12-14.)* |
| Tranche | Chaque tuile est un bouton, libellé accessible « Plains, exemplaire 3 ». Filet de 1 px couleur `bg` autour de chaque tuile, pour séparer les tranches. |
| Survol d'une tranche | Comme une tuile de la grille aujourd'hui (soulevée de 2 px, FT-098). |
| Exemplaire ouvert | Soulevé de **10 px**, contour **2 px accent** à 1 px de l'image. Jamais coupé, même sur la première rangée. L'ordre d'empilement ne change pas. |
| Badge `×N` | En haut à droite de l'éventail (de la dernière tuile), style du badge `×N` actuel. |
| Badge double face | Sur **chaque** exemplaire, en haut à gauche (22 × 22, FT-064), dans la partie visible de la tranche. Chaque exemplaire se retourne seul. |
| Sous l'éventail | Le nom ; puis la légende : un seul art → « 11 exemplaires · OTJ 272 » ; plusieurs → « 4 × BLB 262 · 3 × DSK 272 · 4 × OTJ 272 », dans l'ordre d'apparition dans l'éventail ; puis le point « modifiée » si la carte diffère de la decklist d'origine (même règle que le pied). Design perso : son nom à la place du code. |
| Carte à 1 exemplaire | Tuile simple, **inchangée**. |
| Retiré | Le cadre de carte répartie (`CardGroupFrame`, légende « 11 = 5 + 6 ») sur desktop et web large. |
| Empilement | L'éventail ne passe jamais au-dessus du panneau ni de la barre du bas. |
| Loupe (FT-084) | Au survol de l'éventail, la loupe s'affiche sur la **dernière** tuile, à sa place habituelle, et ouvre la vue grande carte sur cet exemplaire. *(Écart : la maquette ne branche pas la vue grande carte.)* |
| Glisser-déposer d'une image (FT-077) | Sur une tranche : le design s'applique à **cet exemplaire**. |

### Panneau du bas : en-tête (B, D, K « En-tête »)

| Élément | Contrat |
|---------|---------|
| Ordre | nom de la carte · « ‹ Exemplaire 3 sur 11 › » · (à droite) « Langue » + sélecteur · « Appliquer aux 11 exemplaires » · fermeture. |
| Navigation | « Exemplaire **3** sur 11 » (numéro en gras) entre deux boutons 28 × 28, libellés « Exemplaire précédent » / « Exemplaire suivant ». **Boucle** : après 11 vient 1 (prototype). Absente pour une carte à 1 exemplaire. |
| Appliquer aux N | Bouton secondaire « Appliquer aux 11 exemplaires » : donne à tous les exemplaires l'art de l'exemplaire ouvert (impression, design et langue). **Désactivé** quand tous portent déjà cet art. Absent pour une carte à 1 exemplaire. |
| Retiré pour une carte | Le compteur « Appliquer à [− n +] sur N », « Tout regrouper », la mention « · groupe BLB 262 ». Pour un **jeton**, le compteur reste jusqu'à FT-125. |
| Mention « n impressions » | Retirée de l'en-tête quand un exemplaire est ouvert (la maquette la porte dans la rangée des filtres, FT-124) ; sans elle, l'en-tête tient à 800 × 600. |
| Langue | Le sélecteur s'applique à **l'exemplaire ouvert** seul (H4 : chaque exemplaire garde sa langue). |
| Bande | Celle d'aujourd'hui (FT-065 / FT-098 : impressions portées en tête avec `×n`, séparateur, puis les autres ; designs perso ; tuile « Importer une image ») ; `×n` compte des exemplaires. « Sélectionnée » marque l'art de l'exemplaire ouvert. Vignettes **136 × 190** inchangées. Remplacée par les catégories en FT-123. |
| « Aux N » | Au survol d'une vignette d'**impression** (pas d'un design), bouton « Aux 11 » couleur accent en bas de la vignette ; libellé accessible « Appliquer à tous les exemplaires ». Donne cette impression aux N exemplaires. Absent pour une carte à 1 exemplaire et sur l'impression que tous portent déjà. Pas d'infobulle. |
| Clic sur une impression | L'applique à **l'exemplaire ouvert** seul, tout de suite. Pas de message. |

### Retour visuel et message (D2, D3)

| Élément | Contrat |
|---------|---------|
| Pendant | Tous les exemplaires de la carte sont cernés de **2 px accent** pendant **300 ms**. |
| Après | Message en bas (composant `UndoBanner`) : « BLB 262 appliquée aux 11 exemplaires de Plains » + « Annuler », retiré après **6 s**. Design : « Bolt alter appliquée aux 4 exemplaires de Lightning Bolt ». |
| Annuler | Rétablit la decklist, les arts et les places de chaque exemplaire, et l'exemplaire ouvert. |

### Clavier

| Touche | Effet | Quand |
|--------|-------|-------|
| ← / → | exemplaire précédent / suivant (boucle) | panneau ouvert sur une carte à N ≥ 2, vue grande carte fermée, aucun champ de saisie en focus |
| Échap | ferme le panneau | comportement actuel (FT-027) |

Aucune infobulle, aucun rappel des raccourcis à l'écran.

### Défilement

À l'ouverture d'un exemplaire et à chaque changement d'exemplaire, si
l'éventail n'est pas entièrement visible au-dessus du panneau, la grille
défile pour amener **le haut de l'éventail** (exemplaire ouvert soulevé
compris) en haut de la zone visible (prototype : « reveal »). Le panneau du
bas mesure 344 px : en 1280 × 720 comme en 800 × 600, l'éventail entier ne
tient pas au-dessus de lui ; le haut des tuiles reste donc visible, le bas
passe sous le panneau. Une marge égale à la hauteur du panneau est ajoutée en
bas de la grille pour que la dernière rangée puisse remonter (écart 9).

### Copy interdite

| Libellé à proscrire | Pourquoi | Libellé retenu |
|---------------------|----------|----------------|
| « Appliquer à n sur N », « Appliquer à 6 exemplaires » (infobulle) | compteur retiré | « Appliquer aux 11 exemplaires », « Aux 11 » |
| « Tout regrouper », « Plains regroupé : … », « Groupes fusionnés : … » | retirés | « … appliquée aux 11 exemplaires de Plains » |
| « groupe », « · groupe BLB 262 » | mot évité (prompt) | « exemplaire » |
| « 11 = 5 + 6 » | cadre retiré | « 5 × OTJ 272 · 6 × BLB 262 » |
| « Appliquer à toutes les Plaines » | ne marche pas pour tous les noms | « Appliquer aux N exemplaires » |

## Invariants de cohérence

- Le **total** d'exemplaires d'une carte ne change jamais.
- Les exemplaires qui portent le même art (même impression, même design,
  même langue) forment **une seule ligne** de decklist ; les lignes de la
  carte s'écrivent **à la place** de la ligne d'origine, dans l'ordre
  d'apparition des arts dans l'éventail (`rewriteCardLines`, FT-065).
- Le pied compte les **cartes** modifiées (`modifiedCount`, inchangé).
- L'exemplaire ouvert est toujours repérable : soulevé et cerné dans la
  grille, « Exemplaire k sur N » dans l'en-tête.
- Le panneau ne se referme jamais en changeant d'exemplaire.
- Rien ne dépend de Magic : accent du jeu courant, aucun mot de Magic.

## Modèle des exemplaires (domaine)

Un **art** d'exemplaire est la signature d'un groupe : `(impression
set-numéro, design (id) ou design manquant (nom), langue choisie)`. Elle ne
change pas quand l'Aperçu est reconstruit (contrairement à la clé de groupe,
qui prend `~fr` après résolution).

Les **places** d'une carte sont la liste des arts de ses N exemplaires, dans
l'ordre de l'éventail. Elles vivent dans `PreviewState` (session) pour les
cartes à N ≥ 2, hors jetons.

| Opération (pure, générique) | Règle |
|-----------------------------|-------|
| `initial(groupes)` | `q1` fois l'art du groupe 1, puis `q2` fois celui du groupe 2… dans l'ordre de la grille. |
| `assign(places, i, art)` | la place `i` prend `art` ; les autres ne bougent pas. |
| `assignAll(places, art)` | toutes les places prennent `art`. |
| `lines(places)` | les arts distincts dans l'ordre de première apparition, avec leur nombre : les lignes de la carte. |
| `others(places, i)` | les arts distincts **différents** de celui de la place `i`, avec leur nombre, ordre de première apparition (utilisé par FT-123). |
| `reconcile(places, groupes)` | garde les places si chaque art des groupes y figure autant de fois que sa quantité ; sinon `initial(groupes)`. |

Exemples (prototype) : `initial([OTJ×11])` ; `assign(_, 4, BLB 262)` →
`OTJ OTJ OTJ OTJ BLB OTJ…` (la place 5 seule change) ; `lines` → `[OTJ×10,
BLB×1]` ; places `BLB×4 DSK×3 OTJ×4` → `lines` `[BLB×4, DSK×3, OTJ×4]`,
`others(_, 0)` → `[DSK×3, OTJ×4]`.

## Variantes de domaine

| Entité | Champ / cas | Valeur | Comportement décidé | Preuve |
|--------|-------------|--------|---------------------|--------|
| Carte | total N | 1 | tuile simple, pas de places, pas de navigation ni d'« Appliquer aux N » ; choisir une impression = FT-009 | AC-2, AC-4 |
| Carte | total N | ≥ 2, une ligne | éventail, places `initial` | AC-2 |
| Carte | total N | ≥ 2, plusieurs lignes (déjà répartie, FT-065) | éventail, places selon l'ordre des lignes | AC-2 |
| Carte | sans `oracleId` | — | jamais regroupée (FT-065 AC-2) : chaque ligne est sa propre carte | AC-2 |
| Art | design perso | `perso-<id>` | un art comme un autre ; légende avec le nom du design | AC-5 |
| Art | design manquant | `[perso: nom]` sans image | un art (signature par nom), tuile qui redemande l'image (FT-077) | AC-5 |
| Art | langue | `[fr]` | un art distinct de la même impression en anglais | AC-5 |
| Jeton | toute quantité | — | **hors FT-122** : comportement actuel, compteur compris (FT-125) | AC-2 |
| Surface | mobile, web étroit | — | **hors FT-122** : comportement actuel (FT-126) | — |
| Jeu | Magic, Pokémon, Lorcana, Yu-Gi-Oh!, Riftbound | — | même comportement ; accent du jeu | AC-14 |

## Persistance / offline

Rien de persisté hors la decklist (texte). Les places vivent dans la session
de l'Aperçu et se recalculent à la prochaine ouverture. Hors connexion :
choisir une impression est impossible comme aujourd'hui (bande indisponible),
mais naviguer, appliquer à tous un art déjà porté, choisir un design et
annuler restent possibles.

## Critères d'acceptation

- [x] AC-1 Domaine (`CopySlots`, pur) : `initial`, `assign`, `assignAll`,
      `lines`, `others`, `reconcile` selon le tableau du § Modèle, avec les
      exemples du prototype ; `assign` hors bornes → inchangé ;
      `reconcile` garde des places compatibles et recalcule sinon.
- [x] AC-2 Construction : `11 Plains (OTJ) 272` → places `OTJ×11` ;
      `4 Plains (OTJ) 272` + `Sol Ring` + `7 Plains (BLB) 262` → places
      `OTJ×4, BLB×7` (ordre des lignes) ; `1 Sol Ring` → pas de places ; un
      jeton → pas de places.
- [x] AC-3 Ouvrir et naviguer : `openCopy(Plains, 4)` → exemplaire 5
      ouvert, `open` = clé de son groupe, bande chargée comme aujourd'hui ;
      `stepCopy(+1)` depuis 11 → 1, `stepCopy(−1)` depuis 1 → 11 ; ouvrir une
      autre carte remplace l'exemplaire ouvert ; `closeCard` l'efface.
- [x] AC-4 Choisir une impression pour l'exemplaire ouvert : exemplaire 5
      de `11 Plains (OTJ) 272` → BLB 262 : places `OTJ×4 BLB OTJ×6`, decklist
      `10 Plains (OTJ) 272` puis `1 Plains (BLB) 262` **à la place** de la
      ligne d'origine, exemplaire 5 toujours ouvert (sur BLB 262),
      `modifiedCount` = 1 ; le même exemplaire repassé sur OTJ 272 →
      decklist d'origine octet pour octet, `modifiedCount` = 0 ; aucun
      message. Carte à 1 exemplaire : chemin FT-009 inchangé (tests FT-009
      verts).
- [x] AC-5 Autres changements de l'exemplaire ouvert : choisir un design,
      « Revenir à Scryfall », déposer une image sur une tranche, changer la
      langue → seul cet exemplaire change, à sa place ; les messages design
      existants portent sur 1 exemplaire.
- [x] AC-6 Appliquer à tous : depuis `BLB×4 DSK×3 OTJ×4`, exemplaire 1
      ouvert, `applyToAllCopies()` → `BLB×11`, decklist `11 Plains (BLB)
      262` à la place d'origine, message « BLB 262 appliquée aux 11
      exemplaires de Plains » ; `applyVariantToAll(DSK 277)` (« Aux 11 ») →
      `DSK×11`, exemplaire ouvert inchangé ; `undoPreview` rétablit decklist,
      places, exemplaire ouvert ; `dismissUndo` efface le message ; sans effet
      quand tous portent déjà l'art ; sans effet sur une carte à 1
      exemplaire.
- [x] AC-7 Reconstruction : après un changement de langue préférée ou de la
      langue d'un exemplaire (reconstruction de l'Aperçu), chaque exemplaire
      garde sa place et son art ; l'exemplaire ouvert reste ouvert.
- [x] AC-8 Grille (desktop et web large) : éventail de 11 tuiles
      (`ForgeKeys.copyTile(groupId, i)`), libellés « Plains, exemplaire
      1…11 », décalage 30, badge `×11`, légendes « 11 exemplaires · OTJ 272 »
      puis « 4 × BLB 262 · 3 × DSK 272 · 4 × OTJ 272 », point « modifiée » ;
      exemplaire ouvert soulevé de 10 px et cerné ; clic sur une tranche
      ouvre cet exemplaire sans refermer le panneau ; carte à 1 exemplaire
      inchangée ; double face : badge sur chaque exemplaire, retournement
      d'un seul ; loupe sur la dernière tuile ; plus de `CardGroupFrame`.
- [x] AC-9 Largeur : à 1280 × 720, 11 exemplaires = 3 cases ; 30
      exemplaires resserrés sur une rangée à 800 × 600 (décalage ≥ 12) ;
      90 exemplaires à 800 × 600 → segments sur plusieurs rangées, aucun
      décalage sous 12 ; l'exemplaire ouvert de la première rangée n'est pas
      coupé.
- [x] AC-10 En-tête du panneau : « Exemplaire 3 sur 11 » et ‹ › (boucle) ;
      « Appliquer aux 11 exemplaires » actif, puis désactivé quand tous
      portent l'art ; aucun des deux pour une carte à 1 exemplaire ; plus de
      compteur, de « Tout regrouper » ni de « · groupe … » pour une carte ;
      compteur toujours là pour un jeton ; « Aux 11 » au survol d'une
      impression (pas d'un design, pas sur l'impression que tous portent).
- [x] AC-11 Retour visuel : tous les exemplaires cernés pendant 300 ms après
      « Appliquer aux N » ; message + « Annuler », retiré après 6 s.
- [x] AC-12 Clavier : → et ← changent d'exemplaire (boucle) quand le
      panneau est ouvert ; sans effet quand la vue grande carte est ouverte
      (elle garde ses ← →) ; Échap ferme le panneau.
- [x] AC-13 Défilement : ouvrir l'exemplaire d'une carte de la troisième
      rangée à 800 × 600 amène le haut de son éventail en haut de la zone
      visible ; idem en changeant d'exemplaire ; aucun défilement quand
      l'éventail est déjà entièrement visible au-dessus du panneau.
- [x] AC-14 Captures (QA) : grille et panneau ouvert, **cinq jeux × deux
      thèmes** à 1280 × 720, plus 800 × 600 et 960 × 680 en Magic sombre ;
      comparées à A, B, C, D3, H1, H2 et IB (H1, H2 et IB couverts par
      les tests de vue, pas capturés : voir la QA).
- [x] AC-15 Essai réel par Matéo : macOS et web (deck réel avec des terrains
      de base), parcours du prototype (un exemplaire, trois arts, appliquer à
      tous, annuler).
- [x] AC-16 Pureté : `domain/` sans Flutter, `dart:io` ni `http`.

## Cible de convergence

### Architecture cible

```
domain/copy_slots.dart          CopySlots (pur, générique) : initial, assign,
                                assignAll, lines, others, reconcile
presentation/cubit/forge_state  CopyArt (signature d'un groupe),
                                PreviewState.copySlots (groupId → places),
                                PreviewState.openCopy (index), legend,
                                copyFlipped
presentation/cubit/forge_cubit  openCopy, stepCopy, applyToAllCopies,
                                applyVariantToAll ; selectVariant /
                                selectDesign / revertToScryfall /
                                dropDesignOn / setGroupLanguage passent par
                                l'exemplaire ouvert ; _writeGroups depuis
                                les places ; reconcile après reconstruction
presentation/widgets/card_fan   éventail (nouveau)
presentation/widgets/preview_grid  place les éventails (k cases, segments)
presentation/widgets/printings_panel  en-tête : navigation, Appliquer aux N ;
                                « Aux N » ; plus de compteur pour une carte
```

### Reliquats / dépréciations

- `applyCount`, `setApplyCount`, `regroupOpen`, `PreviewUndoKind.merged` et
  `.regrouped`, `CardSplit.move` : **gardés** pour les jetons et le mobile,
  retirés en FT-125 et FT-126.
- `CardGroupFrame` (desktop) : retiré ici. Le cadre mobile
  (`MobileKeys.cardGroup`) : retiré en FT-126.
- `ForgeKeys.cardGroup`, `cardGroupOutline` : retirés. `regroupButton`,
  `applyMinus` / `applyPlus` et l'ancien chemin du panneau (compteur, en-tête
  « · groupe … ») : **gardés** pour les jetons jusqu'à FT-125 ; une carte
  n'y passe plus dès qu'un exemplaire est ouvert.
- `_FlipButton`, `_MissingDesign`, `_DesignCount` de `card_tile.dart` sont
  devenus publics (`FlipBadgeButton`, `MissingDesignFace`,
  `DesignCountBadge`) pour être repris par l'éventail.

## Spécification technique

### Fichiers impactés (prévision)

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| 1, 16 | domaine | `lib/features/forge/domain/copy_slots.dart` | créer |
| 2, 3, 7, 8 | état | `presentation/cubit/forge_state.dart` | `CopyArt`, `copySlots`, `openCopy`, légende, verso par exemplaire |
| 3–7 | cubit | `presentation/cubit/forge_cubit.dart` | méthodes ci-dessus |
| 8, 9 | widgets | `presentation/widgets/card_fan.dart` (créer), `preview_grid.dart`, `card_tile.dart` | éventail |
| 8 | widgets | `presentation/widgets/card_group_frame.dart` | supprimer |
| 10, 11 | widgets | `printings_panel.dart`, `printing_tile.dart`, `undo_banner.dart`, `formats.dart` | en-tête, « Aux N », message, copy |
| 12, 13 | page | `presentation/forge_page.dart`, `preview_view.dart` | ← →, défilement |
| 8, 10 | clés | `presentation/forge_keys.dart` | `copyTile`, `copyPrev`, `copyNext`, `applyAll`, `applyAllOn` |

## Précédents réutilisés

| Mécanisme | Précédent | Réutilisé |
|-----------|-----------|-----------|
| Réécriture des lignes d'une carte à leur place | `rewriteCardLines` (FT-065, `domain/decklist_rewriter.dart`) | tel quel |
| Écriture des groupes + decklist | `ForgeCubit._writeGroups` (FT-065) | étendu (ordre des places) |
| Annulation 6 s | `PreviewUndo`, `UndoBanner` (FT-065, FT-077) | étendu (`appliedToAll`) |
| Composition d'origine, « modifiée » | `PreviewState.originals`, `modifiedCount` (FT-065) | tel quel |
| Langue d'un groupe | `setGroupLanguage` (FT-080) | restreint à l'exemplaire ouvert |
| Verso d'une tuile | `PreviewState.flipped` (FT-064, FT-084) | étendu à l'exemplaire |
| ← → | `card_zoom_view.dart` (FT-084) | même mécanisme (`CallbackShortcuts`) |
| Grille en cases | `PreviewGrid.place` (FT-065) | étendu (segments) |

## Scénarios BDD de cadrage

### Couche domaine

```gherkin
Feature: Places des exemplaires

  Scenario: AC-1 - Un exemplaire change d'art sans bouger
    Given les places "OTJ×11"
    When la place 5 prend "BLB 262"
    Then les places sont "OTJ OTJ OTJ OTJ BLB OTJ OTJ OTJ OTJ OTJ OTJ"
    And les lignes sont "10 × OTJ", "1 × BLB" dans cet ordre

  Scenario: AC-1 - Déjà appliqués
    Given les places "BLB×4 DSK×3 OTJ×4"
    Then les autres arts de la place 1 sont "3 × DSK", "4 × OTJ"

  Scenario: AC-1 - Réconciliation
    Given les places "BLB OTJ×10" et les groupes "OTJ×10, BLB×1"
    Then les places sont gardées
    Given les groupes "OTJ×11"
    Then les places sont recalculées "OTJ×11"
```

### Couche présentation

```gherkin
Feature: Choisir l'art exemplaire par exemplaire

  Scenario: AC-4 - Un clic ne change que l'exemplaire ouvert
    Given la decklist "11 Plains (OTJ) 272" dans l'Aperçu
    When j'ouvre l'exemplaire 5 et je clique "BLB 262"
    Then l'éventail montre BLB 262 à la place 5 et OTJ 272 ailleurs
    And la decklist contient "10 Plains (OTJ) 272" puis "1 Plains (BLB) 262"
    And le panneau reste ouvert sur "Exemplaire 5 sur 11"

  Scenario: AC-6 - Appliquer aux 11 exemplaires, puis annuler
    Given Plains en "4 × BLB 262 · 3 × DSK 272 · 4 × OTJ 272", exemplaire 1 ouvert
    When je clique "Appliquer aux 11 exemplaires"
    Then la légende devient "11 exemplaires · BLB 262"
    And le message "BLB 262 appliquée aux 11 exemplaires de Plains" propose "Annuler"
    When je clique "Annuler"
    Then la légende redevient "4 × BLB 262 · 3 × DSK 272 · 4 × OTJ 272"

  Scenario: AC-10 - Carte en un exemplaire
    Given "1 Sol Ring" ouverte
    Then ni "Exemplaire 1 sur 1" ni "Appliquer aux" ne s'affichent

  Scenario: AC-12 - Flèches
    Given l'exemplaire 11 de Plains ouvert
    When j'appuie sur →
    Then "Exemplaire 1 sur 11" est ouvert
```

## Tests requis

| Fichier lib | Couche | Fichier de test | Cas minimum |
|-------------|--------|-----------------|-------------|
| `domain/copy_slots.dart` | unitaire | `test/features/forge/domain/copy_slots_test.dart` | AC-1 |
| cubit | `bloc_test` | `test/features/forge/presentation/cubit/forge_cubit_copies_test.dart` | AC-2 à AC-7 |
| grille, panneau, page | widget | `test/features/forge/presentation/copies_view_test.dart` | AC-8 à AC-13 |
| pureté | unitaire | test de pureté existant du domaine | AC-16 |
| tests existants adaptés (pivot) | widget | `forge_page_test` (FT-009 AC-2, FT-065 AC-4 retiré), `preview_view_test` (FT-098 AC-3 retiré), `designs_widgets_test`, `designs_tokens_view_test` (FT-099 AC-2 / AC-3), `card_zoom_test` (verso), `language_widgets_test` ; gardes `forge_tokens_guard_test` (liste A : `card_fan.dart`, `printing_tile.dart`) et `forge_scale_guard_test` (`card_fan.dart` remplace `card_group_frame.dart`) | commentés « FT-122 » |
| captures | QA | `tool/qa/ft122_eventail_captures_test.dart` (hors suite) | AC-14 |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests unitaires | Code | Preuves |
|----|------------|---------------|-----------------|------|---------|
| 1 | — | domaine | `copy_slots_test` | `copy_slots.dart` | P6 |
| 2–7 | en-tête, message | présentation | `forge_cubit_copies_test` | cubit, état | P6 |
| 8–13 | grille, en-tête, clavier, défilement | présentation | `copies_view_test` | widgets, page | P6 |
| 14 | tout | — | — | — | captures `refs/choix-des-arts/qa/` |
| 15 | tout | — | — | — | mot de Matéo |
| 16 | — | — | pureté | `domain/` | P6 |

## Écarts validés (Matéo, 2026-12-14)

Écarts entre cette spec et la maquette, ou décisions de détail que la
maquette ne prend pas. **Tous validés par Matéo le 2026-12-14.**

1. **Vignettes 136 × 190** au lieu de 100 × 140 (décision de Matéo du
   2026-12-14, notée pour mémoire).
2. **Passage à la ligne** de l'éventail après resserrement à 12 px
   (décision du 2026-12-14) : badge `×N` sur le premier segment, nom et
   légende sous le dernier.
3. **Langue** : le sélecteur change l'exemplaire ouvert seul (aujourd'hui :
   tout le groupe, FT-080) ; « Appliquer aux N » donne aussi la langue.
4. **Loupe** sur la dernière tuile de l'éventail (la seule entièrement
   visible) ; la vue grande carte garde un arrêt par art distinct, comme
   aujourd'hui (FT-084).
5. **Retour visuel 300 ms** (le `.md` de la maquette) plutôt que 450 ms
   (prototype).
6. **Pas de message** pour un changement d'un seul exemplaire (prototype) ;
   les messages des designs perso (FT-077) restent, sur 1 exemplaire.
7. **Hors connexion**, « Appliquer aux N » d'un art déjà porté et la
   navigation restent possibles.
8. Pendant FT-122 à FT-125, les **jetons** gardent leur compteur sur
   desktop (FT-125 le retire).

## Écarts de réalisation (P5, validés par Matéo le 2026-12-14 après l'essai réel)

9. **Défilement** : haut de l'éventail en haut de la zone visible, et non
   l'éventail entier au-dessus du panneau (impossible avec un panneau de
   344 px, même en 1280 × 720) ; marge du bas égale à la hauteur du panneau.
10. **Mention « n impressions »** retirée de l'en-tête en mode exemplaire
    (la maquette la place dans la rangée des filtres, livrée en FT-124).
11. **Image d'un design manquant** : l'importer répare **tous** les
    exemplaires de la carte (le design manque pour la ligne entière), pas
    seulement l'exemplaire ouvert.
12. **« Voir »** (cartes remplacées) et la barre des designs manquants
    ouvrent le **premier exemplaire** de la carte.
13. L'éventail **garde** les états de la tuile d'aujourd'hui : pastille
    « Perso », « Image manquante » (bord pointillé), nombre de designs,
    dépôt d'une image (sur un exemplaire : cet exemplaire seul), point
    « modifiée ».

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-12-13 | FT-065 approche 1 : compteur « Appliquer à n sur N », « Tout regrouper », fusion annoncée (« Groupes fusionnés »), cadre de carte répartie | choix exemplaire par exemplaire, éventail, « Appliquer aux N exemplaires » (Matéo) | FT-065 AC-3 (compteur, `regroupOpen`, annulation de fusion), AC-4 (cadre), AC-5 (panneau) : tests desktop **remplacés** par ceux de FT-122, annoncés au commit `[TEST]` ; AC-1 (`CardSplit`, `rewriteCardLines`) et AC-2 gardés ; AC-6 (mobile) → FT-126 |
| 2026-12-13 | FT-113 AC-9 : compteur des jetons | même logique que les cartes | reporté à FT-125 ; le compteur des jetons reste dans FT-122 |
| 2026-12-14 | FT-080 : la langue s'applique au groupe ouvert | à l'exemplaire ouvert | tests de langue par groupe adaptés (annoncés) |
| 2026-12-14 | FT-064 / FT-084 : verso retenu par tuile (clé de groupe) | par exemplaire | tests du verso adaptés |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| Compteur encore présent pour les jetons (desktop) et sur mobile | tests FT-065 / FT-113 mobiles et jetons gardés verts | FT-125, FT-126 ; pas de fusion avant | |
| Le test « AC-7 Kill » échoue déjà sur `main` | constat avant FT-122 | hors chantier | |
| `rewriteCardLines` laisse un saut de ligne final après certaines réécritures (comportement connu, déjà documenté par un test FT-080) | `forge_cubit_copies_test` l'attend explicitement, commenté | à reprendre si gênant (hors chantier) | |
| Cas rare de collision de clés : un exemplaire en langue explicite qui choisit une impression qu'un autre groupe porte en anglais (`set-number~fr` / `set-number`) n'est pas fusionné ; comportement d'avant FT-122 | aucun test | à reprendre si rencontré à l'essai réel | |

## Validation finale / preuves

- [x] `dart format .` : `Formatted 648 files (0 changed)`
- [x] `flutter analyze` : `180 issues found`, 0 erreur, 0 avertissement ;
      que des infos (178 sur `main`, +1 `card_fan.dart` et +1
      `tool/qa/ft122_eventail_captures_test.dart` : import
      `package:flutter/material.dart` déprécié, comme partout)
- [x] `flutter test` : `+2650 -1`, seul échec
      `process_upscale_runner_test.dart: AC-7 - Kill`, déjà rouge sur `main`
      (dette) ; dont `copy_slots_test` 16, `forge_cubit_copies_test` 19,
      `copies_view_test` 19
- [x] Design canonique figé (`refs/choix-des-arts/`)
- [x] QA exécutée : 42 captures `refs/choix-des-arts/qa/` (cinq jeux × deux
      thèmes × A grille, B exemplaire ouvert, C passage à la ligne à 30
      exemplaires, D3 message, en 1280 × 720 ; B en 800 × 600 et 960 × 680,
      Magic sombre) ; aucune exception de rendu, en-tête sans débordement à
      800 × 600, contour à l'accent de chaque jeu. H1 / H2 (designs perso
      dans l'éventail) couverts par `copies_view_test` (« états
      conservés »), pas capturés. Retour visuel de 300 ms non capturable
      (déclenché par un changement d'état), couvert par `copies_view_test`.
- [x] AC-15 : essai réel par Matéo le 2026-12-14, validé (« je valide ») ; web local observé (build release et serveur lancés par Matéo à 12 h 31) ; scénarios parcourus et essai macOS déclarés, non observés

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-12-14 | en attente de l'essai réel de Matéo (AC-15) | aucun côté code ; écarts 9 à 13 à valider | `6021994` (P5) |
| 2026-12-14 | **GO** de Matéo après l'essai réel (web local observé, macOS déclaré) ; écarts 9 à 13 validés | aucun | `1789db1` |

## Hors scope

Catégories du panneau, « Déjà appliqués » à l'écran, repli (FT-123) ;
filtres et `full_art` (FT-124) ; jetons (FT-125) ; mobile et web étroit
(FT-126). Édition du total, ajout ou suppression de cartes, glisser un art
d'un exemplaire à l'autre, tri, recherche par mot-clé, sélection de
plusieurs exemplaires à la fois, « Mes designs », réglages.

## Artefacts temporaires

- `refs/choix-des-arts/` : maquette canonique, **reste** jusqu'à
  remplacement ; captures de QA sous `refs/choix-des-arts/qa/`.
- `plans/choix-des-arts/` : gitignored, jamais source de vérité.
