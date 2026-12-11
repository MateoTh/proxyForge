# proxyforge — exporter un deck complet en ZIP, le réimporter

Spécification d’interface, à lire avec la maquette `proxyforge-export-deck.html` (codes d’écran entre parenthèses). Charte Forge inchangée : tokens, typographie et composants de la page « Charte » ; couleur d’accent du jeu courant ; couleurs d’état inchangées. Desktop 960 × 680, web 1280 × 800 et 375 de large, thèmes sombre et clair. Vouvoiement.

## 1. Export

- **Emplacement** : le bouton « Copier la decklist » est remplacé par un menu **« Exporter »** (bouton secondaire avec chevron), au même endroit : pied de l’Aperçu desktop (E1a, hauteur 40), ligne de la decklist dans Terminé desktop (E1b, hauteur 32) et dans Terminé web (E1c). Pas sur mobile.
- **Entrées du menu** (largeur 340, une ligne de titre en 700 et une ligne d’explication) :
  1. « Copier la decklist » — « Dans le presse-papiers, avec vos choix d’artworks. »
  2. « Enregistrer la decklist (.txt)… » sur desktop, « Télécharger la decklist (.txt) » sur le web — « Le texte seul, sans les images. »
  3. « Exporter le deck (.zip)… » sur desktop, « Exporter le deck (.zip) » sur le web — « La decklist et les images de vos 3 designs perso, en un seul fichier à déposer dans proxyforge. » (le nombre suit le deck)
- **Infobulle du bouton** : « Copier la decklist, l’enregistrer en .txt ou exporter le deck complet (.zip). »
- **États du bouton** (E8) : repos, survol, ouvert (inversé encre / papier), en cours, désactivé quand aucun deck n’est chargé.
- **En cours** (E2a) : le bouton devient « Export en cours… » avec l’indicateur de chargement, désactivé, `aria-busy`.
- **Après** : desktop, fenêtre d’enregistrement du système puis message « Deck exporté : deck-test.zip · 24 cartes · 3 designs perso · 4,2 Mo » avec l’action « Révéler dans le Finder » (E2b). Web, téléchargement du navigateur puis « Deck téléchargé : deck-test.zip · 24 cartes · 3 designs perso · 4,2 Mo » (E2c).
- Un deck sans design perso s’exporte aussi : le ZIP ne contient alors que la decklist.
- **Export refusé** (E7d) : si la decklist cite un design perso absent de Mes designs, l’export n’a pas lieu. Bandeau d’erreur dans l’Aperçu : « Export impossible. Le design « Sol Ring doré » n’est plus dans Mes designs : réimportez son image ou retirez-le de la carte, puis exportez à nouveau. » avec « Importer l’image… » et « Retirer le design ». S’il y en a plusieurs, les nommer tous.

## 2. Import

- **Entrées** : dépôt du fichier sur la zone de dépôt de l’accueil, et « Choisir un fichier… », qui accepte `.txt` et `.zip`. Desktop et web ; sur téléphone (web 375) il n’y a pas de glisser-déposer, seulement « Choisir un fichier… » (E4b, E4c).
- **Libellés** : zone desktop « Déposez une decklist .txt ou un deck .zip » (E3a) ; en-tête de la carte Decklist du web « ou déposez un .txt ou un deck .zip » ; aide du champ sur téléphone « Une carte par ligne, ou un deck .zip. ».
- **Survol avec un fichier** : desktop, la zone passe en fond `surface2` avec un filet de 2 px couleur texte et le libellé « Déposez le fichier pour l’ouvrir » (E3b). Web, toute la carte Decklist devient la cible, même traitement, avec la précision « .txt : une decklist · .zip : un deck complet, avec ses designs perso » (E4a). Pas de couleur d’accent.
- **Lecture** (E5a desktop, E5d web, E4c téléphone) : « Lecture de deck-client.zip… », sous-ligne « Vérification des images · 3 designs perso », barre de progression de 3 px en couleur d’accent en bas de la zone, lien « Annuler ».
- **Rien n’est écrit** tant que le ZIP n’est pas entièrement vérifié et que les conflits ne sont pas tranchés : une erreur ou « Annuler l’import » laisse Mes designs et l’accueil intacts.
- **Fin** : la decklist est chargée, les designs sont ajoutés à Mes designs, et l’app ouvre l’Aperçu comme après « Changer les artworks », avec un bandeau vert au-dessus du pied (E5b) : « Deck importé : 3 designs perso ajoutés à Mes designs. », lien « Voir Mes designs », bouton de fermeture.
- **Bascule de jeu** (E5c) : si le ZIP est pour un autre jeu, l’app bascule sur ce jeu (accent compris) et le bandeau dit : « Deck importé. Jeu : Pokémon (vous étiez sur Magic). 1 design perso ajouté à Mes designs. »
- Tout se fait sur la machine : aucun envoi en ligne.

## 3. Conflit de noms de designs

