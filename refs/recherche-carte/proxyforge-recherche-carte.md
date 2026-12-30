# proxyforge — ajouter une carte par une recherche

Spécification à lire avec la maquette `proxyforge-recherche-carte.html` (ouvrir le fichier dans un navigateur, en gardant le dossier `agrandir-img` à côté). Codes d’écran entre parenthèses (RC1 à RC13). Charte Forge et accueil inchangés, aucun nouveau composant. Hors périmètre : le choix d’une impression ou d’un art, la recherche dans le choix des arts, les jetons.

## Règles

Une troisième façon de remplir la decklist, à côté du collage et du fichier.

1. **Où** : dans l’en-tête du bloc « Decklist », entre le titre et « Choisir un fichier… ». C’est la ligne des façons d’apporter des cartes ; le bloc ne grandit pas et la zone de texte garde toute sa hauteur. Dans la fenêtre de 960 px, la mention « ou déposez un .txt » cède sa place (le dépôt fonctionne toujours). Sur téléphone, où le bloc n’a pas d’en-tête, le champ occupe une ligne en haut du bloc.
2. Au repos : la loupe et « Chercher une carte ». Dès deux caractères, une liste s’ouvre sous le champ et recouvre la zone de texte sans la déplacer : d’abord « Recherche… », puis jusqu’à cinq cartes du jeu choisi dans le titre.
3. Chaque ligne : une petite vignette, le nom (le début saisi en gras) et, si la carte est déjà dans la decklist, « dans le deck · 4 ». Le pied de la liste rappelle les touches et nomme la source.
4. **Clavier** : ↑ et ↓ parcourent, Entrée ajoute la ligne en cours (la première par défaut), Échap ferme et garde le texte saisi. Après un ajout, le champ se vide et garde le curseur.
5. **Ajout** : une ligne « 1 Nom de la carte » arrive à la fin de la decklist, qui défile jusqu’à elle ; la ligne est mise en évidence un instant, et le message existant propose « Annuler ».
6. **Déjà dans la decklist** : la ligne existante gagne un exemplaire, et c’est elle qui est mise en évidence.
7. L’impression et l’art ne se choisissent pas ici : la carte arrive avec son impression par défaut, à changer dans « Changer les artworks ».
8. Panne ou hors connexion : le message reste dans la liste, avec « Réessayer » ; la zone de texte, le fichier et les boutons continuent de fonctionner.
9. Un jeu dont le catalogue ne permet pas la recherche n’a pas le champ : l’en-tête est celui d’aujourd’hui.
10. Aucun nouveau composant : champ, lignes de menu, vignette de carte, puces, message avec « Annuler ».

## Textes

| Où | Français | Anglais proposé |
|---|---|---|
| Champ au repos | Chercher une carte | Search a card |
| Recherche en cours | Recherche… | Searching… |
| Carte déjà présente | dans le deck · 4 | in deck · 4 |
| Rappel des touches | ↑ ↓ parcourir · Entrée ajouter · Échap fermer | ↑ ↓ browse · Enter add · Esc close |
| Ajout | <Carte> ajoutée · Annuler | <Card> added · Undo |
| Exemplaire en plus | <Carte> : 5 exemplaires · Annuler | <Card>: 5 copies · Undo |
| Rien | Aucune carte ne correspond — Aucune carte <jeu> ne commence par « … ». Vérifiez l’orthographe ; le nom peut être en anglais. | No card matches — No <game> card starts with “…”. Check the spelling. |
| Panne | Recherche indisponible — Vérifiez la connexion. Vous pouvez toujours taper ou coller la carte dans la liste. — Réessayer | Search unavailable — Check your connection. You can still type or paste the card in the list. — Retry |

## Mesures

- Champ : dans l’en-tête du bloc (42 px), 28 px de haut, il prend la largeur libre entre « Decklist » et « Choisir un fichier… ». Loupe de 14 px ; croix pour effacer quand il contient du texte ; contour marqué quand il a le curseur.
- Liste : sous l’en-tête, sur toute la largeur du bloc, par-dessus la zone de texte ; cinq lignes de 44 px au plus ; vignette de 26 × 36 px ; ligne en cours inversée ; pied de 32 px (touches à gauche, source à droite).
- Mise en évidence d’une ligne de la decklist : fond plus clair et filet d’accent de 3 px à gauche.
- Téléphone : champ de 40 px sur une ligne en haut du bloc ; lignes de 52 px ; pas de rappel des touches.

## Écrans

| Code | Écran |
|---|---|
| RC1, RC1b | Au repos : decklist vide, decklist remplie |
| RC2 | Recherche en cours |
| RC3 | Les résultats, écran principal (sombre et clair) |
| RC4 | Carte ajoutée : nouvelle ligne en fin de liste, « Annuler » |
| RC5 | Carte déjà présente : la ligne passe de 4 à 5 |
| RC6 | Aucune carte ne correspond |
| RC7 | La recherche ne répond pas |
| RC8 | Pokémon |
| RC9 | Jeu sans recherche : le champ est absent |
| RC10 | Web, fenêtre large |
| RC11 | Téléphone, clavier ouvert : les résultats |
| RC12 | Téléphone : après l’ajout |
| RC13 | Téléphone : au repos |

## Suppositions à vérifier

1. L’accueil est repris de la page 8 (choix du jeu dans le titre) ; la ligne « Ajouter un deck » de la page 17 n’y figure pas.
2. La recherche part à deux caractères, après une courte attente (250 ms), et ne propose que des noms de cartes : ni extension, ni numéro.
3. La correspondance se fait sur le début du nom ; les jetons sont exclus.
4. La ligne ajoutée est « 1 Nom », sans extension ni numéro : l’impression par défaut est celle que l’app choisit déjà pour une ligne sans extension.
5. La mise en évidence dure le temps du message « Annuler » (six secondes), puis s’efface. « Annuler » retire la ligne, ou rend l’exemplaire.
6. « dans le deck · 4 » compte les exemplaires de toutes les lignes de cette carte ; si plusieurs lignes la portent, l’exemplaire va à la première.
7. Les vignettes des cartes sans image locale sont des cartes neutres ; les noms sont de vraies cartes, les résultats et leur ordre sont des exemples.
8. Le jeu sans recherche de l’écran RC9 est Riftbound, pris comme exemple : je ne sais pas lequel de vos catalogues ne permet pas la recherche. Ses textes d’aide et sa mention légale sont inventés.
9. Sur le web, la recherche existe comme sur ordinateur. Dans la fenêtre large, « ou déposez un .txt » reste affiché.
10. Sur téléphone, toucher une ligne l’ajoute ; il n’y a pas de rappel des touches. Clavier ouvert, l’accueil défile pour amener le bloc en haut de l’écran. Le clavier est figuré sans libellés.
11. Avec une decklist vide, « Changer les artworks » et « Forger » restent grisés jusqu’au premier ajout.
12. Anglais : « Search a card », « Searching… », « in deck · 4 », « No card matches », « Search unavailable », « added », « Undo » tiennent dans les mêmes largeurs.
