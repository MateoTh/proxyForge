---
id: FT-119
title: "Riftbound — export « Text list » de Piltover Archive, catalogue embarqué tiré de la galerie officielle, images Riot (desktop, mobile) et DotGG (web), Battlefields tournés, derrière la notion de jeu (EN-007)"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [EN-007]
evolves: "EN-007"
created: 2026-12-10
updated: 2026-12-10
started: 2026-12-10
completed: 2026-12-10
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-119 : Riftbound

## Contexte

EN-007 déclare `GameId.riftbound`, son `CardFormat`, son fichier de
présentation (`presentation/games/riftbound.dart`, textes provisoires), la
détection par `signatureCount` et le dos officiel optionnel. Cette FT fournit
le jeu lui-même et l'inscrit aux racines. Elle ne refait rien du socle.

Pré-cadrage : `refs/multi-jeux/CADRAGE-RIFTBOUND.md`. Décisions de Matéo
(2026-12-10), non rouvertes :
- desktop et mobile : images **officielles** (`cmsassets.rgpub.io`) ;
- web : une source tierce que le navigateur peut charger ;
- `wsrv.nl` écarté ; pas de mode « images libres » ; même fonctionnement que
  Magic et Pokémon.

Aucun écran nouveau : pas de maquette, pas de contrat UI. Le seul texte neuf
est celui de `GameCopy` (AC-8).

### Relevés complémentaires du 2026-12-10

Faits avec `curl` pour préciser le cadrage. Rien n'est gardé dans le dépôt.

- **Galerie officielle** (`playriftbound.com/en-us/card-gallery/`,
  `__NEXT_DATA__` → `props.pageProps.page.blades[2].cards.items`) :
  **1408 cartes**. OGN 352, SFD 288, UNL 288, VEN 237, RAD 219, OGS 24.
- **Une Legend n'a pas son champion dans son nom.** La galerie dit
  `name: "Relentless Storm"`, `tags: ["Volibear"]`. L'export Piltover Archive
  dit `1 Volibear, Relentless Storm`. Les tags d'une Legend peuvent être
  plusieurs (`["Yordle", "Kennen"]`, `["Dog", "Shurima", "Nasus"]`).
- **Une unité de champion** a `name: "Volibear"`, `subtitle: "Furious"`.
  Trois cartes ont une virgule dans le nom, sans sous-titre
  (`Allay, Eager Admirer`).
- **Même nom et même sous-titre = même carte** : 1103 cartes pour 1408
  impressions. Jamais deux types différents sous le même nom. Le texte, lui,
  varie entre impressions pour 22 cartes (errata) : il ne sert pas à
  l'identité. Aucun nom n'existe à la fois avec et sans sous-titre.
- **Formes d'identifiant** : `ogn-202-298` (normale), `ogn-202a-298`
  (alt-art, 126), `ogn-304-star-298` (signée, 45, `publicCode`
  `OGN-304*/298`), numéro au-dessus du total (overnumbered, 154 signées
  comprises), `ven-sp1-006` (série spéciale, 11), `rad-r04` et `rad-r04a`
  (runes VEN et RAD), `unl-t02` (jetons).
- **Runes** : six noms, cinq impressions chacun (`OGN-007`, `OGN-007a`,
  `VEN-R01`, `RAD-R01`, `RAD-R01a` pour Fury).
- **Battlefields** : 77 cartes `orientation: "landscape"`. **60 images sont
  en paysage** (1038 × 744 pour OGN, 1039 × 744 ailleurs). **17 sont déjà
  servies tournées** en 744 × 1039 (les 15 de SFD, `unl-t01`, `rad-184`).
  Le champ `orientation` ne dit donc pas le sens de l'image : ses dimensions,
  si.
- **Le CDN de Riot tourne l'image lui-même** : `<image>.png?or=270` rend un
  PNG 744 × 1038, dans le même sens que les 17 images déjà tournées, que
  Piltover Archive et que DotGG (le bas de la carte à droite). `?fm=webp`
  rend la même image en WebP (65 à 80 Ko), cumulable (`?or=270&fm=webp`).
  `?w=` avec `or=` recadre : à ne pas combiner.
- **CDN de Piltover Archive** : il manque les runes normales de VEN et RAD
  (`RAD-R04`, `VEN-R04` → 404), des signées (`UNL-228s`, `VEN-189s` → 404) ;
  les Battlefields de SFD sont en 573 × 800 ; OGN est agrandi en
  1030 × 1438, un peu doux.
- **CDN de DotGG** (`static.dotgg.gg`) : `Access-Control-Allow-Origin: *`.
  L'index `api.dotgg.gg/cgfw/getcards?game=riftbound&mode=indexed` (une
  requête, sans CORS) donne le nom de fichier exact de chaque image. Il
  couvre **1403 des 1408 cartes** de la galerie. Manquent cinq jetons :
  `UNL-T01`, `UNL-T06`, `UNL-T07`, `UNL-T08`, `VEN-T04`. Images en
  744 × 1039 (1488 × 2078 pour quelques signées d'OGN), Battlefields déjà
  tournés. La casse du fichier n'est pas régulière (`OGN-202a.webp`,
  `RAD-R04A.webp`, `OGN-300-STAR.webp`) : il faut l'index, une règle ne
  suffit pas.
