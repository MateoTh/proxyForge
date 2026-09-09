# proxyforge — section « Jetons » de l'écran Aperçu (FT-022)

## Contexte — à respecter absolument

C'est une **extension de l'écran Aperçu** de l'application desktop
proxyforge, dont le design system existe déjà (projet « Maquette ProxyForge
design system », fichiers `proxyforge.dc.html`, « Aperçu des cartes »,
« Réglages d'impression »). Réutilise **exactement** ses tokens (`--bg`,
`--sf`, `--sf2`, `--hl`, `--bd`, `--fg1…fg4`, `--pr`, `--prt`, `--prbg`,
`--ok`, `--wa`, `--er`), ses gabarits (boutons h 36/32 radius 8, tuile de
carte 63:88 radius 8 avec badges `×4` et recto/verso, mono pour codes et
nombres, corps 14 / libellés 13) et sa structure (padding 24/28, pied collé
en bas avec trait `--hl`, panneau d'impressions ancré en bas). Pas de nouvelle
couleur, pas de nouvelle typo. Fenêtre de référence **960 × 680**, minimum
800 × 600, thèmes clair **et** sombre.

## Ce qui change dans le produit

Un **jeton** (token) est un objet créé par l'effet d'une carte : le Trésor de
Dockside Extortionist, le Soldat 1/1 de Raise the Alarm… Il n'est pas dans la
decklist, mais Scryfall sait quels jetons chaque carte crée. L'app les
**détecte** à la résolution et les **propose** à l'Aperçu ; l'utilisateur
coche ceux à imprimer, règle la quantité, choisit l'illustration comme pour
une carte. Les jetons cochés sont imprimés **après les cartes**, dans le même
PDF / ZIP, et listés dans une section `// Jetons` de la decklist. Sont
détectés aussi les **emblèmes** de planeswalker, les **donjons** et les cartes
d'aide (The Ring). L'utilisateur peut aussi écrire lui-même des jetons dans
sa decklist sous une ligne `// Jetons`.

Rien d'autre ne bouge : grille des cartes, panneau d'impressions, pied,
Repos, En cours, Terminé restent tels quels.

## Écrans / états à maquetter (un artboard par état, clair + sombre)

### A. Aperçu — grille + section Jetons
Sous la grille des cartes (qui défile), dans le **même défilement**, une
section **« Jetons »** :

- **En-tête de section** (h 36) : titre « Jetons » 14/600 `--fg1`, puis en
  13 `--fg3` : `5 détectés · 4 à imprimer`. À droite, deux liens 13 `--prt`
  : « Tout cocher » · « Tout décocher ». Un trait `--hl` au-dessus de
  l'en-tête sépare la section des cartes.
- **Grille de jetons**, mêmes colonnes et même tuile que les cartes (63:88,
  radius 8, nom 13/500, code mono 12 `--fg3`), avec trois différences :
  1. en haut à gauche, une **case à cocher** 18 × 18 (fond `--sf`, bordure
     `--hl`, radius 4 ; cochée : fond `--pr`, coche blanche) ;
  2. en haut à droite, à la place du badge `×4`, un **compteur** `− 1 +`
     (fond `--sf`, bordure `--hl`, radius 6, h 22 ; chiffres mono 12 ; `−`
     grisé à 1) ; visible seulement si le jeton est coché ;
  3. sous le code, une **étiquette de nature** `--prbg`/`--prt` 11/500
     radius 4 uniquement pour ce qui n'est pas un jeton strict : « Emblème »,
     « Donjon », « Aide ». Un jeton strict n'a pas d'étiquette.
- Tuile **décochée** : image à 40 % d'opacité, nom en `--fg3`, pas de
  compteur. Cocher remet l'opacité et affiche `− 1 +`.
- Cliquer l'**image** ouvre le panneau d'impressions existant (même
  composant, ordre le plus récent d'abord) ; le point « modifiée » `--pr`
  apparaît près du code comme pour une carte.
- Sous la grille de jetons, une ligne d'aide 13 `--fg3` : « Ajoutez vos
  propres jetons dans la decklist sous une ligne `// Jetons`, par exemple
  `2 Treasure (TAFR) 15`. » (le code en mono).
- Le **résumé de run** en haut gagne les jetons : `deck-test.txt — 68
  lignes, 71 cartes · 4 jetons`.
- Le **pied** ne change pas (« 3 cartes modifiées » · Retour · Forger).

Deux artboards : **A1** défauts (tout coché ×1, aucun modifié) ; **A2**
après action (un jeton décoché, un Trésor à ×3, un jeton avec le point
« modifiée », panneau d'impressions ouvert sur ce jeton).

### B. Aperçu — aucun jeton détecté
La section n'apparaît **pas** du tout : l'écran Aperçu est exactement celui
d'aujourd'hui. Un artboard, pour fixer qu'il n'y a ni titre vide ni message
« Aucun jeton ».

### C. Aperçu — chargement
Pendant la résolution, la grille des cartes montre ses squelettes (existant)
et la section Jetons n'est pas encore là. Puis, cartes affichées, les jetons
se résolvent (un second appel Scryfall) : l'en-tête « Jetons » est présent
avec `Détection…` en 13 `--fg3` et **deux tuiles squelette**. Un artboard.

### D. Composants
La tuile de jeton : cochée ×1, cochée ×3, décochée, avec étiquette
« Emblème », avec étiquette « Donjon », survol, modifiée. La case à cocher
(3 états). Le compteur `− 1 +` (normal, `−` grisé). L'en-tête de section.

## Données d'exemple

Decklist `deck-test.txt`, 68 lignes, 71 cartes, comme les maquettes
précédentes. Jetons détectés, dans cet ordre :

| Nom | Code | Nature | Défaut |
|---|---|---|---|
| Treasure | TAFR 15 | jeton | coché ×1 (A2 : ×3) |
| Soldier | TMKC 3 | jeton | coché ×1 |
| Food | TSOC 27 | jeton | coché ×1 (A2 : décoché) |
| Elspeth, Sun's Champion Emblem | TCMM 80 | Emblème | coché ×1 |
| Dungeon of the Mad Mage | TAFR 20 | Donjon | coché ×1 |

A2 : Treasure ×3 avec le point « modifiée » (impression changée pour
`TXLN 7`), panneau d'impressions ouvert sur Treasure (6 tuiles réelles :
TXLN 7 · 2017 · Florian de Gesincourt ; TXLN 8 · 2017 · Zoltan Boros ; PLNY 1
· 2018 · YW Tang ; TRNA 12 · 2019 · Mark Behm ; T2X2 22 · 2022 ; TAFR 15 ·
2021 — sélectionnée : TXLN 7). Résumé A2 : `71 cartes · 6 jetons`.

## Hors périmètre (ne pas dessiner)

Recherche de jeton dans l'app (l'ajout manuel passe par la decklist), tri ou
filtre, suggestion de quantité par carte créatrice, image de dos par jeton,
jetons dans les écrans En cours / Terminé.

## Livrables

A1, A2, B, C en clair et sombre (8), plus D (composants) : **9 artboards**,
dans le même projet que `proxyforge.dc.html` pour partager les tokens.
Material 3 sous-jacent, composants standards.
