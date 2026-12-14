# proxyforge — refonte du choix des arts dans l’Aperçu

Spécification d’interface, à lire avec la maquette `proxyforge-refonte-arts.html` (codes d’écran entre parenthèses). Le prototype cliquable en tête de la maquette fait référence pour le comportement. Charte Forge inchangée : tokens, typographie, composants, couleur d’accent du jeu courant, couleurs d’état.

## En bref

- On choisit l’art **exemplaire par exemplaire**.
- Dans la grille, les exemplaires d’une carte s’affichent en **éventail**, à la place de la carte.
- Le choix se fait dans le **panneau du bas**, enrichi de filtres, d’une catégorie « Déjà appliqués » et d’une action « Appliquer aux N exemplaires ».
- Le compteur « Appliquer à n sur N », « Tout regrouper » et le cadre de carte répartie disparaissent.

## Règles

| Sujet | Règle |
|---|---|
| Total | Le nombre d’exemplaires ne change jamais dans cet écran. |
| Un exemplaire, une tuile | Les exemplaires d’une carte forment un éventail, à la place de la carte ; chaque tranche est cliquable. Une carte en un exemplaire reste une tuile simple. |
| Decklist | Les exemplaires qui portent la même impression forment une ligne (5 Plains (OTJ) 272, 6 Plains (BLB) 262). Le pied compte les cartes modifiées, pas les exemplaires. |
| Choix | Cliquer une impression l’applique tout de suite à l’exemplaire ouvert, et à lui seul. Pas de bouton Valider. |
| Appliquer à tous | « Appliquer aux N exemplaires » (en-tête) donne l’art de l’exemplaire ouvert aux autres. Au survol d’une impression, « Aux N » fait de même en un clic. Absent pour une carte en un exemplaire ; désactivé si tous portent déjà cet art. |
| Retour visuel | Les exemplaires touchés sont cernés de la couleur d’accent environ 300 ms ; un message « … appliquée aux 11 exemplaires de Plains » propose « Annuler » pendant 6 s. |
| Catégories | Dans l’ordre : Cet exemplaire (fixe), Importer une image (fixe, toujours visible), Designs perso, Déjà appliqués, Impressions. Les trois dernières se replient ; une catégorie vide n’apparaît pas. D’autres catégories pourront s’ajouter. |
| Repli | Dépliée : chevron vers la gauche, puis titre en gras, nombre d’arts. Repliée : bande verticale de 36 px, chevron vers la droite en haut, titre à la verticale, nombre. Le chevron garde la même place, pour une future animation de pivot. Les bandes repliées se touchent (filet de 1 px). L’état est retenu d’une carte à l’autre. |
| Déjà appliqués | Les arts portés par les autres exemplaires de la même carte, différents de celui de l’exemplaire ouvert, avec leur nombre. Un design perso déjà appliqué y figure. |
| Filtres | Case à cocher « Pleine illustration », listes Extension et Artiste (avec recherche si la liste est longue). Ils se combinent, annoncent « n impressions sur N », se retirent un à un ou par « Tout retirer », et restent en place quand on change d’exemplaire sur la même carte. Leurs valeurs viennent des impressions de la carte ; un filtre sans valeur ne s’affiche pas. Ils ne masquent jamais « Cet exemplaire » ni « Déjà appliqués ». |
| Navigation | « ‹ Exemplaire 3 sur 11 › » dans l’en-tête, flèches ← → au clavier, Échap pour fermer ; cliquer une autre tranche de l’éventail change d’exemplaire sans refermer le panneau. |
| Conservé | Sélecteur Langue, designs perso (importer, glisser-déposer), vue grande carte, badge double face sur chaque exemplaire, point « modifiée », chargement, indisponibilité. |
| Retiré | Le compteur « Appliquer à n sur N », « Tout regrouper » et le cadre de carte répartie. |
| Autres jeux | Rien ne dépend de Magic : accent du jeu, « Illustrateur » si c’est le mot du jeu, pas de « Pleine illustration » si la donnée n’existe pas. Les jetons suivent la même logique. |

## Grille : l’éventail

- Carte en plusieurs exemplaires : les tuiles se chevauchent, décalées de 30 px (moins si la largeur manque ; toute la largeur sur téléphone). Largeur = largeur d’une tuile + 30 × (N − 1). Elle s’insère dans le flux de la grille, à la place de la carte.
- Chaque tranche est un bouton (« Plains, exemplaire 3 »). Badge `×N` en haut à droite de l’éventail.
- Exemplaire ouvert : soulevé de 10 px, contour de 2 px en couleur d’accent.
- Sous l’éventail : le nom, puis la légende (« 11 exemplaires · OTJ 272 », ou « 4 × BLB 262 · 3 × DSK 272 · 4 × OTJ 272 » dans l’ordre d’apparition), et le point « modifiée » si au moins un exemplaire diffère de la decklist d’origine.
- Carte en un exemplaire : tuile simple, inchangée.
- Badge double face sur chaque exemplaire.
- La zone de la grille forme son propre contexte d’empilement : l’éventail ne doit jamais passer au-dessus du panneau.

## Panneau du bas

