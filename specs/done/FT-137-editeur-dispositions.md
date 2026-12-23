---
id: FT-137
title: "Éditeur de dispositions d'impression : dispositions perso (grille réglable, emplacements vides) et fichier de coupe .studio3"
status: done
priority: high
assigned_to: "Matéo"
assigned_agent: "claude"
depends_on: [FT-010, FT-016, FT-058, FT-059, FT-081, FT-131, FT-132, FT-134]
evolves: "FT-058 (dispositions de coupe), FT-081 (Silhouette), FT-132 (réglage Disposition)"
created: 2026-12-22
updated: 2026-12-24
started: 2026-12-22
completed: 2026-12-24
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-137 : Éditeur de dispositions d'impression

> **Spec figée le 2026-12-22, validée par Matéo** (« Je valide tout ») : les
> recommandations (**R**, et l'option (a) là où il y en a deux) de **Q1 à
> Q13**, les défauts **D1 à D9** et la copy hors maquette **H1 à H5** sont
> retenus tels qu'écrits ci-dessous. Les huit décisions M1–M8 l'étaient déjà.
>
> **Une seule spec, découpée en lots** (Q1). Sur `main`, `specs/active/`
> contient encore EN-008, FT-130, FT-131 et FT-132, que ce chantier ne
> range pas (clôture réservée à Matéo) : FT-137 y vit à côté, sur sa
> branche `ft/editeur-dispositions`, comme FT-121 l'avait fait.

## Contexte

Aujourd'hui, trois dispositions fixes (`CutLayout { guillotine, press,
silhouette }`) : Massicot, Presse, Silhouette. Matéo veut créer les siennes,
les nommer, les enregistrer et les réutiliser. Deux cas réels :

1. **L'imprimante d'un ami bave dans le coin inférieur droit** : laisser cet
   emplacement vide, 8 cartes au lieu de 9 par planche A4.
2. **Découpe à la Silhouette Cameo 5** : sortir le fichier de coupe
   `.studio3` qui correspond à la planche, au lieu de recaler à la main le
   gabarit de Silhouette Card Maker (SCM) dans Silhouette Studio.

Source de la demande : carte « Éditeur de dispositions d'impression » du
coffre (10/12, précisée le 20/12, choisie comme prochain chantier le 22/12).

**Format `.studio3`** (note du coffre `notes/format-studio3.md`, essais du
20 et du 22/12, outils `p.py`, `g.py`, `w.py`, `r.py`, `a.py`) : ni chiffré
ni compressé ; en-tête de 1 024 octets (table des tailles de sections, u64),
14 sections ; section 0 = arbre de blocs, une forme = fiche de 1 233 octets
(matrice, centre, demi-tailles, contour en mm, numéro de série, identifiant de
32 caractères) ; compteur i32 = nombre de formes + 1 en tête du bloc du
calque ; sections 5 et 6 = coupe en GPGL masquée par un XOR `0xA9`, unités de
1/20 mm. **Prouvé à l'ouverture** dans Silhouette Studio (vue Conception et
onglet Envoyer, machine non branchée), à partir d'un gabarit existant :
déplacer, retirer et ajouter une forme. **Non prouvé** : la découpe réelle,
une autre taille de carte, le format Letter, un fichier écrit sans gabarit.
Ceci revient sur le constat « format fermé » de FT-081.

Pas d'écart avec `proxyforge.py` : le script n'a qu'une grille centrée, sans
disposition de coupe (FT-058 et FT-081 en ont déjà consigné l'écart).

## Décisions de Matéo (2026-12-22, figées, ne pas rouvrir)

| # | Décision |
|---|----------|
| M1 | Grille réglable dès la première version : nom, orientation, colonnes, lignes, écart entre colonnes, écart entre lignes, décalage de la grille, emplacements vides au clic. |
| M2 | Une disposition perso part d'une **copie** d'une disposition existante. Les trois fixes ne se modifient pas. |
| M3 | Elle vit dans Réglages › Cette impression › Impression, dans une liste à la suite des trois fixes. |
| M4 | L'écart se mesure **entre les traits de coupe** ; le fond perdu le remplit et s'arrête au milieu si l'écart est trop petit. |
| M5 | Écarts et décalages saisis au clavier au 0,05 mm ; − et + par pas de 0,5 mm. |
| M6 | Une disposition perso est faite pour un papier et le garde ; elle est grisée dans la liste sous un autre papier. |
| M7 | Export `.studio3` : seulement pour une copie de Silhouette, en A4, avec des cartes de 63 × 88 mm. Ailleurs, pas de bouton, une phrase le dit. |
| M8 | Téléphone : on **choisit** une disposition perso, on ne la crée pas et on ne la modifie pas. |

## Questions à trancher par Matéo

Chaque question a une recommandation (**R**). Les chiffres sont calculés pour
des cartes de 63 × 88 mm (outil `copies.py` de l'agent, reproduit dans
§ Annexe A) ; « fond perdu » = celui réglé dans Impression.

### Q1 — Découpage en lots

| Lot | Contenu | Ce que Matéo voit à la fin du lot |
|-----|---------|-----------------------------------|
| **L1** Modèle, calcul, enregistrement | Disposition perso (modèle, copie d'une fixe, contrôles), géométrie (écarts entre traits de coupe, fond perdu coupé au milieu), plan d'impression (emplacements vides sautés, recto-verso, traits, capacité), rendu PDF / image / web du fond perdu coupé, relecture des réglages. **Aucun écran.** | Des PDF tirés par un outil de QA à partir de dispositions écrites dans `settings.json` : « Massicot sans le coin » (A4, 8 cartes), copie de Presse, copie de Silhouette, un recto-verso ; à imprimer ou à regarder. |
| **L2** Liste et éditeur | ED1 à ED12 sauf le bouton d'export : liste dans Impression (remplace le segmenté de FT-132), création, éditeur, emplacements vides, dépassements, renommer / dupliquer / supprimer, copie de Silhouette sans export, planche de l'Aperçu (ED8), téléphone et web étroit (ED9). | Les écrans sur macOS et sur le web, avec les captures à côté des écrans ED. |
| **L3** Export `.studio3` | Écriture du fichier depuis le gabarit SCM embarqué, bouton d'ED7, enregistrement (desktop : « Enregistrer sous » ; web : téléchargement). | Des fichiers `.studio3` à ouvrir dans Silhouette Studio (Conception et Envoyer) ; la découpe réelle reste à faire par Matéo. |

**R** : ces trois lots, dans cet ordre, chacun montré à Matéo avant le
suivant. Pas de fusion dans `main` avant la fin de L2 (L1 seul n'a pas
d'écran) ; L3 peut fusionner à part.

### Q2 — Valeurs d'une copie d'une disposition fixe (A4 et Letter)

Les écarts d'une copie redonnent **exactement** la planche de la fixe au
moment de la copie (mêmes traits de coupe, à 0,05 mm près).

| Origine | Orientation, grille | Écart colonnes | Écart lignes | Décalage | Grille, fond perdu 1 mm (A4) |
|---------|---------------------|----------------|--------------|----------|------------------------------|
| Massicot | celle de la fixe (A4 1 mm : portrait 3 × 3) | 2 × fond perdu (2 mm) | 2 × fond perdu (2 mm) | 0, 0 | 195 × 270 mm (= ED3) |
| Presse | paysage 4 × 2 | 2 × fond perdu (2 mm) | gouttière de la fixe : hauteur − 2 × 88 − 2 × fond perdu − 8, arrondie au 0,05 inférieur (A4 1 mm : **24 mm** ; Letter : 29,9 mm) | 0, 0 | **260 × 202 mm** (la maquette montre 0 et 12 mm, 254 × 190 : remplacé, écart E1) |
| Silhouette | paysage 4 × 2 | 1,25 mm | 1,25 mm | 0, 0 | 257,75 × 179,25 mm (= ED7) |

Le fond perdu du **pourtour** d'une copie de Silhouette : la fixe met 0,625 mm
partout (la moitié de 1,25 mm, fond perdu réglé ignoré, FT-081).

- **(a) R** : le fond perdu réglé dans Impression (comme la maquette, ED7 :
  « Fond perdu : 1 mm, réglé dans Impression ») ; entre deux cartes, il
  s'arrête au milieu des 1,25 mm. Le réglage Fond perdu redevient actif pour
  une copie de Silhouette.
- (b) 0,625 mm fixe, comme la disposition Silhouette.

### Q3 — A3 et Tabloid

Les fixes y sont **deux demi-feuilles** (A4 ou Letter) coupées au milieu ;
une perso est **une seule grille** sur la feuille entière. **R** : la copie
garde les colonnes × lignes **totales** et l'orientation de la fixe, en une
grille centrée, sans la coupe du milieu ni son trait.

| Papier | Origine | Copie (fond perdu 1 mm) | Remarque |
|--------|---------|-------------------------|----------|
| A3 | Massicot | paysage 6 × 3, écarts 2 mm, 390 × 270 mm | même nombre de cartes (18) ; plus de trait de coupe au milieu |
| A3 | Presse | portrait 4 × 4, colonnes 2 mm, lignes **19,3 mm** (gouttière la plus large qui tient avec 4 mm de marge), 260 × 411,9 mm | les guides de presse à 10 mm ne tiennent plus dans 19,3 mm (Q5) |
| A3 | Silhouette | portrait 4 × 4, 1,25 mm, 257,75 × 357,75 mm | **un seul jeu de repères**, aux coins de la feuille A3 entière (10 mm) ; pas d'export (M7) |
| Tabloid | Massicot | paysage 6 × 3, 2 mm, 390 × 270 mm | marges haut et bas de 4,7 mm (Q12) |
| Tabloid | Presse | portrait 4 × 4, 2 mm et 23,25 mm | guides de presse possibles (≥ 20 mm) |
| Tabloid | Silhouette | portrait 4 × 4, 1,25 mm | un seul jeu de repères ; pas d'export |

Pour information : SCM a aussi des gabarits d'une seule feuille A3 et Tabloid
(`a3-standard-v5`, `tabloid-standard-v5`), que proxyforge n'utilise pas
(hors chantier, M7).

### Q4 — Le verso en recto-verso

Aujourd'hui, le dos de la carte en (c, r) va à la position miroir autour de la
charnière (FT-055), sur la même grille. Avec une perso :

- **R** : la page verso est le **miroir** de la page recto autour de la
  charnière : le **décalage** change de signe sur l'axe retourné (un
  décalage de +4 mm vers la droite au recto devient −4 mm au verso, par le
  côté) ; un **emplacement vide** au recto l'est aussi au verso, à sa
  position miroir. Ainsi le dos tombe derrière son recto, feuille retournée.
- L'emplacement vide reste vide **des deux côtés** (l'encre bave sur la
  feuille, au recto comme au verso).

### Q5 — Traits de coupe, traits aux cartes, bloc « Selon la disposition »

**R** : une perso hérite du **type de découpe de son origine** (Massicot,
Presse ou Silhouette ; une copie de perso garde celui de sa source) :

| Type | Traits de coupe (réglage Recto / Aucun) | Traits aux cartes | Bloc « Selon la disposition · <nom> » |
|------|------------------------------------------|-------------------|---------------------------------------|
| Massicot | dans les marges, un trait par trait de coupe (deux par écart non nul), comme la fixe | selon le réglage | Fond perdu, Traits de coupe, Traits aux cartes, détail ; note « Grille serrée… » de la fixe |
| Presse | guides pleine largeur à 10 mm des cartes, dans chaque gouttière **d'au moins 20 mm** entre deux lignes ; aucun guide dans une gouttière plus petite | selon le réglage | idem ; note de Presse |
| Silhouette | aucun (amorces du milieu supprimées : plus de demi-feuille), repères de la feuille | aucun (FT-081) | Fond perdu **actif** (Q2 a), Traits grisés, notes Silhouette |

Un emplacement vide ne reçoit ni image ni traits aux cartes ; les traits de
coupe des marges restent calculés sur toute la grille.

### Q6 — Places libres (FT-136, en cours) et « emplacements libres » (FT-134)

**R** : un emplacement **laissé vide n'est pas une place libre**. La
capacité d'une feuille devient le nombre d'**emplacements utilisables**
(9 − 1 = 8) : barre, panneau, Terminé (FT-136) et pied du choix des arts
(FT-134) comptent sur 8. Une seule lecture de la capacité dans le domaine
(`PageGrid.perPage`), que FT-136 lit déjà (`SheetFill.free`) : celle des deux
branches qui fusionne en second reprend la règle.

### Q7 — Un jeu aux cartes d'une autre taille (Yu-Gi-Oh! 59 × 86 mm)

**R** : la disposition **suit le jeu** : elle garde colonnes, lignes, écarts
entre traits de coupe, décalage et emplacements vides ; les cartes prennent
la taille du jeu courant et la grille se recentre sur ses traits de coupe.
Aujourd'hui tous les jeux ont des cartes de 63 × 88 mm au plus : une perso
faite en Magic **tient toujours** en Yu-Gi-Oh!. Si un jeu futur a de plus
grandes cartes et qu'elle ne tient plus : grisée dans la liste avec « trop
grande pour <jeu> » (texte hors maquette, H4), et la sélection fait comme en
Q13. L'export `.studio3` est absent en Yu-Gi-Oh! (M7), avec la phrase d'ED12.

### Q8 — Enregistrement

**R** :

- Dans `settings.json`, comme les autres réglages (desktop, web, téléphone :
  même fichier, même codec, **version 1 inchangée**) : une liste `layouts` à
  la racine et `print.layoutId` (identifiant de la perso choisie, absent =
  une fixe).
- `print.cutLayout` garde le **type de l'origine** de la perso choisie : une
  version plus ancienne de l'app qui lit le fichier retombe sur la fixe de
  ce type, sans perte.
- Lecture **sans perte** des réglages déjà enregistrés : un fichier sans
  `layouts` donne une liste vide et la même impression qu'avant.
- Lecture tolérante : une perso illisible est ignorée, les autres restent ;
  valeurs bornées et arrondies comme à la saisie (D2).
- **Pas dans l'export d'un deck en ZIP** (FT-121) : il ne porte déjà aucun
  réglage d'impression (arbitrage 2 de FT-121), une disposition est celle de
  l'imprimante de Matéo, pas du deck du client.
- **Conséquence** : rien ne fait passer une perso de l'ordinateur au
  téléphone (réglages par appareil). Sur l'app du téléphone, la liste « Mes
  dispositions » sera **vide** tant qu'un transfert n'existe pas.
  - **(a) R** : coder ED9 quand même (il montre ce que l'appareil a) et ouvrir
    une carte « Transférer ses dispositions » dans « À trier ».
  - (b) Reporter ED9 au chantier du transfert.

### Q9 — Le gabarit `.studio3` embarqué

- Licence vérifiée le 2026-12-22 : `Alan-Cha/silhouette-card-maker` est sous
  **licence MIT** (`LICENSE.md`, « Copyright (c) 2025, Alan Cha »).
- **R** : embarquer `cutting_templates/a4-standard-v5.studio3` (commit
  `0da09b7`, celui des cotes de FT-081) en asset, avec sa licence dans
  `assets/licenses/` et une ligne dans `NOTICE.txt`. Ce n'est pas un
  exécutable (donnée lue par l'app), mais c'est un fichier tiers : à valider
  par Matéo (AGENTS.md § Limites).
- Le gabarit calé de Matéo (`~/Documents/magic/a4-standard-v5_Mateo.studio3`)
  est **personnel** : il ne s'embarque pas et ne sert pas aux tests.
- Desktop : « Enregistrer sous » (`FilePicker.saveFile`, déjà utilisé par
  l'export du deck, FT-121) ; web : téléchargement (`BrowserDeckSaver`) ;
  nom proposé `<nom de la disposition>.studio3`.

### Q10 — La liste remplace le contrôle à trois boutons de FT-132

**R** : oui. Le segmenté « Massicot | Presse | Silhouette » livré par FT-132
(`settingsPaperAndLayout`, RB1 de `refs/reglages-refonte/`) est **remplacé**
par la liste d'ED1, sur grand écran comme sur téléphone (ED9). La ligne de
grille en mono sous le contrôle (« A4 portrait · 3 × 3 → 9 cartes… ») est
**retirée** : le résumé de chaque ligne la remplace (ED1 ne la montre pas).
L'infobulle du segmenté (`cutLayoutTooltip`) reste en note dans le bloc
« Selon la disposition ».

### Q11 — Le décalage et le fichier de coupe (copie de Silhouette) — *nouvelle*

Les repères Silhouette ne bougent pas ; la machine coupe **par rapport aux
repères**. Si le décalage déplace à la fois les cartes imprimées et les
formes du `.studio3`, il ne change rien à la coupe : il ne peut pas servir de
calage (les valeurs d'ED7, −0,05 / +0,15 mm, ressemblent au calage de Matéo :
−0,03 / +0,15 mm sur le gabarit).

- **(a) R** : pour une copie de Silhouette, le décalage est un **calage** :
  il déplace **l'impression seulement** ; le fichier de coupe garde la grille
  centrée. Pour reproduire un calage du gabarit (formes déplacées de d), on
  décale l'impression de −d. Une note s'ajoute sous le décalage (H1).
- (b) Le décalage déplace impression **et** coupe ; le calage se fait dans
  Silhouette Studio, comme aujourd'hui.

### Q12 — Zone imprimable : 4 mm (app) ou 5 mm (maquette) — *nouvelle*

La maquette suppose 5 mm de chaque bord (supposition 5). L'app garde 4 mm de
marge (`PrintPlanner.minMargin`) : la fixe Presse imprime à 4 mm du bord en
A4, Massicot à 4,7 mm en Letter. Avec 5 mm, la copie de Presse serait **en
avertissement dès sa création**.

- **(a) R** : 4 mm, la marge de l'app (aucune copie d'une fixe n'avertit,
  sauf là où la fixe dépasse déjà : Presse Letter avec 3 mm de fond perdu).
- (b) 5 mm, comme la maquette.

### Q13 — Changer de papier quand une perso est choisie — *nouvelle*

M6 grise une perso sous un autre papier, mais ne dit pas ce que devient la
**sélection**. **R** : l'impression passe à la **fixe du même type** (une
copie de Silhouette → Silhouette) ; revenir au papier d'origine ne la
re-sélectionne pas. Aucun message (le résumé de la ligne Impression change).
Même règle pour une perso introuvable (fichier modifié à la main).

### Défauts à contester (sans question)

| # | Défaut retenu |
|---|---------------|
| D1 | Bornes : colonnes et lignes de 1 à 12 ; écarts de 0 à 50 mm ; décalages de −50 à +50 mm. Au-delà, le champ revient à la borne. |
| D2 | Une valeur tapée est arrondie au 0,05 mm le plus proche ; − et + ajoutent ou retirent 0,5 mm puis arrondissent au 0,05. Pas de valeur négative pour un écart. |
| D3 | Emplacements vides rangés par (colonne, ligne) : changer le nombre de colonnes garde un vide à sa place s'il existe encore, sinon il disparaît. Numéros affichés dans l'ordre de lecture (supposition 6). Au moins un emplacement utilisable : le dernier ne se vide pas. |
| D4 | Nom obligatoire, unique parmi les perso et les fixes (casse ignorée) ; « <origine> — copie », puis « — copie 2 », etc. à la création ; nom vide ou pris : Enregistrer désactivé, phrase H2. |
| D5 | Zone des repères (copie de Silhouette) : 10 mm de chaque bord, **et** pas de carte, fond perdu compris, sur les cinq rectangles des repères. |
| D6 | La planche de calibrage (FT-057) suit la disposition choisie, emplacements vides laissés vides ; la planche couleur (FT-060) ne change pas. |
| D7 | Le retour (‹) de l'éditeur avec des modifications non enregistrées demande confirmation (H3) ; sans modification, il ferme. |
| D8 | Orientation d'une copie de Silhouette verrouillée (ED7) ; celle d'une copie de Massicot ou de Presse libre. Changer d'orientation garde colonnes et lignes (la grille peut alors dépasser : ED5). |
| D9 | Pas de limite au nombre de perso ; la liste défile avec le détail. |

## Objectif

Créer, modifier, dupliquer, supprimer et choisir des dispositions perso
(grille réglable, emplacements vides), imprimer avec, et sortir pour une
copie de Silhouette en A4 le fichier `.studio3` qui découpe la planche.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/done/FT-137-editeur-dispositions.md` | Source de vérité exécutable |
| 2 | Demande produit | décisions M1–M8 (2026-12-22), carte du coffre | Intention |
| 3 | Maquette | `refs/editeur-dispositions/` (export `_1`, ED1 à ED12) | Figée ; la spec prime sur ses écarts (§ Écarts) |
| 4 | Maquettes antérieures | `refs/reglages-refonte/`, `refs/maquette/` | Hors du périmètre ED |
| 5 | Format `.studio3` | coffre `notes/format-studio3.md`, `notes/essais-studio3/` | Hors dépôt ; outils de lecture repris en Dart dans les tests (L3) |

