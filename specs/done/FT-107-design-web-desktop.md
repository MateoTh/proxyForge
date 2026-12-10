---
id: FT-107
title: "Design web sur desktop : accueil, forge et résultat"
status: done
priority: high
assigned_to: "Matéo"
assigned_agent: "Claude"
depends_on: [FT-106]
evolves: "FT-039, FT-092, FT-096, FT-097, FT-105, FT-106"
created: 2026-12-10
updated: 2026-12-10
started: 2026-12-10
completed: 2026-12-10
sdd_pipeline: proxyforge-sdd
---

# FT-107 — Design web sur desktop : accueil, forge et résultat

## Contexte

Matéo a essayé les deux versions côte à côte. Il veut le design web partout.

Aujourd'hui, l'accueil desktop (FT-092, plan E1) reste un écran d'outil :
- barre de titre de 38, logo centré (FT-039) ;
- zone de dépôt, champ, échelle, « Réglages… » ;
- planche vide à droite.

L'accueil web (FT-105) est une page d'entrée :
- barre de 64 ;
- grand titre à la fin orange, accroche ;
- carte decklist et ligne d'étapes ;
- vraie page du PDF ;
- traits en diagonale, mention.

En cours et Terminé (FT-106) sont, sur le web, dans une colonne centrée de
1000, sous les traits.

Cette spec porte ce design sur macOS et Windows. L'app mobile suivra dans
une spec à part (accueil W8).

## Décisions de Matéo (2026-12-10)

1. Le design web va sur toutes les plateformes : d'abord le desktop, ici,
   puis le mobile.
2. Accueil desktop : « Échelle ×2 / ×3 / ×4 » se place dans le pied de la
   carte decklist, à la place d'« Essayer avec un exemple ».
3. En cours et Terminé desktop prennent le cadre du web : colonne centrée
   de 1000, traits derrière. Le contenu propre au desktop reste.
4. La barre du web remplace la barre de titre : une seule barre de 64.
5. La ligne d'étapes finit par « Upscale ×2 à ×4 sur votre machine, seul
   Scryfall est contacté. »
6. La mention légale reste en bas de l'accueil, comme sur le web.

## Hiérarchie des sources

1. Les décisions ci-dessus.
2. Plans W1 à W6 de la maquette (page 7) et leur code (FT-105, FT-106).
3. Comportements desktop livrés (règle 2) :
   - upscale et échelle ;
   - moteur indisponible et « Continuer sans upscale » (FT-033, FT-043) ;
   - lignes non reconnues ;
   - phase Erreur et « Réessayer » (FT-092) ;
   - dépôt d'un .txt ;
   - « Révéler dans le Finder » ;
   - l'étape Upscale ;
   - la ligne de fichier d'En cours ;
   - le panneau Réglages desktop (Installation, FT-100).

## Périmètre

- **Dedans :**
  - `ForgePage` sur desktop :
    - barre ;
    - accueil (Repos et Erreur) = `WebHomeView` ;
    - cadre d'En cours et de Terminé ;
  - `WebHomeView` : variante desktop (échelle, notices, erreur) ;
  - phase Erreur du web, qui garde aujourd'hui l'ancienne mise en page :
    même accueil, avec la carte d'erreur ;
  - le code devenu mort : `ReposView`, `BrandBar`, l'ancienne mise en page
    web de l'Erreur.
- **Cubit :** rien ne change.
- **Dehors :**
  - l'app mobile (spec suivante) ;
  - l'Aperçu (il est déjà le même partout) ;
  - le panneau Réglages ;
  - les fenêtres natives (taille minimale, menus).

## Contrat UI / copy / responsive

Fenêtres de référence : 1280 × 800 et 960 × 680 (le plancher actuel).

### Barre (desktop)

- La barre du web (`WebAppBar`, 64, transparente) remplace `BrandBar` sur
  tous les écrans desktop. Elle porte la marque et « proxyforge » à gauche,
  « Réglages » à droite.
- Marge gauche :
  - **macOS** : 80, pour laisser la place aux pastilles de la fenêtre ;
    marge droite comme sur le web ;
  - **Windows** : comme sur le web (48 au-delà de 900 px, 28 sinon).
- Sur macOS, la bande de glissement native reste en haut de la fenêtre.
- « Réglages » ouvre le panneau desktop. Il est désactivé pendant un run
  et sous la grande carte ou le cadrage, comme sur le web.
- « Réglages… » quitte la colonne de l'accueil.

### Accueil desktop (Repos)

C'est `WebHomeView`, avec la même composition que W1 à W4 : titre en 84,
accroche, carte decklist, planche à 692, traits, mention. Différences :

- **Pied de la carte** :
  - à gauche, « Échelle » (`body` `fg3`) suivi du segmenté ×2 / ×3 / ×4
    (clé `scaleSegmented`, `onScale`) ; le segment choisi est en encre,
    comme aujourd'hui ;
  - à droite, « Changer les artworks » et « Forger ».

  Faute de place, le pied passe sur deux lignes, comme sur le web.
