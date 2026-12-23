# proxyforge — MPC Autofill dans le choix des arts

Spécification à lire avec la maquette `proxyforge-mpc-autofill.html` (ouvrir le fichier dans un navigateur, en gardant le dossier `agrandir-img` à côté ; les images servies par Scryfall demandent une connexion). Codes d’écran entre parenthèses (MP1 à MP16). Charte Forge et panneau du choix des arts inchangés, aucun nouveau composant. Magic seulement ; la section est absente du web. Hors périmètre : les autres jeux, le web, les dos de cartes.

## Règles

Une catégorie de plus dans le panneau, rien d’autre ne bouge.

1. « MPC Autofill » vient après « Impressions », avec le même chevron et le même repli. Elle est repliée à l’ouverture du panneau et ne cherche qu’à son ouverture ; repliée, elle porte la ligne « arts de la communauté, haute définition ».
2. Ouverte, son en-tête donne le nombre d’images, la source (« Images de la communauté, via MPC Autofill ») et le rappel « Déjà en haute définition : ces images ne sont pas agrandies. ». Ces deux mentions restent visibles dans tous les états de la section.
3. Dessous, sa ligne de filtres : Définition minimale, Créateur, « Sans art modifié », Tri, puis le compte (« 64 images sur 412 »). Ces filtres ne touchent pas ceux des impressions, et inversement.
4. Les vignettes ont la taille de celles des impressions. Dessous : le créateur, puis la définition. Une image étiquetée « Custom Art » porte la puce « Art modifié ».
5. Trente vignettes, puis une tuile « Afficher plus » avec « 30 sur 1 426 » ; chaque appui en ajoute trente.
6. Choisir une image l’applique à l’exemplaire ouvert ; « Aux N » apparaît au survol, comme pour les impressions. L’image rejoint « Déjà appliqués », et la légende de l’éventail la nomme « MPC · créateur » au lieu d’un code d’impression.
7. Une panne du catalogue ou d’une image reste dans la section : message court, « Réessayer ». Le reste du panneau fonctionne.
8. Aucun nouveau composant : catégorie repliable, puces de filtre, vignettes, tuile en pointillés, puce « Art modifié », messages et bouton « Réessayer » existent déjà.
9. La section n’existe que pour Magic, et pas sur le web.

## Textes

| Où | Texte |
|---|---|
| Titre de la section | MPC Autofill |
| Section repliée | arts de la communauté, haute définition |
| Source, toujours visible | Images de la communauté, via MPC Autofill |
| Rappel, toujours visible | Déjà en haute définition : ces images ne sont pas agrandies. |
| Recherche | Recherche dans le catalogue… |
| Filtres | Définition minimale · Créateur · Sans art modifié · Tri : pertinence |
| Filtre actif | Définition : 800 dpi et plus |
| Compte | 412 images · 64 images sur 412 |
| Sous une vignette | le créateur, puis « 1 200 dpi » |
| Image « Custom Art » | puce « Art modifié » |
| Suite | Afficher plus · 30 sur 1 426 |
| Survol | Aux 4 |
| Légende dans l’éventail | 3 × 2ED 162 · 1 × MPC · Dom |
| Rien pour la carte | Aucune image pour cette carte — Le catalogue de la communauté n’a rien pour <carte>. |
| Rien avec les filtres | Aucune image ne correspond — Aucune image de <carte> ne réunit ces filtres. — Retirer les filtres |
| Catalogue en panne | Catalogue indisponible — MPC Autofill ne répond pas pour l’instant. Les impressions et vos designs restent disponibles ; la carte garde son art. — Réessayer |
| Image en panne | Image non téléchargée — Réessayer |

## Écrans

| Code | Écran |
|---|---|
| MP1 | Section repliée, à l’ouverture du panneau |
| MP2 | Ouverte : recherche en cours |
| MP3 | Les résultats (sombre et clair) |
| MP4 | Deux filtres actifs, tri par définition |
| MP5 | 1 426 images : fin des trente premières et « Afficher plus » |
| MP6 | Image appliquée à l’exemplaire ouvert ; « Aux 4 » au survol |
| MP7 | L’image dans « Déjà appliqués », vue d’un autre exemplaire |
| MP8 | Aucune image pour cette carte |
| MP9 | Aucune image avec ces filtres |
| MP10 | Le catalogue ne répond pas |
| MP11 | Une image ne se télécharge pas |
| MP12 | Un jeton (Treasure) |
| MP13 | Téléphone : section repliée |
| MP14 | Téléphone : ouverte, avec ses résultats |
| MP15 | Téléphone : le catalogue ne répond pas |
| MP16 | Panneau fermé : l’éventail et sa légende |

## Suppositions à vérifier

1. Les écrans sont à 1 280 px de large, avec les vignettes de 100 × 140 de la maquette du panneau ; à l’échelle de l’app (136 × 190), mêmes règles. Le panneau gagne 40 px de haut (384 au lieu de 344) pour loger la ligne de filtres de la section ; à valider.
2. Les images de la communauté sont figurées par des cartes neutres : aucune illustration réelle n’est reproduite. Les noms de créateurs sont inventés.
3. Dans les écrans, « Impressions » est repliée pour laisser la place ; si les deux sont ouvertes, la bande défile horizontalement, comme aujourd’hui.
4. La recherche part du nom de la carte (ou du jeton) et ne tient pas compte de l’impression choisie. Rouvrir la section ne relance pas la recherche pendant la séance.
5. Valeurs de « Définition minimale » : 300, 600, 800, 1 200 dpi. Tris : pertinence (par défaut), définition, créateur. « Sans art modifié » écarte les images étiquetées « Custom Art ».
6. Sous une vignette : le créateur, puis la définition. Le nom libre de l’image (« Sol Ring (Dom) ») et sa taille ne sont pas affichés ; ils peuvent aller dans une infobulle.
7. Une image choisie porte la légende « MPC · créateur » dans l’éventail, « Cet exemplaire » et « Déjà appliqués », là où une impression porte son code ; pas de puce en plus, la légende suffit.
8. Une image qui ne se télécharge pas garde sa place, avec « Réessayer » ; l’exemplaire garde son art précédent.
9. Le compte de 412 images pour Lightning Bolt et de 96 pour Treasure est fictif ; 1 426 est celui que vous citez pour Island.
10. « Aucune image pour cette carte » n’a pas de bouton : il n’y a rien à réessayer.
11. Sur téléphone, la source et le rappel passent sur une ligne au-dessus des filtres, qui défilent horizontalement ; la grille est de trois vignettes par rangée.
12. Anglais : les libellés les plus longs sont « Définition minimale » et « Sans art modifié », tous deux plus courts en anglais.
