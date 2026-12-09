# proxyforge — passe 4 : finitions avant gel

## Où on en est

La passe 3 est validée dans son principe : un héros par écran, chaque information une seule
fois, la planche seulement là où elle est vraie, l'orange réservé, la mono condensée
(`wdth` 75). **Ne refais pas les écrans.** Repos, En cours (étape 3), Aperçu des cartes,
Réglages et l'accueil web restent tels quels, sauf les points ci-dessous.

Cette passe corrige 8 défauts précis. Après elle, la maquette est figée comme référence de
l'app : tout ce qui est faux dans les données ou les libellés sera recopié tel quel.

## Les 8 corrections

### 1. Réglages : le compteur de la planche passe par-dessus le panneau

Sur S1, S2 et S3 (clair et sombre), l'étiquette « 71 cartes reconnues » de la planche, derrière
le voile, s'affiche **au-dessus** du panneau Réglages. Sur l'onglet Deck, elle cache le « 0 »
du fond perdu. Elle doit être sous le voile, comme le reste de l'écran Repos.

### 2. En cours, étape 4 : l'upscale est déterminé, pas indéterminé

Erreur de la consigne précédente : l'app connaît la progression de l'upscale, image par image
(nombre d'images terminées sur le total, plus l'avancement de l'image en cours). Ta grille le
montre déjà (cartes agrandies pleines, les autres atténuées).

- Remplace E4 par **« En cours — étape 4, upscale »**, construit exactement comme E3 :
  héros `24 / 64 cartes` en Big Shoulders, unité collée sur la même ligne, barre pleine à
  24 / 64, la carte en cours allumée dans la grille.
- La ligne 04 de la liste garde son nom **« Upscale »** (en texte d'accent, comme la ligne
  active de E3) avec `realesrgan-x4plus, ×2` en sous-libellé. Plus de ligne « en cours » à la
  place du nom.
- Le mot « Upscale » en héros disparaît.

### 3. En cours : la carte en cours n'est pas un trou

Dans E3, la carte en cours est un rectangle orange plein : on lit une case vide, pas une carte
qui arrive. Montre une **carte réelle** (son image, éventuellement atténuée tant qu'elle n'est
pas finie) avec un **contour orange de 2 px**, ou une carte qui se remplit d'orange de bas en
haut selon l'avancement. Même traitement dans l'étape 4.

### 4. Terminé : le moment fort doit avoir de la tenue

C'est l'aboutissement, et c'est aujourd'hui l'écran qui a le moins de caractère.

- **Titre en Big Shoulders 44** (taille `screen` des tokens) : `8 planches`. C'est le seul
  texte en Big Shoulders de l'écran. `deck-test.pdf` passe juste en dessous en mono 12, à côté
  de `71 cartes · PDF 24 Mo` ; « 8 planches » n'est donc plus répété dans la ligne de stats.
- **Les planches remplissent la hauteur** disponible entre l'en-tête et les avertissements :
  plus de 150 px vides sous les vignettes. Elles passent **sur plusieurs lignes** au lieu d'une
  bande coupée au bord droit (un deck peut faire 1 comme 30 planches) ; au-delà de ce qui tient,
  la zone défile verticalement.
- Le reste ne bouge pas : ligne ZIP secondaire, « Révéler dans le Finder » en orange,
  « Nouvelle decklist », avertissements repliés.

### 5. Libellés alignés sur l'app

- Étape 5 : **« Fichiers de sortie »** (et non « Construction du ZIP »), partout.
- Recto-verso : **« Désactivé · Bord long · Bord court »** ; « court » seul ne veut rien dire.
  Si les trois choix ne tiennent pas, réduis le padding, pas le libellé.

### 6. Aperçu des cartes, panneau des impressions

- Le badge **« Cadre inversé »** passe sur deux lignes et chevauche le nom de l'artiste. Mets-le
  sur une ligne à lui, sous l'artiste, ou en badge sur l'image ; jamais à côté d'un texte qu'il
  coupe.
- **« Sélectionnée »** recouvre le haut de la carte (nom, coût). Sors-le de l'image : sous la
  vignette, à la place de l'artiste, ou en filet d'encre de 2 px autour de la carte.

### 7. Accueil web : pas de lien en orange

« Choisir un fichier… » est en orange, ce que ta propre règle `accent.usage` exclut (liens :
non). Passe-le en encre (texte primaire, souligné ou avec l'icône), clair et sombre, 1280 et 720.

### 8. Données de démo cohérentes

Chaque nom doit correspondre à son image et au code affiché, et à la decklist collée sur Repos.
Écarts relevés dans l'Aperçu :

- « Sol Ring » est posé sur l'image de **Jeweled Lotus** ;
- « Swords to Plowshares » est posé sur **Raise the Alarm** ;
- « Lightning Bolt » est en **STA 42** alors que la decklist dit **(2ED) 162**.

Corrige soit le nom, soit l'image, puis vérifie toutes les autres vignettes (Aperçu, grille
En cours, planches de Terminé, planche de l'accueil web) de la même façon.

## Livrables

- Uniquement les écrans touchés, en **clair et en sombre** : S1, S2, S3, E3, E4 (refait en
  étape 4 déterminée), T, A1, A2, accueil web 1280 et 720.
- **Ne change rien d'autre** : pas de nouvelle couleur, pas de nouvelle taille, pas de nouvel
  écran. Si une correction t'oblige à toucher autre chose, dis-le.
- **Liste de contrôle avant de rendre** : reprends les 8 points un par un et indique pour chacun
  ce que tu as changé, et sur quels écrans.
- Mets à jour le bloc de tokens Forge uniquement si une valeur change (ce n'est pas attendu).
