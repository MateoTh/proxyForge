# proxyforge — Aperçu : répartir les exemplaires d'une carte entre plusieurs artworks

Prompt à envoyer à Claude Design (2026-09-25). Maquette attendue : `refs/exemplaires/`.

---

## Contexte — à respecter absolument

On **fait évoluer** l'écran « Aperçu des cartes » de l'application desktop
proxyforge, dans le **même projet Claude Design** que `proxyforge.dc.html`,
« Aperçu des cartes », « Jetons recto-verso », « Réglages v2 » et « Rendu ».
Réutilise **exactement** les tokens (`--bg`, `--sf`, `--sf2`, `--hl`, `--bd`,
`--fg1…fg4`, `--pr`, `--prt`, `--prbg`, `--ok`, `--wa`, `--er`) et les
gabarits existants : boutons h 36/32 radius 8, tuiles de carte 63:88 radius 8,
badge quantité `×4` (mono 12, fond `--sf`, bordure `--hl`, radius 6,
haut-droite), badge double face 22 × 22 haut-gauche (cliquable : il montre
le verso), point `--pr` « modifiée » près du code d'extension, mono pour les
codes et les nombres, corps 14 / libellés 13. Pas de nouvelle couleur, pas de
nouvelle typo. Fenêtre **960 × 680**, minimum 800 × 600, thèmes clair **et**
sombre.

Rappel de l'écran actuel :

- **Grille** de tuiles, **une tuile par ligne de decklist** (`11 Plains (OTJ)
  272` → une tuile `×11`). Pied : à gauche « 3 cartes modifiées », à droite
  « Retour » et « Forger ».
- **Clic sur une tuile** → **panneau ancré en bas** (h 316, fond `--sf`,
  bordure haute `--hl`, ombre) : en-tête h 52 (nom 16/600, à droite
  `12 impressions` en 13 `--fg3`, bouton `x`), puis une **bande horizontale**
  défilante de tuiles d'impression (vignette ~ 136 × 190, sous chaque tuile
  `OTJ 272` mono + année `--fg4`, puis l'artiste en 13 `--fg3` ; étiquette
  `--prbg`/`--prt` pour les cadres spéciaux ; la tuile courante porte le
  badge « Sélectionnée » `--pr`). La bande a un ascenseur horizontal fin
  toujours visible en bas.
- **Cliquer une impression l'applique immédiatement** à la tuile (pas de
  bouton Valider) et réécrit la ligne de la decklist.

## Le problème

Quand une carte est en plusieurs exemplaires, **tous partagent le même
artwork**. Avec `11 Plains`, on ne peut pas en imprimer 5 avec un artwork et
6 avec un autre, ce qui est le cas le plus courant pour les terrains de base,
et parfois pour les cartes jouées à 4.

On veut pouvoir **répartir les exemplaires d'une tuile entre plusieurs
impressions**, puis réajuster ou regrouper.

## Règles métier (fixées, à ne pas rediscuter)

1. **Le total ne change jamais.** Répartir `×11` donne par exemple `×5` +
   `×6` ; on ne peut ni ajouter ni retirer d'exemplaires dans ce flux (éditer
   les quantités reste hors périmètre).
2. **Un groupe = une ligne de decklist.** `11 Plains (OTJ) 272` devient
   `5 Plains (OTJ) 272` et `6 Plains (BLB) 262` ; la decklist réécrite et le
   PDF suivent.
3. **Deux groupes sur la même impression fusionnent** : si je choisis pour le
   groupe B l'impression déjà portée par le groupe A, il ne reste qu'un groupe
   avec la somme.
4. Un groupe a **au moins 1 exemplaire** ; une tuile `×1` ne se répartit pas.
5. Les groupes d'une même carte restent **côte à côte** dans la grille, à la
   place de la tuile d'origine.
6. **Tout est réversible** : on peut regrouper tous les exemplaires sur une
   seule impression et revenir exactement à l'état de départ.
7. Le compteur du pied compte les **cartes** modifiées (une carte répartie
   compte pour une), pas les groupes.

## Ce qu'on attend de toi

L'interaction n'est pas tranchée. **Propose deux approches**, maquette chacune
de bout en bout, puis **dis laquelle tu recommandes et pourquoi**. Pistes
possibles, non exhaustives :

- **Depuis le panneau des impressions** : un compteur « Appliquer à [5] sur
  11 » dans l'en-tête ; cliquer une impression l'attribue à ce nombre
  d'exemplaires, le reste garde l'impression actuelle. La bande montre sur
  chaque impression combien d'exemplaires elle porte (`×5`, `×6`).
