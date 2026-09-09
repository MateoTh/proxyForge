# proxyforge — Réglages v2 : un panneau lisible (+ dos de carte intégrés)

## Contexte — à respecter absolument

C'est une **refonte du panneau Réglages** de l'application desktop
proxyforge, dans le **même projet Claude Design** que `proxyforge.dc.html`,
« Aperçu des cartes », « Réglages d'impression » et « Jetons recto-verso ».
Réutilise **exactement** les tokens (`--bg`, `--sf`, `--sf2`, `--hl`, `--bd`,
`--fg1…fg4`, `--pr`, `--prt`, `--prbg`, `--ok`, `--wa`, `--er`), les gabarits
(boutons h 36/32 radius 8, contrôle segmenté h 32 avec coche, menu déroulant,
lignes « libellé à gauche, contrôle à droite », aide 13 `--fg3`, mono pour
codes, chemins et nombres) et le principe d'un **panneau latéral droit** qui
se superpose à l'écran avec un voile. Pas de nouvelle couleur, pas de nouvelle
typo. Fenêtre **960 × 680**, thèmes clair **et** sombre.

## Le problème

Le panneau actuel (largeur 400, une seule colonne qui défile) empile **six
sections** dans un ordre historique, sans hiérarchie : Sortie, Impression
(six lignes), Format de la face arrière, Cache, Upscayl, Dossier de sortie.
Les aides de 13 px sous presque chaque ligne allongent tout, les réglages
« que je change à chaque deck » (papier, recto-verso, dos) se mêlent aux
réglages « une fois pour toutes » (dossier, Upscayl, cache, suffixe), et le
résultat est **brouillon**. Objectif : le même contenu, **lisible en un coup
d'œil**, sans rien retirer.

## Contenu à organiser (tout doit rester)

Réglages **du deck** (changent souvent) :

- **Sortie** : `ZIP Proxxied` · `PDF imprimable` · `Les deux` (défaut Les
  deux). Aide : « Le ZIP s'importe dans Proxxied ; le PDF s'imprime à 100 %
  sans autre outil. »
- **Papier** : menu `A4` · `A3` · `Letter` · `Tabloid` (défaut A3).
- **Fond perdu** : `0` · `1` · `2` · `3 mm` (défaut 1 mm).
- **Indication calculée**, mono : `2 × (3 × 3) → 18 cartes par feuille ·
  paysage` (A3 = deux A4 côte à côte).
- **Recto-verso** : `Désactivé` · `Bord long` · `court` (défaut Bord long).
  Aide : « Désactivé : le verso occupe l'emplacement suivant. Bord long /
  court : le pli de votre imprimante en recto-verso. »
- **Traits de coupe** : `Recto` · `Verso` · `Les deux` · `Aucun` (défaut
  Recto). Aide : « Recto : on découpe côté image. Verso : recto propre, on
  découpe côté dos. »
- **Dos de carte** — **NOUVEAU** : trois dos **intégrés** à choisir d'un clic,
  présentés en **vignettes 63:88** (environ 44 × 61, radius 6, anneau `--pr`
  2 px sur celle choisie, nom 12 sous chacune) : `Classique` (dos brun aux
  cinq pierres de mana), `Classique uni` (même dos sans les pierres), `Proxy`
  (dos « PROXY — Playtest Copy — NOT FOR SALE ») ; puis une quatrième case
  `Personnalisée…` (cadre pointillé `--bd`, icône image ; une fois choisie :
  vignette du fichier + nom en mono 12 + `x`) ; et l'option **`Aucune`** (les
  emplacements sans verso restent vides — c'est le **défaut**). Cette ligne
  est grisée quand Recto-verso = Désactivé, avec l'aide « Sans recto-verso,
  aucun verso n'est imprimé. »

Réglages **de l'installation** (rarement touchés) :

- **Dossier de sortie** : chemin mono (`~/Documents/proxyforge`) + `Modifier…`.
- **Upscayl** : état `Détecté automatiquement` + chemin mono
  (`/Applications/Upscayl.app`) + `Choisir manuellement…`. Cas d'erreur : « Upscayl
  introuvable » en `--er`.
- **Cache** : chemin mono (`~/Library/Caches/proxyforge`), `1,3 Go · 412
  images`, bouton `Vider le cache` (secondaire, icône corbeille).
- **Format de la face arrière** (nom des fichiers du ZIP) : champ `Suffixe`
  (défaut ` (back)`), aperçu mono `Kambal, Profiteering Mayor [2] (back).png`,
  note « Convention attendue par Proxxied non confirmée ».

Hors du panneau, inchangé : sur l'écran principal, la rangée `Échelle ×2 · ×3
· ×4`, `Modèle` (menu) et le bouton `Réglages…`.

## Pistes (à toi de trancher, une seule proposition finale)

- **Deux onglets** en tête du panneau, `Deck` et `Installation` (segmenté
  pleine largeur), chacun tenant sans défiler à 680 px ; ou
- **Deux groupes** clairement titrés avec un séparateur fort, le groupe
  « Installation » replié par défaut (chevron) ; ou
- un panneau **plus large** (480) à deux colonnes pour le groupe Deck.

Dans tous les cas : titres de section 11/600 majuscules espacées `--fg4`
comme la planche D des Jetons, **aides regroupées** (une aide par section, pas
par ligne, sauf quand elle dépend de la valeur), l'indication calculée
directement sous Papier / Fond perdu, la ligne Dos de carte assez haute pour
ses vignettes.

## Écrans / états à maquetter (clair + sombre)

- **A1** Réglages, groupe Deck, valeurs par défaut (Les deux, A3, 1 mm, Bord
  long, Recto, Dos = Aucune).
- **A2** Réglages, groupe Deck, variante : PDF seul, A4, 3 mm (`4 × 2 → 8
  cartes par feuille · paysage`), Recto-verso Désactivé → Dos de carte grisé.
- **A3** Réglages, groupe Deck, Dos = `Proxy` choisi ; et une seconde
  vignette montrant `Personnalisée…` choisie avec `dos-magic.jpg`.
- **B** Réglages, groupe Installation (Dossier, Upscayl, Cache, Suffixe).
- **C** Sortie = `ZIP Proxxied` : toute la partie impression grisée.
- **D** Composants : la ligne Dos de carte (Aucune / Classique choisi /
  Personnalisée avec fichier / grisée), l'onglet ou l'en-tête de groupe, la
  ligne chemin + bouton.

## Données d'exemple

Celles des maquettes précédentes : `deck-test.txt`, cache `1,3 Go · 412
images`, Upscayl `/Applications/Upscayl.app`, dossier `~/Documents/proxyforge`,
image perso `dos-magic.jpg`.

## Hors périmètre (ne pas dessiner)

Écrans Repos / En cours / Aperçu / Terminé, réglages nouveaux (marges,
orientation, qualité JPEG), persistance des réglages.

## Livrables

A1, A2, A3, B, C en clair et sombre (10), plus D : **11 artboards**, dans le
même projet que `proxyforge.dc.html`.
