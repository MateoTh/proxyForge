# proxyforge — éditeur de dispositions

Spécification à lire avec la maquette `proxyforge-editeur-dispositions.html` (ouvrir le fichier dans un navigateur, en gardant le dossier `agrandir-img` à côté). Codes d’écran entre parenthèses (ED1 à ED12). Charte Forge et Réglages « liste puis détail » inchangés, aucun nouveau composant. Grand écran (desktop et web) ; sur téléphone, seulement le choix d’une disposition.

## Principe

- Une disposition perso part toujours d’une copie d’une disposition existante.
- Elle est faite pour un papier (A4, A3, Letter ou Tabloid) : celui choisi dans Impression au moment de sa création. Elle le garde ; il ne se change pas dans l’éditeur.
- Elle règle : son nom, l’orientation de la feuille, le nombre de colonnes et de lignes, l’écart entre les colonnes, l’écart entre les lignes, le décalage de la grille (centrée par défaut), les emplacements laissés vides.
- La taille des cartes vient du jeu. Le papier et le fond perdu restent des réglages du groupe Impression.
- Les trois dispositions fixes (Massicot, Presse, Silhouette) ne se modifient pas ; on peut seulement les dupliquer.

## Fond perdu et écarts

- Chaque carte est entourée de son fond perdu.
- Un écart se mesure entre les traits de coupe de deux cartes voisines. Le fond perdu remplit cet écart.
- Un écart plus petit que deux fois le fond perdu est permis : le fond perdu de chaque carte s’arrête alors au milieu de l’écart.
- Sur le pourtour de la grille, le fond perdu est entier.
- Taille de la grille, fond perdu compris : largeur = colonnes × largeur de carte + (colonnes − 1) × écart entre les colonnes + 2 × fond perdu ; même calcul en hauteur avec les lignes.
- Les dépassements (feuille, zone imprimable, zone des repères) se calculent fond perdu compris.
- Exemples de la maquette, fond perdu de 1 mm : copie de Massicot 195 × 270 mm (ED3) ; deux colonnes à 4 mm 132 × 274 mm (ED3b) ; copie de Presse 254 × 190 mm (ED10) ; copie de Silhouette 257,75 × 179,25 mm (ED7).

## Saisie des valeurs

- Écarts et décalages : la valeur du pas-à-pas est un champ, on y tape au 0,05 mm près. Les boutons − et + avancent par pas de 0,5 mm.
- Largeur du champ : 62 px, de quoi afficher « −12,35 mm ».
- Un décalage positif s’affiche avec « + », un décalage négatif avec « − » (ED7 : −0,05 mm et +0,15 mm).
- Rappel sous les champs : « Au clavier, au 0,05 mm près ; − et + par pas de 0,5 mm. ».

## 1 · Le réglage Disposition (ED1, ED1b, ED11)

- Dans Réglages › Cette impression › Impression, sous Papier : une liste de choix encadrée, une ligne de 40 px par disposition.
- Ordre : les trois dispositions fixes ; la légende « Mes dispositions » ; les dispositions perso ; la ligne « Nouvelle disposition… ».
- Chaque ligne : le nom en gras, puis son résumé (« A4 portrait · 3 × 3 · 9 cartes »). La ligne choisie est inversée.
- Une disposition perso faite pour un autre papier que celui choisi est grisée, non sélectionnable, avec « pour A4 » (ou « pour A3 », etc.) à la place du résumé ; « Dupliquer » reste possible (ED11 : papier Letter, « Massicot US » sélectionnable, deux dispositions grisées « pour A4 »).
- Les dispositions fixes s’adaptent au papier choisi.
- Le bloc « Selon la disposition · <nom> » suit la ligne choisie.

## 2 · La création (ED2)

- « Nouvelle disposition… » ouvre un dialogue : champ Nom (prérempli « <origine> — copie », sélectionné), menu « Partir d’une copie de », résumé de l’origine.
- Une ligne « Papier » rappelle par une puce le papier choisi dans Impression, avec la note « La disposition est créée pour ce papier et le garde. L’origine n’est pas modifiée. ».
- Boutons : « Annuler », « Créer et modifier » (ouvre l’éditeur).

