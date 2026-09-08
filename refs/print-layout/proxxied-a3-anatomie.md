# Anatomie d'un PDF Proxxied (référence de chantier FT-010/011)

Source : `~/Downloads/A3 Thiebault Matéo (1).pdf` (632 Mo, **non versionné**),
généré par Proxxied (`pdf-lib`) le 2026-09-08 à partir du deck de
l'utilisateur. Mesures faites avec `pypdf` sur les flux de contenu et rendu de
deux pages avec PDFKit (fichiers `proxxied-a3-page-0{1,2}-*.png`, réduits).

## Page

| Élément | Mesure | En mm |
|---|---|---|
| MediaBox | 841.89 × 1190.55 pt, 14 pages, pas de `/Rotate` | A3 portrait 297 × 420 |
| Grille | 4 colonnes × 4 lignes, 16 emplacements | |
| Tuile image | 184.26 × 255.12 pt, **contiguës** (pas d'écart) | **65 × 90** |
| Origines x | 52.44, 236.70, 420.96, 605.22 pt | marge gauche/droite 18.5 |
| Origines y (bas) | 85.02, 340.14, 595.26, 850.38 pt | marge haut/bas 30 |
| Bloc | centré sur la page | 260 × 360 |

Donc : carte **63 × 88** (taille officielle Magic) + **1 mm de fond perdu**
de chaque côté, **cuit dans l'image** (Proxxied étend la bordure dans le
bitmap : image 3071 × 4252 px = 65 × 90 mm à 1200 dpi).

## Images

| Élément | Mesure |
|---|---|
| Format | `/DCTDecode` (JPEG), `/DeviceRGB`, 8 bits, pas de `/SMask` |
| Dimensions | 3071 × 4252 px partout, dos inclus (**1200 dpi**) |
| Poids | 5.5 à 8.7 Mo par carte, 18.8 Mo pour le dos officiel |
| Réutilisation | 91 images uniques pour 224 emplacements : un objet PDF par image, référencé plusieurs fois (le fichier fait 632 Mo, pas 2.7 Go) |

## Recto / verso

| Élément | Observation |
|---|---|
| Ordre | pages **entrelacées** : recto, verso, recto, verso… (7 paires) |
| Miroir | le verso est le miroir du recto **en colonnes** (colonne 1 → colonne 2 sur 0..3, lignes inchangées) = pliage **bord long** |
| Dos | dos officiel Magic sur chaque emplacement dont la carte n'a pas de verso ; verso des DFC à la position miroir |
| Pages verso vides de DFC | émises quand même (pages 4, 6, 8, 12 : 16 × le dos officiel) — l'appariement duplex l'exige |
| Libellé | `(Back)` en Helvetica 12 pt, noir, centré en bas (y = 42.51 pt ≈ 15 mm), verso seulement |

## Traits de coupe

| Élément | Observation |
|---|---|
| Où | **verso seulement** ; le recto n'a aucun trait |
| Position | aux **bords de la carte**, pas de la tuile : x = 55.14 puis 234.00 (63.1 mm plus loin), puis 239.40 (1.9 mm plus loin), … deux traits à ~2 mm d'écart entre deux cartes |
| Étendue | du bord du bloc de cartes vers l'extérieur de la page, jusqu'au-delà de la MediaBox (segments clippés) — jamais à travers les cartes |
| Style | `0 0 0 RG`, `0.24 w`, trait plein |

## Ce que proxyforge reprend / change (décisions du 2026-09-08)

- Reprend : carte 63 × 88, tuile = carte + 2 × fond perdu, tuiles contiguës,
  bloc centré, pages entrelacées, verso miroir, dos par défaut sur les
  emplacements sans verso, pages verso toujours émises, traits aux bords de
  carte dans les marges, libellé de verso, image partagée entre exemplaires.
- Change : fond perdu **réglable 0–3 mm** (Proxxied : 1 mm fixe), rendu par un
  rectangle de la couleur de bordure sous l'image (pas cuit dans le bitmap) ;
  papier **A4 / A3 / Letter / Tabloid** et grille **calculée** ; pliage **bord
  long ou court** ; traits **réglables** (verso / les deux faces / aucun) ;
  dos = **image choisie par l'utilisateur, sinon vide** (rien de protégé
  embarqué) ; résolution = celle de l'image disponible (300 dpi brut, 600 ou
  1200 après Upscayl), JPEG q92 → bien sous 632 Mo à qualité égale.