- **Dos de carte** : aucune image trouvée (galerie officielle, les deux CDN,
  wiki League of Legends).
- **Code Tabletop Simulator** : il cite `UNL-R01a`, une rune que la galerie
  officielle n'a pas, et son indice de variante (`-1`, `-2`) est propre à
  Piltover Archive. Il ne se traduit pas sûrement en impression.

## Objectif

`riftboundGame()` fournit les mêmes services que `magicGame()` et
`pokemonGame()` :
- lire l'export « Text list » de Piltover Archive ;
- résoudre chaque carte par son nom, sans réseau, dans un catalogue embarqué ;
- proposer les autres impressions de la même carte (alt-art, overnumbered,
  signée, série spéciale) et écrire le choix dans la decklist ;
- télécharger les images, Battlefields compris, tournés pour tenir dans une
  place portrait ;
- forger un PDF au format 63 × 88, upscale compris, en anglais.

## Services réseau (à valider en approuvant la spec)

| Hôte | Qui l'appelle | Pour quoi |
|------|---------------|-----------|
| `cmsassets.rgpub.io` | app desktop et mobile | images d'impression (`…/sanity/images/dsfx7636/game_data_live/<fichier>.png`, `?or=270` pour une image en paysage) et vignettes (`?fm=webp`) |
| `static.dotgg.gg` | app web | images d'impression, vignettes et planche d'exemple (`/riftbound/cards/<fichier>.webp`) |
| `playriftbound.com` | script de génération, lancé à la main | page `/en-us/card-gallery/`, une requête |
| `api.dotgg.gg` | script de génération, lancé à la main | `/cgfw/getcards?game=riftbound&mode=indexed`, une requête |

L'app n'appelle **aucun service de données** : le catalogue est un asset.
Pas de clé, pas de compte. `AGENTS.md` § Limites sera complété à
l'approbation.

Conditions d'utilisation de DotGG : non vérifiées (cadrage § 8). C'est du
lien direct vers le CDN d'un site tiers, comme dreamborn.ink pour Lorcana.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| Ligne de decklist | format | `N Nom` (`3 Blazing Scorcher`) | carte, résolue par nom | parser AC-2, source AC-4 |
| Ligne de decklist | format | `N Nom, Sous-titre` ou `N Nom - Sous-titre` | même carte ; virgule et tiret équivalents | AC-2, AC-4 |
| Ligne de decklist | format | `N Champion, Titre` (Legend) | la Legend nommée `Titre` dont un tag est `Champion` | AC-4 |
| Ligne de decklist | format | `N Nom SET-NUM` (`3 Jinx, Rebel OGN-202a`) | carte, résolue par extension et numéro ; écrit par l'app | AC-2, AC-5 |
| Ligne de decklist | en-tête | `Legend`, `Champion`, `MainDeck`, `Main Deck`, `Battlefields`, `Runes`, `Rune Pool`, `Sideboard`, avec ou sans `:` ni `(n)` | ignoré, jamais « non reconnu » | AC-2 |
| Ligne de decklist | section | `Runes`, `Sideboard` | **imprimées** comme le reste ; le joueur retire les lignes qu'il ne veut pas | AC-2 |
| Ligne de decklist | format Magic | `N Nom (SET) NUM` | non reconnue en Riftbound | AC-2 |
| Ligne de decklist | code Tabletop Simulator | `OGN-249-1 OGN-036-1 …` | non reconnu en v1 (hors scope) | AC-2 |
| Ligne de decklist | « Deck code » base32 | `CIAAAA…` | non reconnu (hors scope) | AC-2 |
| Ligne de decklist | suffixes | `[perso: nom]` | accepté comme sur Magic | AC-2 |
| Ligne de decklist | suffixes | `[fr]` | toléré, sans effet : anglais seul | AC-2 |
| Impression | variante | normale | impression par défaut d'un nom sans code | AC-4 |
| Impression | variante | alt-art (`202a`), overnumbered (numéro > total), série spéciale (`sp1`), signée (`300s`) | proposées à l'Aperçu, dans cet ordre après la normale | AC-5 |
| Impression | promo (OPP, PR, JDG, Metal) | — | absentes du catalogue officiel : introuvables par code, jamais proposées | AC-1 |
| Carte | type | Battlefield, image en paysage | image tournée d'un quart de tour (bas de la carte à droite) : portrait partout, planche, Aperçu et agrandissement | AC-6 |
| Carte | type | Battlefield déjà servi tourné (SFD) | pris tel quel | AC-6 |
| Carte | type | rune | carte ordinaire ; par défaut l'impression normale la plus ancienne (`OGN-007`) | AC-4 |
| Carte | type | jeton (`Recruit`, `Gold`…) | pas de détection : `tokens` nul. Un jeton tapé à la main est résolu par nom, recto seul | AC-4, AC-7 |
| Carte | zone d'illustration | — | nulle : upscale de la carte entière | AC-7 |
| Langue | `CardLanguage` | `en` | seule langue ; pas de localisateur | AC-7 |
| Dos | `BackPreset.classic` | — | pas de dos « Officiel » (EN-007 AC-6) | AC-7 |
| Plateforme | web | impression sans image DotGG | prend une autre impression de la même carte qui en a une ; sinon introuvable | AC-9 |

