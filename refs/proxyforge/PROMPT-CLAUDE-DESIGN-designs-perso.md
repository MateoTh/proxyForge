# proxyforge — Mes designs : image perso d'une carte + cartes inventées

Prompt à envoyer à Claude Design (2026-11-03). Maquette attendue : `refs/designs-perso/`.

---

## Contexte — à respecter absolument

On **fait évoluer** l'application desktop proxyforge et sa version mobile,
dans le **même projet Claude Design** que `proxyforge.dc.html`, « Aperçu des
cartes », « Répartition des exemplaires », « Réglages v2 », « Rendu » et
`proxyforge-mobile.html`. Réutilise **exactement** les tokens (`--bg`, `--sf`,
`--sf2`, `--hl`, `--bd`, `--fg1…fg4`, `--pr`, `--prt`, `--prbg`, `--ok`,
`--wa`, `--er`) et les gabarits existants : boutons h 36/32 radius 8, tuiles
de carte 63:88 radius 8, badge quantité `×4` (mono 12, haut-droite), badge
double face 22 × 22 haut-gauche, point `--pr` « modifiée », mono pour les
codes et les nombres, corps 14 / libellés 13. Pas de nouvelle couleur, pas de
nouvelle typo. Fenêtre **960 × 680**, minimum 800 × 600, thèmes clair **et**
sombre.

Rappel des écrans concernés :

- **Accueil** : on colle une decklist, l'app résout les cartes sur Scryfall.
  Une ligne introuvable est aujourd'hui une erreur.
- **Aperçu** : grille, une tuile par ligne de decklist ; clic → **panneau
  ancré en bas** (h 316) avec la **bande horizontale** des impressions
  Scryfall (vignette ~ 136 × 190, code mono + année, artiste, badge
  « Sélectionnée ») ; compteur « Appliquer à [n] sur N » (répartition
  FT-065). Pied : « n cartes modifiées », « Retour », « Forger ».
- **Mobile** : grille 2 colonnes, tuile radius 10, tap → **feuille** des
  impressions.
- Le **dos de carte personnalisé** existe déjà (Réglages, « Personnalisée… ») :
  ne pas le redessiner.

Le pipeline derrière : chaque face est une image 63:88, upscalée (desktop
seulement), corrigée en couleur, posée sur la planche PDF ou mise dans le
ZIP pour Proxxied.

## Le problème

L'utilisateur veut imprimer **ses propres designs** :

- **A. Image perso d'une carte existante** : une altération, un art
  alternatif, un fan-art de *Lightning Bolt*… à la place des impressions
  Scryfall.
- **B. Carte inventée** : une carte qui n'existe pas sur Scryfall
  (homebrew, playtest, carte de cube), avec seulement son image (et
  éventuellement un verso).

## Règles métier (fixées, à ne pas rediscuter)

1. **Une image perso est une « impression » comme une autre** : pour A, elle
   se choisit dans le même panneau que les impressions Scryfall, s'applique
   à n exemplaires (répartition comprise : 2 en perso + 2 en Scryfall), et
   passe par le même pipeline (upscale, couleur, PDF / ZIP).
2. **Bibliothèque « Mes designs »** : toute image importée est **copiée**
   dans l'app et réutilisable ensuite (autre deck, autre session) ; on peut
   la renommer et la supprimer. Pour A, la bibliothèque propose les images
   déjà importées pour **cette carte**.
3. **Format** : on accepte PNG / JPEG. Une image qui n'est pas au format
   63:88 passe par un **cadrage** simple (déplacer / zoomer dans un cadre
   63:88, avec la zone de coupe visible). Une image trop petite est
   **signalée** (résolution conseillée), jamais refusée.
4. **Double face** : pour une carte double face (A) ou une carte inventée
   avec verso (B), recto et verso s'importent séparément ; sans verso, la
   carte inventée reçoit le **dos** des réglages comme les autres.
5. **Carte inventée (B)** : elle a un **nom** (obligatoire), une quantité,
   une image recto, un verso facultatif. Elle n'a ni extension ni numéro.
   Elle apparaît dans la grille de l'Aperçu comme les autres cartes, à sa
   place dans la decklist.