S’ouvre pendant la lecture, avant toute écriture, quand Mes designs contient déjà un design du même nom avec une image différente. Même nom et même image : aucun dialogue, le design est réutilisé.

**Un conflit** (E6a) — titre « Ce nom de design existe déjà ». Texte : « Le deck importé contient un design « Sol Ring doré », et Mes designs en a déjà un du même nom, avec une autre image. » Deux vignettes côte à côte : « Le mien » (sous-ligne « Mes designs · utilisé dans 2 decks ») et « Celui du deck importé » (sous-ligne : la carte, « Sol Ring (C17) 223 »). Trois choix exclusifs :

| Choix | Explication affichée | Détail |
|---|---|---|
| Renommer le design importé | Les deux designs restent dans Mes designs. | Présélectionné. Champ du nouveau nom prérempli « Sol Ring doré 2 », modifiable ; dessous : « La decklist importée suivra : [perso: Sol Ring doré 2] ». |
| Remplacer le mien | Vos autres decks qui utilisent « Sol Ring doré » afficheront la nouvelle image. | |
| Garder le mien | Le deck importé utilisera votre design ; l’image du ZIP n’est pas ajoutée. | Désactivé si votre design est sur une autre carte : « Impossible : votre design est sur une autre carte (Island). » (E6d) |

Validation du nom : vide → « Donnez un nom au design. » ; déjà pris → « « Sol Ring doré » existe déjà dans Mes designs. » (E6b). Dans les deux cas le champ est bordé en couleur d’erreur et « Importer le deck » est désactivé.

Boutons : « Annuler l’import » (secondaire, n’écrit rien) et « Importer le deck » (principal).

**Plusieurs conflits** (E6c) — titre « 3 noms de designs existent déjà ». Texte : « Ces designs existent déjà dans Mes designs, avec une autre image. À gauche le vôtre, à droite celui du deck importé. » Une ligne « Appliquer à tous » avec trois boutons (Renommer, Remplacer, Garder le mien), puis une ligne par design : les deux vignettes, le nom, la carte, un segmenté à trois positions, et dessous soit le champ « Nouveau nom », soit la conséquence du choix. Un choix impossible reste visible, barré et désactivé, avec sa raison. Pied : « 3 conflits · rien n’est écrit avant « Importer le deck ». », « Annuler l’import », « Importer le deck ».

## 4. Erreurs d’import

Desktop : bloc d’erreur sous le champ de la decklist, avec le nom du fichier dans le titre (E7a). Web : ligne d’erreur dans la carte Decklist (E7b). Chaque message se termine par « Rien n’a été modifié. ».

| Cas | Titre | Message |
|---|---|---|
| Fichier qui n’est pas un ZIP lisible, ou ZIP qui n’est pas un deck proxyforge | Fichier non reconnu | Ce fichier n’est pas un deck proxyforge. Déposez un .zip exporté depuis proxyforge, ou une decklist .txt. |
| Format trop récent | Version trop récente | Ce deck vient d’une version plus récente de proxyforge : mettez l’app à jour, puis déposez-le à nouveau. |
| Image manquante ou illisible (nommer le design et la face) | Image manquante | L’image du design « Tolvada nuit » (verso) est absente ou illisible dans le ZIP. Demandez un nouvel export à l’auteur du deck. |
| ZIP trop gros ou suspect (trop de fichiers, chemin interdit) | ZIP refusé | Ce ZIP est trop volumineux ou contient des fichiers inattendus : il n’a pas été ouvert. Demandez un nouvel export à l’auteur du deck. |
| Jeu inconnu de cette version | Jeu inconnu | Ce deck est pour un jeu que cette version de proxyforge ne connaît pas. Mettez l’app à jour, puis déposez-le à nouveau. |

Sur le web, « mettez l’app à jour » devient « rechargez la page pour la mettre à jour ».

## 5. Données d’exemple

`deck-test.txt` avec trois designs perso :

```
1 Sol Ring (C17) 223 [perso: Sol Ring doré]
1 Invasion of Tolvada (MOM) 241 [perso: Tolvada nuit]
// Jetons
1 Treasure (TAFR) 15 [perso: Jeton bleu]
```

« Tolvada nuit » a un recto et un verso perso. Conflit d’exemple : Mes designs contient déjà « Sol Ring doré » avec une autre image.

## 6. Hors périmètre

Mobile, export d’images seules, envoi par mail ou par lien, réglages d’impression dans le ZIP, recadrage à l’import.

## 7. À savoir sur la maquette

- Elle n’a pas été contrôlée par capture d’écran : la position exacte des menus et des dialogues est indicative.
- Les images des designs perso sont figurées par des hachures.
- Le dialogue de conflit et l’export refusé ne sont dessinés que sur desktop ; le web reprend les mêmes.
- Le nom du fichier n’est pas affiché pendant le survol (un navigateur ne le donne pas avant le dépôt).
- Le compte « 24 cartes » correspond au deck de démo de la maquette, complété de Sol Ring et d’Invasion of Tolvada.