## Critères d'acceptation

- [x] **AC-1 — Catalogue embarqué.**
  - `tool/riftbound/gen_catalog.dart` lit la galerie officielle et l'index
    DotGG, et écrit `assets/riftbound/catalog.json`. Par carte : identifiant
    officiel, extension, numéro, nom, sous-titre, tags, type, illustrateur,
    fichier image Riot, largeur, hauteur, fichier image DotGG (ou rien).
    Par extension : code, nom, total, rang de sortie.
  - Le numéro est celui du `publicCode`, en minuscules, `*` écrit `s` :
    `202`, `202a`, `300s`, `r04a`, `sp1`, `t02`.
  - Le script **échoue avec un message clair** (code de sortie 1, rien
    d'écrit) si le chemin de la galerie a changé, s'il lit moins de
    1000 cartes, si une extension lui est inconnue (rang de sortie à
    renseigner) ou si deux cartes ont la même extension et le même numéro.
  - La transformation est une fonction pure, testée sur
    `test/fixtures/riftbound/gallery_extract.json` et `dotgg_extract.json`.
  - Un test lit le **vrai** asset : au moins 1400 cartes, couples extension
    + numéro uniques, toute impression normale hors jeton a une image DotGG,
    toutes les cartes des deux decks de fixture y sont.
- [x] **AC-2 — Lecture de l'export.** `RiftboundDecklistParser` lit le
  « Text list » de Piltover Archive :
  - en-têtes ignorés, avec ou sans `:` et `(n)` ;
  - `N Nom`, `Nx Nom`, et `N Nom SET-NUM` (`OGN-202a`, `OGN-300s`,
    `OGN-300*` lu comme `300s`, `RAD-R04a`, `VEN-SP1`, casse libre, `OGN-7`
    lu comme `007`) ;
  - toutes les sections donnent des entrées, `Runes` et `Sideboard`
    comprises ; une carte citée deux fois (champion, réserve) reste sur ses
    deux lignes ;
  - suffixe `[perso: …]` ; `[fr]` toléré ;
  - ligne au format Magic, code Tabletop Simulator et « Deck code » : non
    reconnus.

  Fixtures : `test/fixtures/riftbound/piltover_volibear.txt` (56 cartes,
  21 lignes) et `piltover_akali_sideboard.txt` (66 cartes, 33 lignes), les
  deux exports réels du cadrage § 5, copiés tels quels.
  `riot_article.txt` (en-têtes `Main Deck` et `Rune Pool`, sans `:`) est
  **reconstruit** d'après l'article cité au cadrage.
- [x] **AC-3 — Signature.** `signatureCount` compte :
  - les en-têtes `Legend`, `Champion`, `Battlefields`, `Runes`, `Rune Pool` ;
  - les lignes `N <Fury|Calm|Mind|Body|Chaos|Order> Rune` ;
  - les lignes terminées par un code `SET-NUM`.

  `MainDeck`, `Main Deck` et `Sideboard` ne signent pas (d'autres jeux les
  écrivent). Les deux exports Piltover collés en Magic ou en Pokémon
  proposent « Passer à Riftbound » ; une decklist Magic ou Pokémon collée en
  Riftbound propose le bon jeu ; une liste `N Nom` nue ne propose rien.
- [x] **AC-4 — Résolution par nom, sans réseau.**
  - Nom normalisé : casse, apostrophes typographiques, espaces ; `", "` et
    `" - "` équivalents.
  - Ordre de recherche : `Nom[, Sous-titre]` ; puis, pour `A, B`, la carte
    nommée `B` dont un tag est `A` (Legends) ; sinon `NotFoundCard`.
  - Avec un code : la carte de cette extension et de ce numéro ; code
    inconnu → `NotFoundCard`, sans repli sur le nom.
  - **Impression par défaut** d'un nom sans code : la normale de
    l'extension la plus ancienne, puis le plus petit numéro. Sans
    impression normale : alt-art, puis overnumbered, puis série spéciale,
    puis signée.
  - `ResolvedCard` porte l'extension, le numéro, l'illustrateur et le nom
    d'affichage (`Volibear, Relentless Storm`).

  Preuve : les deux fixtures sont résolues en entier. `Vi, Destructive` →
  `OGN-036` (et non `VEN-167`) ; `Kai'Sa, Survivor` → `OGN-039` ;
  `Volibear, Relentless Storm` → `OGN-249` ; `Fury Rune` → `OGN-007` ;
  `Lonely Poro` → `SFD-036`.
- [x] **AC-5 — Identité et autres impressions.**
  - `identity` vaut le nom et le sous-titre normalisés.
  - `printings(identity)` rend toutes les impressions de la carte, en
    mémoire : normale, alt-art, overnumbered, série spéciale, signée ; à
    variante égale, par rang d'extension puis par numéro.
  - `printLanguages` rend l'impression seule, en anglais ; `printingsIn`
    rend `[]` hors anglais.
  - `printingSuffix('ogn', '202a')` vaut ` OGN-202a` ; `withoutPrinting`
    retire ce code. Choisir une impression à l'Aperçu réécrit la ligne
    (`3 Jinx, Rebel OGN-202a`), qui se relit à l'identique.

  Preuve : `Volibear, Relentless Storm` propose `OGN-249`, `OGN-300` et
  `OGN-300s` ; `Kai'Sa, Survivor` propose `OGN-039`, `OGN-039a` et
  `VEN-SP1` ; jamais `Volibear, Furious` ni `Volibear, Imposing`.
- [x] **AC-6 — Images officielles, Battlefields tournés (desktop, mobile).**
  - Image d'impression :
    `https://cmsassets.rgpub.io/sanity/images/dsfx7636/game_data_live/<fichier>`,
    sans `accountingTag`.
  - Image plus large que haute dans le catalogue : `?or=270` est ajouté.
    Une image déjà portrait (Battlefields de SFD) est prise telle quelle.
    Aucune image n'arrive en paysage dans le cache, l'upscale, la planche
    ou le PDF : **aucun changement de `PrintPlanner` ni du rendu**.
  - Vignette de l'Aperçu et de l'agrandissement : la même adresse avec
    `fm=webp`. Un Battlefield s'y voit tourné, comme il sera imprimé.
  - Clés de cache préfixées `riftbound_`.
- [x] **AC-7 — Jeu.** `riftboundGame()` déclare :
  - `GameId.riftbound`, format `CardFormat.riftbound` (63 × 88, coin
    2,5 mm : 30 px transparents sur 744) ;
  - parseur, résolveur et impressions sur le même catalogue ;
  - `tokens`, `localizer`, `scans` nuls ; `languages: [en]` ;
  - `cacheNamespace: 'riftbound'` ;
  - `edgeSampler` : le fond perdu lu sur l'image, comme Pokémon (noir sur
    les cartes courantes ; couleur dominante approchée sur les cartes à
    illustration à bord perdu) ;
  - source « Riot Games », hôte `cmsassets.rgpub.io` (web : « DotGG »,
    `static.dotgg.gg`), cités quand une image ne se télécharge pas ;
  - aucun dos « Officiel » : `BackPreset.assetFor(GameId.riftbound)` reste
    nul.

  Les racines desktop et mobile l'inscrivent au `GameCatalog` : Riftbound
  apparaît au sélecteur, en texte, sans logo.