- Hauteur 344 px (310 à 800 × 600). Trois zones : en-tête (54), ligne de filtres (44), bande des catégories (défilement horizontal).
- **En-tête** : nom de la carte ; « ‹ Exemplaire 3 sur 11 › » ; sélecteur Langue ; « Appliquer aux 11 exemplaires » ; fermeture.
- **Filtres** : case à cocher « Pleine illustration », listes « Extension » et « Artiste », « Tout retirer », et à droite le nombre de résultats. Une liste de plus d’une dizaine de valeurs a un champ de recherche. Un filtre actif s’affiche inversé, avec une croix pour le retirer.
- **Bande**, de gauche à droite : « Cet exemplaire » (l’art porté, marqué « Sélectionnée ») et la tuile « Importer une image », tous deux fixes ; puis les catégories repliables « Designs perso », « Déjà appliqués », « Impressions ».
- **Vignette d’impression** (100 × 140) : code et année, artiste, cadre (texte, pas d’étiquette). Au survol : bouton « Aux N » en couleur d’accent en bas de la vignette.
- **Catégorie dépliée** : chevron vers la gauche, titre en gras, nombre d’arts, précision éventuelle. **Repliée** : bande verticale de 36 px, chevron vers la droite en haut, titre à la verticale, nombre. Les bandes repliées se touchent, séparées par un filet de 1 px. Le chevron est au même endroit dans les deux états (animation de pivot possible plus tard).

## Mobile (390 × 844)

- Grille sur deux colonnes ; un éventail occupe toute la largeur.
- Feuille du bas : rangée des exemplaires (vignettes à toucher, celle de l’exemplaire ouvert cernée), filtres, puis les catégories empilées. « Cet exemplaire » et le bouton « Importer une image » restent en tête. Une catégorie repliée ne garde que sa ligne de titre (chevron vers la droite ; vers le bas quand elle est dépliée).
- « Appliquer aux 11 exemplaires » est un bouton fixe en bas de la feuille. Pas de bouton au survol.

## Libellés

| Élément | Texte |
|---|---|
| Navigation | Exemplaire 3 sur 11 |
| Action d’en-tête | Appliquer aux 11 exemplaires |
| Action au survol d’une impression | Aux 11 (libellé accessible : « Appliquer à tous les exemplaires ») |
| Message après application | BLB 262 appliquée aux 11 exemplaires de Plains · Annuler |
| Légende de l’éventail, un seul art | 11 exemplaires · OTJ 272 |
| Légende, plusieurs arts | 4 × BLB 262 · 3 × DSK 272 · 4 × OTJ 272 |
| Catégories | Cet exemplaire · Designs perso · Déjà appliqués (aux autres exemplaires) · Impressions |
| Compteur d’un art déjà appliqué | 1 exemplaire · 4 exemplaires |
| Importer | Importer une image — PNG ou JPEG, ou déposez-la ici |
| Impression portée | Sélectionnée |
| Filtres | Pleine illustration · Extension · Artiste (Illustrateur) · Extension : BLB · Tout retirer |
| Recherche dans une liste | Rechercher une extension · Rechercher un artiste |
| Compteur de résultats | 12 impressions · 6 impressions sur 12 · 1 impression sur 12 |
| État vide | Aucune impression ne correspond — Aucune impression de Plains ne réunit ces 2 filtres. · Retirer les filtres |
| Indisponible | Impressions indisponibles — Vérifiez la connexion. La carte garde son impression actuelle. · Réessayer |
| Pied | n cartes modifiées · Exporter · Retour · Forger |
| Mobile | Exemplaire 8 / 11 — touchez un exemplaire pour le choisir · Appliquer aux 11 exemplaires |

## Cas limites (H1 à H6)

- Un exemplaire : pas de navigation, pas d’« Appliquer aux… », pas de « Déjà appliqués ».
- Double face en plusieurs exemplaires : le badge reste sur chaque exemplaire ; un exemplaire peut afficher son verso.
- Design perso sur un exemplaire : il apparaît dans « Designs perso » et, depuis un autre exemplaire, dans « Déjà appliqués ».
- Exemplaires en langues différentes : chaque exemplaire garde sa langue.
- Impressions indisponibles : message dans la catégorie « Impressions », avec « Réessayer » ; la carte garde son art.
- Jetons : même logique que les cartes.

## Données d’exemple

`deck-test.txt` avec `11 Plains (OTJ) 272` et `4 Lightning Bolt (2ED) 162`. Douze impressions de Plains :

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
| OTJ 272 | 2024 | Salvatorre Zee Yazzie | Pleine illustration |

Parcours : un exemplaire passe en BLB 262 ; puis quatre en BLB 262, trois en DSK 272, quatre en OTJ 272 ; puis « Appliquer aux 11 exemplaires » ramène tout sur BLB 262.
Filtres : « Pleine illustration » seule (6) ; extension BLB (6) ; artiste Carlos Palma Cruchaga (4) ; DSK + « Pleine illustration » (1) ; OTJ + Dan Mumford (aucun).

## Hors périmètre

Édition du total d’exemplaires, ajout ou suppression de cartes, glisser-déposer d’un art d’un exemplaire à l’autre, tri personnalisable, recherche d’un art par mot-clé, favoris, écran « Mes designs », réglages.

## À savoir sur la maquette

- Le prototype a été essayé dans un navigateur (ouvrir, choisir, changer d’exemplaire, appliquer à tous, annuler, filtrer, replier). N’y sont pas branchés : Exporter, Retour, Forger, la langue, « Importer une image », le verso des doubles faces, la vue grande carte.
- Les douze impressions de Plains tiennent lieu de liste complète ; la longue liste d’extensions est fictive au-delà de DSK, BLB et OTJ.
- Pokémon : codes d’artworks et illustrateurs fictifs, cartes neutres.
- Les images de Plains viennent de Scryfall ; sans réseau, une teinte et le code les remplacent.
- À 800 × 600, le panneau ne laisse voir que le haut de l’éventail. Sur téléphone, une carte seule placée avant un éventail laisse une case vide.
