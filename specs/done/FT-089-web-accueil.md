---
id: FT-089
title: "Web — un accueil engageant autour de la decklist, et un écran de chargement"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [EN-005, FT-086, FT-087, FT-088]
evolves: "EN-005"
created: 2026-12-09
updated: 2026-12-09
started: 2026-12-09
completed: 2026-12-09
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-089 : Web — un accueil engageant autour de la decklist, et un écran de chargement

## Contexte

Le site web (EN-005, https://mateoth.github.io/proxyForge/) monte tel quel
l'écran de travail desktop. Au-dessus de 720 px de large, on voit :
- une zone « Déposez une decklist .txt ici » ;
- un champ ;
- la rangée « Échelle ×2 / ×3 / ×4 · Modèle » d'un upscale qui n'existe pas
  dans un navigateur ;
- un bouton « Forger » grisé, sur un grand fond uni.

Sous 720 px, on voit les écrans mobiles (FT-086), avec une note « l'upscale ×2
à ×4 se fait sur proxyforge Desktop ».

Constat de l'utilisateur (2026-12-08) : l'accueil est « pas très engageant…
assez vide ». Un joueur qui reçoit le lien ne comprend ni ce que fait l'outil,
ni ce qu'il va obtenir.

Maquette Claude Design du 2026-12-09 (`refs/web-accueil/`). Arbitrages de
l'utilisateur, le même jour :
- **direction A, engageante**, retenue (la B est abandonnée par l'export) ;
- le chantier est découpé en deux FT :
  - **FT-089** (cette spec) : l'accueil, ordinateur et téléphone, et l'écran
    de chargement ;
  - **FT-090** : les écrans du flux nettoyés (Réglages en panneau unique,
    En cours, Terminé) et « Copier la decklist » (planches E) ;
- « Couleur d'impression » et la sortie ZIP restent sur le web (FT-090).

## Objectif

Un joueur qui ouvre le lien comprend en quelques secondes ce que fait l'outil :
- **titre**, phrase d'explication, trois garanties ;
- une **vitrine** qui montre le résultat : une planche A4 avec ses repères de
  coupe et un éventail de vraies cartes Scryfall ;
- **trois étapes**.

Il peut aussitôt :
- coller sa decklist, **sans faire défiler la page**, sur ordinateur comme sur
  téléphone ;
- ou cliquer « **Essayer avec un exemple** ».

Une fois la decklist là :
- l'accroche se replie ;
- la vitrine montre **ses** cartes ;
- il est à un clic de l'Aperçu ou de « Forger ».

Pendant les quelques secondes du premier chargement (environ 10 Mo), un écran
de chargement remplace la page blanche.

Le desktop natif et le mobile natif ne changent pas.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec | `specs/done/FT-089-web-accueil.md` | Source de vérité exécutable |
| 2 | Demande produit | Constat et arbitrages des 2026-12-08 et 2026-12-09 (ci-dessus) | Direction A, deux FT |
| 3 | UX / maquette | `refs/web-accueil/maquette/proxyforge-web.dc.html` | Figée ci-dessous |
| 4 | Prompt de maquette | `refs/proxyforge/PROMPT-CLAUDE-DESIGN-web.md` | Règles fixées (champ au cœur, un clic, 720 px, mention) |
| 5 | Socle | `specs/done/EN-005-socle-web.md`, `specs/done/FT-086-web-ecrans-mobiles.md` | Racine web, seuil 720 px, écrans mobiles sur le web |

## Référence design canonique

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| Barre de l'app web | ≥ 720 px | Planches A1, A3, A4, E1, 6 (barre « navA ») | Telle quelle, toutes les phases |
| Accueil, première visite | ≥ 720 px | **A1 · 1280** et **A1 · 720**, clair et sombre | Telle quelle |
| Accueil, decklist collée | ≥ 720 px | **A3** | Telle quelle |
| Accueil, exemple chargé | ≥ 720 px | **A4** | Telle quelle |
| Accueil, première visite | < 720 px | **A2** (390 × 844) | Telle quelle, sur les écrans mobiles de FT-086 |
| Feuille « Comment ça marche » | < 720 px | **A2b** | Telle quelle, sauf : la feuille recouvre aussi le pied (journal) |
| Accueil, decklist collée / exemple | < 720 px | **A3 · tél.**, **A4 · tél.** | Telle quelle |
| Écran de chargement | toutes | **7 · ordinateur**, **7 · tél.**, code `loaderCode` de la maquette | Tel quel ; message d'échec extrapolé (journal) |
| Composants | — | **8** : bouton exemple, étapes, « Ce que vous obtenez », mention, carte de vitrine, bandeau exemple, fond `--hero` | Tels quels |
| Erreur bloquante, ordinateur | ≥ 720 px | Écran actuel (FT-004), **sans** la rangée Échelle · Modèle | Extrapolation, journal de pivot |
| Aperçu, En cours, Terminé | toutes | Écrans actuels + barre web | Inchangés ici ; nettoyés dans FT-090 |

Planches **non** couvertes ici : E1 → E6 (« Copier la decklist »), 5
(Réglages web), 6 (En cours / Terminé web) → FT-090.

## Contrat UI / copy / responsive

Vouvoiement partout. Les libellés nouveaux sont des constantes de
`lib/features/forge/presentation/web/web_formats.dart`. Apostrophe droite
(`'`), comme le reste de l'app ; la maquette met des apostrophes typographiques
(`’`).

### Barre de l'app web (≥ 720 px, toutes les phases)

| Élément | Contrat |
|---------|---------|
| Barre | h **60**, fond `bg`, pas de bordure. Marges horizontales `padX` : **40** si la fenêtre fait plus de 900 px de large, sinon **28**. Remplace `BrandBar` sur le web |
| Marque | Logo `ProxyforgeMark` **24** (cellules `bg`), écart 10, « proxyforge » **17** w600, interlettrage −0,02 em, `fg1` |
| « Comment ça marche » | Lien texte 13 w500 `fg2`, padding 6 × 10, radius 8. Affiché seulement en phase idle **sans decklist**. Fait défiler la page jusqu'au bloc des étapes : 300 ms, ou sans animation si les animations sont coupées |
| « Réglages » | `ForgeSecondaryButton` h **32** avec l'icône engrenage (`fg3`), « Réglages » → `cubit.openSettings`. **Désactivé** : pendant un run (le Cubit refuse déjà) ; et quand la vue grande carte (`preview.zoom`) ou le cadrage d'une image perso (`preview.crop`) est ouvert, car ces vues recouvrent la page et Échap les ferme d'abord |
| Réglages ouverts depuis l'Aperçu ou le Terminé | Nouveau sur la mise en page ordinateur (le mobile le permet déjà). Le panneau se superpose comme en idle, avec les mêmes setters du Cubit. À la fermeture, l'Aperçu ou le Terminé est tel qu'il était |

### Accueil, ordinateur (≥ 720 px, phase idle)

**Mise en page.**
- En phase idle sur le web, `ForgePage` monte `WebHomeView` **directement
  sous la barre**, sans son enveloppe `Padding(28, 24)` / `Column`. Les marges
  sont celles du contrat (`padX`, 16 en haut) et le pied occupe toute la
  largeur.
- Un `LayoutBuilder` **au-dessus** du défilement calcule `padX`, la taille du
  titre, le nombre de colonnes et la largeur des étapes, puis les transmet.
  Rien sous `SliverFillRemaining` ne mesure lui-même sa largeur : ce sliver
  demande une hauteur intrinsèque, qu'un `LayoutBuilder` ne sait pas donner.
- **Arbre stable.** La carte decklist et son champ gardent la même place dans
  l'arbre en A1, A3 et A4 ; seuls leurs paramètres changent. Le premier
  caractère tapé replie l'accroche **sans** recréer le champ : le focus et le
  curseur restent.
- Une page qui défile (`CustomScrollView`). La rangée du haut est suivie d'un
  bloc qui **remplit le reste de la hauteur** (`SliverFillRemaining`,
  `hasScrollBody: false`), avec dans l'ordre :
  - un espace flexible (au moins 18) ;
  - les étapes ;
  - le pied.
  Quand tout tient dans la fenêtre, le pied est donc collé en bas.
- **Deux colonnes** quand la largeur utile (fenêtre − 2 × `padX`) atteint au
  moins **1000** px, c'est-à-dire une fenêtre d'au moins 1080 px :
  - colonne gauche : 520 à 620 px ;
  - écart 40 ;
  - colonne droite : au moins 440, la vitrine centrée.
- En dessous, **une seule colonne** : la colonne gauche (au plus 620, calée à
  gauche), puis la vitrine centrée, puis le reste, qui vient au défilement.
- Marge du haut de la rangée : 16. `padX` comme pour la barre.
- **Aucun débordement**, quelles que soient les métriques de la police. Les
  textes des rangées (en-tête de la carte, garanties, pastilles) se coupent
  avec une ellipse ou passent à la ligne. Le pied de la carte passe à la
  ligne (`Wrap`), comme le `flex-wrap` de la maquette.

| Bloc | Copy figée | Contrat |
|------|------------|---------|
| Titre (h1) | « **Vos proxies Magic, prêts à imprimer.** » | **38** w700, hauteur de ligne 1,1, interlettrage −0,03 em, `fg1`. **32** si la fenêtre fait au plus 900 px. Rôle sémantique d'en-tête |
| Phrase | « **Collez votre decklist, récupérez un PDF prêt à imprimer et à découper.** » | 16, hauteur de ligne 1,5, `fg3`, 12 sous le titre |
| Carte decklist | — | Écart de 22 au-dessus. Fond `sf`, bordure 1 `bd`, radius **12**, contenu découpé à l'arrondi. **Toute la carte** est une cible de dépôt (`DropTarget`, clé `ForgeKeys.webDropTarget`), dans tous les états : le premier fichier déposé → `cubit.loadFile(name, text)`, même lecture que `DropZone._onDragDone` |
| ↳ en-tête | « DECKLIST » · « ou déposez un **.txt** » · « **Choisir un fichier…** » | h 44, padding 0 8 0 16, filet bas `hl`. « DECKLIST » 11 w600 en capitales, interlettrage 0,06 em, `fg3`. À droite, sans decklist : « ou déposez un » 12,5 `fg3` puis « .txt » en mono 12 (coupés en premier si la place manque), et un bouton fantôme h32 avec l'icône `fileUp` (`fg3`), « Choisir un fichier… » → `cubit.pickFile` (clé `ForgeKeys.webChooseFile`) |
| ↳ champ | Indication : `1 Kambal, Profiteering Mayor (OTJ) 211` / `4 Lightning Bolt (2ED) 162` / `…` / ligne vide / `Une carte par ligne : quantité, nom, (SET) et numéro.` | **`WebDecklistField`** (nouveau, web seul). Il reprend la synchronisation de `DecklistField` (`didUpdateWidget`), qui reste celui du desktop natif. h **196**, padding 12 × 16, mono 13, hauteur de ligne 1,6, texte `fg2`, indication `fg3` sur 5 lignes. Sans bordure propre : la carte la porte. Clé `ForgeKeys.decklistField` |
| ↳ pied | « ✦ **Essayer avec un exemple** » · « Aperçu des cartes » · « Forger » | Padding 10 × 12, filet haut `hl`, `Wrap` (écarts 10). À gauche, `ForgeTonalButton` h36 (`prbg` / `prt`, icône `ForgeIcons.sparkles`), clé `ForgeKeys.webTryExample`. À droite : « Aperçu des cartes » (`ForgeSecondaryButton` h36, icône grille, clé `ForgeKeys.previewButton`) et « Forger » (`ForgePrimaryButton` h36, icône marteau, clé `ForgeKeys.forgeButton`), **désactivés** sans decklist |
| Garanties | « Gratuit, rien à installer » · « Vraies impressions Scryfall en HD, en français si vous voulez » · « Seul Scryfall est contacté » | 14 sous la carte, `Wrap` (écarts 6 × 18), 13 `fg3`. Chacune est précédée d'une coche `ok` **14**, écart 6, et passe à la ligne si elle dépasse la colonne |
| Vitrine | voir ci-dessous | Colonne droite (ou sous la colonne gauche), clé `ForgeKeys.webShowcase` |
| Étapes | voir ci-dessous | Clé `ForgeKeys.webSteps` (cible du lien « Comment ça marche ») |
| Pied | Mention longue (ci-dessous) | min-h 44, padding 8 × `padX`, filet haut `hl`, bouclier **14** `fg3`, écart 10, texte 12 / 1,45 `fg3`. Clé `ForgeKeys.webMention` |

**Vitrine (A1).** Décor sans interaction, exclu de l'arbre sémantique
(`ExcludeSemantics`). Cadre de **540 × 440** (largeur au plus celle de la
colonne), radius **20**, fond `--hero` (ci-dessous), liseré intérieur 1 `hl`,
contenu découpé.

- **Planche** :
  - à (34, 44), tournée de **−7°** ;
  - 236 × 334, radius 3, ombre `0 18 40 rgba(25,30,37,.28)` et liseré
    `rgba(25,30,37,.08)` ;
  - le **papier** est blanc (`#ffffff`) et ses repères `#303441` dans les
    deux thèmes : c'est une feuille imprimée, pas l'interface ;
  - grille de 3 × 3 cartes jointives à (12, 18), sur 212 × 297, dans
    l'ordre : Kambal, Swords to Plowshares, Invasion of Tolvada, Skyclave
    Apparition, Sol Ring, Arcane Signet, Plains, Plains, Swamp ;
  - **16 repères de coupe** de 1 px `#303441` :
    - verticaux, 1 × 9, aux x = 12, 82,67, 153,33 et 224, à y = 6 et 318 ;
    - horizontaux, 8 × 1, aux y = 18, 117, 216 et 315, à x = 1 et 227 ;
  - « A4 · 1/3 » en mono 6,5 `#57617a`, à 10 du bord droit et 4 du bas.
- **Éventail**, cartes de 150 × 210, radius 9, pivot à (50 %, 115 %), ombre
  `0 14 30 rgba(25,30,37,.30)` :

  | Carte | Position | Rotation |
  |-------|----------|----------|
  | Skyclave Apparition | (214, 128) | −15° |
  | Swords to Plowshares | (262, 106) | −5° |
  | Kambal | (318, 100) | +5° |

- **Invasion of Tolvada** à (372, 96), même gabarit, +13°. Elle **se
  retourne** sur The Broken Sky, le verso de MOM 241 : rotation Y en
  perspective, cycle de **8 s** (recto de 0 à 36 %, verso de 50 à 86 %).
- **Pastilles**, h26, pilule `sf`, texte 12 w500 `fg1`, ombre
  `0 2 8 rgba(25,30,37,.15)` :
  - en bas à gauche, à (22, bas 18) : `ForgeIcons.scissors` `prt` et « A4 ·
    fond perdu · repères de coupe » ;
  - en haut à droite, à (droite 18, 18) : « MOM 241 » en mono 11 `prt`, puis
    « recto / verso ».
- **Entrée** : la planche monte, de 18 px plus bas et opacité 0 jusqu'à sa
  place, en **900 ms**, courbe `Cubic(.2, .7, .2, 1)`, une seule fois.
- **Animations coupées** (`MediaQuery.disableAnimationsOf`, qui reflète
  `prefers-reduced-motion` sur le web) : pas de montée, pas de retournement,
  Tolvada reste au recto. Aucun `Ticker` ne tourne.
- **Images** : URL **fixes** de `cards.scryfall.io`, version `normal`
  (constantes `webShowcase*`, table ci-dessous), passées au `ThumbnailImage`
  injecté.
  - On n'appelle pas `api.scryfall.com` pour un décor : le CDN d'images n'a
    pas de limite de débit.
  - Tant qu'une image n'est pas là, ou si elle échoue : un fond dessiné
    (dégradé 160° de `sf2` à `hl`), avec le nom de la carte centré, 11 `fg3`
    (7 sur la planche).

| Carte | Impression | URL `normal` (relevée le 2026-12-09) |
|-------|------------|--------------------------------------|
| Kambal, Profiteering Mayor | OTJ 211 | `https://cards.scryfall.io/normal/front/d/5/d53a775d-5898-41a8-b404-9b7d4721c6ba.jpg?1783911793` |
| Swords to Plowshares | WHO 212 | `https://cards.scryfall.io/normal/front/4/b/4bc8dea8-a6af-4bba-affa-92aca36a8413.jpg?1783914603` |
| Invasion of Tolvada | MOM 241 (recto) | `https://cards.scryfall.io/normal/front/0/0/00255899-aaaf-46c6-8037-bd0e3c06250c.jpg?1783916950` |
| The Broken Sky | MOM 241 (verso) | `https://cards.scryfall.io/normal/back/0/0/00255899-aaaf-46c6-8037-bd0e3c06250c.jpg?1783916950` |
| Skyclave Apparition | ZNR 39 | `https://cards.scryfall.io/normal/front/b/8/b83cfbaa-7890-4f6f-878b-4edb45677371.jpg?1783929406` |
| Sol Ring | C21 263 | `https://cards.scryfall.io/normal/front/4/c/4cbc6901-6a4a-4d0a-83ea-7eefa3b35021.jpg?1783927506` |
| Arcane Signet | C20 237 | `https://cards.scryfall.io/normal/front/1/4/1486170d-4ad3-4318-bf72-f948617d567f.jpg?1783931139` |
| Plains | OTJ 272 | `https://cards.scryfall.io/normal/front/c/f/cfe51d97-66f6-4ac3-b926-01ab7e4c5686.jpg?1783911771` |
| Swamp | OTJ 274 | `https://cards.scryfall.io/normal/front/3/b/3b383b16-8128-4d9e-a0d0-9b8ccc9ad6df.jpg?1783911770` |

**Fond `--hero`.** Dégradé dérivé de `pr`, porté par le widget
**`WebHeroBackground`** (un `BoxDecoration` ne tient qu'un dégradé). De bas en
haut :
1. la couleur de base ;
2. une radiale **elliptique** de 120 % × 90 % de la boîte, centrée à
   (85 %, 10 %), de `pr` en alpha α1 à transparent à 60 % ;
3. une radiale elliptique de 80 % × 70 %, centrée à (0 %, 100 %), de `pr` en
   alpha α2 à transparent à 70 %.

L'ellipse s'obtient avec un `RadialGradient` circulaire et un
`GradientTransform` d'échelle non uniforme.

| Thème | Base | α1 | α2 |
|-------|------|----|----|
| Clair | `#f1eefe` | 0,26 | 0,14 |
| Sombre | `#1f1d3a` | 0,42 | 0,22 |

Option `fadeToBg` (décor mobile) : un dégradé de transparent à `bg` sur les
90 derniers px.

**Étapes, version grande (A1).**
- Marges 0 × `padX`, 20 en bas.
- Trois cartes en rangées, écart 16, chaque carte d'au moins 220 de large :
  - on met *n* = min(3, ⌊(largeur + 16) / 236⌋) cartes par rangée ;
  - les cartes d'une rangée se partagent sa largeur ;
  - la dernière rangée s'étire elle aussi.

  On reproduit ainsi le `flex: 1 1 220px` de la maquette. À 1280, on a 3
  cartes sur une rangée. À 720 (largeur 664), on a 2 cartes, puis la
  troisième seule sur toute la largeur.
- Chaque carte : padding 14 × 16, radius 12, fond `sf`, bordure `hl`.
- Pastille du numéro : 28, `prbg`, chiffre mono 13 w600 `prt`, écart 12.
- Titre 14 w600 ; texte 13 / 1,45 `fg3` :

| N° | Titre | Texte |
|----|-------|-------|
| 1 | Collez votre decklist | Une carte par ligne : quantité, nom, (SET) et numéro. Un fichier .txt marche aussi. |
| 2 | Choisissez les impressions | Toutes les versions Scryfall de chaque carte, en HD, en français si vous voulez — ou vos propres designs. |
| 3 | Imprimez et découpez | Un PDF A4 avec fond perdu et repères de coupe, recto-verso possible. Les jetons sont ajoutés. |

**Mention.** Longue, pour l'ordinateur :

> Proxies pour un usage personnel — jouer entre amis, tester un deck —, pas
> pour la revente. Images et données : Scryfall. Magic: The Gathering est une
> marque de Wizards of the Coast ; proxyforge n'y est pas affilié.

Courte, pour le téléphone :

> Usage personnel, pas de revente. Images et données : Scryfall. Magic: The
> Gathering est une marque de Wizards of the Coast ; proxyforge n'y est pas
> affilié.

*Remplacée le 2026-12-20 par FT-130 (voir le journal de pivot).*

### Accueil, ordinateur, decklist collée (A3)

Une decklist est là dès que `state.hasDecklist` est vrai, qu'elle ait été
collée, tapée, déposée ou choisie (`FileDecklist`).

| Bloc | Copy figée | Contrat |
|------|------------|---------|
| Barre | — | Sans « Comment ça marche » |
| Titre replié | « **Votre decklist** » puis « prête — choisissez les impressions ou forgez directement » | h1 **22** w700, interlettrage −0,02 em ; à 10, en ligne de base, la ligne 13 `fg3`. Phrase et garanties retirées |
| Carte decklist | — | Écart de **14** au-dessus. Bordure 1 `pr` et anneau extérieur 1 `pr`. Champ h **230**, texte `fg2` |
| ↳ en-tête | Compte (AC-6), par exemple « 68 lignes, 71 cartes reconnues » | À droite, à la place du dépôt et de « Choisir un fichier… » : icône `checkCircle` `ok` 16, écart 6, 13 `fg2`, 8 de marge droite. Clé `ForgeKeys.webCountLine`. Le dépôt reste actif sur la carte |
| ↳ pied | « Aperçu des cartes » · « Forger » | Sans « Essayer avec un exemple ». Les deux boutons sont actifs quand `state.canForge` **et** qu'au moins une carte est reconnue |
| « Vos cartes » | « **Vos cartes** » · compte (AC-6) · « **Tout voir** » · note | Remplace la vitrine, mêmes 540 de large : padding 18 20 16, radius 20, fond `--hero`, liseré `hl`, écart 12. Clé `ForgeKeys.webYourCards`. Voir la mosaïque ci-dessous |
| Fil d'étapes | « Decklist collée » — « 2 Choisir les impressions — facultatif » — « 3 Forger, imprimer, découper » | Remplace les grandes étapes, clé `ForgeKeys.webStepTrail`, voir ci-dessous |
| Pied | Mention longue | Inchangé |

**Aucune carte reconnue.** Le texte n'est pas vide, mais le parseur ne
reconnaît aucune ligne. Sans planche dans la maquette, on décide ceci :
- l'en-tête montre l'icône d'alerte `wa` et « Aucune carte reconnue » ;
- le titre replié n'a pas de ligne « prête » ;
- « Aperçu des cartes », « Forger » et « Tout voir » sont **désactivés** :
  sinon `openPreview` passerait en phase `failed` (`NoCardRecognized`), un
  écran d'où le visiteur ne revient plus à l'accueil en éditant le champ ;
- « Vos cartes » affiche « 0 carte », sans pages, et une mosaïque vide.

**Bloc « Vos cartes ».**
- **En-tête** :
  - « Vos cartes » 15 w600 ;
  - le compte en mono 12 `fg3` ;
  - à droite, « Tout voir » 13 w500 `prt` → `cubit.openPreview`, clé
    `ForgeKeys.webSeeAll`.
- **Mosaïque** de 4 colonnes, écart 10. Au plus **8** tuiles `WebCardTile`,
  63:88, radius 8, dans l'ordre de `webMosaicEntries` (AC-6) :
  - image `thumbnailImage(webEntryImageUrl(entry))` quand l'URL existe ;
  - une ligne **sans extension** ne demande pas d'image : fond dessiné avec
    le nom. On évite ainsi `/cards/named`, plus limité en débit, et qui
    ignore la langue ;
  - pendant le chargement : fond `hl` traversé d'un reflet (1,6 s, en
    boucle ; fond `hl` seul si les animations sont coupées) ;
  - en cas d'échec : le fond dessiné avec le nom ;
  - quantité > 1 : pastille « ×4 » en mono 11 w500 `fg1` sur `sf`, bordure
    `hl`, radius 6, padding 0 × 5, à 5 du coin haut droit.
- **Note** sous la mosaïque, 13 / 1,45 `fg2` : « Chaque carte arrive de
  Scryfall dans l'impression de votre decklist. Pour en changer, ouvrez
  l'**Aperçu des cartes**. », avec « Aperçu des cartes » en w600.
- **Rythme des requêtes.**
  - La mosaïque et son compte suivent le texte **500 ms après la dernière
    modification**. On ne demande pas d'image pour une ligne en cours de
    frappe.
  - Une decklist qui apparaît d'un coup sur un champ vide (collage, fichier,
    exemple) est prise aussitôt.
  - Les tuiles demandent ensuite leur image l'une après l'autre, à **120 ms**
    d'intervalle (au plus 8 requêtes par seconde vers `api.scryfall.com`,
    sous sa limite de 10).
  - Une image déjà demandée (même URL) ne compte pas : elle est servie par le
    cache d'images de Flutter.
  - Les minuteries sont annulées au `dispose`.