- **Ligne d'étapes** : 01 Collez votre decklist. 02 Choisissez les
  artworks. 03 Imprimez et découpez. Puis « Upscale ×2 à ×4 sur votre
  machine, seul Scryfall est contacté. »
- **Notices**, sous la carte, à la place de la ligne d'étapes (qui ne
  s'affiche qu'avec une decklist vide). Une seule à la fois, dans l'ordre
  de `ReposView` :
  - lignes non reconnues ;
  - puis moteur indisponible, avec « Continuer sans upscale ».

  « Aucune carte reconnue » reste sur la ligne d'état de la carte, comme
  sur le web.
- **Planche** : la même que sur le web. Elle montre la vitrine ou la
  decklist, et la première impression des lignes sans extension (FT-105).
  Les images viennent de Scryfall, avec le même rythme.
- **Dépôt** : un .txt déposé sur la carte se charge, comme sur le web.
- **Champ** : il garde la clé `decklistField` et le focus de la page.

### Erreur (desktop et web)

L'accueil, avec sous la carte la carte d'erreur (`ErrorCard`, « Réessayer »
et « Modifier la decklist »). La ligne d'étapes et les notices ne
s'affichent pas.

### En cours et Terminé (desktop)

- Même cadre que le web (FT-106) : colonne de 1000 au plus, centrée, marges
  16 / 20 / 28, traits derrière.