- [x] **AC-8 — Textes et mention légale.** `presentation/games/riftbound.dart` :
  - source « Riot Games » ; aide : « Une carte par ligne : quantité et nom.
    L'export « Text list » de Piltover Archive se colle tel quel. » ; forme
    courte « Une carte par ligne. » ; ligne type `3 Vi, Destructive` ;
    lignes d'exemple `1 Volibear, Relentless Storm` et `3 Vi, Destructive` ;
  - deck d'exemple : l'extrait du deck Volibear ci-dessous (§ Textes) ;
  - mention légale : la formule de Riot **mot pour mot, en anglais**
    (§ Mention légale) ;
  - aucun logo ni visuel de marque Riot dans l'app, son icône ou sa page
    web : le nom « Riftbound » en texte seulement. Un test vérifie qu'aucun
    asset du dépôt ne porte « riftbound » ou « riot » dans son nom, hors
    `assets/riftbound/catalog.json`.
- [x] **AC-9 — Web (lot 2).**
  - Image d'impression et vignette :
    `https://static.dotgg.gg/riftbound/cards/<fichier DotGG>`.
  - Le WebP est converti en PNG avant d'entrer dans le cache web, comme le
    fait le cache disque pour Gatherer (FT-082).
  - Impression sans image DotGG : l'impression suivante de la même carte
    (ordre de AC-5) qui en a une ; aucune → introuvable.
  - Pas d'en-tête User-Agent.
  - La racine web inscrit Riftbound. La planche d'exemple de l'accueil
    montre neuf cartes du deck d'exemple, images DotGG.
- [x] **AC-10 — Bout en bout.**
  - Un test d'orchestrateur forge `piltover_volibear.txt` avec le catalogue
    de fixture et des images simulées : PDF au format 63 × 88, 56 cartes,
    les trois Battlefields en portrait.
  - Fumée `tool/smoke/ft119_riftbound_test.dart` (hors suite, réseau),
    compte rendu dans `refs/multi-jeux/qa/ft119-fumee.txt` : les deux
    fixtures résolues sur le vrai asset ; chaque image téléchargée sur
    `cmsassets.rgpub.io` (200, PNG, plus haute que large, Battlefields
    compris) ; les mêmes sur `static.dotgg.gg` avec un en-tête `Origin`
    (200 et `Access-Control-Allow-Origin`) ; impressions de la Legend
    Volibear ; couleur de bord lue sur une carte courante, un champion et un
    Battlefield.

## Textes

Deck d'exemple (`exampleDecklist`), extrait du deck Piltover Archive
`7206c312-8b52-4b83-bb7d-b82c9466c432` :

```
Legend:
1 Volibear, Relentless Storm

Champion:
1 Volibear, Furious

MainDeck:
3 Blazing Scorcher
3 Vi, Destructive

Battlefields:
1 Obelisk of Power

Runes:
8 Body Rune
4 Fury Rune
```

