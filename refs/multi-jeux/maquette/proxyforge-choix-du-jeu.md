# proxyforge — choisir son jeu (Magic, Pokémon, puis d’autres)

Spécification d’interface, à lire avec la maquette `proxyforge-choix-du-jeu.html` (codes d’écran entre parenthèses). Charte Forge inchangée, sauf la couleur d’accent, qui dépend désormais du jeu.

## 1. Sélecteur de jeu

- Le nom du jeu, dans le titre de l’accueil, est le sélecteur (A1). Il est souligné et suivi d’un chevron.
- Le titre est toujours coupé en trois lignes : « Vos proxies / *Jeu* ▾, / prêts à imprimer. ». La troisième ligne est dans la couleur de texte d’accent.
- Clic, Entrée ou Espace ouvre la liste sous le mot (A2). Échap ou un clic à côté la ferme.
- La liste : une ligne de 44 px par jeu, pastille 12 × 12 de la couleur du jeu, nom en Archivo 700 16 px. Le jeu courant est inversé (fond couleur de texte, texte couleur de fond) et coché. Largeur 260 px (240 sur téléphone). Elle tient à 6 jeux (A3).
- Seuls les jeux disponibles sont listés : pas de jeu « bientôt ».
- Mêmes règles en 960 × 680 (A4) et sur téléphone 375 (A5).
- Accessibilité : le sélecteur est un bouton avec `aria-haspopup="listbox"` et un libellé « Jeu : Magic. Changer de jeu ».

## 2. Effet du changement de jeu

- Immédiat : titre, couleur d’accent, aide du champ, planche d’exemple, source des cartes, mention légale (tableau §6).
- Le choix est retenu d’une visite à l’autre (sur le web : dans le navigateur).
- Premier lancement (K14, K15) : Magic est présélectionné. Une bulle « Nouveau : Pokémon — proxyforge sait maintenant forger d’autres jeux. Changez de jeu ici, quand vous voulez. » avec « Compris » s’affiche une seule fois sous le sélecteur.

## 3. Decklist déjà collée

- Le texte collé est gardé, jamais effacé, quand on change de jeu (K4 → K5). Il est relu dans le format du nouveau jeu.
- Si aucune ligne n’est reconnue : avertissement dans la carte Decklist, « Aucune carte reconnue en Pokémon : ces lignes sont au format Magic. », avec « Revenir à Magic » et « Vider le champ ». « Changer les artworks » et « Forger » restent désactivés.
- À l’inverse (K6) : si la liste collée est au format d’un autre jeu, suggestion « Cette decklist est au format Pokémon. » avec « Passer à Pokémon ».

## 4. Ce que Pokémon n’a pas

- Aperçu (K7–K9) : pas de section Jetons, ni en-tête, ni compteur, ni espace réservé ; le résumé ne mentionne pas de jetons.
- App mobile (K12, K13) : l’entrée « Jetons thermiques » n’existe qu’en Magic ; en Pokémon rien n’en garde la place.

## 5. Couleur d’accent par jeu

L’accent s’applique au bouton principal, à la progression, au contour de la carte ouverte ou en cours, à la fin du titre et aux traits en diagonale de l’accueil. Le texte posé sur l’accent est toujours `#140A02`. Le logo proxyforge reste orange `#FF8C1A` ; les couleurs d’état (terminé, avertissement, erreur) ne changent pas.

| Jeu | Accent, sombre | Texte d’accent et traits, sombre | Accent, clair | Texte d’accent et traits, clair | Statut |
|---|---|---|---|---|---|
| Magic | `#FF8C1A` | `#FF9A33 (texte), #FF8C1A (traits)` | `#FF8C1A` | `#A8480A` | disponible |
| Pokémon | `#5AA9FF` | `#5AA9FF` | `#3B7BFF` | `#1F55C8` | disponible |
| Yu-Gi-Oh! | `#B58CFF` | `#B58CFF` | `#B58CFF` | `#6B3FC4` | teinte réservée, jeu à venir |
| Lorcana | `#3FD6C6` | `#3FD6C6` | `#3FD6C6` | `#0B6F66` | teinte réservée, jeu à venir |
| One Piece | `#FF5A4D` | `#FF5A4D` | `#FF5A4D` | `#B3261E` | teinte réservée, jeu à venir |
| Riftbound | `#FF7AC0` | `#FF7AC0` | `#FF7AC0` | `#B0246E` | teinte réservée, jeu à venir |

## 6. Contrat « ce qui change avec le jeu »

