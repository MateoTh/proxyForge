# proxyforge — micro-animations

Spécification de quatorze animations légères, à lire avec la maquette `proxyforge-micro-animations.html` (ouvrir le fichier dans un navigateur, en gardant le dossier `agrandir-img` à côté). Chaque animation y tourne en boucle avec un pointeur simulé ; les boucles durent 3 à 8 secondes pour la démonstration, les durées réelles sont celles indiquées ci-dessous. La maquette montre aussi la version « moins de mouvement » de chacune, cinq cas en thème clair et cinq au format téléphone 390 × 844.

## Règles communes

- Chaque animation explique quelque chose : d’où vient un élément, ce qui a changé, combien de temps il reste.
- Durée entre 150 et 300 ms, sauf mention contraire. Courbe amortie en sortie : `cubic-bezier(.2, .8, .2, 1)`.
- Aucune animation ne retarde une action ; un second clic pendant l’animation est pris en compte tout de suite.
- Propriétés animées : translations, échelles, opacités et changements de couleur. Par exception, là où c’est indiqué : une largeur (MA3, et une hauteur sur téléphone ; le filet de MA8), un tracé (MA6, MA10), un contour ou une ombre (MA2, MA4, MA9, MA11), le demi-tour du chevron (MA3). Jamais de rotation d’un contenu, de flou ni de rebond.
- Moins de mouvement : fondus de 100 ms au plus, pas de déplacement, pas de tremblement, pas de respiration. MA5 et MA8 gardent leur progression, qui est une information. La règle réduite de chaque animation est donnée plus bas.
- Thème clair et téléphone : à l’identique, sauf là où une ligne « Thème clair » ou « Téléphone » dit autre chose.
- L’éventail d’exemplaires reste toujours déployé dans la grille : il n’a pas d’animation d’ouverture.

## Le choix des arts

Ces quatre animations portent les mécaniques de la refonte (page 15) : elles montrent d’où vient ce qui apparaît et ce qui vient de changer.

### MA1 · Changement d’art en vague

L’ancienne image fond vers la nouvelle. Avec « Appliquer aux N exemplaires », la vague parcourt l’éventail de gauche à droite ; elle remplace le flash de 300 ms.

- fondu 150 ms
- 60 ms entre deux exemplaires
- plafonner la vague à 600 ms au total

**Moins de mouvement :** Toutes les images changent ensemble, en un fondu de 100 ms ; il n’y a plus de vague.

**Thème clair :** À l’identique.

**Téléphone :** À l’identique, depuis la feuille du bas.

### MA2 · Panneau du bas

Le panneau monte et la grille remonte en même temps, juste assez pour que la carte ouverte reste visible.

- 200 ms à l’ouverture comme à la fermeture
- contour d’accent 50 ms avant

**Moins de mouvement :** Le panneau apparaît en fondu de 100 ms ; la grille prend sa position remontée sans transition.

**Téléphone :** Le panneau devient la feuille du bas. Elle monte en 250 ms au lieu de 200 (la distance est plus grande) et la grille remonte dans le même temps ; fermeture en 250 ms.

### MA3 · Catégories repliables

Le chevron pivote d’un demi-tour, les vignettes s’effacent, puis la catégorie se réduit à sa bande de 36 px ; les voisines suivent.

- vignettes 100 ms
- largeur et chevron 200 ms
- titre vertical 100 ms

**Moins de mouvement :** Le chevron change de sens et la catégorie prend sa largeur repliée sans transition ; seuls les contenus se fondent, en 100 ms.

**Téléphone :** Les catégories sont empilées et le repli est vertical : la hauteur se réduit à la ligne de titre (44 px) au lieu de la largeur. Le chevron pointe vers le haut quand la catégorie est ouverte, vers le bas quand elle est repliée ; même demi-tour, mêmes durées.

### MA4 · D’un exemplaire à l’autre

L’exemplaire levé redescend pendant que le suivant monte ; la bande d’arts glisse dans le sens de la navigation.

- levée 10 px
- 200 ms
- bande : 14 px et opacité 0,3 → 1 en 250 ms

**Moins de mouvement :** La levée et le contour d’accent passent d’un exemplaire à l’autre sans transition ; la bande d’arts se fond en 100 ms, sans glisser.

**Téléphone :** À l’identique, les flèches et la bande d’arts étant dans la feuille du bas.

## Les retours de l’app

Ce que l’app fait, dit en mouvement plutôt qu’en texte.

### MA5 · La forge en cours

Les neuf emplacements de la planche se remplissent un à un, au rythme réel de la progression. C’est l’écho du logo de chargement.

- une carte = une image traitée
- apparition 200 ms, échelle 0,94 → 1
- barre continue

**Moins de mouvement :** Les emplacements se remplissent toujours au rythme de la progression, en fondu de 100 ms, sans effet d’échelle ; la barre reste continue.

**Thème clair :** À l’identique ; la feuille garde sa couleur papier, la barre reste dans l’accent.

### MA6 · Terminé

Les planches arrivent en pile, la coche se trace, puis les actions apparaissent.

- planches 250 ms, cascade 120 ms
- coche 350 ms
- boutons 250 ms

**Moins de mouvement :** Les planches apparaissent ensemble, déjà empilées, en fondu de 100 ms ; la coche apparaît entière, puis les boutons, en fondu.

### MA7 · Analyse de la decklist

