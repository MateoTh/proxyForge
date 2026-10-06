# proxyforge Mobile — accueil + impression thermique de jetons

> À coller dans Claude Design, **dans le projet existant** « Maquette ProxyForge
> design system », en partant de la maquette mobile déjà validée
> (`proxyforge - Mobile`). Joindre les images de `refs/impression-thermique/` :
> `carte-goblin.png`, `carte-treasure.png`, `carte-angel.png`,
> `carte-food.png`, `carte-clue.png`, `serie-3.png` (rendus réels des
> tickets).

## Ce que c'est

proxyforge Mobile (iOS + Android, Flutter Material 3) sait déjà transformer
une decklist Magic en PDF de proxies (écrans Repos, Aperçu, Jetons, En cours,
Terminé, Réglages de la maquette mobile existante). On ajoute une **seconde
fonction** : imprimer des **jetons** sur une **mini imprimante thermique
Bluetooth** de poche (papier de 57 mm, noir et blanc, sans encre).

Flux : je tape le nom d'un jeton (« Goblin »), je choisis une illustration
Scryfall parmi les résultats, je vois l'aperçu du ticket, je l'ajoute à une
**série** (avec une quantité), puis j'imprime toute la série d'un coup en
Bluetooth.

Il faut donc aussi un **écran d'accueil** qui oriente vers l'une des deux
fonctions. Il remplace l'arrivée actuelle sur l'écran Repos de la decklist.

Public : un seul utilisateur, joueur de Magic, à une table de jeu, téléphone
en main. Langue de l'interface : **français**.

## Contraintes

- **Reprendre exactement le système de la maquette mobile existante** :
  mêmes tokens, typographie Inter, monospace pour les codes d'extension,
  numéros de collection et noms d'appareils Bluetooth, mêmes composants
  (boutons H 48 / 44 / 32, segmentés H 36 / 40, lignes H 52, bandeau
  persistant, compteur). Accent violet `#7C5CF0`.
  Clair : fond `#F8F9FC`, surface `#FFFFFF`, texte `#303441`, secondaire
  `#57617A`, bordure `#C5CDDD`, succès `#2BA198`, alerte `#F59E0B`, erreur
  `#FF334C`. Sombre : fond `#161A2B`, surface `#1C1D24`, texte `#F8F9FC`,
  secondaire `#AEB9CF`, bordure `#434B5D`, accent texte `#C3B5FB`.
- Trois colonnes par rangée, comme la maquette mobile : **iPhone clair**,
  **iPhone sombre**, **Pixel (Android) clair**.
- Composants Material 3 standards uniquement (app bars, champs de recherche,
  list tiles, cartes, bottom sheets, steppers, linear progress, snackbars).
  Rien d'exotique : le passage en Flutter doit être direct.
