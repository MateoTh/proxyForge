---
id: FT-105
title: "Recomposition Forge, lot 8a — web : accueils (ordinateur et téléphone)"
status: done
priority: high
assigned_to: "Matéo"
assigned_agent: "Claude"
depends_on: [FT-104]
evolves: "FT-089, FT-091, FT-094"
created: 2026-12-09
updated: 2026-12-10
started: 2026-12-09
completed: 2026-12-10
sdd_pipeline: proxyforge-sdd
---

# FT-105 — Recomposition Forge, lot 8a : accueils web

## Contexte

Le lot 8 porte sur la page `forge-7-web.dc.html` (fenêtre 1280 × 800,
téléphone 390 × 844). Il est découpé en deux specs :

| Spec | Plans |
|------|-------|
| **FT-105 (cette spec)** | W1, W2, W3 (accueil dans les trois formats), W4 (exemple chargé), W8 (accueil sur téléphone) |
| FT-106 | W5 (En cours), W6 (Terminé), W7 (Réglages « Ce navigateur »), et l'Aperçu web, qui devient celui du desktop |

Aujourd'hui, l'accueil web est celui de FT-089 : titre de 38, carte
decklist, garanties, vitrine animée (planche et éventail), cartes d'étapes,
puis « Votre decklist » et la mosaïque « Vos cartes » une fois la decklist
collée. Sur téléphone, l'accueil mobile du web garde l'accroche à cartes,
les lignes « Sortie » et « Recto-verso », « Comment ça marche ».