## 3 · L’éditeur (ED3, ED3b, ED3w, ED10)

- Écran entier. Barre du haut : retour aux Réglages, « Disposition », champ du nom, « copie de <origine> », puce du papier (« A4 · 210 × 297 mm »), puis « Dupliquer » et « Supprimer ».
- À gauche : la feuille à l’échelle, zone imprimable en pointillés ; pour chaque carte, son trait de coupe (cadre, numéro au centre) et son fond perdu autour, dans un ton plus clair. Dessous, la légende : papier, orientation, taille de la grille fond perdu compris.
- À droite, colonne de 340 px : le compte « n cartes par planche » ; le rappel « Cartes de 63 × 88 mm. Fond perdu : 1 mm, réglé dans Impression. » ; Orientation ; Colonnes ; Lignes ; Écart entre les colonnes ; Écart entre les lignes ; bloc « Décalage de la grille » (Horizontal, Vertical, « Recentrer » quand il n’est pas nul) ; Emplacements vides.
- Pied : état (« Enregistrée », « Modifications non enregistrées »), « Annuler », « Enregistrer ».
- Copie de Presse (ED10) : A4 paysage, 4 × 2, écart nul entre les colonnes, 12 mm entre les lignes ; la gouttière sépare les deux bandes.

## 4 · Un emplacement laissé vide (ED4)

- Un clic sur un emplacement le laisse vide : hachuré, avec son numéro et « vide ». Un second clic le remplit.
- La colonne indique « 1 vide : n° 9 » et propose « Tout remplir ». Le compte passe de 9 à 8.

## 5 · Ce qui dépasse (ED5, ED5b)

- La saisie n’est jamais bloquée.
- Erreur (ED5, quatre colonnes) : « La grille dépasse de la feuille : 25 mm à gauche, 25 mm à droite. ». Les cartes fautives passent en rouge, le compte aussi ; « Enregistrer » est désactivé et le pied dit « Corrigez le dépassement pour enregistrer. ».
- Avertissement (ED5b, décalage de +4 mm) : « La grille dépasse de la zone imprimable : 1,5 mm à droite. », puis « Vous pouvez enregistrer quand même. ».

## 6 · Renommer, dupliquer, supprimer (ED6 à ED6d)

- Actions sur la ligne choisie ou survolée d’une disposition perso : Modifier, Dupliquer, Supprimer (boutons-icônes).
- Disposition fixe : une seule action, « Dupliquer pour modifier » (ED6d).
- Renommer : dans l’éditeur, par le champ du nom (ED6).
- Supprimer la disposition en cours : dialogue de confirmation, puis retour à Massicot (ED6b). Supprimer une autre disposition : toast « … supprimée · Annuler » (ED6c).

## 7 · Disposition copiée de Silhouette (ED7, ED7b, ED12)

- Les trois repères sont dessinés sur la feuille et ne bougent pas ; la zone de pose qu’ils délimitent est en pointillés orange.
- L’orientation est verrouillée (contrôle grisé) ; un bloc « Repères Silhouette » en tête de colonne dit « Repères fixes : les cartes restent dans leur zone. ».
- Bouton « Exporter le fichier de coupe (.studio3) », dans le pied, à trois conditions : la disposition est une copie de Silhouette, elle est faite pour l’A4, et le jeu a des cartes de 63 × 88 mm. Il est grisé tant qu’il reste des modifications ou une erreur.
- Sinon (ED12, copie de Silhouette pour Letter) : pas de bouton ; le bloc « Repères Silhouette » ajoute la phrase « Fichier de coupe : seulement en A4, pour des cartes de 63 × 88 mm. ».
- Si la grille sort de la zone des repères : erreur, comme pour la feuille (ED7b).

## 8 · La planche de l’Aperçu (ED8)

- Avec une disposition à emplacement vide, la planche montre l’emplacement hachuré « vide » ; rien n’y est imprimé.

## Téléphone (ED9)

- Un seul écran : Réglages › Impression, avec la liste des dispositions fixes et perso, lignes de 48 px, sans actions ni « Nouvelle disposition… ».
- Une disposition faite pour un autre papier est grisée, avec « pour A3 ».
- Note : « Créer ou modifier une disposition : sur ordinateur, dans proxyforge Desktop ou sur le web. ».

