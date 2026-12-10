---
id: FT-111
title: "Accueil sur grand écran : planche, traits et composition qui suivent la fenêtre"
status: done
priority: medium
assigned_to: "Matéo"
assigned_agent: "Claude"
depends_on: [FT-105, FT-107, FT-110]
evolves: "FT-105, FT-106, FT-107"
created: 2026-12-10
updated: 2026-12-10
started: 2026-12-10
completed: 2026-12-10
sdd_pipeline: proxyforge-sdd
---

# FT-111 — Accueil sur grand écran

## Contexte

L'accueil large (web large et app desktop depuis FT-107) suit la maquette
de 1280 de large :
- colonne gauche de 600 avec une marge de 48 ;
- planche à x = 692, plafonnée à l'échelle de la maquette
  (`WebSheet.maxScale`, 380 px pour un A4) ;
- six traits diagonaux à des positions fixes, dans une zone qui commence à
  x = 660, longs de 1500.

Sur l'écran du Mac et plus encore sur le grand écran de son PC, Matéo voit :
- beaucoup de vide à droite ;
- la planche et les traits qui s'arrêtent tôt ;
- un titre et un formulaire collés à gauche.

## Décisions de Matéo (2026-12-10)

1. **La planche prend toute la hauteur disponible.** Plus de plafond
   d'échelle : elle est limitée par la hauteur de la fenêtre (marges de 28
   et slug compris) et par la largeur libre à droite.
2. **Les traits suivent la zone.** Mêmes six barres, positions et
   épaisseurs proportionnelles à la largeur de la zone de droite, assez
   longues pour couvrir toute la hauteur.
3. **La composition tient dans 1600 de large au plus**, centrée :
   - jusqu'à 1600 de large, rien ne bouge ;
   - au-delà, la marge gauche grandit (+160 sur un écran de 1920) ;
   - les traits vont toujours jusqu'au bord droit de la fenêtre.
4. **La barre suit la composition** :
   - le logo est aligné sur le titre ;
   - « Version Windows » et « Réglages » s'alignent sur le bord droit de
     la composition.

## Hiérarchie des sources

1. Les décisions ci-dessus.
2. Les plans W1 à W6 et le code livré (FT-105 à FT-110), pour tout ce qui
   n'est pas cité ici (règle 2).

## Périmètre

- **Dedans** :
  - `WebHomeView` : décalage `o`, planche sans plafond ;
  - `WebStrokes` : mise à l'échelle et longueur ;
  - `ForgePage` : zone des traits, marges de la barre ;
  - `WebAppBar` : marge droite propre.
- **Dehors** :
  - le web étroit et l'app mobile ;
  - la colonne de 1000 d'En cours et de Terminé, qui reste centrée ;
  - l'Aperçu ;
  - les Réglages.

## Contrat

Notations :
- `w` et `h` : taille de la page sous la barre de 64 (la page fait donc
  `h + 64`) ;
- `W = min(w, 1600)` ;
- `o = (w − W) / 2`.

### Composition