- Le **ticket** est une image noir et blanc de 384 × 536 points
  (48 × 67 mm, le format d'une carte réduite). Dans l'app, l'aperçu le montre
  **tel quel**, comme un bout de papier blanc posé sur la surface, avec une
  ombre légère. Ne pas le redessiner : utiliser les images jointes.
- Pas d'illustration décorative ni de marketing. Style outil, sobre.

## Écrans / états à maquetter (une rangée par écran)

### 1. Accueil (nouveau)
- En-tête « proxyforge », icône Réglages à droite.
- **Deux grandes entrées**, empilées, chacune avec une icône simple, un titre
  et une ligne d'explication :
  - **« Proxies d'un deck »** : « Decklist → PDF à imprimer ». Mène à
    l'écran Repos existant, qui gagne une flèche de retour vers l'Accueil.
  - **« Jetons thermiques »** : « Mini imprimante Bluetooth ». Mène à
    l'écran 2.
- Sous la seconde entrée, une petite ligne d'état de l'imprimante mémorisée :
  « GB03 · dernière utilisée » ou « Aucune imprimante associée ».

### 2. Jetons thermiques — série vide
- App bar « Jetons thermiques », retour vers l'Accueil, icône Réglages
  (réglages d'impression, écran 8).
- **Champ de recherche** en haut : « Nom du jeton », exemple saisi `Goblin`.
- Bandeau imprimante (ligne H 52) : « GB03 connectée » (pastille verte) ou
  « Aucune imprimante — Choisir » (ouvre l'écran 6).
- État vide de la série : « Cherche un jeton pour commencer une série. »

### 3. Résultats de recherche
- Sous le champ « goblin » : la liste des illustrations candidates, **grille
  de 2 colonnes** de vignettes en couleur (l'illustration Scryfall), avec sous
  chacune : nom, ligne de type courte, F/E éventuelle, `SLD 2421` en mono,
  artiste en petit.
- Compteur discret « 51 illustrations ».
- États : chargement (squelettes), aucun résultat (« Aucun jeton nommé
  “zzzz” »), Scryfall injoignable (message + « Réessayer »).

### 4. Aperçu d'un ticket
- Bottom sheet haute (ou écran plein) : le **ticket noir et blanc** au
  centre (image jointe `carte-treasure.png`), grand, lisible.
- Dessous : nom, `HOB 13`, artiste ; **stepper de quantité** (− 1 +).
- Actions : **« Ajouter à la série »** (principal), « Imprimer maintenant »
  (secondaire).
- Variante : le Goblin 1/1 sans texte de règles (`carte-goblin.png`).

### 5. Série prête
- Liste des tickets de la série, une ligne par jeton : vignette du ticket
  noir et blanc, nom, `×3`, stepper, suppression par balayage ou icône.
- Exemple : Goblin ×3, Treasure ×4, Angel ×1, Food ×2, Clue ×2.
- Pied persistant : **« Imprimer la série — 12 jetons »** et en dessous
  « ≈ 84 cm de papier » (7 cm par jeton en série).
- Un aperçu de la bande complète accessible (« Voir la bande »,
  image jointe `serie-3.png` : tickets séparés par 3 mm et un pointillé de
  découpe).

### 6. Choix de l'imprimante (bottom sheet)
- Titre « Imprimante », indicateur de recherche en cours.
- Liste des appareils Bluetooth vus, nom en mono, force du signal :
  - `GB03` — « Compatible » ;
  - `MXW01` — « Modèle non pris en charge » (grisé, non sélectionnable) ;
  - `JBL Flip 5` — dans une section repliée « Autres appareils » (grisés).
- États à part : **Bluetooth désactivé** (« Active le Bluetooth pour trouver
  l'imprimante »), **autorisation refusée** (« proxyforge n'a pas accès au
  Bluetooth » + « Ouvrir les réglages »), aucune imprimante trouvée après la
  recherche (« Allume l'imprimante et rapproche-la » + « Relancer »).

### 7. Impression en cours, terminée, en erreur
- **En cours** : écran centré, « Impression — jeton 5 / 12 », barre de
  progression, « GB03 », bouton « Annuler ». Garder l'avertissement « Garde
  l'application ouverte pendant l'impression » (comme l'écran En cours
  existant).
- **Pause de l'imprimante** : même écran, ligne d'information « L'imprimante
  a demandé une pause… » (pas une erreur).
- **Terminé** : « 12 jetons imprimés », actions « Imprimer à nouveau » et
  « Nouvelle série ».
- **Erreurs** (un artboard avec les cas) : « Connexion perdue avec GB03 »,
  « L'imprimante ne répond plus » (bloquée en pause plus de 15 s),
  « Impossible de se connecter à GB03 ». Action « Réessayer » ; la série est
  conservée.

### 8. Réglages d'impression
- **Noirceur** : segmenté « Léger · Normal · Foncé » (Normal par défaut),
  note « À ajuster selon le papier ».
- **Imprimante associée** : `GB03` + « Oublier cette imprimante ».
- **Papier** : note informative « Ticket de 48 × 67 mm · environ 140 jetons
  par rouleau de 10 m ».

### 9. (Optionnel) Pont depuis la decklist
- Sur l'écran Jetons existant (jetons détectés d'une decklist), une action
  secondaire « Imprimer en thermique » qui envoie les jetons cochés dans la
  série de l'écran 5.

### 10. Composants
- L'entrée de l'Accueil (deux états : normale, appuyée).
- La vignette de résultat, la ligne de série avec stepper, la ligne
  d'appareil Bluetooth dans ses trois états (compatible, non pris en charge,
  autre), le bandeau imprimante (connectée / aucune), l'aperçu du ticket.

## Données d'exemple

| Jeton | Extension | Type | Règles | F/E |
|-------|-----------|------|--------|-----|
| Goblin | `SLD 2421` | Token Creature — Goblin | — | 1/1 |
| Treasure | `HOB 13` | Token Artifact — Treasure | {T}, Sacrifice this token: Add one mana of any color. | — |
| Angel | `TFRC` | Token Creature — Angel | Flying | 4/4 |
| Food | `SLD` | Token Artifact — Food | {2}, {T}, Sacrifice this token: You gain 3 life. | — |
| Clue | `TMSH` | Token Artifact — Clue | {2}, Sacrifice this token: Draw a card. | — |

Les noms et textes des jetons restent en anglais (ce sont ceux de Scryfall) ;
toute l'interface autour est en français.

## Livrables

- Une rangée par écran (1 à 10), trois colonnes (iPhone clair, iPhone
  sombre, Pixel clair), dans le même fichier que la maquette mobile ou dans
  un fichier frère `proxyforge - Mobile Jetons`.
- Les tokens et la copy doivent être lisibles dans le source HTML : c'est lui
  qui fera foi pour l'implémentation.