La maquette remplace tout cela par une seule composition :
- le titre en 84, dont la fin est en orange ;
- la carte decklist cadrée à l'encre, avec ses trois boutons ;
- une ligne d'étapes « 01 · 02 · 03 » ;
- à droite, une vraie page du PDF dans le format de découpe en cours ;
- derrière elle, quelques traits orange en diagonale (signature de
  l'accueil, charte page 1).

## Décision de Matéo (2026-12-09)

« **ok pour fin de parcours** » : ce lot ne s'arrête pas pour validation.
Ses arbitrages sont présentés avec ceux de FT-104 et FT-106, à la fin.

## Hiérarchie des sources

1. Décisions livrées (règle 2) :
   - « Essayer avec un exemple » et sa decklist (`webExampleDecklist`,
     FT-089) ;
   - « Effacer » l'exemple (FT-089) ;
   - le compte « N lignes, N cartes reconnues » d'une decklist collée
     (FT-089) ;
   - le rythme des requêtes vers Scryfall (500 ms après la frappe, une image
     toutes les 120 ms, FT-089) ;
   - la mention légale (FT-089), sur ordinateur comme sur téléphone ;
   - pas de cellule orange sur la planche (FT-092, à la demande de Matéo,
     « vaut aussi pour l'accueil web ») ;
   - le dépôt d'un `.txt` sur la carte, le focus gardé à la première
     frappe (FT-089).
2. Maquette, plans W1 à W4 et W8, et la charte (page 1 : signature
   d'accueil « fin du titre et quelques traits en diagonale à 24° en fond
   sur le web — accueil, forge, résultat »).
3. `ForgeColors`, `ForgeSize`, `SheetView` (planche de FT-092), boutons
   Forge.
4. Comportements livrés pour tout état non dessiné (règle 1) : decklist
   collée qui n'est pas l'exemple, aucune carte reconnue, erreur bloquante
   (phase `failed`, inchangée ici), fenêtres de 720 à 1100 px.

## Périmètre

- **Dedans :**
  - `WebAppBar` (toutes les phases web, ≥ 720 px) ;
  - `WebHomeView` (phase `idle`, ≥ 720 px) ;
  - la planche de l'accueil (nouveau `WebSheet`, qui reprend le rythme de
    `WebYourCards`) ;
  - les traits (`WebStrokes`), posés sous la barre et le contenu de
    l'accueil ;
  - la branche web de `MobileHomeScreen` (< 720 px, Repos).
- **Retirés :** `WebShowcase`, `WebYourCards`, `WebSteps`, `WebStepTrail`,
  `WebHowSheet`, et leur copy.
- **Cubit :** rien ne change.
- **Dehors :** En cours, Terminé, Réglages, Aperçu (FT-106) ; phase Erreur
  du web ; écrans mobiles du web après « Forger » (FT-101 à FT-103).

## Contrat UI / copy / responsive

Mesures prises sur la fenêtre de 1280 × 800 (sous la barre du navigateur).

### Barre (toutes les phases web, ≥ 720 px)

- Hauteur 64, fond transparent (les traits passent dessous).
- Marges : 48 au-delà de 900 px de large, 28 sinon.
- Logo 28, puis « proxyforge » en `title` gras (20/700, approche −0,01 em).
- « Réglages » à droite : bouton secondaire de 32, icône engrenage, fond
  `bg` (il masque les traits).

### Traits (signature d'accueil)

- Zone : de x = 660 jusqu'au bord droit, sur toute la hauteur de la page
  (barre comprise), rognée.
- Six barres de 1500 de haut, départ y = −300, tournées de 24° :

  | x (dans la zone) | largeur |
  |---:|---:|
  | 170 | 2 |
  | 270 | 10 |
  | 314 | 2 |
  | 490 | 22 |
  | 545 | 2 |
  | 690 | 5 |

- Couleur : `pr` en sombre, `prt` en clair (le `--stk` de la charte).
- Hors sémantique, hors pointeur. Dans ce lot : phase `idle` seulement
  (FT-106 les étend à En cours et Terminé).

### W1 à W3 — Accueil, decklist vide

Colonne gauche : x = marge, largeur 600 au plus, 24 sous la barre,
espacement 20.

1. **Titre** (clé `webTitle`) : `display` 84, interligne 0,92, deux
   lignes : « Vos proxies Magic, » en `fg1`, puis « prêts à imprimer. » en
   `prt`.
2. **Accroche** : « Collez votre decklist, récupérez un PDF prêt à imprimer
   et à découper. », `title` (20), interligne 1,3, `fg3`.
3. **Carte decklist** (clé `webDropTarget`, cible de dépôt) : fond `sf`,
   filet 1 `fg1`, dans tous les états.
   - En-tête 42, marges 14 / 6, filet bas `bd` :
     - « Decklist », `body` gras ;
     - à droite « ou déposez un .txt », `caption` `fg3` ;
     - le lien « Choisir un fichier… » (icône fichier, souligné, 32 de
       haut).
   - Champ (clé `decklistField`) : 132 de haut, marges 12 / 14, mono
     `body`, interligne 1,7. Texte en `fg1`. Indication en `fg3`, sur
     quatre lignes : « 1 Kambal, Profiteering Mayor (OTJ) 211 », « 4
     Lightning Bolt (2ED) 162 », « … », « Une carte par ligne : quantité,
     nom, (SET) et numéro. »
   - Pied, marges 10 / 12, filet haut `bd`, boutons de 32 :
     - « Essayer avec un exemple » (secondaire, étincelles), à gauche ;
     - « Changer les artworks » (secondaire, image, clé `previewButton`) ;
     - « Forger » (primaire, marteau, clé `forgeButton`).
     Les deux derniers sont inertes tant que rien n'est reconnu ou que
     `canForge` est faux.
4. **Ligne d'étapes** (clé `webSteps`), `body`, interligne 1,6 :
   « 01 Collez votre decklist. 02 Choisissez les artworks. 03 Imprimez et
   découpez. Gratuit, rien à installer, seul Scryfall est contacté. »
   Les numéros sont en mono `caption` `fg3`, la dernière phrase en `fg3`.

**Mention** (clé `webMention`) : en bas à gauche, x = marge, 18 du bas,
largeur 600 au plus, `caption` `fg3`, interligne 1,45, texte long
inchangé. Si la page défile, elle vient après le contenu.

**Planche** (clé `webSheet`), à droite :
- Colonne à x = 692 (soit 600 + 92), espacement 10.
- D'abord le slug (clé `webSheetSlug`), mono `caption` `fg3` :
  - « Massicot · A4 portrait · 3 × 3 » ;
  - « Presse · A4 paysage · 2 × 4 » ;
  - « Silhouette · A3 portrait · 2 × (2 × 4) ».
  La règle : format, papier, orientation, puis rangées × colonnes de la
  grille réelle (`PrintPlanner.grid`) ; une feuille coupée en deux
  s'écrit « 2 × (rangées × colonnes) » de la demi-feuille.
- Puis la feuille, dessinée comme au Repos (`SheetView` : papier, traits,
  CMJN, repères), sans cellule allumée. Chaque carte de la grille reçoit
  une image (`webSheetCell(i)`), posée dans le rectangle de la carte.
- Échelle : 380 / 210 px par mm au plus (A4 portrait : 380 × 537),
  réduite pour tenir dans la largeur (bord droit − 692 − 28) et dans la
  hauteur (page − 64 − 2 × 28 − slug).
- Position verticale : la colonne est centrée dans la page (barre
  comprise), jamais à moins de 80 du haut.
- Absente quand il reste moins de 240 de large pour la feuille.
- Hors sémantique ; aucun geste.

Images de la planche :
- Decklist vide, ou l'exemple : les neuf cartes de `webShowcaseSheet` (CDN
  `cards.scryfall.io`), répétées dans l'ordre si la grille en a plus.