## Référence design canonique

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| Liste Disposition | desktop, web large | ED1, ED1b, ED11, ED6d (`refs/editeur-dispositions/captures/`) | Implémentation |
| Création | desktop, web large | ED2 | Implémentation |
| Éditeur | desktop, web large | ED3, ED3b, ED3w, ED10 | Implémentation (valeurs de Presse : E1) |
| Emplacement vide | desktop, web large | ED4 | Implémentation |
| Dépassements | desktop, web large | ED5, ED5b, ED7b | Implémentation (zone imprimable : Q12) |
| Renommer, supprimer, toast | desktop, web large | ED6, ED6b, ED6c | Implémentation |
| Copie de Silhouette | desktop, web large | ED7, ED12 | Implémentation (bouton d'export : L3) |
| Planche de l'Aperçu | tous | ED8 | Implémentation |
| Téléphone, web étroit | mobile | ED9 | Implémentation (Q8) |

## Contrat UI / copy / responsive

Charte Forge et Réglages « liste puis détail » (FT-132) inchangés ; aucun
composant nouveau hors de la liste de choix, du pas-à-pas à champ et de la
feuille de l'éditeur. Anglais = proposition de l'agent, à relire par Matéo.

| Flux / écran | Copy FR (figée par la maquette) | Copy EN | Notes |
|--------------|----------------------------------|---------|-------|
| Liste (ED1) | « Disposition » ; lignes « <Nom> » + « A4 portrait · 3 × 3 · 9 cartes » ; légende « Mes dispositions » ; « Nouvelle disposition… » ; grisée : « pour A4 » | « Layout » ; « A4 portrait · 3 × 3 · 9 cards » ; « My layouts » ; « New layout… » ; « for A4 » | Lignes de 40 px ; ligne choisie inversée ; actions sur la ligne choisie ou survolée : Modifier, Dupliquer, Supprimer (icônes, infobulles « Modifier » / « Edit », « Dupliquer » / « Duplicate », « Supprimer » / « Delete ») ; fixe : « Dupliquer pour modifier » / « Duplicate to edit » ; grisée : Dupliquer seul |
| Bloc dépendant | « Selon la disposition · <nom> » | existant (`dependsOnLayout`) | Q5 |
| Création (ED2) | « Nouvelle disposition » ; « Nom » ; « <origine> — copie » ; « Partir d'une copie de » ; « Papier » ; « celui choisi dans Impression » ; « La disposition est créée pour ce papier et le garde. L'origine n'est pas modifiée. » ; « Annuler » ; « Créer et modifier » | « New layout » ; « Name » ; « <origin> — copy » ; « Start from a copy of » ; « Paper » ; « the one chosen in Print » ; « The layout is made for this paper and keeps it. The original is not changed. » ; « Cancel » ; « Create and edit » | Menu d'origine : fixes + perso du papier courant |
| Éditeur, barre (ED3) | « Disposition » ; champ du nom ; « copie de <origine> » ; puce « A4 · 210 × 297 mm » ; « Dupliquer » ; « Supprimer » | « Layout » ; « copy of <origin> » ; « Duplicate » ; « Delete » | Écran entier |
| Éditeur, feuille | numéros ; « vide » ; légende « A4 portrait · grille 195 × 270 mm, fond perdu compris » | « empty » ; « A4 portrait · grid 195 × 270 mm, bleed included » | Clic = vide / rempli |
| Éditeur, colonne | « n cartes par planche » ; « Cartes de 63 × 88 mm. Fond perdu : 1 mm, réglé dans Impression. » ; « Orientation » ; « Portrait » ; « Paysage » ; « Colonnes » ; « Lignes » ; « Écart entre les colonnes » ; « Écart entre les lignes » ; « Décalage de la grille » ; « Horizontal » ; « Vertical » ; « Centrée sur la feuille. » ; « Recentrer » ; « Au clavier, au 0,05 mm près ; − et + par pas de 0,5 mm. » ; « Emplacements vides » ; « Aucun » ; « 1 vide : n° 9 » ; « Tout remplir » ; « Cliquez un emplacement sur la feuille pour le laisser vide. » | « n cards per sheet » ; « 63 × 88 mm cards. Bleed: 1 mm, set in Print. » ; « Orientation » ; « Portrait » ; « Landscape » ; « Columns » ; « Rows » ; « Gap between columns » ; « Gap between rows » ; « Grid offset » ; « Horizontal » ; « Vertical » ; « Centred on the sheet. » ; « Recentre » ; « Type to the nearest 0.05 mm; − and + step by 0.5 mm. » ; « Empty slots » ; « None » ; « 1 empty: no. 9 » ; « Fill all » ; « Click a slot on the sheet to leave it empty. » | Colonne de 340 px ; champ de 62 px ; « + » devant un décalage positif, « − » devant un négatif ; pluriel « 2 vides : n° 3, 9 » / « 2 empty: nos. 3, 9 » |
| Éditeur, pied | « Enregistrée » ; « Modifications non enregistrées » ; « Corrigez le dépassement pour enregistrer. » ; « Annuler » ; « Enregistrer » | « Saved » ; « Unsaved changes » ; « Fix the overflow to save. » ; « Cancel » ; « Save » | |
| Dépassements (ED5, ED5b, ED7b) | « La grille dépasse de la feuille : 25 mm à gauche, 25 mm à droite. » ; « Réduisez les colonnes, les écarts ou le décalage, ou changez d'orientation. » ; « La grille dépasse de la zone imprimable : 1,5 mm à droite. » ; « L'imprimante peut rogner ces bords. Vous pouvez enregistrer quand même. » ; « La grille sort de la zone des repères : 2 mm à gauche, 2 mm à droite. » ; côtés « à gauche », « à droite », « en haut », « en bas » | « The grid runs off the sheet: 25 mm on the left, 25 mm on the right. » ; « Reduce the columns, gaps or offset, or change the orientation. » ; « The grid runs past the printable area: 1.5 mm on the right. » ; « The printer may crop these edges. You can still save. » ; « The grid leaves the registration-mark area: 2 mm on the left, 2 mm on the right. » ; « on the left », « on the right », « at the top », « at the bottom » | Erreur : cartes fautives et compte en rouge, Enregistrer désactivé |
| Supprimer (ED6b, ED6c) | « Supprimer cette disposition ? » ; « « <nom> » est la disposition en cours. Après la suppression, l'impression revient à Massicot. » ; « Annuler » ; « Supprimer » ; toast « « <nom> » supprimée » + « Annuler » | « Delete this layout? » ; « “<name>” is the current layout. After deleting it, printing goes back to Paper trimmer. » ; « Cancel » ; « Delete » ; « “<name>” deleted » + « Undo » | |
| Silhouette (ED7, ED12) | « Repères Silhouette » ; « Repères fixes : les cartes restent dans leur zone. » ; « Exporter le fichier de coupe (.studio3) » ; « Fichier de coupe : seulement en A4, pour des cartes de 63 × 88 mm. » | « Silhouette marks » ; « Fixed marks: the cards stay inside their area. » ; « Export the cut file (.studio3) » ; « Cut file: A4 only, for 63 × 88 mm cards. » | Bouton (L3) grisé tant qu'il reste des modifications ou une erreur |
| Planche (ED8) | « vide » ; en-tête « <nom> · A4 portrait · 3 × 3 · 8 cartes par planche » | « empty » ; « … · 8 cards per sheet » | Hachures ; rien n'est imprimé |
| Téléphone (ED9) | liste sans actions ni « Nouvelle disposition… » ; « Créer ou modifier une disposition : sur ordinateur, dans proxyforge Desktop ou sur le web. » | « To create or edit a layout: on a computer, in proxyforge Desktop or on the web. » | Lignes de 48 px ; web étroit idem |

### Copy hors maquette (à valider avec Q1–Q13)

| # | Où | FR | EN |
|---|----|----|----|
| H1 | Sous le décalage, copie de Silhouette (Q11 a) | « Sur la feuille imprimée seulement : le fichier de coupe garde la grille centrée. » | « Printed sheet only: the cut file keeps the grid centred. » |
| H2 | Pied de l'éditeur (D4) | « Donnez un nom à la disposition. » ; « Ce nom est déjà pris. » | « Give the layout a name. » ; « This name is already taken. » |
| H3 | Retour avec modifications (D7) | « Abandonner les modifications ? » ; « Les modifications de « <nom> » ne sont pas enregistrées. » ; « Continuer » ; « Abandonner » | « Discard changes? » ; « Changes to “<name>” are not saved. » ; « Keep editing » ; « Discard » |
| H4 | Liste, jeu aux cartes trop grandes (Q7) | « trop grande pour <jeu> » | « too large for <game> » |
| H5 | Après l'export (L3) | toast « Fichier de coupe enregistré » ; erreur « Le fichier de coupe n'a pas pu être écrit. » | « Cut file saved » ; « The cut file could not be written. » |

### Copy interdite

| Libellé à proscrire | Pourquoi | Libellé retenu |
|---------------------|----------|----------------|
| « Perso » (entrée du segmenté de RB3) | La liste remplace le segmenté (Q10) | « Mes dispositions » |
| « gabarit » pour le fichier exporté | Le gabarit est celui de SCM, le fichier est propre à la disposition | « fichier de coupe » |
| « place libre » pour un emplacement vide | Q6 | « emplacement vide » / « vide » |

## Écarts avec la maquette

| # | Maquette | Spec | Raison |
|---|----------|------|--------|
| E1 | Copie de Presse : 0 mm entre colonnes, 12 mm entre lignes, 254 × 190 mm (ED10) | 2 mm et 24 mm, 260 × 202 mm (A4, 1 mm) | Valeurs réelles de l'app (Q2), annoncé par la maquette (supposition 8) |
| E2 | Zone imprimable 5 mm | 4 mm | Q12 |
| E3 | — | Ligne de grille mono retirée sous la liste | Q10 |
| E4 | Exemples : version « 1.8.0 », noms, « Grande planche pour A3 » | Valeurs de l'app | Supposition 16 |
| E5 | Pas de note sous le décalage | H1 sur une copie de Silhouette | Q11 |
| E6 | Éditeur sous la barre de titre de l'OS seule (ED3) | Éditeur sous la barre de l'app (logo, Réglages) | FT-107 : sur desktop la barre de l'app tient lieu de barre de titre (pastilles macOS) ; agent, L2 |
| E7 | Note du téléphone en bas de l'écran (ED9) | Note juste sous la liste, au premier niveau comme dans le détail Impression | La liste et sa note forment un bloc commun aux deux niveaux ; agent, L2 |
| E8 | Planche d'Aperçu (ED8) | La planche de Terminé (desktop, téléphone) et la planche de l'accueil web ; l'app n'a pas de planche dans l'Aperçu | Il n'existe pas de planche remplie dans l'Aperçu ; agent, L2 |

## Invariants de cohérence

- Une perso n'est **jamais** imprimée sur un autre papier que le sien : choisie
  sous un autre papier, l'impression prend la fixe de son type (Q13).
- La planche de l'Aperçu, le PDF, le rendu image (desktop) et le rendu web
  posent les cartes aux **mêmes** positions ; le `.studio3` pose ses formes
  aux traits de coupe de ces positions (au calage près, Q11).
- Le compte « n cartes par planche » de l'éditeur, le résumé de la liste, la
  capacité du plan et les places libres donnent le **même** nombre.
- Les trois fixes et leurs PDF sont **inchangés** (tests de non-régression :
  mêmes plans qu'avant FT-137 pour Massicot, Presse, Silhouette, sur les
  quatre papiers et les quatre fonds perdus).

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| `CustomLayout` | `kind` (type d'origine, `CutLayout`) | `guillotine` | traits Massicot (Q5) | L1 |
| | | `press` | guides de presse dans les gouttières ≥ 20 mm | L1 |
| | | `silhouette` | repères de la feuille, pas de traits, orientation verrouillée, décalage = calage (Q11), export si A4 et 63 × 88 | L1, L3 |
| | `paper` | A4, Letter | copie = fixe (Q2) | L1 |
| | | A3, Tabloid | copie = une grille, totaux de la fixe (Q3) | L1 |
| `PrintSettings` | `layoutId` | `null` | fixe `cutLayout` | L1 |
| | | id d'une perso du papier | la perso | L1 |
| | | id inconnu ou autre papier | fixe du type (Q13) | L1 |
| Écart | g ≥ 2 × fond perdu | — | fond perdu entier, papier nu entre deux | L1 |
| | g < 2 × fond perdu | — | fond perdu coupé au milieu de l'écart | L1 |
| | g = 0 | — | cartes bord à bord, sans fond perdu entre elles | L1 |
| Recto-verso | `Duplex.off` / `longEdge` / `shortEdge` | — | verso en miroir : décalage et vides (Q4) | L1 |
| Jeu | 63 × 88 / 59 × 86 | — | la grille suit le jeu (Q7) | L1 |
| Plateforme | desktop / web large | — | liste + éditeur + export | L2, L3 |
| | téléphone / web étroit | — | liste de choix seule (M8, ED9) | L2 |

## Modèle et calcul (L1)

- `CustomLayout` (Equatable, pur) : `id`, `name`, `kind` (`CutLayout`),
  `paper`, `orientation`, `columns`, `rows`, `gapX`, `gapY` (mm, entre traits
  de coupe), `offsetX`, `offsetY` (mm, du centre de la grille de traits de
  coupe au centre de la feuille), `blanks` (ensemble de (colonne, ligne)).
- `ForgeSettings.layouts` : la liste ; `PrintSettings.layoutId`.
- Copie d'une fixe : `CustomLayout.copyOf(CutLayout, PaperSize, Bleed,
  CardFormat)` (Q2, Q3) ; copie d'une perso : mêmes valeurs, nom D4.
- Géométrie (repère du plan, mm, origine en haut à gauche) : la carte (c, r)
  a son trait de coupe en `x = x0 + c × (w + gapX)`, `y = y0 + r × (h +
  gapY)`, avec `x0`, `y0` qui centrent la grille de traits de coupe puis
  ajoutent le décalage. Sa tuile = carte + fond perdu de chaque côté, **coupée**
  au milieu des écarts plus petits que 2 × fond perdu ; pourtour entier.
- Taille de la grille, fond perdu compris : `colonnes × w + (colonnes − 1) ×
  gapX + 2 × fond perdu` (idem en hauteur) ; dépassements calculés fond perdu
  compris, côté par côté, arrondis au 0,05 mm.
- Le plan d'impression place la i-ème face dans le i-ème emplacement
  **utilisable** (ordre de lecture) ; `perPage` = emplacements utilisables.
- Rendu du fond perdu coupé : la tuile garde son fond perdu entier (FT-131 :
  image prolongée en miroir) et l'emplacement porte un **rectangle de
  découpe** (`clip`) appliqué par les trois rendus (PDF, image desktop, web) ;
  sans découpe, rendu identique à aujourd'hui.

## Persistance

| Flux | Stockage | Succès | Échec | Notes |
|------|----------|--------|-------|-------|
| Créer / modifier / dupliquer / supprimer | `settings.json` (`JsonSettingsStore`, `WebSettingsStore`) | écrit à l'enregistrement de l'éditeur ou au geste de la liste | message d'écriture existant des réglages | version 1, clés `layouts`, `print.layoutId` (Q8) |
| Lire au démarrage | idem | perso valides chargées | perso illisible ignorée ; fichier d'avant : liste vide | relecture sans perte |
| Annuler une suppression (toast) | mémoire, puis `settings.json` | la perso revient à sa place | — | |
| Export `.studio3` (L3) | fichier choisi (desktop), téléchargement (web) | toast H5 | message H5 | rien n'est gardé |

## Critères d'acceptation

### Lot L1 — modèle, calcul, enregistrement (sans écran)

- [x] **AC-1** Copie d'une fixe : pour Massicot, Presse et Silhouette, sur A4,
  A3, Letter et Tabloid, avec 0, 1, 2 et 3 mm de fond perdu, la copie a les
  valeurs de Q2 / Q3 ; sur A4 et Letter, ses traits de coupe sont ceux de la
  fixe à 0,05 mm près.
- [x] **AC-2** Géométrie : grilles d'ED3 (195 × 270), ED3b (132 × 274), ED7
  (257,75 × 179,25), copie de Presse A4 (260 × 202) ; fond perdu entier au
  pourtour ; coupé au milieu d'un écart de 1,25 mm (0,625 mm de chaque côté) ;
  écart nul = cartes bord à bord.
- [x] **AC-3** Contrôles : dépassement de la feuille (ED5 : 25 mm à gauche,
  25 mm à droite) = erreur ; de la zone imprimable (ED5b : 1,5 mm à droite,
  avec la zone de Q12) = avertissement ; de la zone des repères (ED7b : 2 mm à
  gauche, 2 mm à droite ; D5) = erreur ; arrondis D2 ; bornes D1.
- [x] **AC-4** Plan : « Massicot sans le coin » (vide en (2, 2)) met 8 cartes
  par planche, l'emplacement 9 reste vide (ni image ni traits aux cartes) ;
  22 cartes = 3 planches (8, 8, 6) ; traits de coupe selon le type (Q5) ;
  copie de Silhouette avec repères de la feuille et sans amorces ; planche de
  calibrage (D6).
- [x] **AC-5** Recto-verso : sur les deux charnières, le verso est le miroir
  du recto, décalage et vides compris (Q4) ; un dos tombe derrière son recto.
- [x] **AC-6** Rendu : le fond perdu coupé ne déborde pas sur la carte voisine
  dans le PDF, le rendu image desktop et le rendu web ; sans découpe, mêmes
  octets qu'avant FT-137 pour les fixes.
- [x] **AC-7** Enregistrement : aller-retour `encode` / `decode` d'une liste
  de perso et de `layoutId` ; un `settings.json` d'avant FT-137 donne les
  mêmes réglages et aucune perso ; une perso illisible est ignorée ;
  `print.cutLayout` porte le type de la perso choisie (Q8).
- [x] **AC-8** Résolution : perso choisie sous un autre papier ou introuvable
  → fixe du même type (Q13) ; en Yu-Gi-Oh!, la perso garde ses écarts et se
  recentre (Q7).
- [x] **AC-9** Capacité : `perPage`, `SheetFill.free` et les places libres
  comptent les emplacements utilisables (Q6).
- [x] **AC-10** Non-régression : plans des trois fixes identiques à ceux
  d'avant FT-137 (4 papiers × 4 fonds perdus × recto / recto-verso).
- [x] **AC-11** Démo L1 : un outil de QA (`tool/qa/ft137_…`) écrit les PDF de
  Q1 à partir d'un `settings.json` ; Matéo les regarde (GO du lot).

### Lot L2 — liste et éditeur

- [x] **AC-12** Liste (ED1, ED1b, ED11, ED6d) : ordre, résumés, ligne choisie
  inversée, « Mes dispositions », grisées « pour A4 » sous un autre papier
  (Dupliquer seul), actions sur la ligne choisie ou survolée, « Dupliquer pour
  modifier » sur une fixe ; le segmenté de FT-132 et la ligne de grille ont
  disparu (Q10) ; bloc « Selon la disposition · <nom> » (Q5) ; résumé de la
  ligne Impression (« A4 · <nom> · 1 mm »).
- [x] **AC-13** Création (ED2) : nom prérempli et sélectionné (D4), menu
  d'origine, puce du papier et sa note, « Créer et modifier » ouvre l'éditeur
  sur la copie, « Annuler » ne crée rien.
- [x] **AC-14** Éditeur (ED3, ED3b, ED3w, ED10) : barre, feuille à l'échelle
  (zone imprimable en pointillés, traits de coupe, fond perdu plus clair,
  numéros), légende, compte, réglages, saisie au clavier et pas-à-pas (M5,
  D2), « + » / « − » des décalages, « Recentrer » quand un décalage n'est pas
  nul, pied d'état ; rien n'est enregistré avant « Enregistrer » ; retour
  (D7).
- [x] **AC-15** Emplacements vides (ED4) : clic = vide hachuré « vide » avec
  son numéro, second clic = rempli ; « 1 vide : n° 9 », « Tout remplir » ;
  compte 9 → 8.
- [x] **AC-16** Dépassements (ED5, ED5b, ED7b) : textes, cartes fautives et
  compte en rouge, Enregistrer désactivé sur erreur et pied « Corrigez le
  dépassement pour enregistrer. » ; avertissement sans blocage.
- [x] **AC-17** Renommer, dupliquer, supprimer (ED6, ED6b, ED6c) : nom dans
  l'éditeur (D4, H2) ; supprimer la perso en cours = dialogue puis Massicot ;
  une autre = toast avec « Annuler » qui la remet.
- [x] **AC-18** Copie de Silhouette (ED7, ED12) : repères fixes dessinés, zone
  de pose en pointillés orange, orientation grisée, bloc « Repères
  Silhouette », phrase d'ED12 hors A4 ou hors 63 × 88, note H1 (Q11 a).
- [x] **AC-19** Planche de l'Aperçu (ED8) : emplacement vide hachuré « vide »
  sur desktop, web et téléphone ; rien d'autre ne change sur la planche.
- [x] **AC-20** Téléphone et web étroit (ED9) : liste des fixes et des perso
  sans actions ni « Nouvelle disposition… », grisée « pour A3 », note ;
  lignes de 48 px.
- [x] **AC-21** Textes : tout en français et en anglais (`AppStrings`), sans
  débordement en anglais (supposition 17).
- [x] **AC-22** Captures de l'app à côté des écrans ED (même cadre), dans
  `refs/editeur-dispositions/captures-app/` ; GO de Matéo sur macOS et web.

### Lot L3 — export `.studio3`

- [x] **AC-23** Écriture : depuis le gabarit SCM embarqué, un fichier avec une
  forme par emplacement utilisable, à son trait de coupe (sans le décalage
  si Q11 a), compteur et tailles des blocs à jour, coupe des sections 5 et 6
  réécrite ; relu par un lecteur Dart (portage de `p.py` / `g.py`, dans les
  tests) : formes, positions à 0,01 mm, somme des sections + 1 024 = taille.
- [x] **AC-24** Copie de Silhouette non modifiée : ses formes tombent aux
  positions du gabarit SCM à 0,1 mm près (sinon écart consigné et montré à
  Matéo avant de continuer).
- [x] **AC-25** Bouton d'ED7 : présent seulement pour une copie de Silhouette,
  A4, cartes de 63 × 88 ; grisé avec des modifications ou une erreur ;
  desktop « Enregistrer sous », web téléchargement ; H5.
- [x] **AC-26** Licence : licence MIT de SCM dans `assets/licenses/` et
  `NOTICE.txt` (Q9).
- [ ] **AC-27** Preuve humaine : Matéo ouvre dans Silhouette Studio trois
  fichiers écrits depuis des copies de Silhouette en A4 (intacte ; sans
  l'emplacement en bas à droite ; écarts de 3 mm) ; vue Conception et onglet
  Envoyer conformes. **Rien n'est déclaré prouvé sans ses captures.** La découpe
  réelle reste à faire par lui (hors AC).

## Cible de convergence

### Architecture cible

- Domaine : `custom_layout.dart` (modèle, copie, contrôles), extension de
  `PageGrid` (écarts, vides, découpe) ou grille dédiée derrière la même API
  `tile` / `card` / `perPage` ; une seule entrée `PrintPlanner.gridFor(print,
  layouts, format)` qui remplace les appels `grid(paper, bleed, layout:)`
  dispersés (planche, web, Terminé, textes).
- `studio3_writer.dart` (L3), pur, sur octets ; gabarit lu par l'appelant.
- Présentation : liste et éditeur dans `widgets/layouts/` ; l'éditeur tient
  son brouillon dans un Cubit à lui (`LayoutEditorCubit`), le `ForgeCubit`
  n'enregistre qu'à « Enregistrer ».

### Reliquats / dépréciations

- `settingsPaperAndLayout` : le segmenté disparaît (Q10).
- `cutLayoutTooltip` : gardé en note.

## Spécification technique

### Fichiers impactés (prévision)

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| 1–3 | domaine | `lib/features/forge/domain/models/custom_layout.dart` | créer |
| 1–9 | domaine | `print_planner.dart`, `models/print_plan.dart` | étendre (`gridFor`, positions utilisables, découpe, miroir) |
| 7 | domaine | `settings_codec.dart`, `models/forge_settings.dart`, `models/print_settings.dart` | étendre |
| 6 | données | `data/pdf/pdf_document.dart`, `data/image_page_renderer.dart`, `data/web/web_page_renderer.dart` | découpe |
| 12–21 | présentation | `widgets/settings_groups.dart`, `widgets/layouts/*` (créer), `mobile/screens/mobile_settings_screen.dart`, `widgets/sheet_view.dart`, `web/web_sheet.dart`, `cubit/parts/settings_ops.dart` | étendre / créer |
| 21 | l10n | `lib/l10n/**` | textes FR / EN |
| 23–26 | domaine, données | `domain/studio3_writer.dart`, `assets/silhouette/a4-standard-v5.studio3`, `assets/licenses/` | créer |

## Précédents réutilisés

| Mécanisme | Précédent | Réutilisé |
|-----------|-----------|-----------|
| Grille, tuile, carte | `PageGrid` (`print_plan.dart:124`) | étendu |
| Miroir recto-verso | `PrintPlanner._duplex` (`print_planner.dart:937`) | étendu (décalage, vides) |
| Repères Silhouette | `SilhouetteLayout.registrationFills` | tel quel, sur la feuille entière en A3 / Tabloid |
| Bornes et pas au 0,05 | `PrintSettings._snap` (FT-132) | réutilisé |
| Relecture tolérante | `SettingsCodec.decode` (FT-132) | étendu |
| Enregistrer sous / téléchargement | `FilePickerDeckSaver`, `BrowserDeckSaver` (FT-121) | réutilisés |
| Bloc dépendant | `SettingsAttached` (FT-132) | tel quel |
| Toast avec Annuler | `undo_banner.dart` | réutilisé |

## Scénarios BDD de cadrage

### Couche domaine (L1, L3)

```gherkin
Feature: Disposition perso

  Scenario: AC-1 - Copie de Presse en A4
    Given le papier A4, un fond perdu de 1 mm, des cartes de 63 × 88 mm
    When je copie la disposition Presse
    Then la copie est en paysage, 4 colonnes et 2 lignes
    And l'écart entre les colonnes vaut 2 mm et entre les lignes 24 mm
    And ses traits de coupe sont ceux de la fixe Presse à 0,05 mm près

  Scenario: AC-2 - Fond perdu coupé au milieu d'un écart
    Given une copie de Silhouette en A4 et un fond perdu de 1 mm
    Then la grille mesure 257,75 × 179,25 mm fond perdu compris
    And entre deux cartes voisines chaque fond perdu s'arrête à 0,625 mm

  Scenario: AC-3 - La grille dépasse de la feuille
    Given une copie de Massicot en A4 portrait passée à 4 colonnes
    Then l'erreur dit 25 mm à gauche et 25 mm à droite

  Scenario: AC-4 - L'imprimante qui bave
    Given « Massicot sans le coin », emplacement 9 vide, et 22 cartes
    When je prépare le plan d'impression
    Then il y a 3 planches de 8, 8 et 6 cartes
    And l'emplacement 9 n'a ni image ni trait aux cartes

  Scenario: AC-5 - Verso en miroir
    Given une perso décalée de +4 mm vers la droite, l'emplacement 3 vide, recto-verso par le bord long en portrait
    Then la page verso est décalée de −4 mm
    And l'emplacement miroir du 3 est vide au verso

  Scenario: AC-7 - Réglages d'avant FT-137
    Given un settings.json écrit par la v0.1.9
    When je le relis
    Then les réglages sont les mêmes et la liste des perso est vide

  Scenario: AC-8 - Perso choisie sous un autre papier
    Given « Silhouette serrée » faite pour A4 et choisie
    When je passe au papier Letter
    Then l'impression utilise la disposition Silhouette

  Scenario: AC-23 - Fichier de coupe
    Given « Silhouette serrée » en A4, emplacement 8 vide
    When j'écris le fichier .studio3
    Then il contient 7 formes aux traits de coupe des emplacements 1 à 7
    And la somme des sections plus 1 024 octets égale la taille du fichier
```

### Couche présentation (L2, L3)

```gherkin
Feature: Liste et éditeur de dispositions

  Scenario: AC-12 - Perso grisée sous un autre papier
    Given deux perso faites pour A4 et le papier Letter
    Then elles sont grisées avec « pour A4 » et seule l'action Dupliquer reste

  Scenario: AC-15 - Laisser un emplacement vide
    Given l'éditeur d'une copie de Massicot en A4
    When je clique l'emplacement 9
    Then il est hachuré « vide », la colonne dit « 1 vide : n° 9 » et le compte passe à 8

  Scenario: AC-16 - Enregistrer bloqué par une erreur
    Given une grille qui dépasse de la feuille
    Then « Enregistrer » est désactivé et le pied dit « Corrigez le dépassement pour enregistrer. »

  Scenario: AC-20 - Téléphone
    Given l'app sur téléphone avec une perso enregistrée
    Then la liste la montre sans actions ni « Nouvelle disposition… »

  Scenario: AC-25 - Pas d'export hors A4
    Given une copie de Silhouette faite pour Letter
    Then il n'y a pas de bouton d'export et la phrase « Fichier de coupe : seulement en A4, pour des cartes de 63 × 88 mm. » s'affiche
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `custom_layout.dart` | domaine | `test/features/forge/domain/custom_layout_test.dart` | AC-1 à AC-3 |
| `print_planner.dart` | domaine | `test/features/forge/domain/print_planner_custom_test.dart` | AC-4, AC-5, AC-8, AC-9, AC-10 |
| rendus | données | `pdf_document_test.dart`, `image_page_renderer_test.dart`, `web_page_renderer_test.dart` | AC-6 |
| `settings_codec.dart` | domaine | `settings_codec_test.dart` | AC-7 |
| écrans | widget | `test/features/forge/presentation/layouts/*_test.dart` | AC-12 à AC-21 |
| `studio3_writer.dart` | domaine | `studio3_writer_test.dart` | AC-23, AC-24 |

## Matrice AC → BDD → unitaires → code → preuves

Lot L1 (2026-12-22). Tests rouges 7e5d027 (deux corrigés sans affaiblir,
6436dea), code fe83a45.

| AC | Contrat UI | Scénarios BDD | Tests unitaires | Code | Preuves |
|----|------------|---------------|-----------------|------|---------|
| AC-1 | — | Copie de Presse en A4 | `custom_layout_test.dart` (copies Q2/Q3 ; traits de coupe = fixe, 3 types × A4/Letter × 4 fonds perdus) | `custom_layout.dart` (`copyOf`) | vert |
| AC-2 | — | Fond perdu coupé | `print_planner_custom_test.dart` (AC-2) | `print_planner.dart` (`customGrid`), `print_plan.dart` (`clip`) | vert |
| AC-3 | — | Grille hors feuille | idem (AC-3) ; `custom_layout_test.dart` (saisie, bornes) | `PrintPlanner.check`, `layout_check.dart` | vert |
| AC-4 | — | Imprimante qui bave | idem (AC-4) ; `sheet_texts_ft137_test.dart` (P1) | plan, `_customCutMarks`, `_customPressGuides`, `_silhouette`, `calibrationPlan` | vert + PDF 1 à 4, 6 |
| AC-5 | — | Verso en miroir | idem (AC-5) | `PageGrid.mirrored`, `_duplex` | vert + PDF 5 |
| AC-6 | — | — | `pdf_clip_ft137_test.dart`, `image_page_renderer_ft137_test.dart`, `web_page_renderer_ft137_test.dart` | `pdf_document.dart`, `image_page_renderer.dart`, `web_page_renderer.dart` | vert + PDF 6 |
| AC-7 | — | Réglages d'avant | `settings_codec_ft137_test.dart` | `settings_codec.dart` | vert |
| AC-8 | — | Perso sous un autre papier | `print_planner_custom_test.dart` (AC-8), `forge_cubit_layouts_test.dart` | `print_settings.dart`, `settings_ops.dart` | vert |
| AC-9 | — | — | `print_planner_custom_test.dart` (AC-9) | `PageGrid.perPage` | vert |
| AC-10 | — | — | `print_planner_custom_test.dart` (AC-10, 48 cas) + suite existante inchangée | — | vert |
| AC-11 | — | — | `tool/qa/ft137_l1_pdf_test.dart` (lit `tool/qa/ft137/settings.json`) | — | PDF dans `refs/editeur-dispositions/pdf/` (non versionnés), pages en JPEG à côté ; **GO de Matéo le 2026-12-22** |
| AC-12 | Liste (ED1) | Perso grisée sous un autre papier | `layouts/layout_list_test.dart`, `layouts/settings_layouts_ft137_test.dart` ; anciens tests du segmenté adaptés (`settings_view_test`, `settings_groups_test`, `forge_page_test`, `mobile_settings_test`) | `widgets/layouts/layout_list.dart`, `settings_groups.dart` | vert + ED1, ED1b, ED6d, ED11 |
| AC-13 | Création (ED2) | — | `layouts/new_layout_dialog_test.dart`, `cubit/forge_cubit_layout_ops_test.dart` | `new_layout_dialog.dart`, `parts/layout_ops.dart` | vert + ED2 |
| AC-14 | Éditeur (ED3) | — | `layouts/layout_editor_test.dart`, `layouts/settings_layouts_ft137_test.dart` | `layout_editor.dart`, `layout_sheet.dart`, `forge_page.dart` | vert + ED3, ED3b, ED3w, ED10 |
| AC-15 | Éditeur, feuille | Laisser un emplacement vide | `layout_editor_test.dart` (ED4) | `layout_sheet.dart` | vert + ED4 |
| AC-16 | Dépassements | Enregistrer bloqué par une erreur | `layout_editor_test.dart` (ED5, ED5b, ED7b) | `layout_editor.dart` | vert + ED5, ED5b, ED7b |
| AC-17 | Supprimer | — | `forge_cubit_layout_ops_test.dart`, `settings_layouts_ft137_test.dart`, `layout_editor_test.dart` (D4, H2) | `layout_ops.dart`, `layout_dialogs.dart`, `undo_banner.dart` | vert + ED6, ED6b, ED6c |
| AC-18 | Silhouette | Pas d'export hors A4 (phrase) | `layout_editor_test.dart` (ED7, ED12) | `layout_editor.dart`, `layout_sheet.dart` | vert + ED7, ED12 |
| AC-19 | Planche (ED8) | — | `layouts/sheet_blanks_ft137_test.dart` | `sheet_view.dart`, `done_view.dart`, `web_sheet.dart` | vert + ED8 (sans images de cartes, voir E8) |
| AC-20 | Téléphone (ED9) | Téléphone | `layout_list_test.dart`, `settings_layouts_ft137_test.dart` | `mobile_settings_screen.dart`, `mobile_forge_page.dart` | vert + ED9 |
| AC-21 | Textes | — | `test/l10n/layout_strings_ft137_test.dart`, liste en anglais | `lib/l10n/layout_strings.dart`, `fr/`, `en/` | vert |
| AC-23 | Fichier de coupe | — | `domain/studio3_writer_test.dart` (lecteur `test/support/studio3_reader.dart`) | `domain/studio3_writer.dart` | vert ; relu aussi par `p.py` et `g.py` du coffre |
| AC-24 | — | — | `studio3_writer_test.dart` (AC-24) | `studio3_writer.dart` | vert : écart au gabarit 0,055 mm en x, 0,035 mm en y |
| AC-25 | Pas d'export hors A4 | — | `layouts/cut_file_export_test.dart`, `cubit/forge_cubit_cut_file_test.dart` | `layout_editor.dart`, `cut_file_toast.dart`, `parts/layout_ops.dart`, `forge_page.dart`, racines de composition | vert + captures ED7, ED7c, ED12 |
| AC-26 | — | — | `studio3_writer_test.dart` (licence), `test/app/licenses_test.dart` | `assets/licenses/silhouette-card-maker-MIT.txt`, `NOTICE.txt`, `lib/app/licenses.dart` | vert |
| AC-27 | — | — | `tool/qa/ft137_l3_studio3_test.dart` | — | trois fichiers dans `refs/editeur-dispositions/studio3/` ; **ouverture dans Silhouette Studio par Matéo attendue** |
| AC-22 | — | — | `tool/qa/ft137_l2_captures_test.dart` | — | `refs/editeur-dispositions/captures-app/` (sombre et clair) ; **GO de Matéo le 2026-12-22** (app macOS ; web non essayé) |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-12-22 | FT-081 : « format `.studio3` fermé, proxyforge ne peut pas le générer » | Écriture à partir du gabarit SCM, prouvée à l'ouverture (coffre, essais 1 à 3) | L3 |
| 2026-12-22 | FT-132 Q1 : « Perso » masquée, segmenté à trois choix | Liste de choix (Q10) | AC-12 |
| 2026-12-22 | § Modèle : la liste des perso dans `ForgeSettings.layouts` | La liste vit dans `PrintSettings.layouts` (avec `layoutId`) : le plan, l'Aperçu et les résumés la lisent sans plomberie nouvelle. Fichier inchangé (Q8) : `layouts` à la racine de `settings.json`, `print.layoutId` | AC-7 |
| 2026-12-22 | FT-081 : sous une planche Silhouette, « Gabarit Silhouette a4-standard-v5.studio3 · feuille n » | Pour une **perso** Silhouette, le gabarit SCM ne coupe plus les bonnes positions : le texte imprimé nomme sa disposition, « Fichier de coupe « <nom> » · feuille n » / « Cut file “<name>” · sheet n » (P1) ; fixes inchangées | AC-4 |
| 2026-12-22 | Maquette muette sur la suite de « Créer et modifier » | La perso créée (ou dupliquée) est enregistrée, **choisie** pour l'impression et ouverte dans l'éditeur | AC-13, AC-17 |
| 2026-12-22 | Maquette muette sur « Annuler » de l'éditeur | « Annuler » abandonne les modifications et ferme l'éditeur sans confirmation ; « Enregistrer » laisse l'éditeur ouvert (ED7 : « Enregistrée ») ; « Dupliquer » avec des modifications demande d'abord de les abandonner (H3) | AC-14, AC-17 |
| 2026-12-22 | FT-132 : contrôles grisés en Silhouette (fond perdu, traits) | Copie de Silhouette : le fond perdu reste actif (pourtour, Q2) ; traits toujours grisés ; notes du gabarit SCM réservées à la fixe | AC-12 |
| 2026-12-22 | Q9 : le gabarit « au commit `0da09b7` » | Le fichier de `~/Downloads/a4-standard-v5.studio3` (87 956 octets) ne correspond à aucune version du dépôt SCM (réenregistré par Silhouette Studio) : non utilisé. Embarqué : le fichier du dépôt, récupéré sur GitHub, blob `e68c355` (76 192 octets), identique au commit `0da09b7` et à `main` | AC-26 |
| 2026-12-22 | Maquette muette sur l'ordre des fiches | Chaque carte reprend la fiche du gabarit la plus proche (déplacement de moins de 0,1 mm pour une copie intacte), fiches gardées dans l'ordre du gabarit, cartes en trop copiées en fin de bloc ; la coupe GPGL suit l'ordre de lecture | AC-23 |
| 2026-12-22 | M7 « cartes de 63 × 88 mm » codé `format == Magic` en L2 | Comparaison par la taille : Pokémon, Lorcana et One Piece (63 × 88, autre arrondi) ont aussi le bouton ; la forme coupée reste celle du gabarit (coins de 3 mm) | AC-25 |
| 2026-12-22 | Q2 : la copie de Presse en Letter « 29,9 mm » | La gouttière se calcule sans erreur d'arrondi binaire (29,9 et non 29,85) : arrondi au 0,05 inférieur avec une tolérance de 1e-6 | AC-1 |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| AC-27 : ouverture des trois fichiers dans Silhouette Studio, sans capture transmise | fichiers relus par les outils Python du coffre | captures de Matéo (vue Conception, onglet Envoyer) | |
| Découpe réelle d'un `.studio3` écrit | ouverture et onglet Envoyer (Matéo) | découpe par Matéo, machine branchée | |
| Aperçu du fichier (section 2, PNG 512 × 512) resté celui du gabarit : 8 formes | aucune (vignette du navigateur de fichiers de Silhouette Studio) | à voir avec Matéo si la vignette gêne | |
| Transfert des perso vers le téléphone | — | carte « À trier » (Q8 a) | |

## Validation finale / preuves

- [x] `dart format .`
- [x] `flutter analyze`
- [x] `flutter test`
- [x] Design canonique figé (`refs/editeur-dispositions/`, export `_1`)
- [x] QA exécutée, sauf AC-27 (en dette)

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-12-22 | **L1 : en attente du GO de Matéo** (PDF de démo) | aucun côté code ; L2 et L3 non commencés | fe83a45 (code), suite collée ci-dessous |
| 2026-12-22 | **L1 : GO de Matéo** (« GO, lance L2 », après les PDF de démo) ; le texte P1 n'a pas été commenté | — | 7c5f637 |
| 2026-12-22 | **L2 : en attente du GO de Matéo** (captures à côté des écrans ED, puis l'app en vrai sur macOS et web) | aucun côté code ; app pas lancée en vrai par l'agent ; L3 non commencé | cb37b1e |
| 2026-12-22 | **L2 : GO de Matéo** (« GO, lance L3 », après l'essai de l'app macOS construite à 89039f7) | — | 89039f7 |
| 2026-12-22 | **L3 : en attente de Matéo** (ouverture des trois fichiers dans Silhouette Studio, vue Conception et onglet Envoyer) | AC-27 non prouvée ; découpe réelle hors AC | 94b7d43 |
| 2026-12-22 | **L3 : validé par Matéo** (« je valide », après la reconstruction de l'app macOS à 6f07d28) | aucune capture de Silhouette Studio transmise : AC-27 reste non cochée jusqu'aux captures (vue Conception, onglet Envoyer) ; découpe réelle hors AC | 6f07d28 |
| 2026-12-22 | **Fusionné dans main** (04cfd46) sur le mot de Matéo (« Oui, fusionne ») après remise à jour de la branche sur main (d50ef6f : FT-135, EN-009 ; suite 3 890 verts) ; non poussé, pas en ligne ; spec gardée dans `specs/active` (AC-27 sans captures, découpe réelle à faire) | AC-27 | 04cfd46 |
| 2026-12-24 | **Clos sur la décision de Matéo**, en ligne depuis la v0.1.10 (2026-12-23) : analyse 0 erreur, 0 avertissement ; suite 4 260 verts | AC-27 non prouvée, en dette | fc07d95 |

Preuves L3 (2026-12-22, HEAD 94b7d43) :

```
$ flutter analyze          → 0 error, 0 warning
$ flutter test             → +3754: All tests passed!
$ flutter test tool/qa/ft137_l3_studio3_test.dart
1-copie-intacte : 8 cartes, 76148 octets ; première 20.625 × 16.375 mm
2-sans-bas-droite : 7 cartes, 74111 octets ; première 20.625 × 16.375 mm
3-ecarts-3mm : 8 cartes, 76148 octets ; première 18.000 × 15.500 mm
$ python3 -I p.py / g.py (outils du coffre) → formes 63 × 88 aux mêmes cotes, matrices à moins de 0,1 mm de celles du gabarit (copie intacte), coupe : 64 BZ et 32 E (8 cartes), 56 et 28 (7 cartes), aucun octet hors ASCII
```

Preuves L2 (2026-12-22, HEAD cb37b1e) :

```
$ flutter analyze          → 0 error, 0 warning (infos déjà présentes sur main)
$ flutter test             → +3717: All tests passed!
$ flutter test tool/qa/ft137_l2_captures_test.dart → 40 captures (20 écrans × sombre et clair) dans refs/editeur-dispositions/captures-app/
```

Captures relues par l'agent face aux écrans ED : ED1b, ED2, ED4, ED5, ED6c, ED7, ED8, ED9. Corrigé après relecture (cb37b1e) : segmenté Orientation tronqué, libellé « Écart entre les colonnes » coupé, barre de l'éditeur qui débordait en Letter.

Preuves L1 (2026-12-22, HEAD fe83a45) :

```
$ dart format .            → Formatted 811 files (1 changed) : tool/qa/ft134_quantites_captures_test.dart, hors chantier, remis tel quel
$ flutter analyze          → 232 issues found : 0 error, 0 warning (infos déjà présentes sur main : deprecated_member_use, prefer_initializing_formals)
$ flutter test             → 02:49 +3660: All tests passed!
$ flutter test tool/qa/ft137_l1_pdf_test.dart → +6: All tests passed!
```

Pages relues par l'agent : « sans le coin » (8 cartes, emplacement 9 vide,
traits de marge), verso du recto-verso décalé (grille à gauche, vide en haut
à gauche, miroir juste), copie de Silhouette calée (repères, texte P1),
écarts de 0,5 mm avec 2 mm de fond perdu (fond perdu arrêté au milieu).

## Hors scope

- Placement libre des cartes (hors grille), grilles mêlant plusieurs tailles.
- Export `.studio3` en Letter, A3, Tabloid ou pour d'autres tailles de carte
  (M7) ; gabarits SCM d'une seule feuille A3 / Tabloid.
- Modifier les trois fixes ; transfert des perso entre appareils (Q8) ;
  dispositions dans le ZIP du deck.
- Découpe réelle (Matéo).

## Artefacts temporaires

- `refs/editeur-dispositions/` : maquette canonique, **reste** après la
  clôture ; `captures-app/` des lots s'y ajoute.
- `plans/editeur-dispositions/` : gitignored.

## Annexe A — copies des fixes (fond perdu 0 à 3 mm)

Calcul de l'agent (2026-12-22), marges = (feuille − grille) / 2, fond perdu
compris ; gouttière de Presse arrondie au 0,05 mm inférieur.

| Papier | Fond perdu | Massicot | Presse (colonnes ; lignes) | Silhouette |
|--------|------------|----------|----------------------------|------------|
| A4 | 0 | portrait 3 × 3, 189 × 264 | 4 × 2 ; 0 ; 26 | 255,75 × 177,25 |
| A4 | 1 | portrait 3 × 3, 195 × 270 | 2 ; 24 → 260 × 202 | 257,75 × 179,25 |
| A4 | 2 | portrait 3 × 3, 201 × 276 | 4 ; 22 | 259,75 × 181,25 |
| A4 | 3 | paysage 4 × 2, 276 × 188 | 6 ; 20 | 261,75 × 183,25 |
| Letter | 1 | portrait 3 × 3, 195 × 270 (marges 10,45 / 4,7) | 2 ; 29,9 | 257,75 × 179,25 |
| Letter | 3 | portrait 3 × 2 | 6 ; 25,9 (marges 1,7 : la fixe dépasse déjà) | 261,75 × 183,25 |
| A3 | 1 | paysage 6 × 3, 390 × 270 | portrait 4 × 4 : 2 ; 19,3 | portrait 4 × 4, 257,75 × 357,75 |
| Tabloid | 1 | paysage 6 × 3, 390 × 270 (marges 20,9 / 4,7) | portrait 4 × 4 : 2 ; 23,25 | portrait 4 × 4 |
