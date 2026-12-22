# proxyforge — quantités et retrait dans le choix des arts

Spécification à lire avec la maquette `proxyforge-quantites.html` (ouvrir le fichier dans un navigateur, en gardant le dossier `agrandir-img` à côté ; les images servies par Scryfall demandent une connexion). Codes d’écran entre parenthèses : QA… pour la variante A, QB… pour la variante B, QC1 pour l’ajout de carte. Charte Forge et maquette du choix des arts en éventail inchangées. Hors périmètre : les Réglages, l’Aperçu des planches, les jetons.

> Deux décisions restent à prendre avant d’implémenter : la variante (A ou B) et l’ajout d’une carte nouvelle (point 3).

## Règles communes

1. **Ajouter un exemplaire** : « + ». Le nouvel exemplaire prend l’art du dernier exemplaire de l’éventail, comme pour les jetons, et se place à sa suite.
2. **Retirer un exemplaire** : « − » retire le dernier exemplaire de l’éventail, comme pour les jetons.
3. **Retirer la carte** : la carte quitte la grille et le toast existant « … retirée du deck · Annuler » reste six secondes ; « Annuler » la remet à sa place, avec ses exemplaires et leurs arts.
4. **Le compte** : le résumé du haut (lignes, cartes) et le pied (cartes, planches, emplacements libres sur la dernière planche) se mettent à jour à chaque changement. Les emplacements libres disent combien d’exemplaires on peut encore ajouter sans entamer une planche de plus.
5. **Carte à deux côtés** : elle compte pour une carte ; « + » ajoute un exemplaire complet, avec ses deux faces.
6. La decklist en texte suit : revenir à la saisie montre les quantités modifiées et les lignes retirées.
7. Aucun nouveau composant : le compteur est celui des jetons, le retrait utilise le bouton-lien et le toast avec « Annuler ».

## Variante A — sur l’éventail

Chaque carte porte son compteur dans la grille, à droite de sa légende, comme les jetons ; la légende ne répète plus « 4 exemplaires », le compteur le dit. À un exemplaire, « − » devient une corbeille : c’est le retrait de la carte. Le panneau du bas ne change pas. Pour : un seul geste, sans ouvrir de panneau ; même modèle que les jetons ; on peut ajuster dix cartes d’affilée. Contre : dix-huit compteurs dans la grille, et un retrait à portée d’un clic malheureux (le toast le rattrape).

- Compteur : celui des jetons, 22 px de haut sur desktop, à droite de la légende ; 40 px de haut sur téléphone, sous la légende.
- À un exemplaire, la case « − » affiche une corbeille et retire la carte.
- La légende de l’éventail n’affiche plus que le code de l’impression.

| Écran | Code |
|---|---|
| Desktop, la grille avec ses compteurs (sombre et clair) | QA1 |
| Desktop, Lightning Bolt de 4 à 5 | QA2 |
| Desktop, carte retirée et toast | QA3 |
| Desktop, carte à deux côtés à 2 exemplaires | QA4 |
| Desktop, passage à une quatrième planche | QA5 |
| Téléphone, la grille | QA6 |
| Téléphone, carte retirée | QA7 |
| Web étroit, Lightning Bolt à 5 | QA8 |
| Téléphone, carte à deux côtés | QA9 |

## Variante B — dans le panneau du bas

La grille reste telle qu’aujourd’hui. Le compteur et « Retirer du deck » sont dans le panneau de la carte ouverte, au bout de la ligne des filtres ; à un exemplaire, « − » est grisé et le retrait passe par « Retirer du deck ». Pour : grille calme, retrait explicite et nommé. Contre : il faut ouvrir la carte pour changer sa quantité, et les commandes partagent la ligne des filtres, faute de place dans l’en-tête à 960 px.

- Desktop : au bout de la ligne des filtres du panneau, après le nombre d’impressions : filet vertical, « Exemplaires », compteur, « Retirer du deck ».
- Téléphone : une ligne « Exemplaires » dans la feuille du bas, sous la rangée des exemplaires ; compteur de 40 px, « Retirer du deck » de 44 px.
- À un exemplaire, « − » est grisé.

| Écran | Code |
|---|---|
| Desktop, carte à un exemplaire (sombre et clair) | QB1 |
| Desktop, carte à quatre exemplaires | QB2 |
| Desktop, après « + » : le nouvel exemplaire est ouvert | QB3 |
| Desktop, carte à deux côtés | QB4 |
| Desktop, carte retirée et toast | QB5 |
| Téléphone, quatre exemplaires | QB6 |
| Téléphone, un exemplaire, deux côtés | QB7 |
| Web étroit, après « + » | QB8 |
| Téléphone, carte retirée | QB9 |

## Les deux à la fois

Les deux restent possibles : compteur sur l’éventail et « Retirer du deck » dans le panneau.

## Point 3, en attente — ajouter une carte absente du deck (QC1)

Une tuile « Ajouter une carte » ferme la grille. Elle ouvre une recherche par nom ; choisir un résultat ajoute un exemplaire, avec l’impression par défaut, en fin de grille. Maquetté sur desktop seulement, à retirer si l’ajout de carte nouvelle n’est pas retenu.

## Suppositions à vérifier

a) Le pied remplace « n cartes modifiées » par le compte des cartes et des planches. b) Neuf cartes par planche (Massicot) ; une carte à deux côtés occupe un emplacement. c) « − » retire le dernier exemplaire, même quand un autre est ouvert dans le panneau. d) Sur téléphone, le compteur fait 40 px de haut et passe sous la légende.