- **Colonne gauche** (titre, accroche, carte, ligne d'étapes, mention) :
  - marge gauche `o + padX`, avec `padX = WebAppBar.padFor(w)`
    (48 au-delà de 900, sinon 28) ;
  - largeur `min(W − 2 · padX, 600)`, comme aujourd'hui.
- **Planche** :
  - bord gauche `o + 692` ;
  - largeur disponible `W − 720` ;
  - hauteur disponible `h + 64 − 64 − 2 · 28 − slug` (inchangée) ;
  - échelle `k = min(largeur / page, hauteur / page)`, **sans
    `maxScale`** ;
  - toujours centrée verticalement dans la page, jamais à moins de 80 du
    haut ;
  - cachée sous 240 de large disponible, comme aujourd'hui.

### Traits (accueil, En cours, Terminé)

- **Zone** : de `x = o + 660` au bord droit de la fenêtre, sur toute la
  hauteur.
- **Facteur** : `s = max(1, largeur de la zone / 620)`. 620 est la zone de
  la maquette à 1280.
- **Chaque barre** `(x, épaisseur)` de `WebStrokes.wide` devient
  `(x · s, épaisseur · s)`.
- **Longueur** : de quoi couvrir la zone à 24°, au moins 1500 :
  `max(1500, (hauteur + 300) / cos 24° + 300)`.
- Le jeu `phone` (web étroit) ne change pas.

### Barre

- **Gauche** :
  - le logo est à `o + padX` ;
  - sur l'app macOS, à `max(80, o + padX)`, pour laisser la place aux
    pastilles de la fenêtre.
- **Droite** : marge `o + padX` pour « Version Windows » et « Réglages ».
- Même barre sur l'accueil, En cours et Terminé.

### Chiffres attendus (planche, A4 portrait, massicot)

| Fenêtre | `o` | Planche avant | Planche après | `s` |
|---|---|---|---|---|
| 960 × 680 | 0 | 240 | 240 | 1 |
| 1280 × 800 | 0 | 380 | 462 | 1 |
| 1440 × 900 | 0 | 380 | 532 | 1,26 |
| 1920 × 1080 | 160 | 380 | 660 | 1,77 |
| 2560 × 1440 | 480 | 380 | 880 | 2,29 |

## Invariants

- En dessous de 1600 de large, le titre, la carte, la barre et le début
  de la zone des traits ne bougent pas.
- Le web étroit, le mobile, l'Aperçu et les Réglages ne changent pas.
- La colonne de 1000 d'En cours et de Terminé reste centrée.

## Critères d'acceptation

- [x] AC-1 1280 × 800 :
      - titre et logo à 48, planche à 692 ;
      - planche de 462 de large, centrée verticalement ;
      - traits inchangés (`s = 1`).
- [x] AC-2 1920 × 1080 :
      - titre, carte, mention et logo à 208 ;
      - bord droit de « Réglages » à 1920 − 208 ;
      - planche à 852 et de 660 de large ;
      - zone des traits à 820 ; barres × 1,77 ; elles couvrent le bas de
        la fenêtre.
- [x] AC-3 2560 × 1440 : `o = 480`, planche de 880 (limitée en largeur),
      aucun débordement.
- [x] AC-4 960 × 680 et 1440 × 900 : aucun débordement ; planche de 240
      et de 532.
- [x] AC-5 App macOS : logo à `max(80, o + 48)`, soit 80 à 1280 et 208 à
      1920.
- [x] AC-6 En cours et Terminé à 1920 × 1080 :
      - colonne de 1000 centrée, inchangée ;
      - barre et traits comme à l'accueil.
- [x] AC-7 Non-régressions :
      - tests FT-105 à FT-110 resynchronisés là où la planche plafonnait ;
      - web étroit inchangé.
- [x] AC-8 Captures : accueil vide et decklist collée, en 1280 × 800,
      1440 × 900, 1920 × 1080 et 2560 × 1440, sombre et clair, dans
      `refs/maquette/qa/ft111/`.
- [x] AC-9 Qualité :
      - format ;
      - analyse au niveau de base sans nouvel avertissement ;
      - suite verte (hors « Kill ») ;
      - builds web et macOS debug.

## Arbitrages de l'agent (validés par Matéo le 2026-12-10, « Oui, clôture et pousse »)

1. **La planche grandit dès 1280** (462 au lieu de 380) : c'est la
   conséquence de « toute la hauteur disponible ». Elle n'est plus à
   l'échelle exacte de la maquette.
2. **Les traits ne rétrécissent jamais** (`s ≥ 1`) : à 960, la zone est
   plus étroite que la maquette, mais les barres gardent leur taille et
   sont rognées, comme aujourd'hui.
3. **Mêmes traits et même barre sur En cours et Terminé** : la couche est
   commune à ces écrans.
4. **La mention légale suit la colonne gauche** (marge `o + padX`).

## Preuve du rouge (P3)

`test/features/forge/presentation/web/grand_ecran_test.dart` (9 tests).
Sans le code, le fichier ne compile pas : `WebHomeView.offsetFor` manque.
Avec ce seul ajout, bouchonné à `0`, 8 tests échouent :
- `offsetFor` ;
- AC-1 (planche plafonnée à 380) ;
- AC-2 et AC-3 (pas de décalage, planche plafonnée, traits fixes) ;
- AC-4, en 960 et en 1440 ;
- AC-5 en 1920 ;
- AC-6.

AC-5 en 1280 (logo à 80) passe déjà.

## Journal de pivot

| Date | Écart | Raison |
|---|---|---|
| 2026-12-10 | `WebSheet.maxScale` est supprimé, aussi dans `WebSheet`. Le téléphone n'est pas touché : sa feuille est limitée par ses 250 de large. | Plus aucun plafond, comme l'a décidé Matéo. |
| 2026-12-10 | Test FT-105 AC-3 resynchronisé : planche de 462 en 1280 × 800 (au lieu de 380). | Arbitrage 1. |
| 2026-12-10 | Dans le test FT-111, la largeur se mesure sur `SheetView` et non sur la colonne. | En police de test, le slug dépasse 240 de large en 960. |

## Validation finale / preuves (QA, 2026-12-10)

- `grand_ecran_test.dart` : 9 tests verts (AC-1 à AC-6). FT-105 AC-3 est
  resynchronisé.
- Suite : 1770 tests verts, 1 échec, la dette connue « AC-7 - Kill ».
- Format sans changement. Analyse : 152, tous `deprecated_member_use`.
  - Le niveau de base est de 151 : le banc de FT-110 a été ajouté après
    sa mesure.
  - +1 pour le nouveau test, à cause de son import `material.dart`.
- Builds web et macOS debug : OK.
- Captures (`tool/qa/ft111_grand_ecran_captures_test.dart`) : 16 dans
  `refs/maquette/qa/ft111/`, aucun débordement :
  - accueil vide et decklist collée ;
  - en 1280 × 800, 1440 × 900, 1920 × 1080 et 2560 × 1440 ;
  - sombre et clair.
- Ce qu'on voit sur les captures :
  - à 1920 et 2560, le titre et la carte sont décalés (208 et 528) ;
  - la planche remplit la hauteur ;
  - les traits continuent jusqu'au bord droit et jusqu'en bas ;
  - entre la colonne et la planche, l'écart reste de 44, comme sur la
    maquette.
- À voir par Matéo, dans l'app desktop et dans un navigateur sur ses
  écrans.
