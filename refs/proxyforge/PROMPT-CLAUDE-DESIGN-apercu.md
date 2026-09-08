# proxyforge — écran « Aperçu » (choix de l'artwork avant Forger)

## Contexte — à respecter absolument

C'est un **nouvel état** de l'application desktop proxyforge, dont le design
system existe déjà (projet « Maquette ProxyForge design system », fichier
`proxyforge.dc.html`). Réutilise **exactement** ses tokens (`--bg`, `--sf`,
`--sf2`, `--hl`, `--bd`, `--fg1…fg4`, `--pr`, `--prt`, `--prbg`, `--ok`,
`--wa`, `--er`), ses gabarits (boutons h 36/32 radius 8, cartes radius 12
bordure `--hl`, mono pour codes et numéros, corps 14 / libellés 13) et sa
structure (padding 24/28, pied collé en bas avec trait `--hl`). Pas de
nouvelle couleur, pas de nouvelle typo. Fenêtre de référence **960 × 680**,
minimum 800 × 600, thèmes clair **et** sombre.

## Où il s'insère

Sur l'écran **Repos**, à gauche de « Forger » dans le pied, un bouton
secondaire **« Aperçu des cartes »** (icône `layout-grid`), actif dans les
mêmes conditions que « Forger ». Il lance parsing + résolution Scryfall (2 s),
puis affiche cet écran. « Forger » reste accessible directement pour qui ne
veut rien choisir.

## Ce que fait l'écran

Montrer toutes les cartes résolues de la decklist avec leur image, laisser
l'utilisateur **cliquer une carte** pour voir ses **impressions**
(les différents artworks / cadres, par extension) et en **choisir une**. La
sélection met à jour la ligne de decklist correspondante ; puis « Forger »
enchaîne le pipeline normal. Une seule décision par carte, optionnelle : c'est
un écran de **revue**, pas un éditeur.

## Écrans / états à maquetter (un artboard par état, clair + sombre)

### A. Aperçu — grille
- **Résumé de run** en haut (même composant que l'écran En cours) :
  `deck-test.txt — 68 lignes, 71 cartes`, à droite `×2 · upscayl-standard-4x`.
- **Grille de cartes** défilante, colonnes fluides (5 à 6 à 960 px), ratio
  **63:88** (carte Magic), coins arrondis 8, image `normal` Scryfall.
  Chaque tuile : image ; en bas, nom 13/500 `--fg1` sur une ligne (ellipse) ;
  sous le nom, en mono 12 `--fg3` : `CMR 136` ; en haut à droite un badge
  quantité `×4` (mono 12, fond `--sf`, bordure `--hl`, radius 6) si > 1 ; une
  petite icône « recto/verso » en haut à gauche pour les cartes double face.
  Survol : bordure `--pr` 2 px + légère élévation. Tuile **modifiée** (une
  autre impression a été choisie) : petit point `--pr` près du code
  d'extension, et le code affiché est le nouveau.
- Un **panneau d'avertissements** replié en bas de la grille s'il y a des
  lignes non reconnues / introuvables (même composant que l'écran Terminé).
- **Pied** : à gauche un texte 13 `--fg3` « 3 cartes modifiées » (ou rien) ;
  à droite « Retour » (secondaire h 36) et **« Forger »** (primaire h 36,
  icône `hammer`).

### B. Aperçu — impressions d'une carte (panneau)
Au clic sur une tuile : un **panneau ancré en bas** (hauteur ~ 300 px, fond
`--sf`, bordure haute `--hl`, ombre), la grille reste visible derrière et
défile toujours.
- En-tête h 52 : nom de la carte 16/600, à droite `Nadier's Nightblade ·
  6 impressions` en 13 `--fg3`, bouton fermer `x`.
- **Bande horizontale défilante** de tuiles d'impressions, ratio 63:88,
  hauteur ~ 200 px, image `normal`. Sous chaque tuile, deux lignes : ligne 1
  mono 12.5 `--fg1` `CMM 641` + à droite l'année `2023` en `--fg4` ; ligne 2
  13 `--fg3` `Douglas Shuler` (l'artiste). Une étiquette `--prbg`/`--prt`
  discrète pour les cadres spéciaux (« Cadre inversé », « Bordure étendue »,
  « Sans bordure », « Promo »).
- La **tuile sélectionnée** : bordure `--pr` 2 px, badge « Sélectionnée »
  (fond `--pr`, texte blanc, 11/600, radius 6, collé en haut de la tuile)
  — c'est l'équivalent du « Selected printing » d'Archidekt, mais dans notre
  langage visuel.
- Cliquer une autre tuile la sélectionne immédiatement (pas de bouton
  Valider) ; la tuile de la grille derrière se met à jour.
- Ordre : la plus récente à gauche.

### C. Chargements et erreurs
- Vignette en cours de chargement : rectangle `--hl` (squelette) avec léger
  balayage.
- Impressions en cours de chargement : bande de 4 squelettes.
- Impressions indisponibles : à la place de la bande, une ligne 13 `--fg3`
  « Impressions indisponibles · Réessayer » (lien `--prt`).
- Carte sans `oracle_id` (rare) : tuile normale mais non cliquable, curseur
  par défaut, infobulle « Pas d'autres impressions connues ».

### D. Repos avec le nouveau bouton
L'écran Repos existant, avec « Aperçu des cartes » à gauche de « Forger »
dans le pied — actif et désactivé.

### E. Composants
La tuile de carte (normale, survol, modifiée, DFC, ×4), la tuile d'impression
(normale, sélectionnée, cadre spécial), le squelette, l'état « Impressions
indisponibles ».

## Données d'exemple

Decklist : la même que la maquette d'origine (`deck-test.txt`, 68 lignes,
71 cartes). Pour le panneau B, utiliser **Nadier's Nightblade** et ses 6
impressions réelles, de la plus récente à la plus ancienne :

| Code | Année | Artiste | Cadre |
|---|---|---|---|
| PLST BLC-184 | 2024 | Randy Vargas | — |
| BLC 184 | 2024 | Randy Vargas | — |
| MH3 275 | 2024 | Randy Vargas | — |
| CMM 641 | 2023 | Douglas Shuler | Cadre inversé |
| CMM 175 | 2023 | Randy Vargas | — |
| CMR 136 | 2020 | Randy Vargas | — (sélectionnée : c'est la ligne de la decklist) |

Texte du pied après un changement : « 1 carte modifiée ».

## Hors périmètre (ne pas dessiner)

Choix de la **langue** d'impression, tri/filtre de la grille, recherche,
édition des quantités, drag & drop. Cet écran ne fait qu'une chose.

## Livrables

Artboards A, B, C, D en clair et sombre (8), plus E (composants) : **9 à 10
artboards**, dans le même projet que `proxyforge.dc.html` pour partager les
tokens. Material 3 sous-jacent, composants standards.