- Le contenu du desktop ne change pas :
  - **En cours** : ligne de fichier, étapes 01 à 05 avec l'Upscale ;
  - **Terminé** : « Révéler dans le Finder » (ou l'Explorateur),
    « Nouvelle decklist » ; pas de rappel d'impression, ni de
    « Télécharger » ou « Ouvrir dans un onglet ».

### Copy figée

| Clé | Texte |
|---|---|
| `desktopStepsLine` (fin) | `Upscale ×2 à ×4 sur votre machine, seul Scryfall est contacté.` |
| libellé de l'échelle | `Échelle` |

Les autres textes sont ceux de FT-105, FT-106 et du desktop livré.

### Copy interdite (desktop)

« Gratuit, rien à installer », « Essayer avec un exemple », « Réglages… »
(avec les points), « Déposez une decklist .txt ici », « ou coller la
decklist ».

## Invariants de cohérence

- Le web ne change pas, sauf la phase Erreur.
- Clés gardées : `decklistField`, `scaleSegmented`, `previewButton`,
  `forgeButton`, `engineNotice`, `decklistNotice`, `webStrokes`,
  `webSheet`, `webTitle`, `cancelButton`, `revealAll`.
- L'orange ne sert qu'à :
  - « Forger » ;
  - la fin du titre ;
  - les traits ;
  - l'étape en cours et la barre.

## Critères d'acceptation

- [x] AC-1 Barre desktop :
      - 64 de haut ; marque et « proxyforge » à gauche, « Réglages » à
        droite ;
      - plus de `BrandBar` ;
      - logo à 80 sur macOS ;
      - « Réglages » ouvre le panneau desktop (onglet « Installation ») ;
        désactivé pendant un run.
- [x] AC-2 Accueil desktop vide (1280 × 800) :
      - titre, accroche, carte ;
      - pied avec Échelle (×2 choisi, tap → `setScale`), « Changer les
        artworks », « Forger » ;
      - ligne d'étapes avec la phrase desktop ;
      - mention, traits, planche à 692 ;
      - pas de « Réglages… » ni d'« Essayer avec un exemple ».
- [x] AC-3 Decklist collée :
      - ligne de compte, planche avec ses cartes ;
      - lignes non reconnues : notice sous la carte ;
      - moteur indisponible : notice et « Continuer sans upscale » ;
      - pas de ligne d'étapes.
- [x] AC-4 Erreur :
      - carte d'erreur sous la carte ;
      - « Réessayer » (si l'erreur le permet) appelle `retry`, « Modifier
        la decklist » donne le focus au champ ;
      - desktop et web.
- [x] AC-5 En cours et Terminé desktop, à 1280 :
      - colonne de 1000 centrée, traits ;
      - ligne de fichier, étape 05 Upscale ;
      - « Révéler » ;
      - pas de rappel d'impression.
- [x] AC-6 960 × 680 : rien ne déborde (accueil, erreur, En cours,
      Terminé) ; le pied de la carte passe à la ligne si besoin.
- [x] AC-7 Non-régressions :
      - dépôt et « Choisir un fichier… » ;
      - Aperçu ;
      - panneau Réglages ;
      - web (hors Erreur) ;
      - raccourcis du champ (focus de la page).
- [x] AC-8 Captures : accueil vide, collé, erreur, En cours, Terminé, en
      1280 × 800 et 960 × 680, sombre et clair, dans
      `refs/maquette/qa/ft107/`.
- [x] AC-9 Qualité :
      - format ;
      - analyse au niveau de base, sans nouvel avertissement ;
      - suite verte (hors « Kill ») ;
      - builds macOS debug et web.

## Cible de convergence

Les captures desktop comparées aux plans W1 à W6. Écarts tolérés :
- les images du banc ;
- l'échelle dans le pied de la carte ;
- les notices et le contenu propres au desktop (règle 2).

## Arbitrages de l'agent (validés par Matéo le 2026-12-10, « tu peux clôturer le style pour le desktop »)

1. **Notices desktop** (lignes non reconnues, moteur indisponible) sous la
   carte, à la place de la ligne d'étapes. La maquette web n'en dessine pas.
2. **Erreur** : même accueil et carte d'erreur, sur le desktop et sur le
   web. Le web perd sa vieille mise en page d'Erreur.
3. **Marges d'En cours et de Terminé** : celles du web (16 / 20 / 28) sur
   le desktop aussi, pour un seul cadre.
4. **Code retiré** : `ReposView`, `BrandBar`, et la zone de dépôt et le
   séparateur « ou coller la decklist » s'ils ne servent plus. Les tests
   qui les visent sont resynchronisés.
5. **La planche demande ses images à Scryfall dès l'accueil**, comme le
   web. Le desktop ne le faisait qu'à partir de l'Aperçu.

## Preuve du rouge (P3, 2026-12-10)

`test/features/forge/presentation/desktop_home_test.dart` (1 test de copy,
15 d'écran) ne compile pas : `desktopStepsLine` n'existe pas (2 erreurs
`dart analyze`). La barre, l'accueil, l'Erreur et le cadre desktop ne sont
pas encore codés.

## Journal de pivot

| Date | Écart | Raison |
|---|---|---|
| 2026-12-10 | En Erreur, la ligne d'état de la carte et « Changer les artworks » ne s'affichent pas. | La carte d'erreur dit déjà « Aucune carte reconnue » ; `ReposView` masquait « Changer les artworks » en Erreur (règle 2). |
| 2026-12-10 | Sur macOS, seule la barre décale son logo à 80 ; le contenu garde la marge du web (48). | La spec ne parle que de la barre ; le titre reste aligné sur la maquette. |
| 2026-12-10 | Retirés : `ReposView`, `BrandBar`, `drop_zone.dart` (`DropZone`, `OrDivider`, `DecklistField`), `ForgeKeys.settingsButton`, l'ancienne mise en page web de l'Erreur (`_content`, `_Footer`). Le placeholder mobile passe dans `mobile_decklist_field.dart`. | Code mort après la bascule. |
| 2026-12-10 | Le segmenté d'échelle passe dans `scale_segmented.dart`, les notices dans `decklist_notice.dart`. | Repris de `ReposView`, retirée. |
| 2026-12-10 | Tests : `repos_test.dart` (FT-092) retiré, remplacé par `desktop_home_test.dart`. Trois tests `BrandBar` retirés de `brand_test`. Fenêtres `960 × (680 + BrandBar.height)` écrites `960 × 718`. Géométrie d'En cours et de Terminé mise à jour (barre de 64, marges 16 / 20 / 28). Les Réglages s'ouvrent par la barre. Les cubits simulés (24 fichiers) répondent à `firstPrintings`. Le banc `ft091_desktop_captures_test` est adapté. | Tests de l'ancien accueil et de l'ancienne barre. Le détail du texte des notices (numéros de lignes) reste couvert par les tests d'`InlineNotice` et des formats. |
| 2026-12-10 | Ajout après clôture, demandé par Matéo : quand « Ne pas upscaler » est coché, l'accueil desktop affiche sous la carte « Upscale désactivé · Réactiver » (clé `upscaleOffNotice`). « Réactiver » décoche le réglage. Le web n'affiche rien. L'ordre devient : lignes non reconnues, puis upscale désactivé, puis moteur indisponible. Capture `accueil-sans-upscale`. | « Continuer sans upscale » coche un réglage persistant (FT-043). L'upscale était ignoré sans que l'accueil le dise. |

## Validation finale / preuves (QA, 2026-12-10)

- `desktop_home_test.dart` : 15 tests verts (AC-1 à AC-6).
- Tests resynchronisés et verts : FT-039, FT-089, FT-091, FT-096, FT-097,
  FT-012, FT-027, FT-057, EN-005.
- Suite : 1721 tests verts, 1 échec, la dette connue « AC-7 - Kill ».
- Format sans changement ; analyse au niveau de base (145, tous
  `deprecated_member_use`), sans nouvel avertissement.
- Builds macOS debug et web : OK.
- Captures (`tool/qa/ft107_desktop_captures_test.dart`) : 20 captures dans
  `refs/maquette/qa/ft107/`. Cinq écrans (accueil vide, decklist collée,
  Erreur, En cours, Terminé), en 1280 × 800 et 960 × 680, sombre et clair.
  Aucun débordement.
- Comparaison avec W1 à W6 : même composition. Écarts voulus :
  - l'échelle dans le pied de la carte ;
  - la notice sous la carte ;
  - l'étape Upscale et « Révéler ».
- **Point à regarder par Matéo** : sur macOS, le logo de la barre est à 80
  (pastilles de la fenêtre) alors que le titre et la carte restent à 48.
  Les deux ne sont donc pas alignés.
- Restent à vérifier dans l'app réelle :
  - glisser la fenêtre par la barre ;
  - la position des pastilles ;
  - le rendu sous Windows.
