# proxyforge — Version web : accueil engageant et écrans adaptés au navigateur

Prompt à envoyer à Claude Design (2026-12-08). Maquette attendue :
`refs/web-accueil/`.

---

## Contexte — à respecter absolument

proxyforge existe en app **desktop** (macOS, Windows) et **mobile** (iOS,
Android). On a ajouté une **version web**, servie comme un site statique sur
GitHub Pages (`https://mateoth.github.io/proxyForge/`). C'est la même app
Flutter, compilée pour le navigateur :
- **fenêtre ≥ 720 px de large** : l'interface **desktop** telle quelle ;
- **fenêtre < 720 px** (téléphone) : les **écrans mobiles** tels quels.

Travaille dans le **même projet Claude Design** que `proxyforge.dc.html`,
« Aperçu des cartes », « Réglages v2 », « Agrandir une carte » et
`proxyforge-mobile.html`. Réutilise **exactement** les tokens (`--bg`, `--sf`,
`--sf2`, `--hl`, `--bd`, `--fg1…fg4`, `--pr`, `--prt`, `--prbg`, `--ok`,
`--wa`, `--er`), les typos (Inter pour l'interface, JetBrains Mono pour les
codes, noms de fichiers et nombres), les gabarits existants (boutons h 36/32
radius 8, tuiles de carte 63:88 radius 8, champs radius 8) et la marque
(logo violet `--pr`, « proxyforge » en minuscules). Pas de nouvelle typo.
Une couleur ou un dégradé **dérivés** de `--pr` sont permis pour la direction
« engageante » (fond d'accroche), à condition de rester lisibles en clair
**et** en sombre.

Ce que le web ne peut **pas** faire, et qui doit disparaître de ses écrans :
- **pas d'upscale** : le moteur n'existe pas dans un navigateur. Aujourd'hui
  la page desktop montre encore la rangée « Échelle ×2 / ×3 / ×4 · Modèle »,
  la puce « ×2 · PDF » au-dessus du résultat et la section Upscale des
  Réglages : rien de tout ça n'a de sens sur le web (l'avertissement « Moteur
  d'upscale indisponible » est déjà retiré) ;
- **pas de dossier de sortie** : tout se **télécharge** (bouton
  « Télécharger », le PDF peut aussi s'ouvrir dans un onglet). La ligne
  « Dossier de sortie » et le chemin `/out` n'ont pas de sens ;
- **rien n'est installé** : les réglages et « Mes designs » sont gardés par le
  navigateur, rien d'autre. Le cache des images ne dure que la visite.
- **réseau** : le site n'appelle **que Scryfall** et sa propre origine. Pas de
  police, d'image ou de script venant d'un CDN : toute image de la maquette
  doit être soit une image de carte Scryfall, soit dessinée (SVG, CSS).

## Le problème

L'accueil web est **vide et peu engageant**. Sur ordinateur, on arrive sur
l'écran de travail desktop : une zone « Déposez une decklist .txt ici »,
un champ de texte, une rangée de réglages d'upscale inutiles et un bouton
« Forger » grisé, sur un grand fond uni. Un joueur qui découvre le lien ne
comprend pas ce que fait l'outil, ce qu'il va obtenir, ni pourquoi s'y fier.
Sur téléphone, les écrans mobiles sont plus remplis, mais rien n'accueille
non plus un nouveau venu.

## Public et promesse

Des **joueurs de Magic** (amis, puis bouche-à-oreille) qui découvrent l'outil
par un lien. En une phrase : **« Collez votre decklist, récupérez un PDF prêt
à imprimer et à découper. »** Ce qui le distingue :
- les **vraies impressions** de Scryfall, en haute définition, dans la
  langue choisie (français compris) ;
- on **choisit l'impression** de chaque carte dans l'Aperçu (et on peut
  mettre ses propres designs) ;
- les **jetons** de la decklist sont détectés et ajoutés ;
- le PDF est calé pour l'impression : A4, fond perdu, repères de coupe,
  recto-verso possible (bord court), découpe massicot ou silhouette ;
- **rien à installer**, gratuit, rien n'est envoyé ailleurs que chez
  Scryfall.

Ton : français, direct, entre joueurs, sans jargon d'imprimeur ni marketing
creux. Pas de logo ni de charte de Wizards of the Coast.

## Règles (fixées, à ne pas rediscuter)

1. Le **champ de decklist reste au cœur** de l'accueil : on doit pouvoir
   coller sa liste **sans scroller**, sur ordinateur comme sur téléphone.
   L'accueil n'est pas une page vitrine séparée qui renverrait vers l'outil.
2. Une fois une decklist collée, on est **à un clic** de l'Aperçu ou de
   « Forger », comme aujourd'hui. Le flux qui suit (Aperçu, En cours, Terminé,
   Réglages) garde ses écrans actuels, seulement nettoyés de l'upscale et du
   dossier de sortie.
3. Seuils : **≥ 720 px** → mise en page « ordinateur », **< 720 px** → écrans
   mobiles. La maquette doit couvrir les deux.
4. Une **mention** courte et honnête, visible sans gêner : proxies pour un
   usage personnel (jouer entre amis, tester un deck), pas pour la revente ;
   images et données de Scryfall ; Magic: The Gathering est une marque de
   Wizards of the Coast, proxyforge n'y est pas affilié.
5. Clair **et** sombre.

## Ce qu'on attend de toi

**Deux directions**, maquettées chacune de bout en bout, puis une courte note
qui dit laquelle tu recommandes et pourquoi :

- **Direction A — engageante.** Un accueil vivant autour du champ : accroche,
  vitrine de cartes (illustrations Scryfall en fond, en éventail ou en
  mosaïque), aperçu du résultat (une planche imprimée avec ses repères de
  coupe), « comment ça marche » en trois étapes (coller → choisir les
  impressions → imprimer et découper), bouton « Essayer avec un exemple » qui
  remplit le champ avec une decklist type. Animations sobres permises (une
  carte qui se retourne, une planche qui apparaît), désactivables avec
  `prefers-reduced-motion`.
- **Direction B — outil sobre, mieux rempli.** Le style « outil » actuel,
  mais une page composée : titre et une ligne d'explication, champ de
  decklist large avec un exemple de format lisible et « Essayer avec un
  exemple », trois étapes discrètes, ce qu'on obtient (PDF A4, recto-verso,
  coupe) en encart, réglages essentiels visibles (papier, recto-verso), la
  mention en pied. Pas d'illustration décorative, mais une vraie hiérarchie.

