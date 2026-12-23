# proxyforge — cartes à deux côtés, carte par carte

Spécification à lire avec la maquette `proxyforge-deux-cotes.html` (ouvrir le fichier dans un navigateur, en gardant le dossier `agrandir-img` à côté ; les images servies par Scryfall demandent une connexion). Codes d’écran entre parenthèses (DC1 à DC14). Charte Forge et panneau du choix des arts inchangés, aucun nouveau composant. Hors périmètre : les jetons à deux côtés, un art différent par côté, les Réglages.

## Règles

Une exception par carte, au réglage du deck.

1. Dans le panneau d’une carte à deux côtés : « Côtés à imprimer », un menu à quatre valeurs — « Selon le réglage », « Les deux », « Avant », « Arrière ».
2. « Selon le réglage » est la valeur par défaut et dit ce que vaut le réglage du deck : « Selon le réglage (les deux) », « Selon le réglage (avant) », « Selon le réglage (arrière) ».
3. Le choix vaut pour tous les exemplaires de la carte ; une ligne courte le dit à côté du menu : « pour les 2 exemplaires », ou « pour cette carte » s’il n’y en a qu’un.
4. **Où** : sur la ligne des filtres du panneau, après le nombre d’impressions et juste avant le compteur « Exemplaires » et « Retirer du deck », qui gardent leur place. Les trois agissent sur la carte entière ; les filtres, à gauche, agissent sur la liste des impressions. Le panneau garde sa hauteur. **Selon la largeur** : à partir de 1 200 px, le libellé « Côtés à imprimer », le menu et sa portée ; en dessous, le menu seul, précédé du pictogramme de retournement ; sa valeur par défaut s’y lit « Réglage (les deux) », le libellé et la portée passent en infobulle. Le menu ouvert garde les quatre intitulés complets. Sous 900 px, « Exemplaires » perd son libellé ; sous 760 px, il ne reste que la corbeille : le menu, lui, reste entier. Le menu n’est jamais dans la section « MPC Autofill » : sa ligne de filtres ne porte que ses propres filtres.
5. Une carte à un seul côté n’a pas ce contrôle.
6. Dans la grille, une carte qui fait exception porte un repère sur sa tuile : le pictogramme de retournement qu’elle a déjà, suivi de « Avant seul », « Arrière seul » ou « Deux côtés ». Une carte qui suit le réglage garde le pictogramme seul.
7. Quand une exception est choisie, le menu passe en gras avec un contour marqué ; revenir à « Selon le réglage » retire le repère de la tuile.
8. Aucun nouveau composant : menu (champ à chevron et lignes de menu), pictogramme de retournement existant. Rien ne change dans les Réglages.

## Place du menu sur la ligne des filtres

Ordre de la ligne, de gauche à droite : les filtres des impressions ; un espace ; le nombre d’impressions ; un filet ; **« Côtés à imprimer »** ; un filet ; le compteur « Exemplaires » ; « Retirer du deck ». Le compteur et « Retirer du deck » gardent leur place actuelle, en bout de ligne.

Pourquoi là : ces trois contrôles agissent sur la carte entière, alors que les filtres agissent sur la liste des impressions ; l’en-tête du panneau est plein à 960 px ; le panneau ne grandit pas.

| Largeur | « Côtés à imprimer » | « Exemplaires » | « Retirer du deck » |
|---|---|---|---|
| 1 200 px et plus (DC1, DC14) | libellé, menu de 236 px, portée | libellé et compteur | corbeille et texte |
| de 900 à 1 199 px (DC12, DC13, DC14) | menu seul de 196 px, pictogramme de retournement, forme courte « Réglage (les deux) » | libellé et compteur | corbeille et texte |
| de 760 à 899 px (DC14) | idem | compteur sans libellé | corbeille et texte |
| sous 760 px (DC14) | idem | absent | corbeille seule |

- Sans libellé, le libellé et la portée sont dans l’infobulle et le nom accessible du menu.
- Le menu ouvert garde les quatre intitulés complets, sur 236 px.
- Le menu n’est jamais dans la section « MPC Autofill », dont la ligne de filtres ne porte que ses propres filtres.
- Carte à un seul côté (DC4) : pas de menu ; la ligne porte seulement le compteur et « Retirer du deck ».

## Textes