Planche d'exemple (neuf places, `static.dotgg.gg/riftbound/cards/`) :
`OGN-249`, `OGN-041`, `OGN-001` ×2, `OGN-036` ×2, `OGN-284` (Battlefield,
tourné), `OGN-126`, `OGN-007`, en `.webp`.

## Mention légale

Formule exigée par la politique « Legal Jibber Jabber » de Riot Games
(`https://www.riotgames.com/en/legal`, § 6), à un endroit visible. Elle
remplace le texte provisoire d'EN-007, là où s'affiche la mention des autres
jeux :

> proxyforge was created under Riot Games' "Legal Jibber Jabber" policy using
> assets owned by Riot Games. Riot Games does not endorse or sponsor this
> project.

Ce que la politique impose au projet :
- **Gratuit.** Ni prix, ni abonnement, ni financement participatif. Si
  proxyforge devient payant, Riftbound en sort.
- **Pas de logo ni de marque Riot** dans l'app ou sa promotion (AC-8).
- **Révocable.** Retirer Riftbound, c'est retirer une ligne dans chaque
  racine : le reste de l'app n'en dépend pas.
- **Stores.** Utiliser l'IP de Riot dans une app distribuée sur un store est
  interdit sans licence écrite. L'app mobile installée à la main n'est pas
  concernée. Une build destinée à l'App Store ou à Google Play ne doit pas
  inscrire Riftbound (question 2).
