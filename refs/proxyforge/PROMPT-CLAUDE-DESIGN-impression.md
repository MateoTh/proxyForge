# proxyforge — Réglages d'impression et écran Terminé à deux fichiers (FT-012)

## Contexte — à respecter absolument

C'est une **extension** de l'application desktop proxyforge, dont le design
system existe déjà (projet « Maquette ProxyForge design system », fichier
`proxyforge.dc.html`, puis « Aperçu des cartes »). Réutilise **exactement**
ses tokens (`--bg`, `--sf`, `--sf2`, `--hl`, `--bd`, `--fg1…fg4`, `--pr`,
`--prt`, `--prbg`, `--ok`, `--wa`, `--er`), ses gabarits (boutons h 36/32
radius 8, cartes radius 12 bordure `--hl`, mono pour codes et nombres, corps
14 / libellés 13, lignes de réglage « libellé à gauche, contrôle à droite »)
et sa structure (padding 24/28, pied collé en bas avec trait `--hl`). Pas de
nouvelle couleur, pas de nouvelle typo. Fenêtre de référence **960 × 680**,
minimum 800 × 600, thèmes clair **et** sombre.

## Ce qui change dans le produit

Forger produit désormais **deux fichiers** : le ZIP d'images pour Proxxied
(comme avant) et un **PDF imprimable** mis en page par l'app (cartes 63 × 88
mm sur des feuilles A4 / A3 / Letter / Tabloid, recto-verso, traits de coupe).
L'utilisateur choisit ce qu'il veut produire et comment le PDF est mis en
page. Rien d'autre ne bouge : Repos, En cours, Aperçu, Échec restent tels
quels.

## Écrans / états à maquetter (un artboard par état, clair + sombre)

### A. Réglages — étendus
Le panneau **Réglages** existant a aujourd'hui cinq sections, dans l'ordre :
« Format de la face arrière » (suffixe du verso), « Fond perdu (bleed) » (une
simple note : « Les images Scryfall sont sans bleed ; utiliser le réglage de
bleed côté Proxxied »), « Cache », « Upscayl », « Dossier de sortie ». La note
« Fond perdu (bleed) » devient fausse : **remplace-la** par les deux sections
ci-dessous, à la même place, dans le même langage de lignes de réglage :

1. **Sortie** — un contrôle segmenté à trois positions : `ZIP Proxxied` ·
   `PDF imprimable` · `Les deux` (défaut **Les deux**). Une ligne d'aide 13
   `--fg3` sous le contrôle : « Le ZIP s'importe dans Proxxied ; le PDF
   s'imprime à 100 % sans autre outil. »

2. **Impression** (grisée si Sortie = ZIP Proxxied) :
   - **Papier** : menu `A4` · `A3` · `Letter` · `Tabloid` (défaut **A3**).
   - **Fond perdu** : segmenté `0` · `1` · `2` · `3 mm` (défaut **1 mm**).
   - Sous ces deux lignes, une **indication calculée** en mono 13 `--fg3`,
     mise à jour en direct : `6 × 3 → 18 cartes par feuille · paysage` (A3
     1 mm) ; autres exemples : `3 × 3 → 9 cartes par feuille · portrait` (A4
     1 mm), `4 × 2 → 8 cartes par feuille · paysage` (A4 3 mm).
   - **Recto-verso** : segmenté `Désactivé` · `Bord long` · `Bord court`
     (défaut **Bord long**). Aide 13 `--fg3` : « Désactivé : le verso occupe
     l'emplacement suivant. Bord long / court : le pli de votre imprimante
     en recto-verso. »
   - **Traits de coupe** : segmenté `Au verso` · `Deux faces` · `Aucun`
     (défaut **Au verso**). Aide : « Au verso : recto propre, on découpe
     côté dos. »
   - **Image de dos** : ligne avec à droite un bouton secondaire h 32
     « Choisir… » et, quand une image est choisie, une **vignette 28 × 39**
     (ratio 63:88, radius 4) + le nom du fichier en mono 12 `--fg3` + un `x`
     pour retirer. Sans image : texte 13 `--fg3` « Aucune — les emplacements
     sans verso restent vides ». Cette ligne est grisée si Recto-verso =
     Désactivé.

Deux artboards : **A1** défauts (Les deux, A3, 1 mm, Bord long, Au verso,
aucune image) ; **A2** variante (PDF imprimable seul, A4, 3 mm →
`4 × 2 → 8 cartes par feuille · paysage`, Désactivé → Image de dos grisée).

### B. En cours — étape 5 renommée
La liste d'étapes existante (Parsing, Résolution Scryfall, Téléchargement,
Upscale, puis la 5ᵉ) : la 5ᵉ étape s'intitule désormais **« Fichiers de
sortie »**. Son détail mono à droite passe par trois états à montrer :
`ZIP · 71 fichiers` (terminé, coche), puis `PDF · 12 / 60 images` avec barre
de progression, puis terminé. Un seul artboard : l'étape en cours de PDF,
ZIP déjà fait.

### C. Terminé — deux fichiers
La bannière de succès actuelle (une ligne `deck-test.zip — 71 fichiers,
412 Mo` + chemin + « Révéler dans le Finder » + « Nouvelle decklist ») devient
une bannière à **deux lignes de fichier**, même gabarit vert `--ok` :
- `deck-test.zip` — `71 fichiers, 412 Mo` — icône `package`
- `deck-test.pdf` — `4 feuilles · A3 · recto-verso, 9,5 Mo` — icône `printer`
Chaque ligne a son propre bouton « Révéler » (secondaire h 32) ; le bouton
primaire de la bannière devient **« Ouvrir le PDF »** (icône `printer`), avec
« Nouvelle decklist » en secondaire comme aujourd'hui. Sous la bannière, le
panneau d'avertissements inchangé.

Variantes : **C1** les deux fichiers ; **C2** ZIP seul (une ligne, primaire
« Révéler dans le Finder » comme aujourd'hui) ; **C3** PDF seul (une ligne,
primaire « Ouvrir le PDF »).

### D. Composants
Le contrôle segmenté (3 et 4 positions, normal / sélectionné / grisé),
l'indication calculée, la ligne « Image de dos » (vide / avec vignette /
grisée), la ligne de fichier de la bannière (ZIP / PDF).

## Données d'exemple

Decklist `deck-test.txt`, 68 lignes, 71 cartes, comme les maquettes
précédentes. PDF : `deck-test.pdf`, 4 feuilles A3 recto-verso, 9,5 Mo. Image
de dos choisie : `dos-magic.jpg`.

## Hors périmètre (ne pas dessiner)

Aperçu de la première feuille, format de papier personnalisé, marges
réglables, repères Silhouette / Cricut, choix de la résolution ou de la
qualité JPEG, orientation forcée (calculée automatiquement en V1).

## Livrables

A1, A2, B, C1, C2, C3 en clair et sombre (12), plus D (composants) : **13
artboards**, dans le même projet que `proxyforge.dc.html` pour partager les
tokens. Material 3 sous-jacent, composants standards.
