# proxyforge — Réglages : refonte

Spécification de l’écran Réglages réorganisé, à lire avec la maquette `proxyforge-reglages-refonte.html` (ouvrir le fichier dans un navigateur, en gardant le dossier `agrandir-img` à côté). Codes d’écran entre parenthèses (RB1 à RB16). Charte Forge inchangée, aucun nouveau composant. Hors périmètre : l’Aperçu, le choix des arts, l’éditeur de dispositions.

## Organisation

**Organisation retenue : une liste, puis le détail.** Premier niveau : une ligne par groupe, avec son résumé. Sur grand écran (desktop, web large), la liste reste à gauche (232 px) et le détail s’affiche à droite, dans un tiroir de 720 px ; le groupe affiché est inversé dans la liste. Sur téléphone et web étroit, la liste est le premier écran : Papier et Disposition y restent en accès direct, et une ligne ouvre le détail, avec retour dans la barre du haut.

**Deux familles.** « Cette impression » (ce qu’on ajuste d’un tirage à l’autre) : *Impression*, *Recto-verso et dos*, *Cartes et illustration*, *Couleur*. « Application » (ce qu’on règle une fois) : *Langue*, *Fichiers et moteur* (sur le web : *Ce navigateur*), *À propos*.

**Dépendances.** Un réglage qui dépend d’un autre est placé juste dessous, décalé, relié par un filet vertical et annoncé par une légende : « Selon la disposition · Massicot », « Alignement du recto-verso », « Dos des cartes », « Personnalisé ». Quand la disposition l’interdit, le réglage reste visible mais grisé, et la note dit pourquoi.

**Ce qui ne change pas.** Le menu Papier reste en tête du groupe Impression ; la paire Avant / Après reste sous les réglages de couleur ; aucun nouveau composant.

## Contenu des groupes

### Cette impression

**Impression** (RB1, RB2, RB3, RB7, RB16)

1. Papier — menu, en tête.
2. Disposition de coupe — Massicot, Presse, Silhouette, Perso ; dessous, le résumé de la planche. Avec « Perso » : menu de la disposition choisie et lien « Ouvrir l’éditeur… ».
3. Bloc rattaché « Selon la disposition · <nom> » :
   - Fond perdu — 0, 1, 2, 3 mm.
   - Traits de coupe — Recto, Aucun. Grisé sur « Aucun » quand la disposition l’impose (Silhouette), avec la note qui l’explique.
   - Traits aux cartes — Aucun, Droits, Arrondis : les petits traits aux coins de chaque carte.
   - Détail des traits aux cartes — une ligne « Détail » avec son résumé, juste sous « Traits aux cartes », qui s’ouvre sur Placement, Longueur, Épaisseur, Couleur (RB2). Avec « Aucun », le détail est grisé (RB16).
   - Note propre à la disposition.

**Recto-verso et dos** (RB5, RB14, RB15)

1. Recto-verso — Désactivé, Bord long, Bord court.
2. Bloc rattaché « Alignement du recto-verso » : bouton « Planche de calibrage » et note avec la date du dernier calibrage. Absent sur le web.
3. Bloc « Dos des cartes » : Dos intégrés ou Image choisie, puis les dos.
4. Cartes à deux côtés — Avant, Arrière, Les deux.

**Cartes et illustration** (RB12)

1. Langue des cartes — menu ; la langue dans laquelle les cartes sont cherchées, avec repli en anglais.
2. Part d’agrandissement — curseur de « Texte seul » à « Toute la carte », avec sa note.

**Couleur** (RB4)

1. Préréglage — Neutre, Lumineux, Vif, Personnalisé.
2. Bloc rattaché « Personnalisé » : Tons moyens, Vibrance.
3. Paire Avant / Après, inchangée.
4. Note sur le pilote de l’imprimante.

### Application

- **Langue** (RB13) : langue de l’app.
- **Fichiers et moteur** (RB6), desktop : dossier de sortie, moteur d’agrandissement, cache d’images.
- **Ce navigateur**, web : images, réglages conservés, note « Sur le web ».
- **À propos**.

## Écrans

| Écran | Code |
|---|---|
| Desktop, à l’ouverture : Impression (sombre et clair) | RB1 |
| Desktop, détail des traits aux cartes déplié | RB2 |
| Desktop, disposition personnalisée | RB3 |
| Desktop, Couleur et paire Avant / Après | RB4 |
| Desktop, Recto-verso et dos, planche de calibrage | RB5 |
| Desktop, Fichiers et moteur | RB6 |
| Desktop, Silhouette : traits de coupe grisés | RB7 |
| Desktop, Cartes et illustration | RB12 |
| Desktop, Langue de l’app | RB13 |
| Desktop, Traits aux cartes sur « Aucun » : détail grisé | RB16 |
| Téléphone, premier niveau | RB8 |
| Téléphone, détail Impression | RB9 |
| Téléphone, Recto-verso et dos | RB14 |
| Web étroit, premier niveau | RB10 |
| Web large, Impression | RB11 |
| Web large, Recto-verso et dos sans calibrage | RB15 |

## Mesures

- Tiroir de 720 px sur desktop et web large ; liste de 232 px à gauche ; ligne de 50 px avec titre et résumé ; ligne courante inversée (encre sur papier).
- Écran étroit : Papier et Disposition au premier niveau, puis lignes de 56 px avec chevron ; le détail est un second écran avec retour.
- Bloc rattaché : décalage de 5 px, filet vertical de 2 px, retrait de 14 px, légende en Martian Mono 12 px.
- Sur écran étroit, le libellé passe au-dessus de son contrôle, qui prend toute la largeur.

## Corrections apportées

**Corrections de cette version.** 1. **Langue des cartes** : en tête du groupe « Cartes et illustration » (l’ancien groupe Illustration), distincte de la langue de l’app qui reste dans Application. 2. **Planche de calibrage** : dans « Recto-verso et dos », juste sous le recto-verso, avec la date du dernier calibrage ; absente sur le web. 3. **Traits de coupe** : Recto ou Aucun. 4. **Traits aux cartes** (et non « Forme des traits ») : Aucun, Droits, Arrondis ; ce sont les petits traits aux coins de chaque carte. 5. **Un seul réglage** : la ligne « Repères aux angles » est supprimée. Placement, longueur, épaisseur et couleur sont le détail qui s’ouvre sous « Traits aux cartes » ; avec « Aucun », ce détail est grisé.

## Suppositions à vérifier

a) Le menu Papier et la paire Avant / Après sont redessinés d’après votre description, pas d’après l’app. b) Les valeurs du détail des traits aux cartes (Dehors, Dedans, Les deux ; Noir, Gris, Blanc ; 5 mm ; 0,25 mm) sont des exemples. c) Le détail est fermé à l’ouverture de l’écran, avec son résumé sur la ligne. d) « Cartes à deux côtés » vaut « Les deux » par défaut. e) La date du calibrage, le numéro de version et les tailles de cache sont fictifs. f) Regrouper la langue des cartes avec l’illustration est mon choix : les deux décident de l’image imprimée sur chaque carte.