- **Langue** : la mosaïque montre l'impression telle qu'écrite. Une ligne
  `[xx]` est affichée dans cette langue. Une ligne sans langue l'est en
  anglais, même si la langue préférée est autre ; c'est l'Aperçu qui montre
  la langue imprimée (journal).

**Fil d'étapes.**
- Marges 0 × `padX`, 18 en bas ; une ligne qui peut passer à la ligne, écart
  12, texte 13.
- Les trois étapes sont séparées par un trait de 24 × 1 `bd` :
  - « Decklist collée » : `checkCircle` `ok` 16, texte `fg2` ;
  - « Choisir les impressions » : pastille 20 `prbg` avec « 2 » en mono 11
    w600 `prt`, texte w500 `fg1`, suivi de « — facultatif » w400 `fg3` ;
  - « Forger, imprimer, découper » : pastille 20 `hl` avec « 3 » `fg2`, texte
    `fg3`.

### Accueil, ordinateur, exemple chargé (A4)

| Bloc | Copy figée | Contrat |
|------|------------|---------|
| « Essayer avec un exemple » | — | → `cubit.pasteText(webExampleDecklist)` |
| Bandeau | « ✦ Exemple chargé — remplacez-le par votre decklist quand vous voulez. » · « **Effacer** » | Sous l'en-tête de la carte : padding 8 8 8 16, fond `prbg`, filet bas `hl`, icône `ForgeIcons.sparkles` `prt`, texte 13 `fg1`, `ForgeGhostButton` h32 « Effacer » `prt` → `cubit.pasteText('')`. Clés `ForgeKeys.webExampleStrip`, `ForgeKeys.webClearExample` |
| Titre replié | « Votre decklist » puis « **exemple — prêt à essayer** » | — |
| Reste | — | État « prêt » (A3) |