| Élément | Magic | Pokémon |
|---|---|---|
| Titre de l’accueil | Vos proxies Magic, prêts à imprimer. | Vos proxies Pokémon, prêts à imprimer. |
| Couleur d’accent — thème sombre | accent #FF8C1A · texte d’accent #FF9A33 · traits #FF8C1A | accent, texte d’accent et traits #5AA9FF |
| Couleur d’accent — thème clair | accent #FF8C1A · texte d’accent et traits #A8480A | accent #3B7BFF · texte d’accent et traits #1F55C8 |
| Texte sur l’accent (bouton Forger) | #140A02 | #140A02 |
| Aide du champ : lignes d’exemple | 1 Kambal, Profiteering Mayor (OTJ) 211 · 4 Lightning Bolt (2ED) 162 | 3 Charizard ex OBF 125 · 4 Arven SVI 166 |
| Aide du champ : format | Une carte par ligne : quantité, nom, (SET) et numéro. | Une carte par ligne : quantité, nom, extension, numéro. L’export de Pokémon TCG Live se colle tel quel. |
| Lignes de section acceptées | // Jetons, Sideboard… | Pokémon: n · Trainer: n · Energy: n (ignorées, jamais « non reconnues ») |
| Code d’extension | entre parenthèses : (OTJ) 211 | sans parenthèses : OBF 125 |
| « Essayer avec un exemple » | deck de démo Magic | deck de démo Pokémon (Charizard ex, Pidgeot ex, Arven, Rare Candy, Basic Fire Energy) |
| Planche d’exemple | 9 cartes Magic, 63 × 88 | 9 cartes Pokémon, 63 × 88 |
| Source des cartes | Scryfall · api.scryfall.com | TCGdex · api.tcgdex.net |
| Ligne d’étapes | … seul Scryfall est contacté. | … seul TCGdex est contacté. |
| Mention légale | Images et données : Scryfall. Magic: The Gathering est une marque de Wizards of the Coast ; proxyforge n’y est pas affilié. | Images et données : TCGdex. Pokémon est une marque de Nintendo, Creatures Inc. et GAME FREAK inc. ; proxyforge n’y est pas affilié. |
| Étape 2 de la forge | Résolution Scryfall | Résolution TCGdex |
| Erreur réseau | Scryfall injoignable — api.scryfall.com n’a pas répondu… | TCGdex injoignable — api.tcgdex.net n’a pas répondu… |
| Erreur « Aucune carte reconnue » | … par exemple 4 Lightning Bolt (2ED) 162. | … par exemple 3 Charizard ex OBF 125. |
| Ligne introuvable | Introuvable sur Scryfall | Introuvable sur TCGdex |
| Retour depuis un design perso | Revenir à Scryfall · 2ED 162 | Revenir à TCGdex · OBF 125 |
| Section Jetons de l’Aperçu | présente (détection, quantités, recto-verso) | absente : ni section, ni en-tête, ni compteur |
| Résumé de l’Aperçu | — 20 lignes, 22 cartes · 2 jetons | — 8 lignes, 19 cartes |
| Jetons thermiques (app mobile) | entrée présente sous les boutons | entrée absente |
| Dos de carte « Officiel » (Réglages) | dos Magic | dos Pokémon |
| Nom imprimé dans une autre langue | Kambal, maire profiteur | Dracaufeu-ex |
| Fichiers d’exemple | deck-test.txt | deck-pokemon.txt |
| Brouillon du champ | un seul champ, commun aux jeux : le texte collé est gardé quand on change de jeu | idem |
| Ne change pas | logo (toujours orange #FF8C1A), couleurs d’état (terminé, avertissement, erreur), typographie, mise en page, Réglages (hors dos), formats de découpe, répartition, langue, designs perso, export de la decklist | idem |

## 7. Données d’exemple

Decklist Pokémon (export Pokémon TCG Live) :

```
Pokémon: 5
3 Charizard ex OBF 125
2 Pidgeot ex OBF 164
Trainer: 8
4 Arven SVI 166
4 Rare Candy SVI 191
Energy: 6
6 Basic Fire Energy SVE 2
```

Decklist Magic :

```
1 Kambal, Profiteering Mayor (OTJ) 211
4 Lightning Bolt (2ED) 162
1 Sol Ring (C21) 263
```

## 8. À confirmer avant mise en production

- Mention légale Pokémon : titulaires de la marque (Nintendo, Creatures Inc., GAME FREAK inc.).
- Codes des autres artworks de Charizard ex dans la maquette (OBF 215, 223, 228, PAF 54, 234) : exemples non vérifiés.
- « Version Windows » dans la barre : montré sur le web seulement.
- Les cartes de la maquette sont des cartes neutres ; l’app affiche les vraies images de la source.
- Maquette non contrôlée par capture d’écran.