- Autre decklist : les cartes de la decklist, dans l'ordre, quantités
  dépliées, une page au plus.
  - Une ligne avec (SET) et numéro demande
    `api.scryfall.com/cards/<set>/<numéro>?format=image`.
  - Une ligne sans extension ne demande rien : place `sf2` au nom de la
    carte (mono, 10 → `caption`).
  - Rythme FT-089 : la planche suit le texte 500 ms après la dernière
    frappe (aussitôt quand une decklist apparaît sur un champ vide) ; les
    cellules demandent leur image l'une après l'autre, à 120 ms.

### W4 — Exemple chargé

- Même composition que W1, la planche et le pied inchangés.
- Entre le champ et le pied, une ligne d'état (clé `webExampleStrip`),
  marges 8 / 14, filet haut `bd` : coche `ok`, « Exemple chargé —
  remplacez-le par votre decklist quand vous voulez. » (`body` `fg1`),
  puis le lien « Effacer » (clé `webClearExample`, règle 2).
- « Essayer avec un exemple » reste au pied.
- La ligne d'étapes disparaît dès qu'une decklist est là.

Decklist collée, autre que l'exemple (non dessinée) : même ligne d'état,
clé `webCountLine`. Elle porte une coche `ok` et le compte « 8 lignes, 25
cartes reconnues », ou une alerte `wa` et « Aucune carte reconnue ».

### Fenêtres de 720 à 1100 px

Une seule colonne, la planche disparaît quand elle n'a plus 240 de large ;
les traits restent à x ≥ 660. La page défile si la hauteur manque ; rien ne
déborde.

### W8 — Accueil web sur téléphone (< 720 px)

- Barre mobile existante (« proxyforge », Réglages 44).
- Contenu : marges 4 / 16, espacement 14.
- Traits de la zone téléphone : de y = 160 au bas de l'écran ; cinq barres
  de 1200, tournées de 24°, aux x 40, 110, 230, 275 et 330, de largeurs 2,
  8, 16, 2 et 4.
- Titre `display` `screen` (44), même découpe et même orange.
- Accroche `body` `fg3`, même texte que l'ordinateur.
- Carte decklist, filet `fg1` :
  - champ de 118, mono `caption`, interligne 1,7 ; indication « 1 Kambal,
    Profiteering Mayor (OTJ) 211 », « 4 Lightning Bolt (2ED) 162 », « … »,
    « Une carte par ligne. » ;
  - la même ligne d'état qu'à l'ordinateur, quand une decklist est là ;
  - pied, marges 2 / 6, filet haut : liens « Choisir un fichier… » à
    gauche et « Essayer un exemple » à droite, 44 de haut.
- « Changer les artworks » (secondaire) puis « Forger » (primaire), 48 de
  haut, pleine largeur.