Les compteurs défilent jusqu’à leur valeur ; la ligne non reconnue signale son erreur par un bref tremblement.

- compteurs 1 s au plus, fin amortie
- tremblement 300 ms, ±5 px, une seule fois

**Moins de mouvement :** Les compteurs affichent directement leur valeur, en fondu de 100 ms. La ligne en erreur ne tremble pas : elle garde sa couleur d’erreur et reçoit un filet à gauche.

### MA8 · Toast avec décompte

Le toast monte ; un filet d’accent se vide pendant les six secondes où « Annuler » reste possible.

- entrée et sortie 200 ms
- filet linéaire sur 6 s

**Moins de mouvement :** Le toast apparaît et disparaît en fondu de 100 ms, sans monter ; le filet se vide toujours sur 6 s.

**Thème clair :** À l’identique ; le toast reste inversé (fond encre, texte papier), le filet reste dans l’accent.

**Téléphone :** À l’identique ; le toast occupe la largeur moins 16 px de marge de chaque côté, au-dessus de la zone de geste.

### MA9 · Dépôt d’un fichier

Tant qu’un fichier survole la fenêtre, le contour de la decklist respire dans la couleur d’accent ; au dépôt, le texte apparaît.

- respiration 0,6 s aller, 0,6 s retour
- apparition du texte 200 ms

**Moins de mouvement :** Le contour d’accent et « Déposez pour importer » restent fixes tant que le fichier survole la fenêtre ; ils apparaissent et disparaissent en fondu de 100 ms.

**Téléphone :** Sans objet au toucher : aucun fichier ne survole l’écran, l’import passe par « Choisir un fichier… ».

## Le caractère

Des détails courts, qui ne retardent jamais une action. Les survols (MA11) ne concernent ni le mobile ni le tactile.

### MA10 · Changement de jeu

L’accent passe d’une couleur à l’autre en fondu ; les traits de l’accueil s’effacent puis se redessinent de bas en haut.

- couleurs 250 ms
- traits : 300 ms pour effacer, 300 ms pour redessiner, 200 ms de chevauchement

**Moins de mouvement :** L’accent change en fondu de 100 ms ; les traits passent d’une couleur à l’autre en fondu, sans se redessiner.

**Thème clair :** Mêmes durées, autres valeurs : texte et traits de #A8480A (Magic) à #1F55C8 (Pokémon), bouton de #FF8C1A à #3B7BFF.

### MA11 · Survol d’une tuile

La carte se lève légèrement avec une ombre courte ; le bouton « Aux N » apparaît en fondu.

- levée 3 px
- 150 ms
- bouton 150 ms

**Moins de mouvement :** La tuile ne se lève pas et ne prend pas d’ombre ; le bouton « Aux N » apparaît en fondu de 100 ms.

**Thème clair :** Même levée, ombre plus légère : rgba(20, 17, 13, .18) au lieu de rgba(0, 0, 0, .55). Non montré.

**Téléphone :** Pas de survol au toucher. À la place, un retour à l’appui : l’opacité de la tuile passe de 1 à 0,85 en 100 ms pendant l’appui et revient en 150 ms ; ni levée ni ombre. Le bouton « Aux N » n’existe pas au toucher : l’action reste « Appliquer aux N exemplaires », dans l’en-tête de la feuille.

### MA12 · Bouton principal

Un léger enfoncement au clic, comme un coup porté.

- échelle 0,96 en 80 ms
- retour 200 ms amorti

**Moins de mouvement :** Pas d’enfoncement : le bouton s’éclaircit le temps de l’appui, en fondu de 100 ms.

**Téléphone :** À l’identique, à l’appui.

### MA13 · Changement d’étape

Le contenu glisse dans le sens du flux ; « Retour » le fait glisser en sens inverse. La barre et le pied ne bougent pas.

- 16 px
- sortie 200 ms
- entrée 200 ms, décalée de 100 ms

**Moins de mouvement :** Fondu enchaîné de 100 ms, sans glissement.

**Téléphone :** À l’identique : 16 px, mêmes durées ; la barre du haut ne bouge pas.

### MA14 · Changement de thème

Les couleurs passent d’un thème à l’autre en fondu, sans bascule sèche.

- 200 ms
- couleurs seulement, aucune forme ne bouge

**Moins de mouvement :** Fondu des couleurs en 100 ms au lieu de 200.

**Thème clair :** À l’identique dans les deux sens : 200 ms du clair vers le sombre comme du sombre vers le clair.

## Vérification des propriétés animées

| Animation | Ce qui est animé | Exception utilisée |
|---|---|---|
| MA1 | opacité | — |
| MA2 | translation du panneau et de la grille, contour d’accent | contour |
| MA3 | largeur (hauteur sur téléphone), opacité, demi-tour du chevron | largeur, chevron |
| MA4 | translation, opacité, contour d’accent | contour |
| MA5 | opacité, échelle | — |
| MA6 | translation, opacité, tracé de la coche | tracé |
| MA7 | translation (défilement, tremblement joué une seule fois) | — |
| MA8 | translation, opacité, filet qui se vide | largeur |
| MA9 | opacité du contour (respiration) | contour |
| MA10 | couleur, opacité, traits effacés puis redessinés | tracé |
| MA11 | translation, ombre, opacité | ombre |
| MA12 | échelle, retour amorti sans dépassement | — |
| MA13 | translation, opacité | — |
| MA14 | couleur | — |