- La politique ne parle ni des proxies ni de l'impression : usage toléré de
  fait (Piltover Archive et DotGG impriment des proxies), pas autorisé par
  écrit.

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| 1 | outil | `tool/riftbound/gen_catalog.dart` | créer (fonction pure + `main`) |
| 1 | asset | `assets/riftbound/catalog.json`, `pubspec.yaml` | créer, déclarer |
| 1, 4, 5 | data | `data/riftbound/riftbound_catalog.dart` | créer (lecture de l'asset, index par nom, par code, par identité) |
| 2, 3 | data | `data/riftbound/riftbound_decklist_parser.dart` | créer (implémente `DeckParser`, `signatureCount` compris) |
| 4, 5, 6, 9 | data | `data/riftbound/riftbound_source.dart` | créer (implémente `CardResolver` et `PrintingsGateway`) |
| 6, 9 | data | `data/riftbound/riftbound_images.dart` | créer (adresses Riot ou DotGG, selon la racine) |
| 7 | data | `data/riftbound/riftbound_game.dart` | créer |
| 7 | app | `lib/app/{composition_root,mobile_composition_root}.dart` | inscrire Riftbound |
| 8 | présentation | `presentation/games/riftbound.dart` | remplacer les textes provisoires |
| 9 | data | `data/web/web_image_cache.dart` | convertir le WebP en PNG |
| 9 | app | `lib/app/web_composition_root.dart` | inscrire Riftbound |
| 1–10 | tests | `test/features/forge/data/riftbound/*`, `test/tool/riftbound_gen_catalog_test.dart`, `test/support/riftbound_fixtures.dart`, `test/fixtures/riftbound/*` | créer |
| 10 | fumée | `tool/smoke/ft119_riftbound_test.dart` | créer |

Aucun fichier partagé du domaine n'est modifié : ni `PrintPlanner`, ni
`PrintSlot`, ni les rendus de page, ni `Game`.

### Fixtures à capturer (`test/fixtures/riftbound/`)

- `piltover_volibear.txt`, `piltover_akali_sideboard.txt`, `riot_article.txt`
  (AC-2).
- `gallery_extract.json` : une quarantaine de cartes de la galerie, dans sa
  forme brute, réduites aux champs lus. Au moins : les cartes des deux
  decks ; `Jinx, Rebel` (`ogn-202`, `ogn-202a`) ; les trois impressions de
  `Relentless Storm` ; `Kai'Sa, Survivor` (`ogn-039`, `ogn-039a`,
  `ven-sp1`) ; les cinq `Fury Rune` ; `ogn-284` (1038 × 744) et `sfd-207`
  (déjà tourné) ; `Heart of the Tempest` (deux tags) ; `Allay, Eager
  Admirer` ; `unl-t02` et `unl-t06` (jeton sans image DotGG).
- `dotgg_extract.json` : les lignes de l'index DotGG pour ces mêmes cartes
  (`id`, `image`).
- `catalog_extract.json` : le catalogue que le script en tire, relu par les
  tests de la source.

### Régénérer le catalogue

À chaque extension (environ tous les trois mois), à la main :
`dart run tool/riftbound/gen_catalog.dart`, puis la suite, puis une version
(« mets en ligne »). Si le script échoue, la galerie a changé : c'est le
signal attendu.

## Précédents réutilisés

| Mécanisme | Précédent | Réutilisé |
|-----------|-----------|-----------|
| Jeu derrière `Game`, source unique résolveur + impressions | `data/pokemon/pokemon_game.dart`, `tcgdex_source.dart` | même forme, sans passerelle HTTP ni localisateur |
| Impression de remplacement quand l'image manque | FT-112 (énergies MEE → PAL 278) | même règle, pour le web (AC-9) |
| Fond perdu lu sur l'image | `data/image_edge_sampler.dart` | tel quel |
| WebP → PNG | `DiskImageCache.toPng` (FT-082) | étendu au cache web |
| Suffixes `[perso: …]`, écriture d'une impression | `domain/decklist_parser.dart`, `DeckParser.printingSuffix` | tels quels |
| Script de génération d'un asset | `tool/gen_token_names_fr.py` → `assets/token_names_fr.json` | même principe, en Dart pour le tester avec la suite |
| Fumée hors suite | `tool/smoke/ft112_pokemon_tcgdex_test.dart` | même forme |

## Scénarios BDD de cadrage

```gherkin
Feature: Riftbound — export Text list de Piltover Archive

  Scenario: AC-2 - Les en-têtes ne sont pas des erreurs
    Given l'export Piltover Archive du deck Akali, avec réserve
    When je le lis comme une decklist Riftbound
    Then aucune ligne n'est « non reconnue »
    And je lis 33 lignes de cartes pour 66 cartes

  Scenario: AC-3 - Une decklist Riftbound collée en Magic
    Given le jeu courant est Magic
    When je colle l'export Piltover Archive du deck Volibear
    Then l'app propose « Passer à Riftbound »

  Scenario: AC-4 - Une Legend est trouvée par son champion et son titre
    Given la ligne « 1 Volibear, Relentless Storm »
    When la carte est résolue
    Then c'est la Legend OGN-249, nommée « Volibear, Relentless Storm »

  Scenario: AC-5 - Choisir une alt-art réécrit la ligne
    Given « 3 Kai'Sa, Survivor » résolu en OGN-039
    When je choisis l'impression OGN-039a à l'Aperçu
    Then la ligne devient « 3 Kai'Sa, Survivor OGN-039a »
    And elle se relit comme 3 × OGN-039a

  Scenario: AC-6 - Un Battlefield tient dans une place portrait
    Given « 1 Obelisk of Power », dont l'image officielle fait 1038 × 744
    When je forge la planche
    Then son image est demandée avec « or=270 »
    And elle occupe une place 63 × 88 comme les autres cartes

  Scenario: AC-9 - Sur le web, une impression sans image en prend une autre
    Given une impression dont le catalogue n'a pas d'image DotGG
    When je forge sur le web
    Then la carte prend l'impression suivante de la même carte
```

## Lots

- **Lot 1 — desktop et mobile** : AC-1 à AC-8, AC-10 (fumée côté Riot).
  Battlefields compris : la rotation est faite par le CDN, sans code.
- **Lot 2 — web** : AC-9, fumée côté DotGG.

Une seule QA de Matéo pour les deux lots, comme FT-114.

## Questions ouvertes pour Matéo

1. **Source des données.** Proposition : **catalogue statique embarqué**
   (`assets/riftbound/catalog.json`, environ 300 Ko), généré depuis la
   galerie officielle. Complet (Radiance comprise), sans réseau, sans CORS,
   testable sur le vrai fichier. Contrepartie : une extension neuve demande
   de régénérer et de publier une version. Autres voies, en deux lignes :
   *Riftcodex en direct* (`api.riftcodex.com`, sans clé, CORS ouvert) évite
   la régénération mais n'a pas Radiance, a 147 identifiants en double et
   aucun engagement de service ; *le même catalogue publié en ligne* (GitHub
   Pages) se met à jour sans version, mais ajoute un hôte et un cas « hors
   ligne ».
2. **Mobile et stores.** Proposition : Riftbound inscrit dans l'app mobile
   installée à la main ; **pas** dans une build envoyée sur l'App Store ou
   Google Play, tant qu'il n'y a pas de licence de Riot. Le jour d'une
   publication, on ajoute un drapeau de compilation. D'accord ?
3. **Dos.** Aucune image de dos trouvée, et le jeu en a trois (deck, runes,
   Legend et Battlefields). Proposition : **aucun dos « Officiel » en v1** ;
   le joueur garde « Proxy », « Classique uni » ou son image. Si tu as une
   source précise (URL, taille, licence), un seul dos, celui du deck
   principal, s'ajoute par un asset.
4. **Battlefields à l'écran.** Proposition : tournés partout, planche,
   Aperçu et agrandissement, comme sur Piltover Archive et DotGG. Les
   montrer à l'horizontale dans l'agrandissement change un écran : il faut
   une maquette, donc une autre FT. D'accord pour s'en passer en v1 ?
5. **Autres formats.** Le code Tabletop Simulator et le « Deck code » sont
   refusés en v1. Utilises-tu un autre site que Piltover Archive (deck
   builder officiel, Mobalytics, RiftDecks) ? Si oui, un vrai export collé
   devient une fixture avant P3.

## Journal de pivot

| Date | Décision | Impacts |
|------|----------|---------|
| 2026-12-10 | **P5 — implémenté en deux lots** (tests rouges commités seuls avant le code). Catalogue généré le 2026-12-10 : 1408 cartes, 6 extensions, 1403 images DotGG. | AC-1 à AC-10 |
| 2026-12-10 | **Écart — cartes de signature.** L'export Piltover écrit `3 Stormbringer` ; la galerie dit `name: "Stormbringer"`, `subtitle: "Volibear"` (16 cartes de signature portent leur champion en sous-titre). La recherche en deux temps de l'AC-4 ne la trouvait pas : le deck Volibear ne se résolvait pas en entier. Troisième temps ajouté : un nom seul désigne la carte à sous-titre quand un seul sous-titre porte ce nom (`Volibear` seul reste introuvable : deux cartes). Nom affiché d'une carte de signature : sans sous-titre, comme Piltover Archive et DotGG. | AC-4 |
| 2026-12-10 | **Écart — exclusion des stores** (décision de Matéo). `--dart-define=PROXYFORGE_STORE=true` : la racine **mobile** n'inscrit pas Riftbound (`riftboundRegistration`, fonction pure testée dans les deux cas). Sans ce réglage, Riftbound est inscrit. Desktop et web ne lisent pas ce réglage. Commande documentée dans le README. | AC-7 |
| 2026-12-10 | **Écart — deux champs de plus au catalogue.** `supertype` par carte (`champion`, `signature`, `token`, `basic`) : il nomme le champion d'une Legend à plusieurs tags (le tag qui est aussi une unité de champion : `Kennen` et non `Yordle`), reconnaît les cartes de signature et les jetons. `year` par extension : la vignette d'une impression et l'agrandissement affichent une année. **Rang et année sont saisis à la main dans le script** (`knownSets` : OGN et OGS 2025, SFD, UNL, VEN, RAD 2026) ; aucune des deux sources ne les donne, **années non vérifiées**. | AC-1, AC-5 |
| 2026-12-10 | **Écart — ordre à l'Aperçu.** `printings()` rend l'ordre de l'AC-5 (normale, alt-art, overnumbered, série spéciale, signée). La bande de l'Aperçu (`PrintingCatalog`, partagé, non modifié) **inverse** ce qu'elle reçoit, comme pour Scryfall et TCGdex : après l'impression courante viennent la signée, la série spéciale, l'overnumbered puis l'alt-art. La ligne « dans cet ordre après la normale » du tableau des variantes n'est donc pas tenue à l'écran. Pour la tenir, il suffit de rendre l'ordre inverse dans `RiftboundSource.printings` : à décider par Matéo à l'essai. | AC-5 |
| 2026-12-10 | **Écart — fumée sur une poignée d'images**, pas sur chaque image des deux decks (consigne de lancement) : six cartes par source (Legend, champion, carte courante, Battlefield demandé tourné, Battlefield de SFD déjà tourné, rune de RAD), plus une vignette `or=270&fm=webp`. Les deux decks sont résolus en entier sur le vrai asset, pour Riot et pour DotGG. | AC-10 |
| 2026-12-10 | **Clés de cache.** Une ligne sans code garde la clé de son nom (`riftbound_name-Obelisk of Power`), comme Magic et Pokémon ; une ligne avec code, `riftbound_ogn-284`. | AC-6 |
| 2026-12-10 | **`[fr]`** : lu et ignoré (la ligne n'a pas de langue) ; la decklist imprimée ne le réécrit pas. | AC-2 |
| 2026-12-10 | **Types absents de la galerie** : 13 cartes de RAD n'ont pas de type (`Hush`, `Hunker Down`…). Le catalogue les garde sans type ; rien n'en dépend, sauf Legend, signature et jeton. | AC-1 |
| 2026-12-10 | **Script** : options `--gallery <page.html> --dotgg <index.json> --out <fichier>` pour rejouer des copies locales sans requête. Les lignes DotGG hors du dossier `cards/` (cartes géantes `OGN-296/298`) sont ignorées. | AC-1 |
| 2026-12-10 | **Fichiers partagés touchés**, par ajout : `lib/app/{composition_root,mobile_composition_root,web_composition_root}.dart` (un bloc d'inscription et ses imports), `pubspec.yaml` (l'asset), `README.md` (builds mobiles, régénération du catalogue), et une ligne du test du socle `test/features/forge/presentation/game/game_presentation_test.dart` (« la planche d'exemple attend la FT du jeu » laisse passer Riftbound). `AGENTS.md` § Limites **n'est pas complété** (fichier partagé avec les trois autres jeux) : à faire à la fusion. `data/web/web_image_cache.dart` n'est pas modifié : la conversion WebP → PNG est celle du socle. | — |
| 2026-12-10 | **Non prouvé par test** : l'inscription dans les racines desktop et mobile (elles demandent `path_provider` ; la racine web, elle, est testée) ; le sens de la rotation `or=270` par rapport à DotGG (dimensions vérifiées par la fumée, pas l'image à l'œil) ; l'affichage réel des vignettes WebP et des Battlefields tournés dans l'app. À voir à l'essai de Matéo. | AC-6, AC-7 |
| 2026-12-10 | Matéo valide la spec, ses propositions et ses hôtes. Riftbound est exclu des builds destinées à un store (réglage de build). Pas de dos « Officiel ». Les retouches de fichiers partagés (textes de source, conversion PNG du cache, format de carte dans la planche) sont faites par le socle EN-007 lot 2, pas par cette FT. | APPROVED |
| 2026-12-10 | Spec rédigée d'après le cadrage et les arbitrages de Matéo (images officielles hors web, tiers sur le web, pas de `wsrv.nl`). Aucun écran : pas de maquette. | Cette spec |
| 2026-12-10 | **Web : DotGG plutôt que Piltover Archive.** Piltover Archive n'a pas les runes normales de VEN et RAD (présentes dans tout deck récent), ni certaines signées, et sert des images agrandies ou réduites. DotGG couvre 1403 cartes sur 1408 à la taille d'origine, et publie un index de ses fichiers. Manquent cinq jetons. Les promos manquent partout : elles ne sont pas dans la galerie officielle. | AC-1, AC-9 |
| 2026-12-10 | **Repli si DotGG ferme le lien direct** : le nom du fichier web est une colonne du catalogue. Le script peut la remplir depuis un autre CDN sans toucher à l'app ; à défaut, Riftbound est désinscrit de la racine web. | AC-9 |
| 2026-12-10 | **Battlefields : rotation par le CDN de Riot** (`?or=270`), relevée ce jour. Aucun code de rotation, aucun changement de la planche. Le sens de l'image vient de ses dimensions, pas du champ `orientation` (17 Battlefields sont déjà servis tournés). Si le paramètre disparaît, le repli est une rotation à l'écriture dans le cache ; la fumée le détecte (image plus large que haute). | AC-6 |
| 2026-12-10 | **Legends** : la galerie les nomme sans leur champion. Recherche en deux temps (nom complet, puis titre + tag), nom d'affichage `Champion, Titre`. | AC-4 |
| 2026-12-10 | **Impression par défaut : la normale la plus ancienne.** Hors runes, une carte n'a qu'une impression normale ; les rééditions sont des overnumbered. Pour les runes, la plus ancienne (`OGN`) est un choix stable d'une extension à l'autre. Écart avec Pokémon (la plus récente). | AC-4 |
| 2026-12-10 | **Écriture d'une impression : ` OGN-202a`**, proposée au cadrage. Une signée s'écrit `300s` (code de Piltover Archive) : `*` est interdit dans un nom de fichier Windows, donc dans une clé de cache. `OGN-300*` est accepté en lecture. | AC-2, AC-5 |
| 2026-12-10 | **Runes et réserve imprimées.** Un deck complet fait 56 cartes, 66 avec la réserve ; le joueur supprime les lignes en trop. Pas de réglage neuf. | AC-2 |
| 2026-12-10 | **Code Tabletop Simulator refusé** : il cite des cartes absentes de la galerie et un indice de variante propre à Piltover Archive. | AC-2 |
| 2026-12-10 | **Jetons** : `tokens` nul, comme Pokémon. Aucune source ne lie une carte à son jeton, et ils sont recto-verso. | AC-7 |
| 2026-12-10 | **Mention légale en anglais, mot pour mot** : c'est la formule que Riot exige. La source affichée est « Riot Games » sur toutes les plateformes ; « DotGG » n'apparaît que dans l'erreur réseau du web. | AC-7, AC-8 |
| 2026-12-10 | **Script en Dart** plutôt qu'en Python (précédent `gen_token_names_fr.py`) : sa transformation est testée par la suite. Pas de workflow planifié en v1. | AC-1 |

## Validation finale

- [x] `flutter analyze`
- [x] `flutter test`
- [x] `flutter build web`
- [x] Fumée `flutter test tool/smoke/ft119_riftbound_test.dart`, compte
  rendu collé dans `refs/multi-jeux/qa/ft119-fumee.txt`
- [ ] Essai de Matéo : un deck Piltover Archive forgé sur macOS, puis sur le
  web

### Verdicts QA

| Date | Verdict | Notes |
|------|---------|-------|
| 2026-12-10 | En attente de l'essai de Matéo | `flutter analyze` : 0 erreur, 0 avertissement (169 infos, comme avant la FT). `flutter test` : 2176 réussis, 1 échec connu et instable (`process_upscale_runner_test.dart` « AC-7 - Kill »). `flutter build web --release --no-web-resources-cdn` : compilé, `catalog.json` dans le bundle. Fumée : 13 images sur 13 (`refs/multi-jeux/qa/ft119-fumee.txt`), 0 introuvable. Le GO est à prononcer par Matéo après son essai sur macOS puis sur le web. |
| 2026-12-10 | **GO** | Verdict de Matéo après son essai sur macOS (app lancée depuis `ft/nouveaux-jeux`, 881f579, decklists réelles des fixtures). Non essayés à ce jour : le web, le mobile, une impression sur papier. |

## Hors scope

- Battlefields montrés à l'horizontale à l'écran (maquette à demander).
- Dos officiel, et un dos différent par type de carte.
- Jetons détectés, jetons recto-verso.
- Promos (OPP, PR, JDG, Metal) : absentes de la galerie officielle.
- Code Tabletop Simulator, « Deck code », import par adresse de deck.
- Autres langues (chinois et coréen existent dans la galerie ; aucune image
  française en ligne).
- Régénération automatique du catalogue (workflow planifié).
- Build mobile pour un store.
- Tout autre jeu.