6. **Decklist** : une carte inventée s'écrit
   `2 Dragon de Mateo [perso]` (le nom renvoie à la bibliothèque) ; une
   image perso pour une carte existante garde la ligne Scryfall et ajoute
   le même suffixe : `1 Lightning Bolt (2X2) 117 [perso: Bolt alter]`.
   Recoller la decklist restaure le choix si l'image est encore dans la
   bibliothèque ; sinon, la carte est signalée et redemande une image.
7. **Ligne introuvable** à l'accueil : au lieu d'une simple erreur, l'app
   propose d'en faire une carte inventée (« Utiliser mon image »).
8. Jetons : hors périmètre de ce chantier.

## Ce qu'on attend de toi

L'interaction n'est pas tranchée. **Propose deux approches**, maquette chacune
de bout en bout, puis **dis laquelle tu recommandes et pourquoi**. Pistes
possibles, non exhaustives :

- **Tout depuis l'Aperçu** : une tuile « + Importer » en tête de la bande des
  impressions (A) ; une tuile « + Carte perso » en fin de grille (B) ; la
  bibliothèque n'est qu'une liste dans le panneau.
- **Un écran / panneau « Mes designs »** dédié (depuis l'en-tête ou les
  réglages) pour gérer la bibliothèque, et des raccourcis dans l'Aperçu
  pour s'en servir.

Quelle que soit l'approche, il faut :

- voir **dans la grille** qu'une tuile utilise un design perso (étiquette
  `--prbg`/`--prt` « Perso », à la place du code d'extension pour B) ;
- **revenir aux impressions Scryfall** en un clic pour A ;
- importer **par glisser-déposer** sur desktop (sur la tuile ou le panneau)
  en plus du bouton ;
- cadrer sans quitter le flux (dialogue ou feuille, pas un nouvel écran
  plein).

## Écrans / états à maquetter (clair + sombre)

- **A1. Importer une image perso** pour une carte existante : du panneau
  d'impressions au cadrage, puis l'image sélectionnée dans la bande.
- **A2. Cadrage** : image paysage à recadrer en 63:88 ; image trop petite
  (avertissement) ; carte double face (recto / verso).
- **A3. Répartition mixte** : `×4` → `×2` perso + `×2` Scryfall.
- **B1. Ajouter une carte inventée** depuis l'Aperçu : nom, quantité, recto,
  verso facultatif.
- **B2. Ligne introuvable** à l'accueil → « Utiliser mon image ».
- **B3. Grille** avec cartes inventées et images perso parmi les cartes
  Scryfall.
- **C. Bibliothèque « Mes designs »** : liste vide, liste remplie (images
  rangées par carte, cartes inventées à part), renommer, supprimer (avec
  confirmation si l'image sert dans le deck ouvert).
- **D. Image manquante** : decklist recollée avec `[perso: …]` dont l'image a
  été supprimée.
- **E. Mobile** (feuille des impressions, sélecteur de photos / fichiers,
  cadrage au doigt) : au moins A1, A2 et B1.
- **F. Composants** : tuile « Importer », étiquette « Perso », zone de dépôt
  (repos, survol avec fichier), cadre de cadrage, ligne de bibliothèque, en
  clair et sombre.

## Copy

Français, sobre, style outil. Propose les libellés (import, cadrage,
bibliothèque, carte inventée, image manquante, infobulles). « Design »,
« image », « impression », « artwork », « exemplaire » sont les mots de
l'utilisateur ; « Dos » = dos de carte, « Verso » = 2ᵉ face.

## Données d'exemple

Decklist : `deck-test.txt` (82 lignes). Image perso : `bolt-alter.png`
(1200 × 900, paysage, à cadrer) pour `Lightning Bolt (2X2) 117` ;
`skyclave-fanart.jpg` (500 × 700, trop petite) pour
`Skyclave Apparition (ZNR) 39`. Carte inventée : `Dragon de Mateo`, ×2,
recto `dragon.png` (2480 × 3464), sans verso. Ligne introuvable :
`1 Sorcière des marais du cube`.

## Hors périmètre (ne pas dessiner)

Éditeur de carte (texte, coût, cadre générés par l'app), jetons perso,
dos personnalisé (existe déjà), partage de la bibliothèque, synchronisation
desktop ↔ mobile, tri / filtre de la grille.

## Livrables

Les deux approches, chacune avec A1 à D en clair et sombre, plus E (mobile)
et F (composants) pour **l'approche recommandée**, et une courte note qui
justifie la recommandation. Même projet que `proxyforge.dc.html` pour
partager les tokens ; Material 3 sous-jacent, composants standards.
