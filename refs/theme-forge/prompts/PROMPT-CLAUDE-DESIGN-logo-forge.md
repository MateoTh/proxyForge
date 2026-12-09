# proxyforge — logo et icônes d'application, charte Forge

## Contexte

La charte **Forge** est figée (planche `proxyforge — Forge, référence (passes 3 et 4)`) :

- encre `#0E0D0B`, papier `#E9E3D8` (papier de planche `#F2EDE4`), orange `#FF8C1A` ;
- Big Shoulders Display 800, Archivo 400 / 700, Martian Mono ;
- arrondis 0 / 4 / 999, langage de la planche d'impression : grille 3 × 3, repères de coupe,
  barre de contrôle couleur.

Le logo actuel date de l'ancienne charte : une carte blanche arrondie, une grille 3 × 3
violette sans la cellule centrale, posée sur une tuile violette `#7C5CF0`. Il n'est plus du
tout raccord.

Dans la planche Forge, la barre de titre utilise déjà une version provisoire : neuf carrés
pleins à l'encre, sans arrondi, celui du centre en orange (repère 64 × 64, carrés de
17 × 18 aux colonnes x = 4 / 23,5 / 43 et aux rangées y = 3 / 23 / 43). **Pars de cette marque.**
Elle dit déjà l'essentiel : une planche de 9 cartes, celle qui est en cours, allumée. Ton
travail est de la rendre aussi solide en 16 px qu'en 1024 px, puis de l'habiller pour chaque
plateforme.

## Ce que le logo doit dire

- proxyforge **imprime des planches de 9 cartes** : la grille 3 × 3 est le cœur du logo, ne
  la remplace pas par un symbole.
- **Une seule cellule allumée en orange**, comme la carte ou la cellule en cours dans l'app.
  C'est le seul orange du logo.
- Caractère d'imprimerie, pas de logiciel : angles vifs, aplats, rien de brillant.

## Interdits (et quoi faire à la place)

| Interdit | À la place |
|----------|------------|
| Enclume, marteau, flamme, étincelles : les clichés de « forge » | la grille de planche, qui est propre à l'app |
| Monogramme « P » ou « PF » | la grille seule ; le nom vient à côté, en texte |
| Dégradé, lueur, reflet, ombre portée dans le dessin, 3D, verre | aplats d'encre, de papier et d'orange uniquement |
| Coins arrondis sur les cellules ou la marque | angles vifs (rayon 0) ; seule la tuile macOS est arrondie, par le système de l'icône |
| Violet, bleu, cyan, ou toute couleur hors charte | encre, papier, orange |
| Texte dans l'icône d'app | la marque seule ; le nom n'apparaît que dans le logotype |
| Détails fins qui disparaissent en 16 px (filets de 1 px, repères de coupe minuscules) | s'il y a des repères de coupe, seulement à partir de 64 px, et dis à quelle taille ils disparaissent |

## Étape 1 : la marque

Propose **3 variantes au plus**, toutes construites à partir de la grille 3 × 3 de la planche :