- La planche, 250 de large, centrée, 14 sous les boutons, en décor (mêmes
  images que l'ordinateur, aucune action).
- La mention courte, sous la planche (règle 2).
- Retirés : « Coller », les lignes « Sortie » et « Recto-verso »,
  « Comment ça marche » et sa feuille, l'accroche à cartes, la bande
  « Vos cartes », le pied fixe « Forger ».

### Copy figée

| Clé / fonction | Texte |
|---|---|
| `webHeroTitleLead` | `Vos proxies Magic, ` |
| `webHeroTitleAccent` | `prêts à imprimer.` |
| `webHeroLine` | `Collez votre decklist, récupérez un PDF prêt à imprimer et à découper.` |
| `webDecklistTitle` | `Decklist` |
| `webDropLead` + `webDropExt` | `ou déposez un ` + `.txt` |
| `webChooseFileLabel` | `Choisir un fichier…` |
| `webDecklistPlaceholder` | `1 Kambal, Profiteering Mayor (OTJ) 211⏎4 Lightning Bolt (2ED) 162⏎…⏎Une carte par ligne : quantité, nom, (SET) et numéro.` |
| `webDecklistPlaceholderMobile` | `1 Kambal, Profiteering Mayor (OTJ) 211⏎4 Lightning Bolt (2ED) 162⏎…⏎Une carte par ligne.` |
| `webTryExampleLabel` | `Essayer avec un exemple` |
| `webTryExampleShortLabel` | `Essayer un exemple` |
| `changeArtworksLabel` | `Changer les artworks` |
| `webExampleLoaded` | `Exemple chargé — remplacez-le par votre decklist quand vous voulez.` |
| `webClearLabel` | `Effacer` |
| `webStepsLine` | `01`, `Collez votre decklist.`, `02`, `Choisissez les artworks.`, `03`, `Imprimez et découpez.`, `Gratuit, rien à installer, seul Scryfall est contacté.` |
| `webSheetSlug(print)` | voir « Planche » |

### Copy interdite (accueils web)

« Votre decklist », « prête — choisissez les impressions », « exemple —
prêt à essayer », « Vos cartes », « VOS CARTES », « Tout voir », « Aperçu
des cartes » (sur l'accueil), « Comment ça marche », « 3 étapes », « Gratuit,
rien à installer » (seule, en garantie), « Vraies impressions Scryfall en
HD », « Decklist collée », « Choisir les impressions », « Forger, imprimer,
découper », « Coller » (accueil web téléphone), « DECKLIST » en capitales.

## Invariants de cohérence

- Les clés restent : `webAppBar`, `webSettings`, `webDropTarget`,
  `decklistField`, `webChooseFile`, `webTryExample`, `previewButton`,
  `forgeButton`, `webExampleStrip`, `webClearExample`, `webCountLine`,
  `webMention`, `webSteps`.
- Nouvelles clés : `webTitle`, `webStrokes`, `webSheet`, `webSheetSlug`,
  `webSheetCell(i)`.
- Retirées : `webYourCards`, `webStepTrail`, les clés de la vitrine et de
  « Comment ça marche ».
- La carte decklist garde sa place dans l'arbre d'un état à l'autre
  (focus et curseur gardés).
- L'orange ne sert qu'à « Forger », à la fin du titre et aux traits.
- Les images ne viennent que de Scryfall (CDN pour l'exemple, API par
  extension et numéro pour une autre decklist), au rythme de FT-089.

## Critères d'acceptation

- [x] AC-1 Barre : 64 de haut, transparente, « proxyforge » en 20 gras,
      « Réglages » au fond `bg` ; traits présents au Repos, hors sémantique
      et hors pointeur.
- [x] AC-2 W1 :
      - titre 84 en deux couleurs, accroche 20 ;
      - carte au filet `fg1`, en-tête 42 « Decklist », champ 132, pied à
        trois boutons ;
      - « Changer les artworks » et « Forger » inertes à vide ;
      - ligne d'étapes et mention ;
      - copy interdite absente.
- [x] AC-3 Planche :
      - à x = 692 et 380 de large en Massicot A4, à 1280 × 800 ;
      - slugs des trois formats ;
      - neuf images de l'exemple à vide ;
      - absente à 900 px.
- [x] AC-4 W4 et decklist collée :
      - ligne d'état de l'exemple avec « Effacer » ;
      - compte et alerte pour une autre decklist ;
      - « Essayer avec un exemple » gardé ;
      - plus de ligne d'étapes.
      La planche suit la decklist au rythme de FT-089 (500 ms, 120 ms) ;
      une ligne sans extension ne demande rien.
- [x] AC-5 W8 :
      - titre 44, carte au champ 118, liens 44, boutons 48 pleine largeur,
        planche 250, mention courte ;
      - plus de « Coller », « Sortie », « Recto-verso », « Comment ça
        marche ».
- [x] AC-6 Non-régressions : dépôt d'un `.txt`, « Choisir un fichier… »,
      focus à la première frappe, « Effacer », erreur bloquante, barre aux
      autres phases, Réglages ouverts depuis l'accueil.
- [x] AC-7 Garde-fous et captures :
      - fichiers recomposés dans `_recomposed` ;
      - captures W1 à W4 et W8, sombre et clair, dans
        `refs/maquette/qa/ft105/`.
- [x] AC-8 Qualité : format, analyse au niveau de base sans avertissement,
      suite verte (hors « Kill »), builds macOS debug et web.

## Cible de convergence

Les captures de `tool/qa/ft105_web_captures_test.dart` sont comparées aux
plans. Écarts tolérés :
- les images de l'exemple (celles de `webShowcaseSheet`, pas le deck de
  démo de la maquette) ;
- la taille de la planche Silhouette, réduite pour tenir dans la fenêtre ;
- les éléments gardés par la règle 2.

## Arbitrages de l'agent (validés par Matéo le 2026-12-10, « Non, clôture tout »)

1. **Titre en 84**, hors de l'échelle de la charte (12, 14, 20, 44, 96) :
   la maquette le demande ; 96 le casserait en trois lignes. Ajouté comme
   `ForgeSize.webTitle`.
2. **La planche montre la decklist collée** (une vraie page du PDF) ; à
   vide, elle montre l'exemple. Elle remplace la mosaïque « Vos cartes ».
3. **« Effacer » gardé** sur la ligne de l'exemple (règle 2) ; la maquette
   ne le dessine pas.
4. **Compte d'une decklist collée** : sur la même ligne d'état que
   l'exemple (non dessiné).
5. **Exemple gardé** : `webExampleDecklist` (FT-089), pas le deck de démo
   de la maquette (`deck-test.txt`).
6. **Mention gardée sur téléphone** (règle 2), sous la planche ; la
   maquette ne la dessine pas en W8.
7. **Planche Silhouette réduite** pour tenir dans 800 de haut ; la maquette
   la laisse déborder.
8. **Champ du téléphone en mono `caption`** (12), au lieu des 13 de la
   maquette (hors échelle) : en 14, la première ligne d'exemple passe à la
   ligne.
9. **Barre à 48 de marge** au-delà de 900 px (28 sinon) ; FT-089 avait 40.

## Preuve du rouge (P3, 2026-12-09)

`test/features/forge/presentation/web/web_accueil_test.dart` (1 test de
copy, 9 d'écran) ne compile pas : `dart analyze` signale 24 erreurs
(`webHeroTitleLead`, `webHeroTitleAccent`, `webDecklistTitle`,
`webTryExampleShortLabel`, `webDecklistPlaceholderMobile`, `webSheetSlug`,
`ForgeSize.webTitle`, les clés `webTitle`, `webStrokes`, `webSheet`,
`webSheetSlug`, `webSheetCell`, `webDecklistHeader`, `MobileKeys.webSheet`,
`MobileKeys.webChooseFile`).

Le garde-fou d'échelle, étendu aux sept fichiers du lot, échoue (17 tailles
hors échelle, et `web_sheet.dart`, `web_strokes.dart` manquent).

## Journal de pivot

| Date | Écart | Raison |
|---|---|---|
| 2026-12-10 | Colonne gauche de 600 (et non 552), marge de 48 en plus ; mention de 600 | Le HTML est en `content-box` : `width:600px; padding-left:48px` donne 600 de contenu. À 552, le titre passait sur trois lignes. |
| 2026-12-10 | Pied de la carte et liens du téléphone en `Wrap` (les actions passent dessous faute de place) | Débordement avec la police de test et sur les fenêtres étroites ; même rendu à 1280 et 390. |
| 2026-12-10 | Nouvelle clé `webDecklistHeader` ; `MobileKeys.webStrokes`, `MobileKeys.webSheet`, `MobileKeys.webChooseFile` | Mesures et non-régressions des tests. |
| 2026-12-10 | Les clés de `WebSheet` et `WebStrokes` sont posées sous `IgnorePointer` et `ExcludeSemantics` | Les tests cherchent ces exclusions parmi les ancêtres. |
| 2026-12-10 | Aide de test : `hasSpan` teste aussi la racine ; le titre est lu par `Text.textSpan` | `visitChildren` ne visite pas la racine, qui porte la taille 84 (correction du test, pas du contrat). |
| 2026-12-10 | `ForgePrimaryButton.flat` (32, marges 14, texte `body`) | Le « Forger » de 32 de la carte ; il n'existait qu'en 36 et 40. |
| 2026-12-10 | Boutons du téléphone posés sur un fond `bg` | Les traits se voyaient à travers les boutons inertes. |
| 2026-12-10 | Champ du téléphone en mono `caption` (arbitrage 8 mis à jour) | En 14, la première ligne d'exemple passait à la ligne. |
| 2026-12-10 | Liste A du garde-fou des jetons : `web_home_view.dart`, `web_strokes.dart`, `mobile_home_screen.dart` ; `web_strokes.dart` retiré du garde-fou d'échelle (aucun texte) | Signature d'accueil (charte page 1). |
| 2026-12-10 | Retirés : `web_showcase.dart`, `web_your_cards.dart`, `web_steps.dart`, `web_how_sheet.dart`, `web_hero.dart`, `web_card_tile.dart`, leur copy (`webReadyTitle`, `webGuarantees`, `webSteps`, `webDeliverables`, `webYourCards*`, `webTrail*`, `webCardsMeta`, `webMosaicEntries`, vitrine et décor téléphone) et leurs clés | Remplacés par `WebSheet` et la nouvelle composition. |
| 2026-12-10 | Tests FT-089, FT-091 et FT-094 resynchronisés ; tests de la vitrine, de la mosaïque et de « Comment ça marche » supprimés (le rythme 500 / 120 ms est repris par FT-105) | Nouveau contrat. |
| 2026-12-10 | Retour de Matéo après essai : une ligne sans extension, ou dont l'extension ne donne pas d'image, montre la première impression de la carte, comme l'Aperçu (`ForgeCubit.firstPrintings`, le même résolveur `/cards/collection`, un appel par lot de noms nouveaux). Avant, la place ne portait que le nom. Tests AC-4b. | La planche restait vide tant que l'extension n'était pas tapée. |
| 2026-12-10 | Retour de Matéo sur desktop (après clôture) : la planche montrait la première impression au lieu de celle indiquée. Cause : `NetworkImage` natif n'envoie pas `Accept`, et l'image de l'API (`/cards/<set>/<n>?format=image`) répond 400 ; le repli de AC-4b prenait la main. `cardThumbnail` envoie maintenant `Accept` et le User-Agent pour `api.scryfall.com`. Le web n'est pas touché (le navigateur envoie `Accept`). | Vérifié avec curl : 400 sans `Accept`, 302 vers l'image avec. |
| 2026-12-20 | Texte de la mention longue (ordinateur) et courte (téléphone, avec le bouclier) remplacé par FT-130 : « Proxies pour jouer et tester un deck. Ils ne doivent pas être vendus comme des cartes authentiques. » / « Proxies, à ne pas vendre comme cartes authentiques. » ; mise en page inchangée | Décision de Matéo du 2026-12-20 (la mention ne dit plus « pas pour la revente ») |

## Validation finale / preuves (QA, 2026-12-10)

- `web_accueil_test.dart` : 10 tests verts (AC-1 à AC-5).
- Tests FT-089, FT-091 et FT-094 resynchronisés, verts.
- Suite : 1724 verts, 1 échec, la dette connue « AC-7 - Kill » (instable).
- Format sans changement ; analyse 146, tout en `deprecated_member_use`,
  sans avertissement.
- Garde-fous verts : échelle (six fichiers ajoutés), jetons (trois fichiers
  en liste A, signature d'accueil).
- Builds : macOS debug et web, OK.
- Captures : `tool/qa/ft105_web_captures_test.dart`, 10 captures dans
  `refs/maquette/qa/ft105/` (W1 Massicot, W2 Presse, W3 Silhouette A3, W4
  exemple, W8 téléphone ; sombre et clair) ; avant/après comparé.
- Comparaison avec la maquette : même structure et mêmes textes. Écarts :
  - les images du banc (une seule image locale pour toutes les cartes) ;
  - la planche Presse un peu plus petite (537 × 380 au lieu de 560 × 396 :
    l'échelle de l'A4 portrait est gardée) et la planche Silhouette réduite
    pour tenir dans la fenêtre ;
  - l'accroche passe sur deux lignes à 600 de large ;
  - « Effacer » sur la ligne de l'exemple, la mention sur téléphone (règle
    2).
- Restent à vérifier : dans un vrai navigateur, sur le site publié.