## Écrans

| Code | Écran |
|---|---|
| ED1, ED1b | Le réglage Disposition ; une disposition perso choisie |
| ED2 | Dialogue de création |
| ED3, ED3b, ED3w | L’éditeur (copie de Massicot ; deux colonnes, champ en cours de saisie ; web large) |
| ED4 | Un emplacement vide |
| ED5, ED5b | Erreur ; avertissement |
| ED6 à ED6d | Renommer, supprimer, toast, disposition fixe survolée |
| ED7, ED7b | Copie de Silhouette ; hors de la zone des repères |
| ED8 | Planche de l’Aperçu |
| ED9 | Téléphone |
| ED10 | Copie de Presse : deux écarts |
| ED11 | Liste avec le papier Letter, dispositions grisées « pour A4 » |
| ED12 | Copie de Silhouette sans export |

## Suppositions à vérifier

1. **Le réglage Disposition est une liste de choix** (lignes de menu existantes) au lieu du contrôle segmenté de la page 18.
2. Les actions d’une ligne (Modifier, Dupliquer, Supprimer) n’apparaissent que sur la ligne choisie ou survolée ; une disposition fixe n’a que « Dupliquer pour modifier » ; une disposition grisée garde « Dupliquer ».
3. **Renommer** se fait dans l’éditeur, dans le champ du nom.
4. L’éditeur est un écran entier, avec « Annuler » et « Enregistrer » ; rien n’est enregistré avant.
5. **Zone imprimable** : 5 mm de chaque bord. Dépasser de la feuille, fond perdu compris, est une erreur (enregistrement désactivé, saisie libre) ; dépasser seulement de la zone imprimable est un avertissement.
6. Les emplacements gardent leur numéro, dans l’ordre de lecture ; un emplacement vide garde le sien.
7. **Fond perdu** : la maquette prend 1 mm. Le fond perdu extérieur de la grille est toujours entier ; entre deux cartes il vaut le plus petit de « fond perdu » et « moitié de l’écart ». La grille reste centrée sur ses traits de coupe.
8. **Massicot** : j’ai pris un écart de 2 mm entre colonnes et entre lignes (deux fois le fond perdu), d’où une grille de 195 × 270 mm fond perdu compris. **Presse** : écart nul entre les colonnes, 12 mm entre les lignes. **Silhouette** : 1,25 mm dans les deux sens. Les valeurs de Massicot et de Presse sont à remplacer par celles de l’app.
9. **Saisie** : la valeur du pas-à-pas est un champ de saisie ; un nombre tapé est arrondi au 0,05 mm le plus proche ; le champ fait 62 px de large, de quoi afficher « −12,35 mm ». Un décalage positif s’affiche avec « + ».
10. **Papier** : la disposition garde le papier choisi dans Impression au moment de sa création ; il est rappelé par une puce dans la barre du haut. Une disposition fixe s’adapte au papier choisi. Dupliquer une disposition grisée la copie pour le papier en cours.
11. **Silhouette** : trois repères (carré en haut à gauche, équerres en haut à droite et en bas à gauche), zone de pose à 10 mm des bords, orientation verrouillée ; mêmes cotes en Letter.
12. **Export .studio3** : bouton dans le pied, grisé tant qu’il reste des modifications ou une erreur ; absent hors A4 ou hors cartes de 63 × 88 mm, la phrase du bloc « Repères Silhouette » le remplace.
13. Supprimer la disposition en cours demande confirmation et ramène à Massicot ; supprimer une autre disposition affiche seulement le toast avec « Annuler ».
14. Dans l’Aperçu, l’emplacement vide reste hachuré avec la mention « vide ».
15. Sur téléphone, la liste montre les dispositions perso sans actions ni « Nouvelle disposition » ; celle d’un autre papier est grisée.
16. Les noms et les valeurs sont des exemples.
17. **Anglais** : les libellés tiennent en une ligne ; « Écart entre les colonnes » est le plus long de la colonne, plus court en anglais.