| Où | Français | Anglais proposé |
|---|---|---|
| Libellé du contrôle | Côtés à imprimer | Sides to print |
| Valeur par défaut | Selon le réglage (les deux) · (avant) · (arrière) | Per setting (both) · (front) · (back) |
| Valeur par défaut, forme courte | Réglage (les deux) · (avant) · (arrière) | Setting (both) · (front) · (back) |
| Autres valeurs | Les deux · Avant · Arrière | Both · Front · Back |
| Portée, plusieurs exemplaires | pour les 2 exemplaires | for all 2 copies |
| Portée, un exemplaire | pour cette carte | for this card |
| Portée, téléphone | Vaut pour cette carte. | Applies to this card. |
| Repères sur la tuile | Avant seul · Arrière seul · Deux côtés | Front only · Back only · Both sides |

## Mesures

- Ligne des filtres : 44 px de haut ; menu de 28 px de haut ; filets verticaux de 20 px entre les groupes.
- Menu ouvert : sous le champ, 236 px, quatre lignes de 36 px ; la valeur choisie est inversée et cochée.
- Exception choisie : le champ passe en gras, avec un contour marqué.
- Repère : en haut à gauche de la tuile, à la place du pictogramme seul ; 22 px de haut, fond papier, pictogramme de 13 px puis le mot en gras 12 px.
- Téléphone : une ligne de la feuille sous le titre, libellé puis menu de 36 px de haut sur toute la largeur restante ; la portée dessous.

## Écrans

| Code | Écran |
|---|---|
| DC1 | 1 280 px : le contrôle à sa valeur par défaut, avec « Exemplaires » et « Retirer du deck » (sombre et clair) |
| DC2 | Le menu ouvert : quatre valeurs |
| DC3 | Exception choisie : « Avant » |
| DC4 | Carte à un seul côté : pas de contrôle |
| DC5 | Grille, réglage « Les deux » : Valki en « Avant seul », Delver sans repère |
| DC6 | Grille : Valki en « Arrière seul » |
| DC7 | Réglage du deck sur « Avant », exception « Les deux » : le menu |
| DC8 | Même cas, la grille : Valki « Deux côtés », Delver sans repère |
| DC9 | Téléphone : le contrôle dans la feuille |
| DC10 | Téléphone : le menu ouvert |
| DC11 | Téléphone : la grille, « Avant seul » |
| DC12 | 960 px : le menu seul, avec son pictogramme |
| DC13 | 960 px : le menu ouvert |
| DC14 | La ligne des filtres aux quatre largeurs : 1 280, 960, 880 et 740 px |

## Suppositions à vérifier

1. Un menu plutôt qu’un contrôle segmenté : quatre valeurs dont « Selon le réglage (les deux) » ne tiennent pas sur la ligne des filtres.
2. Le compteur « Exemplaires » et « Retirer du deck » sont redessinés d’après la maquette « quantités », variante B ; à un exemplaire, « − » est grisé.
3. Le menu fait 236 px de large avec son libellé, 196 px sans, avec la forme courte « Réglage (les deux) » : « Selon le réglage (les deux) » entier ne tient pas à 960 px. Le seuil de 1 200 px pour afficher le libellé et la portée est calculé sur la place libre de la ligne avec deux filtres ; avec « Pleine illustration » en plus, il monterait vers 1 350 px.
4. Sans libellé, le menu se reconnaît au pictogramme de retournement, le même que sur la tuile ; le libellé et la portée sont dans son infobulle et son nom accessible.
5. Sous 760 px, le menu garde sa largeur : il y a la place, puisque le compteur a disparu. À 960 px avec un troisième filtre (« Pleine illustration »), la ligne est pleine : le menu passe alors à sa forme la plus courte, pictogramme et « Réglage », « Les deux », « Avant » ou « Arrière » ; ce cas n’est pas dessiné.
6. Le repère est sur la tuile, pas dans la légende : la légende d’un éventail n’a plus de place. Sur un éventail, seul l’exemplaire du dessus montre le mot.
7. Choisir la même valeur que le réglage ne crée pas de repère, mais l’exception reste enregistrée et réapparaît si le réglage change.
8. Le menu ne dit pas le nom de la face (« Valki » ou « Tibalt ») : « Avant » et « Arrière » suffisent.
9. L’exception est gardée avec le deck (export compris) ; ce point n’est pas maquetté.
10. Delver of Secrets est ajoutée au deck de démonstration, à côté de Valki ; l’ordre du deck et les comptes de l’en-tête ne sont pas ceux des autres pages.
11. Téléphone : les écrans DC9 à DC11 ne sont pas modifiés. Si la feuille porte aussi la ligne « Exemplaires » de la variante B, « Côtés à imprimer » vient juste dessous, sur sa propre ligne.
12. Anglais : « Sides to print », « Per setting (both) », « Both », « Front », « Back », « Front only », « Back only », « Both sides » tiennent dans les mêmes largeurs.
