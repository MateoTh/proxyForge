# proxyforge — passe 3 : Forge, en plus lisible

## Décision

On garde **Forge** et on abandonne **Quadri**. Ne retouche pas à l'identité de Forge, elle est
validée :

- Big Shoulders Display 800 (affichage, chiffres), Archivo 400 / 700 (texte),
  Martian Mono (données) — voir le point 4 sur la mono ;
- noir d'encre `#0E0D0B` / papier `#E9E3D8`, orange incandescent `#FF8C1A` en aplat
  (`#FF9A33` en texte sur sombre, `#A8480A` en texte sur clair) ;
- radius 0 / 4 / 999, une seule ombre ;
- le langage planche 3 × 3, cellule allumée, repères de coupe, barre de contrôle couleur ;
- l'**accueil web** tel quel : c'est la référence de ton et de hiérarchie pour le reste.

Supprime toutes les variantes Quadri des planches.

## Le problème à corriger

Le caractère est là, mais les écrans de l'app sont devenus difficiles à lire : la planche a
été **ajoutée à côté** de l'interface au lieu de **remplacer** quelque chose, si bien que
chaque information est dite plusieurs fois et que l'œil ne sait plus où regarder.

Constats précis :

- **En cours** : la progression est affichée 8 fois (libellé « étape 3 / 5 », grand
  « 41 / 64 », barre, liste des 5 étapes, slug « planche 5/8 · cellule 5 en cours », cellule
  orange qui répète « 41 / 64 », bande de 8 miniatures de planches, légende « planches 1 à 4
  prêtes »). En sombre, le chiffre héros est « ×2 », qui ne dit rien de l'avancement.
- **Repos** : la zone de dépôt est repoussée en bas à droite contre les miniatures, son texte
  passe à la ligne à chaque mot et « Choisir un fichier… » est coupé ; le séparateur
  « ou coller la decklist » ne suit plus rien ; la planche montre « PMID 122p introuvable »
  alors que Scryfall n'a pas encore été interrogé ; « 71 cartes » apparaît trois fois.
- **Terminé** : deux héros se battent (`deck-test.pdf` en grand et « 8 · 71 · 412 » en
  géant) ; « 412 » est la taille du ZIP, pas du PDF mis en avant, et son unité est cachée
  dans la légende.
- **Partout** : Martian Mono est très large, les slugs débordent de la fenêtre et sont coupés
  (« 300 », « prêt… »), et « téléchargementcellule » est collé.
- **Fausse histoire** : le pipeline télécharge et upscale **carte par carte** ; les planches ne
  sont assemblées qu'à la dernière étape. Montrer « planche 5/8 » pendant le téléchargement
  décrit un processus qui n'existe pas.

## Règles de cette passe

1. **Un seul héros par écran.** Tout le reste est clairement secondaire (taille, graisse,
   couleur). Si deux éléments attirent l'œil autant, l'un des deux doit baisser.
2. **Chaque information est dite une seule fois.** Avant de rendre un écran, liste ce qu'il
   affiche et supprime les doublons.
3. **La planche n'apparaît que là où elle est vraie** : vide au repos, remplie au résultat.
   Pendant le travail, ce sont des **cartes** qui arrivent, pas des planches.
4. **Une ligne de slug mono au plus par écran, et elle tient dans la fenêtre** à 960 px, sans
   coupure ni retour à la ligne. Si Martian Mono reste trop large, passe-la en largeur
   condensée (axe `wdth` de Martian Mono) ou raccourcis le contenu du slug.
5. **Un seul chiffre géant par écran**, avec son unité collée au chiffre et lisible au même
   coup d'œil (`41 / 64 images`, pas `41 / 64` + légende ailleurs).
6. **L'accent orange est réservé** à l'action principale, à la cellule ou carte en cours, et à
   la progression. Rien d'autre.
7. **Aucun texte coupé, aucun mot isolé par ligne** dans les colonnes étroites.

## Écran par écran

### Repos — decklist vide et decklist collée (desktop 960 × 680)

- **Héros : la decklist.** Colonne gauche : saisie et dépôt **regroupés** — la zone de dépôt
  (« Déposez une decklist `.txt` ici » + « Choisir un fichier… ») au-dessus, le séparateur
  « ou coller la decklist », puis le champ. Ensuite Échelle, Modèle, Réglages, état du moteur,
  puis « Aperçu des cartes » et « Forger ».
- **Colonne droite : une planche vide** en pointillé, 9 emplacements, repères de coupe. Elle
  peut aussi servir de cible de dépôt. Quand la decklist est collée, elle affiche seulement le
  nombre de cartes reconnues (`71 cartes`, une seule fois dans l'écran), pas d'images ni de
  résultat Scryfall : rien n'a encore été cherché.
- Pas de bande de miniatures de planches, pas de « planche 1/8 ».

### En cours — étape 3 déterminée (clair) et étape 4 indéterminée (sombre)

- **Héros : le compteur de l'étape active**, en Big Shoulders, avec son unité :
  `41 / 64 images` pour le téléchargement. Pour l'upscale indéterminé, pas de « ×2 » : un
  libellé héros du type `Upscale` avec la barre indéterminée, ou le compteur d'images déjà
  traitées si on l'a.
- **Une barre** sous le héros, puis **la liste des 5 étapes** en plus petit, avec leur
  copy actuelle. C'est la seule représentation de la progression.
- **Colonne droite** : une grille des **cartes** du deck (pas une planche A4) où les cartes
  apparaissent au fur et à mesure du téléchargement, la carte en cours allumée en orange.
  Aucun chiffre dedans, aucune légende sous elle, pas de miniatures de planches.
- Un slug au plus, qui tient dans la largeur.

### Terminé

- **Héros : les planches produites**, en vignettes avec repères de coupe (p. 1 à p. 8), et le
  nom `deck-test.pdf` au-dessus en titre — mais en taille secondaire par rapport aux planches,
  ou l'inverse ; choisis-en un.
- **Les chiffres en petit**, sur une ligne de stats sous le titre :
  `8 planches · 71 cartes · PDF 24 Mo`. Le ZIP (`deck-test.zip — 71 fichiers, 412 Mo`) est une
  ligne secondaire distincte, pas un héros.
- « Révéler dans le Finder » (orange) et « Nouvelle decklist » à côté.
- Avertissements repliés en dessous, comme dans la passe 2 (c'était bien).

### Accueil web (1280 × 800 et 720 × 800)

Ne change que ce qui contredit les règles ci-dessus (slug coupé, doublons) ; garde la
composition.

## Livrables

- Repos (vide + collée), En cours (étape 3 déterminée, étape 4 indéterminée), Terminé,
  accueil web 1280 et 720 : chacun en **clair et en sombre**.
- Pour chaque écran, **avant de dessiner**, écris en une ligne quel est son héros et la liste
  des informations affichées, chacune une seule fois.
- **Autocritique avant de rendre** : pour chaque écran, vérifie les 7 règles une par une et
  dis lesquelles posaient problème et ce que tu as changé.
- Mets à jour le bloc de tokens Forge si la mono change (largeur, tailles).