- **A, la marque provisoire améliorée** : neuf carrés, le centre orange. Règle les proportions
  (rapport des cellules proche d'une carte 63 × 88 ou carrés ? gouttières ?) pour qu'elle
  tienne en 16 px.
- **B, la planche** : la même grille posée sur une feuille de papier, avec des repères de coupe
  aux coins dans les grandes tailles seulement.
- **C, une variante de ton choix**, qui reste une grille 3 × 3 avec une seule cellule orange.

Pour chacune, montre-la en 16, 32, 64 et 256 px, sur encre et sur papier. Puis **critique-les**
(lisibilité en 16 px, reconnaissance dans un Dock ou une barre des tâches, cohérence avec la
planche Forge) et **recommande-en une**. Ne développe l'étape 2 que pour la variante
recommandée.

## Étape 2 : les déclinaisons de la marque retenue

1. **Marque seule**, en trois versions :
   - encre sur papier, avec le centre orange ;
   - papier sur encre, avec le centre orange ;
   - **monochrome** : une seule couleur, cellule centrale évidée ou pleine, à toi de dire
     laquelle se lit le mieux. Elle sert pour l'icône thématique d'Android 13 et pour les
     usages en noir et blanc.
2. **Logotype** : la marque plus « proxyforge » en Archivo 700, en minuscules, comme dans la
   barre de titre actuelle. Donne l'espacement et l'alignement. Tu peux proposer une version
   en Big Shoulders Display si tu la trouves plus forte, mais en option à côté, pas à la place.
3. **Icônes d'application**, une planche par plateforme, chacune en clair et en sombre si le
   système le demande :

| Cible | Contraintes |
|-------|-------------|
| macOS | Tuile arrondie dessinée par nous (le système n'arrondit pas). Aujourd'hui : rayon de 22,5 % du côté, marque à 70 %. Montre-la en 1024, 128, 32 et 16 px, et à côté d'icônes de Dock claires et sombres. |
| Windows (`.ico` 16, 24, 32, 48, 256) | Non masquée par le système : la forme de la tuile est à toi (carré plein, carré à bord vif, marque seule sur fond transparent). Montre-la dans une barre des tâches claire et sombre. **C'est la première vraie icône Windows** : la version publiée porte encore l'icône Flutter par défaut. |
| iOS | Carré plein, **sans transparence** ; iOS applique lui-même son masque. Marque environ à 70 %. |
| Android adaptatif | Deux couches séparées : un fond (aplat) et un premier plan (la marque sur transparent), qui doit tenir dans la zone sûre (66 dp visibles sur 108). Plus la couche monochrome. Montre le rendu sous un masque rond, un masque squircle et un masque carré. |
| Web | Favicon 32 et 16 px, icônes PWA 192 et 512, versions *maskable* (zone sûre de 80 %), et la marque de l'écran de chargement (SVG, 56 px). |

Pour la **couleur de la tuile** (macOS, iOS, Android, PWA), compare trois fonds : encre,
papier et orange. Rappelle-toi que dans la charte, l'orange est réservé à ce qui est en cours.
Dis lequel tu retiens et pourquoi : lisibilité dans un Dock clair comme sombre, et
différenciation face aux autres apps.

## Contraintes de fabrication

Les icônes sont **générées par un script** (`tool/gen_icon.swift`, CoreGraphics, sans
dépendance), pas exportées à la main. Il faut donc :

- un dessin fait **uniquement de rectangles** (et du rectangle arrondi de la tuile macOS) :
  pas de courbe libre, pas de texte, pas d'image ;
- **la géométrie exacte**, dans un repère 64 × 64 pour la marque et en pourcentage du côté
  pour chaque tuile : position et taille de chaque rectangle, rayon de la tuile, échelle de la
  marque dans la tuile, couleurs en hex ;
- un **SVG de référence** de la marque (repère 64 × 64) et de chaque tuile ;
- si une petite taille (16, 24 ou 32 px) a besoin d'un dessin simplifié (gouttières
  élargies, repères supprimés), donne la géométrie de cette version, avec la taille seuil.

## Livrables

- Étape 1 : les 3 variantes aux 4 tailles, sur encre et sur papier, la critique et la
  recommandation.
- Étape 2 (variante retenue) : marque en trois versions, logotype, planches d'icônes macOS,
  Windows, iOS, Android et web, avec leurs mises en situation (Dock, barre des tâches,
  masques Android, onglet de navigateur).
- Un **bloc « Géométrie logo »** en fin de page, au même format que le bloc « Tokens Forge — v3 » :
  repère, rectangles, couleurs, échelles et rayon par cible, et les versions des petites tailles.
- Une **autocritique** : la marque se lit-elle en 16 px ? Le seul orange est-il la cellule
  centrale ? Y a-t-il un dégradé, une ombre ou un arrondi interdit ? Le tout est-il
  reproductible avec des rectangles seulement ?