- **Depuis la tuile** : une action « Répartir » (menu, ou icône au survol)
  qui scinde la tuile en deux groupes, chacun avec son compteur ± et son
  propre panneau d'impressions ; « Regrouper » pour revenir en arrière.

Quelle que soit l'approche, il faut :

- que l'on voie **d'un coup d'œil dans la grille** qu'une carte est répartie,
  et en combien de groupes (sans confondre avec deux cartes différentes) ;
- **ajuster la répartition** (5/6 → 3/8) sans tout refaire ;
- **ajouter un 3ᵉ groupe** (ex. 11 = 4 + 4 + 3) ;
- **regrouper** tout sur une seule impression ;
- que le geste simple d'aujourd'hui reste **en un clic** : sur une tuile
  `×11` non répartie, cliquer une impression change les 11, comme
  maintenant.

## Écrans / états à maquetter (clair + sombre)

- **A. Grille, état initial** : `×11 Plains (OTJ) 272` parmi d'autres cartes.
- **B. Répartition en cours** : le geste qui fait passer de `×11` à `×5` + `×6`
  (panneau ouvert, compteur, etc. selon l'approche).
- **C. Grille après répartition** : les deux groupes côte à côte, lisibles
  comme « une même carte en deux artworks ».
- **D. Ajuster / 3ᵉ groupe** : passer à `4 + 4 + 3`.
- **E. Fusion** : choisir pour un groupe l'impression d'un autre (règle 3),
  avec le retour visuel de la fusion.
- **F. Regrouper** : revenir à une seule tuile `×11`.
- **G. Cas limites** : tuile `×1` (pas de répartition possible, sans que ça
  ait l'air cassé), carte double face répartie (le badge verso reste
  utilisable sur chaque groupe), impressions indisponibles (réseau).
- **H. Mobile** (iOS / Android, maquette `proxyforge-mobile.html` du même
  projet : grille 2 colonnes, tuile radius 10, tap → **feuille** des
  impressions en bas d'écran) : la même approche adaptée au tactile, sans
  survol. Au moins B et C.
- **I. Composants** : tuile de groupe (normale, survol, ouverte), compteur,
  toute nouvelle action ou étiquette, en clair et sombre.

## Copy

Français, sobre, style outil. Propose les libellés (action de répartition,
regroupement, compteur, infobulles) et évite le jargon : « groupe »,
« exemplaire », « impression », « artwork » sont les mots de l'utilisateur ;
« Dos » est réservé au dos de carte, « Verso » à la 2ᵉ face d'une double face.

## Données d'exemple

Decklist : `deck-test.txt` (82 lignes), qui contient `11 Plains (OTJ) 272`.
Pour le panneau, les 12 impressions de Plains suivantes, de la plus récente à
la plus ancienne (réelles, Scryfall) :

| Code | Année | Artiste | Cadre |
|---|---|---|---|
| DSK 278 | 2024 | Josu Hernaiz | — |
| DSK 277 | 2024 | Marco Gorlei | — |
| DSK 272 | 2024 | Dan Mumford | Pleine illustration |
| BLB 370 | 2024 | Julian Kok Joon Wen | — |
| BLB 369 | 2024 | Piotr Dura | — |
| BLB 265 | 2024 | Carlos Palma Cruchaga | Pleine illustration |
| BLB 264 | 2024 | Carlos Palma Cruchaga | Pleine illustration |
| BLB 263 | 2024 | Carlos Palma Cruchaga | Pleine illustration |
| BLB 262 | 2024 | Carlos Palma Cruchaga | Pleine illustration |
| OTJ 278 | 2024 | Adam Paquette | — |
| OTJ 277 | 2024 | Sergey Glushakov | — |
| OTJ 272 | 2024 | Salvatorre Zee Yazzie | Pleine illustration (ligne de la decklist) |

Répartition d'exemple : `5 × OTJ 272` + `6 × BLB 262`, puis `4 × OTJ 272` +
`4 × BLB 262` + `3 × DSK 272`.

## Hors périmètre (ne pas dessiner)

Édition du **total** d'exemplaires, ajout / suppression de cartes, jetons
(ils ont leur propre compteur), choix de la langue, tri / filtre /
recherche, glisser-déposer entre groupes.

## Livrables

Les deux approches, chacune avec A à G en clair et sombre, plus H (mobile) et
I (composants) pour **l'approche recommandée**, et une courte note qui
justifie la recommandation. Même projet que `proxyforge.dc.html` pour
partager les tokens ; Material 3 sous-jacent, composants standards.