Le bandeau s'affiche **si et seulement si** le texte de la decklist est
exactement `webExampleDecklist`. Une modification le fait disparaître. On n'a
pas d'état à garder dans le Cubit.

**Decklist d'exemple** (`webExampleDecklist`, 8 lignes, 25 cartes) :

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

Les huit impressions ont été vérifiées sur Scryfall le 2026-12-09 ; MOM 241
est une carte transformable, de verso The Broken Sky.

### Accueil, téléphone (< 720 px, écrans mobiles, `isWeb`)

Seul `MobileHomeScreen` change, et seulement avec `isWeb: true`. Le mobile
natif garde son écran à l'identique. **Arbre stable** comme sur ordinateur :
le champ ne change pas de parent entre « vide » et « rempli ». Le décor est
un fond sous tout l'écran, présent dans les deux états et simplement vide
avec une decklist. Le premier caractère tapé ne ferme donc pas le clavier.

| Bloc | Copy figée | Contrat |
|------|------------|---------|
| Décor d'accroche (A2) | — | Sans decklist et hors erreur. Derrière la barre et le haut du contenu, pleine largeur, h **250** depuis le haut de l'écran, fixe (ne défile pas). `WebHeroBackground(fadeToBg: true)` : fondu vers `bg` sur 90 px, sans bord ni ombre. Exclu de l'arbre sémantique, ne capte pas les touches (`IgnorePointer`). Trois cartes 78 × 109, radius 6, ombre `0 10 20 rgba(25,30,37,.28)`, calées sur le bord droit (table ci-dessous), images de la vitrine. Clé `MobileKeys.webHero` |
| Accroche | « **Vos proxies Magic, prêts à imprimer.** » / « Collez votre decklist, récupérez un PDF prêt à découper. » | Sans decklist et hors erreur : en tête du contenu, padding 6 0 4, écart 6. Largeur **228** à 390 px, et plus généralement largeur de l'écran − 162, entre 160 et 228, pour ne pas passer sur les cartes du décor. Titre 24 w700 / 1,15, interlettrage −0,02 em ; phrase 14 / 1,45 `fg2` |
| « DECKLIST » + « Coller » | inchangés | — |
| Champ | — | `MobileDecklistField`, avec deux paramètres nouveaux aux défauts natifs (`height` = 210, `highlighted` = false). Sur le web : h **150** sans decklist ; h **190** avec (150 avec l'exemple, pour laisser la place au bandeau). Avec decklist, bordure `pr` et anneau intérieur 1 `pr` |
| Compte | « 68 lignes, 71 cartes reconnues » | Avec decklist : sous le champ, `checkCircle` `ok` 16, écart 8, 13 `fg3`. Même règle « Aucune carte reconnue » que sur ordinateur. Clé `MobileKeys.webCountLine` |
| « Essayer avec un exemple » | — | Sans decklist et hors erreur : bouton tonal h **44**, pleine largeur, radius 12, 15 → `onText(webExampleDecklist)`. Clé `MobileKeys.webTryExample` |
| Bandeau exemple | « Exemple chargé — remplacez-le quand vous voulez. » · « Effacer » | Entre l'en-tête et le champ, même règle d'affichage que sur ordinateur : padding 4 4 4 12, radius 12, `prbg`, texte 13,5 / 1,35. « Effacer » : bouton fantôme h **44**, 14 `prt` → `onText('')`. Clés `MobileKeys.webExampleStrip`, `MobileKeys.webClearExample` |
| « VOS CARTES » | « VOS CARTES » · « 71 cartes » | Avec decklist et hors erreur : libellé de section, compte en mono 12 `fg3`, sans les pages. Bande de **5** vignettes 62 × 87, radius 6, écart 8 (`WebYourCards` compacte : mêmes règles de rythme, de chargement et d'échec). Clé `MobileKeys.webThumbs` |
| Lignes Sortie / Recto-verso / Jetons | inchangées | — |
| « Comment ça marche › » | « Comment ça marche » · « 3 étapes » | Sans decklist et hors erreur : ligne h52, fond `sf2`, bordure `hl`, radius 12, icône info `fg3`, libellé 15, valeur 14 `fg3`, chevron. Ouvre la feuille A2b. Clé `MobileKeys.webHowRow` |
| Erreur bloquante | inchangée | La carte d'erreur remplace les lignes (comme aujourd'hui). Pas de décor, d'accroche, de bouton exemple, de ligne d'explication ni de vignettes. Compte, mention et pied selon le texte |
| Note upscale | — | **Retirée** sur le web |
| Mention | Mention courte | Toujours, en bas du contenu : bouclier 14 `fg3`, écart 8, 12 / 1,45 `fg3`. Clé `MobileKeys.webMention` |
| Pied | « Forger » ; ou « Aperçu des cartes » + « Forger » | Sans decklist : « Forger » seul, pleine largeur, désactivé. Avec decklist : les deux boutons **côte à côte**, chacun la moitié de la largeur, écart 10, h **48**, padding horizontal 12 : « Aperçu des cartes » (`MobileSecondaryButton`, icône grille, 15 w500, clé `MobileKeys.previewCardsButton`) et « Forger » (`MobilePrimaryButton`, clé `MobileKeys.forgeButton`). Mêmes règles d'activation que sur ordinateur. Le mobile natif garde « Visualiser les cartes » empilé au-dessus de « Forger » |

Cartes du décor, avec leur écart au bord droit et au haut du décor :

| Carte | Bord droit | Haut | Rotation |
|-------|------------|------|----------|
| Swords to Plowshares | 66 | 58 | −14° |
| Kambal | 22 | 40 | −2° |
| Invasion of Tolvada | −22 (déborde) | 58 | +11° |

**Feuille « Comment ça marche » (A2b).**
- Feuille modale du bas (`showModalBottomSheet`), radius 20 en haut, fond
  `sf`, poignée 36 × 5 `bd`. Elle recouvre aussi le pied ; la maquette la
  pose au-dessus.
- Titre « Comment ça marche » 17 w600, avec « ✕ » 44 × 44 pour fermer. On la
  ferme aussi en la balayant vers le bas.
- Les trois étapes : pastille 28, titre 15 w600, texte 14 `fg3`.
- L'encart « CE QUE VOUS OBTENEZ » : marges 0 × 16, padding 14 × 16, radius
  12, fond `sf2`, bordure `hl`, libellé 12 en capitales, écart 9. Il liste
  cinq points, chacun avec son icône 16 `fg3` et un texte 13,5 / 1,4 `fg2` :

  | Icône (`ForgeIcons`) | Texte |
  |----------------------|-------|
  | `file` | Un PDF A4, 9 cartes par page, au format réel (63 × 88 mm). |
  | `scissors` | Fond perdu et repères de coupe, pour le massicot ou un plotter (silhouette). |
  | `layers` | Recto-verso possible, avec le dos de carte, retournement par le bord court. |
  | `card` | Les jetons de la decklist, détectés et ajoutés. |
  | `languages` | Les vraies impressions Scryfall, dans la langue choisie. |

- « Essayer avec un exemple », tonal h48, pleine largeur : charge l'exemple
  **et** ferme la feuille. Clé `MobileKeys.webHowSheetTry`. La feuille porte
  la clé `MobileKeys.webHowSheet`.

### Écran de chargement (7)

`web/index.html`, en HTML et CSS purs, sans image ni police externes.

- `<html lang="fr">`.
- Le corps contient `#pf-boot` (`role="status"`, `aria-live="polite"`) :
  - le logo en SVG inline, 56 px : carré `#7c5cf0` et 8 cellules `.pf-in` ;
  - « proxyforge » (`.pf-name`, 22 w600) ;
  - « **Préparation de l'atelier… La première visite prend quelques
    secondes.** » (`.pf-msg`, au plus 360 de large) ;
  - une barre indéterminée (`.pf-bar`) de 180 × 3, dont le curseur de 40 %
    traverse en **1,4 s**.
- Fond et couleurs :
  - clair : `#f8f9fc` / `#303441`, message `#57617a`, barre `#e1e7f2` ;
  - sombre, via `prefers-color-scheme: dark` : `#161a2b` / `#f8f9fc`,
    message `#aeb9cf`, barre `#303441`.
- Police `system-ui`. Animations coupées : barre pleine à 50 % d'opacité, sans
  mouvement.
- Les styles du `body` restent appliqués après le démarrage, et c'est voulu :
  le fond est celui de l'app, et la vue Flutter recouvre la page.

`web/flutter_bootstrap.js` (gabarit Flutter) :
- Il garde le chargement standard de Flutter 3.50 : `{{flutter_js}}`,
  `{{flutter_build_config}}`, puis `_flutter.loader.load` avec
  `serviceWorkerSettings: { serviceWorkerVersion:
  {{flutter_service_worker_version}} }` et `initializeEngine(config)` comme le
  gabarit par défaut.
- Avant de charger, il écoute l'événement **`flutter-first-frame`** de
  `window`, que le moteur émet une fois, au premier rendu. Alors seulement il
  retire `#pf-boot`. On n'utilise pas le retour de `runApp()` : il rend la
  main dès le premier `await` de `main()`, avant IndexedDB et avant la
  première image.
- Si le chargement échoue (la promesse de `load` est rejetée), `#pf-boot`
  reste, sa barre s'arrête et son message devient : « **proxyforge n'a pas pu
  démarrer dans ce navigateur. Rechargez la page, ou essayez un navigateur à
  jour.** »

### Copy interdite

| Libellé à proscrire | Pourquoi | Libellé retenu |
|---------------------|----------|----------------|
| « Impression en 745×1040 — l'upscale ×2 à ×4 se fait sur proxyforge Desktop » sur le web | Sans objet dans un navigateur, et sans action possible | (rien) |
| « Déposez une decklist .txt ici » (zone séparée) sur l'accueil web | Fondu dans l'en-tête du champ | « ou déposez un .txt » |
| « Visualiser les cartes » sur le web étroit | Le mot de l'utilisateur est « Aperçu des cartes » | « Aperçu des cartes » |
| « prête — … » quand aucune carte n'est reconnue | Faux | (pas de ligne) |
| Tutoiement | Le reste de l'app vouvoie | Vouvoiement |
| Toute mention « officiel », logo ou charte de Wizards of the Coast | Pas d'affiliation | Mention ci-dessus |

## Invariants de cohérence

- **Le web seul change.** Chaque nouveauté passe par `isWeb` : `ForgePage.isWeb`
  (FT-088, défaut `kIsWeb`) et `MobileForgePage.isWeb` (FT-086), transmis à
  `MobileHomeScreen.isWeb`. `webHome()` passe `isWeb: true` explicitement à
  `ForgePage`, pour que les tests VM de la racine web l'exercent. Avec
  `isWeb: false`, l'arbre du desktop natif et celui du mobile natif sont ceux
  d'avant FT-089. Les paramètres ajoutés aux widgets partagés
  (`MobileDecklistField`) ont pour défaut le comportement natif.
- Aucun nouvel état dans `ForgeCubit` :
  - l'exemple est un `pasteText` ;
  - le bandeau, les comptes, l'activation des boutons et la mosaïque se
    déduisent de `state.input.text`, de `state.settings` et de la phase ;
  - les seuls états locaux sont les minuteries de la mosaïque (500 ms,
    120 ms), dans un `State` de widget.
- Le champ de decklist reste **entier dans la fenêtre**, sans défilement, à
  1280 × 800, 720 × 800 et 390 × 844, vide comme rempli, avec les polices
  embarquées (Inter, JetBrains Mono).
- **Réseau** : rien de nouveau hors de Scryfall.
  - La vitrine et le décor mobile demandent 9 images fixes à
    `cards.scryfall.io`, sans limite de débit.
  - La mosaïque demande au plus 8 images par seconde à `api.scryfall.com`
    (`format=image`, redirigé vers `cards.scryfall.io`). Les deux réponses
    portent `Access-Control-Allow-Origin: *` (vérifié le 2026-12-09).
  - Aucune police ni image n'est demandée à une autre origine. Inter et
    JetBrains Mono sont déjà embarquées (EN-005).
- Les images passent par le `ThumbnailImage` injecté (`webThumbnail(files)` sur
  le web, une fausse image dans les tests). Il n'y a pas de `Image.network`
  direct. Chaque `Image` a un `errorBuilder` (fond dessiné), donc une image
  en échec ne remonte jamais d'erreur.
- Quand une animation est coupée, le décor reste à son état final (planche à
  sa place, Tolvada au recto), et aucun `Ticker` ne reste actif.
- Clair et sombre :
  - l'interface n'utilise que les jetons `ForgeColors`, plus `--hero` par
    thème ;
  - seuls le papier et les repères de la planche ont des couleurs fixes ;
  - les ombres sont des `rgba` fixes, comme dans la maquette.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| Texte de decklist | `input.text` | vide ou blanc | Accueil « première visite » (A1 / A2) | `web_home_test.dart`, `mobile_web_home_test.dart` |
| Texte de decklist | `input` | `PastedDecklist` ou `FileDecklist` | État « prêt » (A3), identique dans les deux cas | `web_home_test.dart` |
| Texte de decklist | `input.text` | égal à `webExampleDecklist` | État « prêt » + bandeau « Exemple chargé » (A4) | idem |
| Résultat du parseur | `entries` | vide, texte non vide | « Aucune carte reconnue » avec l'alerte `wa`, pas de ligne « prête », boutons désactivés, « 0 carte » | `web_formats_test.dart`, `web_home_test.dart` |
| Comptes | lignes, cartes | 1 | « 1 ligne, 1 carte reconnue » | `web_formats_test.dart` |
| Entrée de la mosaïque | `setCode` + `number` | présents | URL `cards/<set>/<numéro>[/<langue>]` (segments encodés : `★`, `†`) | `web_formats_test.dart` |
| Entrée de la mosaïque | `setCode` | absent | Pas d'URL (`null`) : fond dessiné avec le nom | `web_formats_test.dart` |
| Entrée de la mosaïque | `lang` | `[fr]` etc. | Segment `/<code>` | `web_formats_test.dart` |
| Entrée de la mosaïque | `lang` | absente, langue préférée autre que l'anglais | Anglais (journal) | `web_formats_test.dart` |
| Entrée de la mosaïque | `design` / `designId` | design perso | Image Scryfall de l'impression de la ligne ; le design reste dans Mes designs | `web_formats_test.dart` |
| Entrée de la mosaïque | `back` | paire `A // B` (FT-023) | Recto seul | `web_formats_test.dart` |
| Entrées en double | même extension, numéro et langue (ou, sans extension, même nom en minuscules et même langue) | plusieurs lignes | Une tuile, quantités additionnées, nom de la première ligne | `web_formats_test.dart` |
| Section `// Jetons` | `section` | `tokens` | Comptée et montrée comme les autres lignes | `web_formats_test.dart` |
| Nombre de pages | `PrintSettings` | A4, A3, Letter, Tabloid ; fond perdu ; découpe | `ceil(cartes / perPage)` de `PrintPlanner.grid`, suivi de « page(s) » et de `paper.label`. C'est une **estimation** des rectos de la decklist, sans jetons auto ni versos | `web_formats_test.dart` |
| Nombre de cartes | 0 | — | « 0 carte », sans pages | `web_formats_test.dart` |
| Phase | `ForgePhase` | `running` | « Réglages » désactivé | `web_home_test.dart` |
| Aperçu | `preview.zoom` / `preview.crop` | ouverts | « Réglages » désactivé | `web_home_test.dart` |
| Phase | `preview`, `done` | Réglages ouverts puis fermés | La phase et son contenu sont intacts | `web_home_test.dart` |
| Phase | `failed`, ≥ 720 px | — | Écran d'erreur actuel (zone de dépôt compacte, champ, `ErrorCard`, « Forger ») **sans** la rangée Échelle · Modèle | `web_home_test.dart` |
| Phase | `failed`, < 720 px | — | Écran actuel ; sans décor, accroche, bouton exemple, ligne d'explication ni vignettes ; sans note upscale | `mobile_web_home_test.dart` |
| Phase | `preview`, `running`, `done` | — | Écrans actuels sous la barre web (FT-090 les nettoie) | `web_home_test.dart` |
| Largeur de la fenêtre | ≥ 1080 px (largeur utile ≥ 1000) | — | Deux colonnes | `web_home_test.dart` (1079 / 1080) |
| Largeur de la fenêtre | 720 à 1079 px | — | Une colonne, vitrine dessous | `web_home_test.dart` |
| Largeur de l'écran | < 390 px (téléphone) | — | Accroche rétrécie (écran − 162, au moins 160) | `mobile_web_home_test.dart` |
| Préférence d'animation | `disableAnimations` | vrai | Ni montée, ni retournement, ni reflet ; `pumpAndSettle` se termine | `web_home_test.dart` |

## Persistance / offline

`N/A` : rien n'est stocké. Les images de la vitrine et de la mosaïque
passent par le cache d'images de Flutter et celui du navigateur, le temps de
la visite. Sans réseau, les tuiles gardent leur fond dessiné avec le nom.

## Critères d'acceptation

- [x] **AC-1 — Barre de l'app web.**
  - Sur le web au-dessus de 720 px, `ForgePage` affiche `WebAppBar` à la
    place de `BrandBar`, **dans toutes les phases**.
  - « Comment ça marche » ne s'affiche qu'en phase idle, sans decklist. Il
    fait défiler jusqu'aux étapes.
  - « Réglages » appelle `openSettings`. Il est désactivé pendant un run et
    quand la vue grande carte ou le cadrage est ouvert.
  - Ouvrir puis fermer les Réglages depuis l'Aperçu ou le Terminé rend la
    phase intacte.
  - Sur le desktop natif, `BrandBar` est inchangée.

- [x] **AC-2 — Accueil ordinateur, première visite (A1).**
  - En phase idle sans decklist, `ForgePage(isWeb: true)` affiche, dans
    l'ordre du contrat :
    - le titre et la phrase ;
    - la carte decklist (en-tête avec dépôt et « Choisir un fichier… »,
      champ, pied avec « Essayer avec un exemple », « Aperçu des cartes » et
      « Forger » désactivés) ;
    - les garanties, la vitrine, les étapes, la mention.
  - Ne sont **pas** montés : `DropZone`, `OrDivider`, `SettingsRow` ni
    `EngineIndicator`.
  - Le dépôt d'un fichier sur la carte appelle `loadFile`. « Choisir un
    fichier… » appelle `pickFile`.
  - Deux colonnes à partir de 1080 px de fenêtre, une seule en dessous. Les
    étapes se rangent par 3, ou par 2 puis 1.
  - À 1280 × 800 et à 720 × 800, la carte decklist tient entière dans la
    fenêtre sans défilement ; à 1280 × 800, le pied aussi. C'est vérifié
    avec les polices embarquées.
  - Aucune erreur de débordement, avec les polices embarquées comme avec la
    police de test.
  - Le premier caractère tapé garde le focus dans le champ.

- [x] **AC-3 — Vitrine.**
  - Ses neuf images de la planche, ses trois cartes de l'éventail et les deux
    faces de Tolvada sont demandées au `ThumbnailImage` injecté, aux URL fixes
    du contrat.
  - Une image en échec laisse le fond dessiné avec le nom, sans erreur
    remontée.
  - La vitrine est exclue de l'arbre sémantique.
  - Avec les animations, la planche monte une fois (900 ms) et Tolvada se
    retourne en boucle (8 s).
  - Sans les animations, aucun `Ticker` n'est actif : un `pumpAndSettle` se
    termine.

- [x] **AC-4 — Accueil ordinateur, decklist collée (A3).**
  - Avec une decklist, l'accroche se replie en « Votre decklist » avec la
    ligne « prête — … ».
  - La carte prend sa bordure `pr` et son champ de 230.
  - L'en-tête affiche le compte (AC-6) à la place du dépôt. Le dépôt reste
    actif.
  - « Essayer avec un exemple » disparaît. « Aperçu des cartes » et
    « Forger » sont actifs si `canForge` et au moins une carte reconnue, et
    appellent `openPreview` et `forge`. Sans carte reconnue, ils sont
    désactivés comme « Tout voir », et la ligne « prête » disparaît.
  - « Vos cartes » remplace la vitrine :
    - compte « N cartes · P pages A4 » ;
    - au plus 8 tuiles dans l'ordre de `webMosaicEntries`, avec pastille de
      quantité au-delà de 1 ;
    - fond pendant le chargement et en cas d'échec ;
    - pas de requête pour une ligne sans extension ;
    - « Tout voir » appelle `openPreview`.
  - La mosaïque et son compte suivent le texte 500 ms après la dernière
    modification. Une decklist qui apparaît sur un champ vide est prise
    aussitôt.
  - Les tuiles demandent leur image à 120 ms d'intervalle. Les minuteries
    sont annulées au `dispose`.
  - Le fil d'étapes remplace les grandes étapes. La mention reste.

- [x] **AC-5 — Exemple (A4).**
  - « Essayer avec un exemple » appelle `pasteText(webExampleDecklist)`.
  - Le bandeau « Exemple chargé » s'affiche si et seulement si le texte vaut
    exactement l'exemple. La ligne devient alors « exemple — prêt à
    essayer ».
  - « Effacer » appelle `pasteText('')` et ramène à A1.
  - Le compte de l'exemple est « 8 lignes, 25 cartes reconnues ».
  - Sa mosaïque montre Kambal, Swords to Plowshares, Invasion of Tolvada,
    Skyclave Apparition, Sol Ring, Arcane Signet, Plains ×11 et Swamp ×8.
  - Le compte de la mosaïque est « 25 cartes · 3 pages A4 » avec les réglages
    web par défaut (A4, fond perdu 1 mm : 3 × 3, 9 cartes par feuille).

- [x] **AC-6 — Formats et URL (fonctions pures).** Dans `web_formats.dart` :
  - `webCountLine(DecklistParseResult)` :
    - « *L* ligne(s), *C* carte(s) reconnue(s) », où *L* est le nombre
      d'entrées et *C* la somme des quantités, avec singulier et pluriel ;
    - « Aucune carte reconnue » sans entrée.
  - `webCardsMeta(int cards, PrintSettings print, {required bool pages})` :
    « 71 cartes » ; avec `pages` et des cartes, « 71 cartes · 8 pages A4 ».
    Les pages valent `ceil(cards / PrintPlanner.grid(...).perPage)`, avec
    « 1 page » au singulier et `print.paper.label` (A4, A3, Letter, Tabloid).
    À 0 carte : « 0 carte », sans pages.
  - `webCardImageUrl(String set, String number, {String? lang, bool back = false})`
    → `https://api.scryfall.com/cards/<set>/<numéro>[/<lang>]?format=image&version=normal[&face=back]`.
    Les segments sont encodés (`★`, `†`).
  - `webEntryImageUrl(DeckEntry)` :
    - avec extension et numéro, `webCardImageUrl(setCode, number, lang:
      lang?.code)` ;
    - sans extension, `null`.
  - `webMosaicEntries(DecklistParseResult, int max)` donne au plus *max*
    entrées :
    - dans l'ordre de la decklist ;
    - fusionnées par extension, numéro et langue, ou, sans extension, par nom
      en minuscules et langue ;
    - avec les quantités additionnées et le nom de la première ligne ;
    - recto seul pour une paire.

- [x] **AC-7 — Accueil téléphone (A2, A2b, A3 · tél., A4 · tél.).**
  - `MobileHomeScreen(isWeb: true)` reçoit le `thumbnailImage` de
    `MobileForgePage`.
  - Sans decklist, il affiche le décor `--hero` (trois cartes, exclu de
    l'arbre sémantique, ignoré au toucher), l'accroche, « Essayer avec un
    exemple » et « Comment ça marche › ». Le pied ne contient que « Forger »,
    désactivé.
  - La ligne « Comment ça marche › » ouvre la feuille A2b. Son « Essayer
    avec un exemple » charge l'exemple et la ferme.
  - Avec une decklist :
    - pas de décor ni d'accroche ;
    - le compte sous le champ ;
    - « VOS CARTES » avec 5 vignettes ;
    - au pied, « Aperçu des cartes » et « Forger », côte à côte, h48.
  - Avec l'exemple, le bandeau et « Effacer » s'affichent.
  - En phase `failed`, on voit la carte d'erreur sans les blocs d'accueil.
  - Le web n'affiche jamais la note upscale. La mention courte est toujours
    là.
  - Le premier caractère tapé garde le focus dans le champ.
  - Avec `isWeb: false`, l'écran est celui d'avant : les tests existants de
    `MobileHomeScreen` passent sans modification.
  - À 390 × 844, le champ tient entier dans l'écran, vide et rempli, avec les
    polices embarquées.

- [x] **AC-8 — Écran de chargement.**
  - `web/index.html` contient `#pf-boot`, avec le logo SVG inline, le nom, le
    message figé et la barre. On y trouve les styles clair et sombre, la
    règle `prefers-reduced-motion` et `lang="fr"`.
  - On n'y trouve aucune URL `http(s)` hors commentaires, ni `<link>` vers une
    police.
  - `web/flutter_bootstrap.js` garde le gabarit standard (jetons
    `{{flutter_js}}`, `{{flutter_build_config}}`,
    `{{flutter_service_worker_version}}`, `_flutter.loader.load`,
    `initializeEngine`). Il retire `#pf-boot` sur `flutter-first-frame` et
    affiche le message d'échec si `load` est rejeté.
  - `flutter build web` produit un `index.html` et un `flutter_bootstrap.js`
    qui les contiennent, jetons remplacés.

- [x] **AC-9 — Erreur bloquante, ordinateur.**
  - En phase `failed`, sur le web, on garde l'écran d'erreur actuel : zone de
    dépôt compacte, champ, `ErrorCard` et « Forger ».
  - La rangée `SettingsRow` et `EngineIndicator` n'y sont pas. On atteint les
    Réglages par la barre.

- [x] **AC-10 — Zéro régression.**
  - `dart format --set-exit-if-changed .` propre, `flutter analyze` sans
    nouvel avertissement, `flutter test` vert.
  - `flutter build web --release --no-web-resources-cdn` et
    `flutter build macos` réussissent.
  - Les tests existants de `ForgePage` (desktop natif) et de
    `MobileHomeScreen` (natif) passent sans modification.
  - Les tests web existants qui montent l'accueil ont le droit d'être
    adaptés : on leur coupe les animations ou on leur injecte de fausses
    vignettes, sans changer ce qu'ils vérifient. Chaque adaptation est
    consignée au journal. Ces tests sont :
    - `test/app/web_layout_test.dart`, « Resizing swaps… », qui monte
      `webHome()` puis fait `pumpAndSettle` ;
    - `test/features/forge/presentation/web_seams_test.dart`, les tests
      FT-088 qui montent `ForgePage(isWeb: true)` en idle ;
    - tout autre test que la suite révèle.

- [x] **AC-11 — Essai réel.** Build release servi en local, dans le panneau
  navigateur.
  1. À 1280 × 800, en clair puis en sombre : A1 conforme à la maquette, avec
     la planche qui monte et Tolvada qui se retourne. La carte decklist et le
     pied sont visibles sans défiler.
  2. À 720 × 800 : une seule colonne. La carte decklist reste entière, et la
     vitrine vient au défilement.
  3. « Essayer avec un exemple » : bandeau, « 8 lignes, 25 cartes
     reconnues », mosaïque de l'exemple. « Tout voir » ouvre l'Aperçu. On y
     ouvre et ferme les Réglages, puis on revient. « Effacer » ramène à A1.
  4. Coller `refs/proxyforge/deck-test.txt` : état A3, mosaïque chargée,
     puis « Forger » jusqu'au Terminé.
  5. À 390 × 844 : A2, feuille « Comment ça marche », exemple, A4 · tél.
  6. Au premier chargement (cache vidé), l'écran de chargement est visible,
     puis retiré au premier rendu, sans page blanche entre les deux.
  7. Seules l'origine locale, `api.scryfall.com` et `cards.scryfall.io` sont
     contactées, sans réponse 429. La console ne montre aucune erreur non
     gérée. Captures dans les preuves.

## Cible de convergence

### Architecture cible

- `lib/features/forge/presentation/web/` (nouveau dossier) :
  - `web_formats.dart` : copy, exemple, URL fixes de la vitrine, fonctions
    pures de l'AC-6 ;
  - `web_hero.dart` : `WebHeroBackground` ;
  - `web_app_bar.dart` : `WebAppBar` ;
  - `web_home_view.dart` : `WebHomeView`, l'accueil ordinateur (A1, A3, A4) ;
  - `web_decklist_field.dart` : `WebDecklistField` ;
  - `web_showcase.dart` : `WebShowcase` (planche, éventail, retournement) ;
  - `web_card_tile.dart` : `WebCardTile`, une tuile avec image, fond dessiné
    et pastille, partagée par la vitrine, la mosaïque, le décor et les
    vignettes mobiles ;
  - `web_your_cards.dart` : `WebYourCards` (mosaïque, minuteries) ;
  - `web_steps.dart` : `WebSteps` (grandes, feuille) et `WebStepTrail` ;
  - `web_mention.dart` : `WebMention` (longue et courte) ;
  - `web_how_sheet.dart` : `WebHowSheet.show` (A2b).
- `ForgePage` :
  - sur le web, `WebAppBar` à la place de `BrandBar` ;
  - la phase idle monte `WebHomeView` sans l'enveloppe à marges ;
  - en phase `failed`, pas de `SettingsRow`.
- `MobileHomeScreen` : `isWeb`, `thumbnailImage`. Le décor, l'accroche, le
  bouton exemple, la ligne et la feuille d'explication, les vignettes, la
  mention et le pied côte à côte n'existent qu'avec `isWeb`.
- `MobileDecklistField` : `height` et `highlighted`, aux défauts natifs.
- `forge_buttons.dart` : `ForgeTonalButton` (h36 `prbg` / `prt`) et
  `ForgeGhostButton` (h32 transparent), partagés.
- `forge_icons.dart` : `sparkles` (`auto_awesome_outlined`), `scissors`
  (`content_cut`), `shield` (`shield_outlined`), `layers`
  (`layers_outlined`), `languages` (`translate`), `file`
  (`insert_drive_file_outlined`), s'ils manquent.
- `web/index.html`, `web/flutter_bootstrap.js`.

### Reliquats / dépréciations

- Aucun. `DropZone`, `DecklistField`, `OrDivider`, `SettingsRow` et
  `BrandBar` restent pour le desktop natif et l'écran d'erreur.

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| AC-6 | Présentation (pur) | `lib/features/forge/presentation/web/web_formats.dart` | Nouveau |
| AC-2 → AC-5 | Présentation | `web_home_view.dart`, `web_decklist_field.dart`, `web_showcase.dart`, `web_card_tile.dart`, `web_your_cards.dart`, `web_steps.dart`, `web_mention.dart`, `web_hero.dart` | Nouveaux |
| AC-1 | Présentation | `web_app_bar.dart` | Nouveau |
| AC-1, AC-2, AC-9 | Présentation | `lib/features/forge/presentation/forge_page.dart` | Barre web, idle délégué, `failed` sans `SettingsRow` sur le web |
| AC-2 | Présentation | `widgets/forge_buttons.dart`, `theme/forge_icons.dart` | Boutons tonal et fantôme, icônes |
| AC-1 → AC-5 | Présentation | `forge_keys.dart` | Clés `web*` |
| AC-7 | Présentation | `mobile/screens/mobile_home_screen.dart`, `mobile/mobile_forge_page.dart`, `mobile/widgets/mobile_decklist_field.dart`, `mobile/widgets/mobile_buttons.dart`, `web/web_how_sheet.dart`, `mobile/mobile_keys.dart` | `isWeb`, `thumbnailImage`, blocs web, champ paramétré ; bouton secondaire : `fontSize`, libellé sur une ligne |
| AC-1 | App | `lib/app/web_home.dart` | `ForgePage(isWeb: true, …)` |
| AC-8 | Web | `web/index.html`, `web/flutter_bootstrap.js` (nouveau) | Écran de chargement |
| AC-10 | Tests | `test/app/web_layout_test.dart`, `test/features/forge/presentation/web_seams_test.dart` | Adaptations consignées |
| — | Docs | `agents/architecture/overview.md` (section Web), README (section web) | Accueil web |

### API figée (P3)

```dart
// lib/features/forge/presentation/web/web_formats.dart
const String webHeroTitle = 'Vos proxies Magic, prêts à imprimer.';
const String webHeroLine =
    'Collez votre decklist, récupérez un PDF prêt à imprimer et à découper.';
const String webHeroLineMobile =
    'Collez votre decklist, récupérez un PDF prêt à découper.';
const String webReadyTitle = 'Votre decklist';
const String webReadyLine =
    'prête — choisissez les impressions ou forgez directement';
const String webExampleReadyLine = 'exemple — prêt à essayer';
const String webDropLead = 'ou déposez un ';   // suivi de « .txt » en mono
const String webDropExt = '.txt';
const String webChooseFileLabel = 'Choisir un fichier…';
const String webDecklistPlaceholder =
    '1 Kambal, Profiteering Mayor (OTJ) 211\n4 Lightning Bolt (2ED) 162\n…\n\n'
    'Une carte par ligne : quantité, nom, (SET) et numéro.';
const String webTryExampleLabel = 'Essayer avec un exemple';
const String webExampleLoaded =
    'Exemple chargé — remplacez-le par votre decklist quand vous voulez.';
const String webExampleLoadedMobile =
    'Exemple chargé — remplacez-le quand vous voulez.';
const String webClearLabel = 'Effacer';
const List<String> webGuarantees = [
  'Gratuit, rien à installer',
  'Vraies impressions Scryfall en HD, en français si vous voulez',
  'Seul Scryfall est contacté',
];
const String webHowItWorksLabel = 'Comment ça marche';
const String webHowStepsValue = '3 étapes';
const List<(String, String)> webSteps = [ /* 3 (titre, texte) du contrat */ ];
const String webDeliverablesTitle = 'CE QUE VOUS OBTENEZ';
const List<String> webDeliverables = [ /* 5 textes du contrat */ ];
const String webYourCardsTitle = 'Vos cartes';
const String webYourCardsMobileTitle = 'VOS CARTES';
const String webSeeAllLabel = 'Tout voir';
const String webYourCardsNoteLead =
    "Chaque carte arrive de Scryfall dans l'impression de votre decklist. "
    "Pour en changer, ouvrez l'";
const String webYourCardsNoteStrong = 'Aperçu des cartes';
const String webYourCardsNoteTail = '.';
const String webPreviewCardsLabel = 'Aperçu des cartes';
const String webTrailPasted = 'Decklist collée';
const String webTrailChoose = 'Choisir les impressions';
const String webTrailOptional = '— facultatif';
const String webTrailForge = 'Forger, imprimer, découper';
const String webNoCardRecognized = 'Aucune carte reconnue';
const String webMentionLong = /* mention longue du contrat */;
const String webMentionShort = /* mention courte du contrat */;
const String webExampleDecklist = /* 8 lignes du contrat, '\n', sans fin de ligne finale */;

/// Une carte de la vitrine : nom affiché, URL fixe `normal`.
typedef WebShowcaseCard = ({String name, Uri image});
const List<WebShowcaseCard> webShowcaseSheet;  // 9, ordre de la planche
const List<WebShowcaseCard> webShowcaseFan;    // Skyclave, Swords, Kambal
const WebShowcaseCard webShowcaseFlipFront;    // Invasion of Tolvada
const WebShowcaseCard webShowcaseFlipBack;     // The Broken Sky
const List<WebShowcaseCard> webShowcaseMobile; // Swords, Kambal, Tolvada
// (des `final` si `Uri` ne se prête pas au const : `Uri.parse` n'est pas const)

String webCountLine(DecklistParseResult result);
String webCardsMeta(int cards, PrintSettings print, {required bool pages});
Uri webCardImageUrl(String set, String number, {String? lang, bool back = false});
Uri? webEntryImageUrl(DeckEntry entry);            // null : ligne sans extension
List<DeckEntry> webMosaicEntries(DecklistParseResult result, int max);

// web_hero.dart
class WebHeroBackground extends StatelessWidget {
  const WebHeroBackground({super.key, this.child, this.radius,
      this.fadeToBg = false});
}

// web_app_bar.dart
class WebAppBar extends StatelessWidget {
  const WebAppBar({super.key, required this.padX, required this.onSettings,
      this.onHowItWorks});
  static const double height = 60;
  final double padX;
  final VoidCallback? onSettings;    // null → désactivé
  final VoidCallback? onHowItWorks;  // null → lien absent
}

// web_home_view.dart — phase idle, ≥ 720 px
class WebHomeView extends StatefulWidget {
  const WebHomeView({super.key, required this.state, required this.thumbnailImage,
      required this.onText, required this.onFile, required this.onPickFile,
      required this.onPreview, required this.onForge, required this.stepsKey,
      this.focusNode});
  // onFile(name, text) ; stepsKey : GlobalKey du bloc des étapes (lien de la barre)
}

// web_decklist_field.dart
class WebDecklistField extends StatefulWidget {
  const WebDecklistField({super.key, required this.text, required this.height,
      required this.onChanged, this.focusNode});
}

// web_showcase.dart
class WebShowcase extends StatefulWidget {
  const WebShowcase({super.key, required this.thumbnailImage,
      required this.animate});   // animate = !MediaQuery.disableAnimationsOf
  final bool animate;
}

// web_card_tile.dart
class WebCardTile extends StatelessWidget {
  const WebCardTile({super.key, required this.name, required this.image,
      this.qty = 1, this.radius = 8, this.nameSize = 11});
  final ImageProvider? image; // null : fond dessiné seul
}

// web_your_cards.dart
class WebYourCards extends StatefulWidget {
  const WebYourCards({super.key, required this.text, required this.print,
      required this.thumbnailImage, this.onSeeAll, this.compact = false});
  // compact : bande mobile de 5, sans pages ni « Tout voir »
  static const Duration debounce = Duration(milliseconds: 500);
  static const Duration stagger = Duration(milliseconds: 120);
}

// web_how_sheet.dart
abstract final class WebHowSheet {
  static Future<void> show(BuildContext context, {required VoidCallback onTryExample});
}

// forge_buttons.dart
class ForgeTonalButton extends StatelessWidget { /* label, icon, onPressed, height = 36 */ }
class ForgeGhostButton extends StatelessWidget { /* label, icon, onPressed, color, height = 32 */ }

// MobileHomeScreen : nouveaux paramètres
final bool isWeb;                       // défaut false
final ThumbnailImage? thumbnailImage;   // requis si isWeb (assert)

// MobileDecklistField : nouveaux paramètres
final double height;      // défaut 210 (natif)
final bool highlighted;   // défaut false ; true : bordure pr + anneau intérieur
```

Clés nouvelles :
- `ForgeKeys` : `webAppBar`, `webSettings`, `webHowItWorks`, `webDropTarget`,
  `webTryExample`, `webChooseFile`, `webExampleStrip`, `webClearExample`,
  `webCountLine`, `webShowcase`, `webYourCards`, `webSeeAll`, `webSteps`,
  `webStepTrail`, `webStepCard` (chaque carte des grandes étapes),
  `webMention`.
- `MobileKeys` : `webHero`, `webHeroTitle` (bloc de l'accroche), `webTryExample`, `webExampleStrip`,
  `webClearExample`, `webHowRow`, `webHowSheet`, `webHowSheetTry`,
  `webThumbs`, `webCountLine`, `webMention`.

## Précédents réutilisés

| Mécanisme | Précédent | Réutilisé tel quel / étendu / aucun |
|-----------|-----------|--------------------------------------|
| Bascule web / natif | `ForgePage.isWeb` (FT-088), `MobileForgePage.isWeb` (FT-086) | Étendu |
| Vignettes injectées | `ThumbnailImage`, `webThumbnail(files)` (EN-005 AC-7) | Tel quel |
| Dépôt d'un `.txt` | `DropZone._onDragDone` (`desktop_drop`) | Repris sur la carte decklist |
| Champ synchronisé avec le Cubit | `DecklistField` (`didUpdateWidget`) | Repris dans `WebDecklistField` |
| Parseur | `DecklistParser().parse` | Tel quel |
| Grille d'une feuille | `PrintPlanner.grid` (`gridIndication`) | Tel quel |
| Logo | `ProxyforgeMark` (FT-039) | Tel quel, cellules `bg` |
| Lignes et boutons mobiles | `MobileNavRow`, `MobilePrimaryButton`, `MobileSecondaryButton`, `MobileFooter` | Tels quels |
| Simulation d'un dépôt dans les tests | `tester.widget<DropTarget>(…).onDragDone!` (`web_seams_test.dart`) | Tel quel |

## Scénarios BDD de cadrage

### Couche présentation pure (formats)

```gherkin
Feature: web_formats

  Scenario: AC-6 - Count line
    Given the parse of the example decklist
    Then webCountLine reads "8 lignes, 25 cartes reconnues"

  Scenario: AC-6 - Count line, singular
    Given the parse of "1 Sol Ring (C21) 263"
    Then webCountLine reads "1 ligne, 1 carte reconnue"

  Scenario: AC-6 - Nothing recognised
    Given the parse of "bonjour"
    Then webCountLine reads "Aucune carte reconnue"

  Scenario: AC-6 - Cards and pages
    Given 71 cards and A4 with 1 mm of bleed (9 per sheet)
    Then webCardsMeta with pages reads "71 cartes · 8 pages A4"
    And without pages reads "71 cartes"
    And 1 card in A3 reads "1 carte · 1 page A3"
    And 0 card reads "0 carte"

  Scenario: AC-6 - Other papers use their label
    Given 10 cards on Letter, then on Tabloid
    Then webCardsMeta ends with the paper label of each

  Scenario: AC-6 - Image URL of a printing
    Then webCardImageUrl("mom", "241", back: true) is
      "https://api.scryfall.com/cards/mom/241?format=image&version=normal&face=back"
    And webEntryImageUrl of "1 Sol Ring (C21) 263 [fr]" is
      "https://api.scryfall.com/cards/c21/263/fr?format=image&version=normal"

  Scenario: AC-6 - The collector number is encoded
    Then webEntryImageUrl of a line numbered "1052★" encodes the star in the path

  Scenario: AC-6 - A name-only line has no image URL
    Then webEntryImageUrl of "1 Lightning Bolt" is null

  Scenario: AC-6 - A pair line shows its front, a custom design its printing
    Then webEntryImageUrl of "2 Treasure (TAFR) 15 // Soldier (TMKC) 3" is the TAFR 15 URL
    And webEntryImageUrl of "1 Lightning Bolt (2ED) 162 [perso: Bolt alter]" is the 2ED 162 URL

  Scenario: AC-6 - Mosaic entries merge duplicates and keep order
    Given "2 Sol Ring (C21) 263", "1 Plains (OTJ) 272", "1 Sol Ring (C21) 263"
    Then webMosaicEntries with max 8 gives Sol Ring ×3 then Plains ×1

  Scenario: AC-6 - Same printing in two languages makes two tiles
    Given "1 Sol Ring (C21) 263" and "1 Sol Ring (C21) 263 [fr]"
    Then webMosaicEntries gives two entries

  Scenario: AC-6 - Token section lines count like the others
    Given a decklist with a "// Jetons" section holding one token
    Then webMosaicEntries includes the token

  Scenario: AC-6 - Mosaic entries stop at max
    Given 12 distinct cards
    Then webMosaicEntries with max 5 gives the first 5
```

### Couche présentation (ordinateur)

Tous ces tests chargent Inter et JetBrains Mono (`FontLoader`, `setUpAll`).

```gherkin
Feature: Web app bar

  Scenario: AC-1 - The web page shows the web bar, not the brand bar
    Given ForgePage with isWeb true in the idle phase
    Then WebAppBar is shown and BrandBar is not

  Scenario: AC-1 - The native desktop keeps the brand bar
    Given ForgePage with isWeb false
    Then BrandBar is shown and WebAppBar is not

  Scenario: AC-1 - « Comment ça marche » only on the empty home
    Given the web home without a decklist
    Then « Comment ça marche » is shown
    When a decklist is pasted
    Then it is not shown

  Scenario: AC-1 - « Comment ça marche » scrolls to the steps
    Given the web home at 720 × 800
    When « Comment ça marche » is tapped
    Then the steps are inside the viewport

  Scenario: AC-1 - « Réglages » opens the settings, not during a run
    Given the web home
    When « Réglages » is tapped
    Then the settings panel is open
    Given a running forge
    Then « Réglages » is disabled

  Scenario: AC-1 - « Réglages » is disabled while the zoom or the crop is open
    Given the preview with the card zoom open
    Then « Réglages » is disabled

  Scenario: AC-1 - Settings opened from the preview leave it intact
    Given the preview with a changed printing
    When « Réglages » is tapped and the settings are closed
    Then the phase is still preview with the same printing

Feature: Web home, first visit (A1)

  Scenario: AC-2 - The blocks of the first visit
    Given the web home without a decklist, 1280 × 800
    Then the title, the line, the decklist card, the example button,
      the three guarantees, the showcase, the three steps and the long mention are shown
    And DropZone, OrDivider, SettingsRow and EngineIndicator are not
    And « Aperçu des cartes » and « Forger » are disabled

  Scenario: AC-2 - The decklist card fits without scrolling
    Given the web home without a decklist at 1280 × 800, then at 720 × 800
    Then the decklist card is entirely inside the viewport
    And at 1280 × 800 the mention is inside the viewport too

  Scenario: AC-2 - No overflow, whatever the width
    Given the web home at 720, 900, 1079, 1080 and 1440 px, empty then with the example
    Then no overflow error is reported

  Scenario: AC-2 - Two columns from 1080 px, one below
    Given the web home at 1080 px
    Then the showcase is to the right of the decklist card
    Given the web home at 1079 px
    Then the showcase is below the decklist card

  Scenario: AC-2 - Steps go 3, or 2 then 1
    Given the web home at 1280 px
    Then the three steps share one row
    Given the web home at 720 px
    Then two steps share the first row and the third fills the second

  Scenario: AC-2 - « Choisir un fichier… » picks a file
    When « Choisir un fichier… » is tapped
    Then the decklist picker is called

  Scenario: AC-2 - A file dropped on the card loads it
    When the card's DropTarget receives "deck.txt" with "1 Sol Ring (C21) 263"
    Then the decklist is a file named "deck.txt" with that text

  Scenario: AC-2 - Typing the first character keeps the focus
    Given the web home without a decklist and the field focused
    When "1" is typed
    Then the hero is folded and the field still has the focus

Feature: Showcase

  Scenario: AC-3 - Images come from the injected thumbnails, at fixed URLs
    Given the web home without a decklist
    Then the thumbnail function was asked for the 9 fixed cards.scryfall.io URLs
    And never for api.scryfall.com

  Scenario: AC-3 - A failing image keeps the drawn tile
    Given a thumbnail function returning an image provider that fails at once
    Then the showcase tiles show the card names and no error is reported

  Scenario: AC-3 - The showcase is excluded from semantics
    Then no semantics node carries a showcase card name

  Scenario: AC-3 - Animations run, and stop when disabled
    Given animations enabled
    Then after 450 ms the sheet is still rising and the flip ticker is active
    Given disableAnimations is true
    Then pumpAndSettle completes on the web home and Tolvada shows its front

Feature: Web home, ready (A3) and example (A4)

  Scenario: AC-4 - A pasted decklist folds the hero
    Given the web home with "1 Sol Ring (C21) 263"
    Then « Votre decklist » and the ready line are shown
    And the count line reads "1 ligne, 1 carte reconnue"
    And « Essayer avec un exemple », the showcase and the guarantees are not shown
    And « Vos cartes », the step trail and the mention are shown

  Scenario: AC-4 - Preview and forge buttons follow canForge
    Given the web home with a decklist
    When « Aperçu des cartes » is tapped
    Then the cubit opens the preview
    Given the web home with a decklist again
    When « Forger » is tapped
    Then the cubit starts the forge

  Scenario: AC-4 - Nothing recognised disables the way forward
    Given the web home with "bonjour"
    Then the count line reads "Aucune carte reconnue"
    And there is no ready line
    And « Aperçu des cartes », « Forger » and « Tout voir » are disabled

  Scenario: AC-4 - « Tout voir » opens the preview
    When « Tout voir » is tapped
    Then the cubit opens the preview

  Scenario: AC-4 - The mosaic waits 500 ms after typing
    Given the web home with "1 Sol Ring (C21) 263"
    When "1 Arcane Signet (C20) 237" is appended
    Then after 400 ms the mosaic still has 1 tile
    And after 500 ms it has 2 tiles

  Scenario: AC-4 - Tiles ask for their image 120 ms apart
    Given the example loaded on an empty field
    Then right away 1 image has been asked for
    And after 840 ms all 8 have

  Scenario: AC-4 - A name-only line asks for no image
    Given the web home with "1 Lightning Bolt"
    Then its tile shows "Lightning Bolt" and no URL was asked for

  Scenario: AC-4 - Quantity badge
    Given the web home with "4 Lightning Bolt (2ED) 162"
    Then the tile shows "×4"

  Scenario: AC-4 - No shimmer when animations are disabled
    Given disableAnimations is true and a decklist whose images are loading
    Then pumpAndSettle completes

  Scenario: AC-4 - A file-loaded decklist is a ready decklist
    Given the web home with a decklist loaded from "deck.txt"
    Then « Votre decklist », the count line and « Vos cartes » are shown

  Scenario: AC-5 - « Essayer avec un exemple » loads the example
    Given the web home without a decklist
    When « Essayer avec un exemple » is tapped
    Then the decklist text is the example
    And the example strip, "8 lignes, 25 cartes reconnues", "exemple — prêt à essayer"
      and "25 cartes · 3 pages A4" are shown
    And the mosaic shows 8 tiles with "×11" and "×8"

  Scenario: AC-5 - Editing the example hides the strip
    Given the example loaded
    When a character is typed in the field
    Then the example strip is not shown

  Scenario: AC-5 - « Effacer » brings back the first visit
    Given the example loaded
    When « Effacer » is tapped
    Then the decklist is empty and the title "Vos proxies Magic, prêts à imprimer." is shown

Feature: Failed phase on the web

  Scenario: AC-9 - The error screen without the upscale row
    Given a failed forge on the web
    Then ErrorCard is shown and SettingsRow and EngineIndicator are not
    And « Réglages » in the web bar opens the settings
```

### Couche présentation (téléphone)

```gherkin
Feature: Mobile home on the web

  Scenario: AC-7 - First visit
    Given MobileHomeScreen with isWeb true and no decklist, 390 × 844
    Then the hero decor, the title, « Essayer avec un exemple »,
      « Comment ça marche » and the short mention are shown
    And the upscale note is not shown
    And the footer shows « Forger » only, disabled
    And the decklist field is entirely inside the screen

  Scenario: AC-7 - « Comment ça marche » opens the sheet, its button loads the example
    When « Comment ça marche » is tapped
    Then the sheet shows the three steps and « CE QUE VOUS OBTENEZ »
    When the sheet's « Essayer avec un exemple » is tapped
    Then the sheet is closed and onText received the example

  Scenario: AC-7 - Ready
    Given MobileHomeScreen with isWeb true and a decklist
    Then there is no hero decor and no title
    And the count line, « VOS CARTES » and « Aperçu des cartes » next to « Forger » are shown
    And the decklist field is entirely inside the screen

  Scenario: AC-7 - Typing the first character keeps the focus
    Given MobileHomeScreen with isWeb true, no decklist and the field focused
    When "1" is typed
    Then the hero is gone and the field still has the focus

  Scenario: AC-7 - Example and « Effacer »
    Given the example as decklist
    Then the example strip is shown
    When « Effacer » is tapped
    Then onText received ""

  Scenario: AC-7 - Failed phase
    Given MobileHomeScreen with isWeb true in the failed phase
    Then the error card is shown, and the hero, the example button,
      « Comment ça marche » and the upscale note are not

  Scenario: AC-7 - A narrow phone shrinks the title
    Given MobileHomeScreen with isWeb true, no decklist, 360 px wide
    Then the title block is 198 px wide

  Scenario: AC-7 - Native mobile is unchanged
    Given MobileHomeScreen with isWeb false and no decklist
    Then the upscale note is shown, « Visualiser les cartes » is stacked above « Forger »
    And no web block is shown

  Scenario: AC-7 - The web home wires the thumbnails
    Given the web home 400 px wide
    Then MobileHomeScreen has isWeb true and the web thumbnail function
```

### Couche web (fichiers servis)

```gherkin
Feature: Loading screen

  Scenario: AC-8 - index.html carries the loading screen
    Given web/index.html
    Then it contains "pf-boot", the logo svg, "proxyforge", the fixed message,
      "prefers-color-scheme:dark", "prefers-reduced-motion" and lang="fr"
    And it has no http(s) URL outside comments and no font link

  Scenario: AC-8 - The bootstrap keeps the standard template
    Given web/flutter_bootstrap.js
    Then it uses {{flutter_js}}, {{flutter_build_config}},
      {{flutter_service_worker_version}}, _flutter.loader.load and initializeEngine

  Scenario: AC-8 - The loader goes away on the first frame, or explains a failure
    Given web/flutter_bootstrap.js
    Then it removes "pf-boot" on the "flutter-first-frame" event
    And on a rejected load it shows the fixed failure message
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `web_formats.dart` | Unitaire | `test/features/forge/presentation/web/web_formats_test.dart` | 20 cas : AC-6 (17, dont « 1 ligne, 4 cartes », nom seul fusionné, exemple), copie et vitrine figées (3) |
| `web_app_bar.dart`, `web_home_view.dart`, `web_decklist_field.dart`, `web_showcase.dart`, `web_your_cards.dart`, `web_steps.dart`, `web_mention.dart`, `forge_page.dart` | Widget (vrai `ForgeCubit`, faux services) | `test/features/forge/presentation/web/web_home_test.dart` | 37 cas : AC-1 (8, dont Échap après l'accueil quitté, ajouté en P5), AC-2 (9, dont « fits once filled »), AC-3 (4), AC-4 (11, dont minuteries annulées), AC-5 (3), AC-9 (1), type de vignette (1) |
| `mobile_home_screen.dart`, `mobile_forge_page.dart`, `mobile_decklist_field.dart`, `web_how_sheet.dart` | Widget | `test/features/forge/presentation/mobile/mobile_web_home_test.dart` | 10 cas AC-7 (dont l'exemple qui tient, le natif avec decklist) |
| `web_home.dart` | Widget | `test/app/web_layout_test.dart` | +2 : l'accueil large est la page web (`isWeb`), l'accueil étroit passe ses vignettes à `MobileHomeScreen` |
| `web/index.html`, `web/flutter_bootstrap.js` | Fichier | `test/web/loading_screen_test.dart` | 4 cas AC-8 (« No external resource » est un garde-fou, déjà vert) |

Notes pour P3 :
- **Polices.** Les nouveaux fichiers de test chargent Inter et JetBrains Mono
  depuis `assets/fonts/` avec `FontLoader` dans `setUpAll`
  (`test/support/web_home_support.dart`). JetBrains Mono est aussi chargée
  sous le nom « Menlo », la famille mono de `ForgeText` hors web. Chaque
  fichier de test tourne dans son propre isolate, donc les suites existantes
  gardent leur police de test. L'absence de débordement avec la police de
  test reste couverte par les tests FT-088 de `web_seams_test.dart`, qui
  montent l'accueil web en idle à 960 px.
- **Taille de la fenêtre.** Les tests fixent `tester.view.physicalSize` et
  `devicePixelRatio` = 1.
- **Animations.** Les tests coupent les animations, sauf ceux qui vérifient
  qu'elles tournent (`pump` à durée fixe) :
  `tester.platformDispatcher.accessibilityFeaturesTestValue` avec
  `disableAnimations`, ou un `MediaQuery` englobant.
- **Faux `ThumbnailImage`.** Il enregistre les URL demandées et renvoie une
  `MemoryImage` d'un PNG de 1 px. Pour l'échec, il renvoie un `ImageProvider`
  qui échoue **tout de suite** dans `loadImage`, pour que l'`errorBuilder` soit
  vraiment exercé sous le temps simulé.
- **Rythme de la mosaïque.** On le vérifie sous le temps simulé (`pump`
  de 400, 500, 840 ms) en comptant les URL demandées.

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests unitaires | Code | Preuves |
|----|------------|---------------|-----------------|------|---------|
| AC-1 | Barre web | Web app bar (7) | — | `web_app_bar.dart`, `forge_page.dart`, `web_home.dart` | `web_home_test.dart` |
| AC-2 | A1 | Web home, first visit (8) | — | `web_home_view.dart`, `web_decklist_field.dart`, `web_steps.dart`, `web_mention.dart` | `web_home_test.dart`, essai 1–2 |
| AC-3 | Vitrine | Showcase (4) | — | `web_showcase.dart`, `web_card_tile.dart`, `web_hero.dart` | `web_home_test.dart`, essai 1 |
| AC-4 | A3 | Ready (10, dont « A file-loaded decklist ») | — | `web_home_view.dart`, `web_your_cards.dart` | `web_home_test.dart`, essai 4 |
| AC-5 | A4 | Example (3) | — | `web_home_view.dart`, `web_formats.dart` | `web_home_test.dart`, essai 3 |
| AC-6 | Formats | — | web_formats (13) | `web_formats.dart` | `web_formats_test.dart` |
| AC-7 | A2, A2b, A3 · tél., A4 · tél. | Mobile home on the web (9) | — | `mobile_home_screen.dart`, `mobile_decklist_field.dart`, `web_how_sheet.dart` | `mobile_web_home_test.dart`, essai 5 |
| AC-8 | Chargement | Loading screen (3) | — | `web/index.html`, `web/flutter_bootstrap.js` | `loading_screen_test.dart`, essai 6 |
| AC-9 | Erreur | Failed phase (1) | — | `forge_page.dart` | `web_home_test.dart` |
| AC-10 | — | — | Suites existantes | — | Sorties collées, adaptations au journal |
| AC-11 | Tous | — | — | — | Captures, § Verdicts QA |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-12-09 | Prompt : deux directions A et B maquettées | Claude Design n'a livré que A, que l'utilisateur garde | — |
| 2026-12-09 | Un seul FT pour l'accueil et le flux web | FT-089 (accueil, chargement), puis FT-090 (Réglages, En cours, Terminé, « Copier la decklist ») | Hors scope ci-dessous |
| 2026-12-09 | Composants (8) : « ⌘Z / Ctrl+Z annule aussi » le chargement de l'exemple | Non retenu : le texte est posé par le Cubit, hors de l'historique d'annulation du champ. « Effacer » suffit | — |
| 2026-12-09 | Pas de planche pour l'erreur bloquante web | L'écran actuel (FT-004), sans la rangée Échelle · Modèle | AC-9 |
| 2026-12-09 | Pas de planche pour « aucune carte reconnue » | Alerte `wa` et « Aucune carte reconnue » à la place du compte ; pas de ligne « prête » ; Aperçu, Forger et Tout voir désactivés, pour ne pas tomber dans la phase `failed` d'où le champ ne ramène pas à l'accueil | AC-4, AC-6 |
| 2026-12-09 | Barre web dessinée sur l'accueil, l'Aperçu, En cours et Terminé | Montée dans toutes les phases dès FT-089 : sans elle, la disparition de `SettingsRow` laisserait les Réglages inaccessibles. « Réglages » est désactivé sous la vue grande carte et le cadrage | AC-1 |
| 2026-12-09 | Maquette : toutes les images en `api.scryfall.com/cards/<set>/<n>?format=image` | Vitrine et décor aux URL fixes de `cards.scryfall.io` (sans limite de débit). Mosaïque en `api.scryfall.com`, au plus 8 requêtes par seconde. Pas de `/cards/named` : une ligne sans extension garde son fond dessiné | AC-3, AC-4, AC-6 |
| 2026-12-09 | Mosaïque dans la langue préférée | Langue écrite sur la ligne, sinon l'anglais : `/cards/<set>/<n>/<lang>` renvoie 404 quand l'impression n'existe pas dans cette langue, et seul l'Aperçu résout les langues (FT-079) | AC-6 |
| 2026-12-09 | Relecture adversariale | Intégrée, entre autres : polices embarquées dans les tests ; pied de carte en `Wrap` ; `#pf-boot` retiré sur `flutter-first-frame` ; `--hero` en widget à trois couches ; arbre stable pour le focus ; `WebDecklistField` et `MobileDecklistField` paramétré ; étapes calculées au-dessus du `SliverFillRemaining` ; libellés de papier `paper.label` ; tests existants à adapter nommés | Toute la spec |
| 2026-12-09 | Feuille A2b posée au-dessus du pied | Feuille modale standard, qui recouvre aussi le pied | Contrat A2b |
| 2026-12-09 | P5 : tests qui appellent le Cubit puis font un seul `pump()` | `pump(Duration.zero)` : le Cubit livre son état dans une micro-tâche, et un `pump()` nu ne dessine que si une frame est déjà demandée. 8 endroits (`pumpHome`, `pumpPhone` et 6 dans `web_home_test`), sans changer ce qui est vérifié | AC-1, AC-4, AC-7 |
| 2026-12-09 | P5 : étapes cherchées « sur scène » à 720 px | `skipOffstage: false` pour les deux mesures sous le pli : `SliverFillRemaining` ne déclare pas d'étendue de cache, le bloc est construit mais compté hors scène | AC-1, AC-2 |
| 2026-12-09 | P5 : page construite sur 250 px sous l'écran seulement | `cacheExtent: 4000` sur le `CustomScrollView` : à 720 px les étapes n'étaient pas construites, et « Comment ça marche » n'aurait rien trouvé où défiler | AC-1 |
| 2026-12-09 | P5 : test sémantique sur le motif « repères de coupe » | Libellé exact de la pastille de la vitrine : le motif attrapait aussi le texte des étapes, qui doit rester lisible | AC-3 |
| 2026-12-09 | P5 : erreur téléphone cherchée par « Réessayer » | « Modifier la decklist » : `NoCardRecognized` n'est pas `retryable`, la carte d'erreur n'a pas de « Réessayer » (comportement existant) | AC-7 |
| 2026-12-09 | P5, essai réel : « 25 cartes · 3 pages … » tronqué | Le compte prend toute la place libre de l'en-tête de « Vos cartes » (il la partageait avec un espace vide) | AC-4 |
| 2026-12-09 | P5, essai réel : « Aperçu des cartes » sur deux lignes dans le demi-pied du téléphone | Libellé sur une ligne (`nowrap` de la maquette), réduit au besoin (`FittedBox`), via `MobileSecondaryButton.singleLine` (QA : d'abord appliqué à tous les boutons secondaires mobiles, ce qui changeait les demi-boutons natifs — Terminé, carte d'erreur, Réglages ; ramené au seul pied web) | AC-7 |
| 2026-12-09 | P5, essai réel : Échap ne fermait plus les Réglages ouverts depuis l'Aperçu | Le champ de l'accueil avait le focus et disparaît avec l'accueil ; le focus retombait sur la portée de la route, au-dessus du raccourci. Sur le web seulement (QA), la page reprend le focus après un changement de phase s'il est tombé sur cette portée (principe de FT-084). Une portée `FocusScope` sur la page cassait la vue grande carte (FT-084 cherche le `Focus` de la page hors portées) : écartée. Le test ajouté passe aussi sans le correctif (en VM, la portée revient au focus précédent) : l'essai réel est la preuve | AC-1 |
| 2026-12-09 | QA : `main.dart.js` absent (hors ligne, 404, script bloqué) laissait l'écran de chargement indéfiniment | En mode « callback », le chargeur de Flutter n'écoute pas l'échec du `<script>` et `load` n'est pas rejeté. `flutter_bootstrap.js` écoute les erreurs de `<script>` en capture avant le premier rendu et affiche le message d'échec ; essai : message affiché, barre arrêtée | AC-8 |
| 2026-12-09 | QA : premier retournement de Tolvada montrant encore le recto | Les deux faces restent montées (`IndexedStack`) : le verso se charge dès le départ et garde sa propre image (avec `gaplessPlayback`, l'élément `Image` réutilisé montrait le recto tant que le verso chargeait) ; essai : The Broken Sky au premier cycle | AC-3 |
| 2026-12-09 | QA : mosaïque — fond dessiné pendant le téléchargement | Reflet tant que l'image n'est pas là, en attendant son tour puis pendant le téléchargement ; l'échec garde le fond dessiné (contrat A3) | AC-4 |
| 2026-12-09 | QA : une decklist modifiée relançait une requête aussitôt | La cadence de 120 ms tient d'une decklist à l'autre : une minuterie en cours garde le rythme, et s'arrête 120 ms après la dernière URL accordée. « Au plus 8 par seconde » se lit « une toutes les 120 ms » (≈ 8,3/s, au plus 9 dans une fenêtre glissante d'une seconde), sous la limite de 10 de Scryfall | AC-4, AC-6 |
| 2026-12-09 | QA : tests qui passeraient le comportement cassé | « timers cancelled on dispose » démonte sans avancer le temps (une minuterie non annulée échoue, vérifié en retirant les `cancel()`) ; boutons désactivés vérifiés par `onPressed == null` (le Cubit refusait déjà) ; « le dépôt reste actif » cherche le `DropTarget` ; ajoutés : Réglages désactivés sous le cadrage, Réglages depuis le Terminé, reflet pendant le chargement (échoue si le reflet ne couvre que l'attente), 5 vignettes au plus, décor hors touches et hors sémantique | AC-1, AC-2, AC-4, AC-7 |
| 2026-12-09 | QA : `WebHowSheet.show(onExample:)` | `onTryExample`, comme l'API figée ; assert `thumbnailImage` non nul sur `MobileHomeScreen(isWeb: true)` ; interlignage 1,4 des points de « Ce que vous obtenez » | AC-7 |
| 2026-12-09 | P5 : test « Showcase images » attendait 10 URL distinctes | 9 : 8 cartes et le verso de Tolvada (erreur de compte du test et de la spec, corrigée) | AC-3 |
| 2026-12-09 | P3 : `web_layout_test.dart` « Resizing swaps… » tel quel | Animations coupées (`accessibilityFeaturesTestValue`) avant ses `pumpAndSettle` : la vitrine de l'accueil web tourne en boucle. Ce qu'il vérifie ne change pas | AC-10 |
| 2026-12-09 | Pas de planche pour un démarrage qui échoue | `#pf-boot` reste, la barre s'arrête, message « proxyforge n'a pas pu démarrer dans ce navigateur… » | AC-8 |
| 2026-12-20 | Mention « Proxies pour un usage personnel — jouer entre amis, tester un deck —, pas pour la revente. » / « Usage personnel, pas de revente. » | Décision de Matéo, portée par FT-130 (`ft/langue-affichage`) : « Proxies pour jouer et tester un deck. Ils ne doivent pas être vendus comme des cartes authentiques. » / « Proxies, à ne pas vendre comme cartes authentiques. » ; crédits et marque inchangés | `lib/l10n/fr/game_copy_fr.dart`, `lib/l10n/app_strings_en.dart` ; `web_formats_test` adapté |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| Le nombre de pages de « Vos cartes » est une estimation (rectos de la decklist, sans jetons auto ni versos) | Libellé « pages » ; le Terminé donne le vrai nombre | À préciser si un utilisateur s'y trompe | |
| Lignes non reconnues : le compte ne les mentionne pas (pas de planche) | L'Aperçu les remonte (`WarningsBar`) | Avec une maquette, si utile | |
| La mosaïque montre l'anglais pour une ligne sans `[xx]`, même avec une langue préférée | Note « Pour en changer, ouvrez l'Aperçu » ; l'Aperçu montre la langue imprimée | Résoudre les langues sur l'accueil si on le demande | |
| Garantie « en HD, en français si vous voulez » : sur le web, pas de Gatherer (EN-005), donc les scans français Scryfall, parfois moins nets | Copy de la maquette | Revoir la phrase avec l'utilisateur si un essai le montre | |
| Après une forge en échec (`failed`), modifier le champ ne ramène pas à l'accueil : il faut relancer « Forger » (comportement existant du desktop) | Écran d'erreur avec « Forger » et « Réessayer » | À traiter si gênant (le Cubit repasserait en idle à l'édition) | |
| À 360 px de large, la bande de 5 vignettes (342 px) dépasse les 328 px disponibles : la cinquième est coupée de 14 px (découpée, sans erreur de débordement) | Les quatre premières restent entières ; « Tout voir » n'existe pas sur téléphone, l'Aperçu montre tout | Ajuster le nombre de vignettes à la largeur si gênant | |
| Aperçu, En cours, Terminé et Réglages web gardent l'upscale ou le dossier de sortie | FT-088 retire déjà l'avertissement | **FT-090** | |

## Validation finale / preuves

- [x] `dart format --set-exit-if-changed .` : 445 fichiers, 0 changé
- [x] `flutter analyze` : 124 infos, toutes `deprecated_member_use` du SDK
- [x] `flutter test` : +1487 (QA, `e4c2f95`), 1 échec : « AC-7 - Kill » (`process_upscale_runner_test`), test instable connu (voir FT-088), fichier et SUT intouchés ; vert relancé seul
- [x] `flutter build web --release --no-web-resources-cdn` (jetons de `flutter_bootstrap.js` remplacés, `#pf-boot` dans `index.html`) et `flutter build macos` : OK
- [x] Design canonique figé : `refs/web-accueil/maquette/proxyforge-web.dc.html`
- [x] Essai réel (AC-11), navigateur intégré, build release servi en local, images réelles de Scryfall :
  - P5 : essais 1 (A1 clair et sombre, planche, Tolvada), 2 (720 × 800), 5 (390 × 844 : A2, feuille A2b, exemple, A4 · tél.) ; frappe dans le champ vide, focus gardé ; Échap après l'accueil quitté ;
  - QA, essai 3 : exemple → « Tout voir » ouvre l'Aperçu (8 cartes, 3 jetons) ; Réglages ouverts puis fermés par ✕, l'Aperçu intact ; « Retour » → A4 ; « Effacer » → A1 ;
  - QA, essai 4 : `deck-test.txt` saisi dans le champ → « 83 lignes, 100 cartes reconnues », « 100 cartes · 12 pages A4 », mosaïque chargée ; « Forger » → En cours (Réglages grisés) → Terminé `decklist.pdf`, 16 feuilles (écart avec l'estimation : dette « pages » consignée) ;
  - QA, essai 6 : chargement sur une URL neuve, échantillonné toutes les 10 ms : écran de chargement seul (19 ms), avec la vue Flutter vide et transparente (130 ms), puis l'app seule au premier rendu (1 349 ms) ; jamais ni l'un ni l'autre ;
  - QA, essai 7 : 164 requêtes, uniquement `localhost`, `api.scryfall.com` (20) et `cards.scryfall.io` (130), toutes en 200, aucune 429 ; console sans erreur. Mosaïque : environ 130 ms entre deux requêtes, un écart de 64 ms (gigue de frame, avant le correctif de cadence) ;
  - QA, démarrage en échec (`main.dart.js` absent) : message « proxyforge n'a pas pu démarrer dans ce navigateur… », barre arrêtée (après le correctif `e4c2f95` ; avant, l'écran restait indéfiniment) ;
  - QA, Tolvada : The Broken Sky visible dès le premier cycle (après le correctif) ;
  - hors AC, conseillé après publication : un vrai téléphone et la page publiée
- [x] `agents/architecture/overview.md` (section Web, table des chantiers) et README
- [x] QA exécutée (GO, `e4c2f95`)

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-12-09 | **GO** — 11/11 AC | Aucun restant. Relecture indépendante : 1 bloquant (libellé sur une ligne appliqué aux boutons mobiles natifs) et 5 à corriger (reprise du focus aussi en natif, verso de Tolvada, reflet de la mosaïque, cadence après modification, tests trop faibles), corrigés ; essai : écran de chargement figé si `main.dart.js` manque, corrigé. Non traités, mineurs : montée de 900 ms et bordure `pr` / champ de 230 non assertés ; 5ᵉ vignette coupée à 360 px (dette) | `e4c2f95` |

## Hors scope

- **FT-090** :
  - Réglages web en panneau unique (planche 5) ;
  - En cours avec « gardez cet onglet ouvert » (planche 6) ;
  - Terminé avec « Télécharger » / « Ouvrir le PDF » et le rappel
    d'impression ;
  - le retrait de la puce « ×2 » et de l'étape Upscale ;
  - « Copier la decklist » (planches E1 → E6) ;
  - « Couleur d'impression » et la sortie ZIP gardées sur le web.
- L'écran Aperçu lui-même.
- Le desktop natif et le mobile natif.
- La version anglaise de l'interface, les comptes, le partage par lien, le
  mode hors ligne et la PWA.
- La direction B.

## Artefacts temporaires

- `refs/web-accueil/` : maquette citée comme référence canonique. Elle
  **reste** jusqu'à la clôture de FT-090, qui en utilise les planches 5, 6
  et E.
