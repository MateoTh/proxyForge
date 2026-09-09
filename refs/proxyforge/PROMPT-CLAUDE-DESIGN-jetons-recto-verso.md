# proxyforge — jetons recto-verso dans la section « Jetons » (complément)

## Contexte — à respecter absolument

C'est un **complément** de la maquette « section Jetons de l'Aperçu »
(prompt précédent), dans le **même projet Claude Design** que
`proxyforge.dc.html`, « Aperçu des cartes », « Réglages d'impression » et
« Jetons ». Réutilise **exactement** les tokens (`--bg`, `--sf`, `--sf2`,
`--hl`, `--bd`, `--fg1…fg4`, `--pr`, `--prt`, `--prbg`, `--ok`, `--wa`,
`--er`), les gabarits (tuile 63:88 radius 8, case à cocher 18, compteur
`− 1 +`, contrôle segmenté des Réglages d'impression, panneau ancré en bas
h 316 avec en-tête h 52 et bande horizontale de tuiles) et la structure
(padding 24/28). Pas de nouvelle couleur, pas de nouvelle typo. Fenêtre
**960 × 680**, thèmes clair **et** sombre.

## Ce qui change dans le produit

Pour gagner de la place, les jetons s'impriment **recto-verso : un jeton par
face** d'une même carte (Trésor devant, Soldat derrière). L'app forme les
**paires automatiquement** ; l'utilisateur peut **choisir quel jeton va au dos
de quel autre**, ou remettre un jeton en simple face. Deux faces identiques
sont impossibles (jamais Trésor / Trésor). Les jetons déjà double face (The
Ring) et les emblèmes / donjons restent en simple face par défaut.

## Écrans / états à maquetter (un artboard par état, clair + sombre)

### A. Section Jetons — mode Recto-verso (défaut)
- Dans l'**en-tête de section** (celui de la maquette Jetons), à gauche des
  liens « Tout cocher · Tout décocher », un **contrôle segmenté** à deux
  positions `Simple face` · `Recto-verso` (même composant que les Réglages
  d'impression, h 28). Le sous-titre devient : `6 jetons · 3 cartes
  recto-verso` (mono pour les nombres).
- Une **paire** occupe **une tuile** : le recto en grand (image 63:88), et le
  **verso en vignette** 40 % de la largeur, même ratio, radius 6, bordure
  `--sf` 2 px + ombre légère, qui **chevauche le coin bas-droit** de la tuile
  (débord de 8 px). Sous la tuile : deux lignes de nom, `Treasure` 13/500
  `--fg1` puis `Soldier` 13 `--fg3` précédé d'une petite icône recto-verso ;
  codes mono 12 `--fg3` : `TAFR 15 · TMKC 3`.
- Sous les codes, un **bouton texte** 12 `--prt` « Changer le dos ». Un jeton
  **en simple face** en mode recto-verso montre à la place « Ajouter un dos ».
- Survol de la vignette verso : elle passe à 60 % et le recto se réduit
  (aperçu du dos) — un artboard **A2** montre cet état sur une tuile.
- Case à cocher et compteur `− 1 +` comme dans la maquette Jetons : le
  compteur d'une paire compte des **cartes** (`× 2` = deux cartes
  Trésor/Soldat) ; le compteur d'un jeton seul compte des jetons.
- **A1** : défaut, 6 jetons, 3 paires (Trésor/Soldat ×2, Trésor/Nourriture
  ×1), l'emblème d'Elspeth et le donjon en simple face avec « Ajouter un dos ».

### B. Panneau « Choisir le dos »
Au clic sur « Changer le dos » (ou « Ajouter un dos ») : le **panneau ancré
en bas** (même gabarit que le panneau d'impressions) :
- En-tête h 52 : « Au dos de Treasure » 16/600, à droite `× 2 cartes` 13
  `--fg3`, bouton fermer `x`.
- Bande horizontale : d'abord une tuile **« Aucun — simple face »** (cadre
  pointillé `--bd`, icône, texte 13 `--fg3`), puis les autres jetons cochés en
  tuiles 63:88 (image, nom 13/500, code mono 12). La tuile du dos **actuel**
  porte l'anneau `--pr` 2 px et le badge « Sélectionné ». Les jetons déjà au
  dos d'un autre montrent sous leur nom, en 12 `--fg3`, « au dos de Food » :
  les choisir les **déplace** (leur ancienne paire se recompose seule).
- Le Trésor lui-même n'apparaît **pas** dans la bande (deux faces
  identiques impossibles). Un jeton déjà double face (The Ring) non plus.
- Un clic applique immédiatement, le panneau reste ouvert, la tuile derrière
  se met à jour. Un artboard **B**.

### C. Mode Simple face
Le segmenté sur `Simple face` : toutes les tuiles redeviennent celles de la
maquette Jetons (une image, un nom, pas de vignette verso, pas de bouton
« Changer le dos ») ; sous-titre `6 jetons`. Un artboard **C**.

### D. Composants
La tuile paire (normale, survol du verso, décochée), la tuile « Ajouter un
dos », le segmenté `Simple face · Recto-verso`, la tuile « Aucun — simple
face », la tuile de dos avec mention « au dos de Food », la tuile de dos
sélectionnée.

## Données d'exemple

Mêmes jetons que la maquette Jetons, avec quantités : Treasure ×3 (TAFR 15),
Soldier ×2 (TMKC 3), Food ×1 (TSOC 27), Elspeth, Sun's Champion Emblem ×1
(TCMM 80), Dungeon of the Mad Mage ×1 (TAFR 20), plus **The Ring** ×1 (TLTR
H13, déjà double face). Paires automatiques : Treasure / Soldier ×2, Treasure
/ Food ×1 ; simple face : Emblème, Donjon, The Ring. Panneau B ouvert sur
Treasure (dos actuel : Soldier ; Food affiché « au dos de Treasure » n'apparaît
pas puisque c'est le même recto — montrer plutôt Soldier sélectionné, Food,
l'Emblème, le Donjon, et « Aucun »).

## Hors périmètre (ne pas dessiner)

Glisser-déposer d'un jeton sur un autre, dos par exemplaire (tous les
exemplaires d'une paire ont le même dos), image de dos générique pour les
jetons, écrans En cours / Terminé.

## Livrables

A1, A2, B, C en clair et sombre (8), plus D : **9 artboards**, dans le même
projet que les précédents.