## Écrans / états à maquetter (clair + sombre, pour A et pour B)

- **1. Accueil, ordinateur, première visite** (1280 × 800, et vérifier que
  ça tient à 720 × 800) : champ vide.
- **2. Accueil, téléphone, première visite** (390 × 844) : à partir des
  écrans mobiles existants (en-tête marque + engrenage, « DECKLIST » avec
  « Coller », rangées Sortie / Recto-verso / Jetons, « Visualiser les
  cartes », « Forger »), ce qu'il faut ajouter ou changer pour accueillir un
  nouveau venu. La note actuelle « l'upscale ×2 à ×4 se fait sur proxyforge
  Desktop » n'a pas sa place sur le web : propose mieux (ou rien).
- **3. Accueil avec une decklist collée** (ordinateur et téléphone) : l'état
  « prêt » : nombre de lignes et de cartes, « Aperçu des cartes » et
  « Forger » actifs. Ce qui était accroche peut se replier pour laisser la
  place.
- **4. Exemple chargé** : après « Essayer avec un exemple ».
- **5. Réglages, web** (panneau desktop et écran mobile) : sans section
  Upscale, sans « Dossier de sortie » ni chemin de cache ; on garde Papier,
  Fond perdu, Recto-verso / sens de retournement, Découpe, Traits aux cartes,
  Image du dos, Langue préférée, Planche de calibrage,
  « Vider le cache ».
- **6. En cours et Terminé, web, ordinateur** : sans étape Upscale, sans puce
  « ×2 » ; Terminé avec « Télécharger » / « Ouvrir le PDF » et, si utile, un
  rappel d'impression (imprimer à **100 %**, sans mise à l'échelle ; en
  recto-verso, retourner par le **bord court**).
- **7. Écran de chargement** (avant que l'app démarre : le site charge
  environ 10 Mo la première fois, quelques secondes). Il est en HTML/CSS
  pur, sans JavaScript ni image externe : logo, nom, une phrase, un
  indicateur. Même rendu dans A et B, ou propre à chacune.
- **8. Composants** : bouton « Essayer avec un exemple », bloc « comment ça
  marche », encart « ce que vous obtenez », pied avec la mention, en clair et
  sombre.

## Copy

Français, tutoiement ou vouvoiement : propose et tiens-toi à un seul
(le reste de l'app vouvoie). Propose : l'accroche et la ligne d'explication,
les trois étapes, le libellé de l'exemple, le texte de la mention, l'écran de
chargement, le rappel d'impression. Mots de l'utilisateur à garder :
« decklist », « impression » (= version d'une carte), « artwork »,
« exemplaire », « jetons », « Forger », « Aperçu des cartes », « Télécharger ».
« Dos » = dos de carte, « Verso » = 2ᵉ face.

## Données d'exemple (réelles, Scryfall)

Decklist d'exemple (format accepté : `quantité Nom (SET) numéro`) :

```
1 Kambal, Profiteering Mayor (OTJ) 211
1 Swords to Plowshares (WHO) 212
1 Invasion of Tolvada (MOM) 241
1 Skyclave Apparition (ZNR) 39
1 Sol Ring (C21) 263
1 Arcane Signet (C20) 237
11 Plains (OTJ) 272
8 Swamp (OTJ) 274
```

Illustrations pour la vitrine : prends-les dans ces cartes (Scryfall
`art_crop` ou `normal`), pas ailleurs.

## Hors périmètre (ne pas dessiner)

Compte utilisateur, partage de decklist par lien, paiement, statistiques,
version anglaise de l'interface, mode hors ligne, l'écran Aperçu lui-même
(il ne change pas), l'impression thermique de jetons (mobile natif seul).

## Livrables

Les deux directions, chacune avec 1 à 8 en clair et sombre, et une note qui
justifie la recommandation. Même projet que `proxyforge.dc.html` pour
partager les tokens ; Material 3 sous-jacent, composants standards. Indique
pour chaque écran ce qui est **nouveau** et ce qui est **retiré** par rapport
à l'existant.
