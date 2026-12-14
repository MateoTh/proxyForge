---
id: FT-117
title: "One Piece — exports Limitless, punk-records pour les données, images anglaises sans filigrane (TCGplayer), français et japonais officiels signalés « SAMPLE », derrière la notion de jeu (EN-007)"
status: blocked
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [EN-007]
evolves: "EN-007"
created: 2026-12-10
updated: 2026-12-14
started:
completed:
sdd_pipeline: proxyforge-sdd
phase: P2
---

# FT-117 : One Piece

## Contexte

EN-007 déclare `GameId.onePiece`, son `CardFormat`, ses teintes, son fichier
de présentation (`presentation/games/one_piece.dart`), la détection par
`signatureCount` et le dos officiel optionnel. FT-117 fournit le jeu :
`onePieceGame()`, sa source, ses textes, et l'inscrit aux trois racines.
Elle ne refait rien du socle.

Pré-cadrage : `refs/multi-jeux/CADRAGE-ONEPIECE.md`.

### Décisions de Matéo (2026-12-10, à ne pas rouvrir)

1. **Données** : punk-records, lu en ligne.
2. **Images** : anglais **sans filigrane** par défaut (CDN TCGplayer,
   identifiant donné par l'API de Limitless). Français et japonais officiels
   proposés en plus, avec leur filigrane « SAMPLE », **signalé avant
   l'impression**.
3. Desktop et mobile prennent la source officielle quand elle convient ; le
   web prend une source que le navigateur peut charger.
4. Le proxy `wsrv.nl` n'est pas retenu. Pas de mode « images libres ».
5. Même fonctionnement que Magic et Pokémon.

### Relevés du 2026-12-10 (compléments au cadrage)

- **Index punk-records** (`<langue>/index/cards_by_id.json`) : un objet
  `identifiant → fiche`. Champs utiles : `card_id`, `name`, `category`
  (`Leader`, `Character`, `Event`, `Stage`), `pack_id`, `img_url`.
  Pas de date de sortie, pas d'illustrateur.
  - anglais : 5 118 entrées, 2 969 cartes de base ;
  - japonais : 5 273 entrées ; **toutes** les cartes de base anglaises y sont ;
  - français : 3 144 entrées. 1 647 cartes de base présentes ; **329**
    n'existent que sous forme de variante ; **993** sont absentes.
- **`packs.json`** (10 Ko) : `pack_id → title_parts.label` (`OP-05`,
  `ST-10`, `OP15-EB04`) et titre. Deux paquets n'ont pas de label :
  `569801` « Other Product Card » et `569901` « Promotion card ».
- **Limitless** `/api/cards/<id>` : la carte de base est la variante 0.
  46 cartes de base tirées au hasard (OP, ST, EB, P, PRB, dont OP15 et les
  plus récentes) : 46 réponses, 46 `tcgplayer_id`.
- **Les variantes de Limitless ne suivent pas la numérotation officielle.**
  `OP01-016` : l'officiel a `_p1` à `_p10` (sans `_p6`), Limitless a `?v=1`
  à `?v=8`. Le champ `set` de Limitless (`OP05`, `ST10`, `PRB01`, `*PCC1`)
  recoupe le label du paquet officiel : `_p3` (ST-10) ↔ `v=3` (ST10),
  `_p10` (EB-05) ↔ `v=8` (EB05). Sur 14 cartes à variantes tirées au
  hasard : 13 variantes officielles sur 19 s'apparient par le paquet. Les
  `_rN` et les cartes « Other Product » ou « Promotion » ne s'apparient
  pas.
- **CORS de TCGplayer** : `access-control-allow-origin: *` constaté sur les
  réponses `GET` avec `Origin`. Une réponse `HEAD` servie par le cache
  CloudFront (produit 454534) est revenue **sans** cet en-tête. À mesurer
  dans un vrai navigateur avant le GO web (AC-10, risque 1).
- **Dos de carte** : aucune image trouvée (site officiel, punk-records,
  Limitless, dotgg, OPTCG API, Wikimedia Commons).
- **Deck Limitless n° 1** (Smoker, OP02 et ST06) : 16 lignes, 51 cartes,
  16 `tcgplayer_id`. **Aucune** de ses cartes de base n'existe en français.
  Le deck n° 6272 (Nami) est en français à une carte près (`OP06-104`).

## Objectif

`onePieceGame()` fournit les mêmes services que `magicGame()` et
`pokemonGame()` :
- lire les deux exports de Limitless ;
- résoudre les cartes par identifiant et télécharger leurs images ;
- proposer les autres impressions de la même carte (`_pN`, `_rN`) ;
- localiser en français et en japonais, avec repli anglais signalé et
  filigrane signalé ;
- forger un PDF au format 63 × 88, upscale de la carte entière compris.

## Découpe en lots

| Lot | Contenu | AC |
|-----|---------|----|
| **1 — anglais** | Parseur, signature, passerelle, résolution, images sans filigrane, autres impressions appariées, jeu, textes, inscription aux trois racines. Aucune image à filigrane nulle part. | AC-1 à AC-7 |
| **2 — langues à filigrane** | Français et japonais officiels, drapeau « filigrane » et son signalement, repli vers l'image officielle sur desktop et mobile, règles du web. | AC-8 à AC-10 |

Chaque lot a son passage P3 → P6. Le lot 1 se livre seul.

## Services réseau (à valider en approuvant la spec)

| Hôte | Sert à | URL | Desktop | Mobile | Web | Lot |
|------|--------|-----|:-:|:-:|:-:|:-:|
| `raw.githubusercontent.com` | données (punk-records) | `https://raw.githubusercontent.com/buhbbl/punk-records/main/<english\|french\|japanese>/index/cards_by_id.json` et `…/english/packs.json` | oui | oui | oui | 1 (anglais), 2 (fr, ja) |
| `onepiece.limitlesstcg.com` | identifiant TCGplayer | `https://onepiece.limitlesstcg.com/api/cards/<ID>` et `…/<ID>?v=<n>` | oui | oui | oui | 1 |
| `tcgplayer-cdn.tcgplayer.com` | images anglaises sans filigrane | `https://tcgplayer-cdn.tcgplayer.com/product/<tcgplayer_id>_in_1000x1000.jpg` | oui | oui | oui | 1 |
| `en.onepiece-cardgame.com` | image officielle anglaise (repli, filigrane) | `img_url` de l'index anglais | oui | oui | **non** | 2 |
| `fr.onepiece-cardgame.com` | image officielle française (filigrane) | `img_url` de l'index français (`.webp`) | oui | oui | **non** | 2 |
| `www.onepiece-cardgame.com` | image officielle japonaise (filigrane) | `img_url` de l'index japonais | oui | oui | **non** | 2 |

- Ni clé, ni compte. Pas d'en-tête User-Agent sur le web.
- Aucun autre hôte. `cdn.jsdelivr.net`, `optcgapi.com`, `static.dotgg.gg`
  et `wsrv.nl` ne sont **pas** appelés (dotgg : question 2).
- L'API de Limitless n'est pas documentée ; les conditions d'utilisation de
  Limitless, de TCGplayer (hotlink) et du site Bandai n'ont pas été lues
  (cadrage, risque 5). Approuver la spec vaut accord sur ces hôtes ;
  `AGENTS.md` § Limites est mis à jour en P5.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| Identifiant | motif | `(OP\|ST\|EB\|PRB)\d{2}-\d{3}` ou `P-\d{3}`, suffixe facultatif `_p\d+` ou `_r\d+` | casse ignorée à la lecture ; préfixe écrit en majuscules, suffixe en minuscules | parseur AC-1 |
| Ligne de decklist | export « Copy to Sim » | `4xOP02-106` | carte ; le nom de l'entrée est l'identifiant, remplacé par le nom résolu | parseur AC-1 |
| Ligne de decklist | export texte | `4 Tsuru (OP02-106)` | carte, résolue par l'identifiant ; le nom écrit n'est pas vérifié | parseur AC-1 |
| Ligne de decklist | formes voisines | `4 OP02-106`, `4x Tsuru OP02-106`, `4 OP02-106 Tsuru` | carte : une quantité en tête et **un seul** identifiant dans la ligne suffisent | parseur AC-1 |
| Ligne de decklist | sans identifiant | `4 Tsuru` | **non reconnue** : un nom désigne plusieurs cartes (trois « Smoker » dans le deck n° 1) | parseur AC-1 |
| Ligne de decklist | en-tête | `Leader`, `Character (42)`, `Event (8)`, `Stage (2)`, `DON!!`, pluriels, `:` final | ignorée, jamais « non reconnue » | parseur AC-1 |
| Ligne de decklist | autre jeu | `4 Lightning Bolt (2ED) 162`, `3 Charizard ex OBF 125` | non reconnue | parseur AC-1, AC-2 |
| Ligne de decklist | suffixes | `[fr]`, `[ja]`, `[perso: nom]` | acceptés comme sur Magic et Pokémon | parseur AC-1 |
| Impression | `_pN` (parallèle, art alternatif) | `OP01-016_p3` | autre impression de `OP01-016` | AC-4 |
| Impression | `_rN` (réimpression) | `OP09-006_r1` | autre impression de `OP09-006` | AC-4 |
| Impression | sans image sans filigrane | variante non appariée chez Limitless | lot 1 : exclue des autres impressions. Lot 2 : proposée avec l'image officielle anglaise et le drapeau filigrane (desktop, mobile) ; exclue sur le web | AC-4, AC-9, AC-10 |
| Carte de base | sans `tcgplayer_id` | réponse Limitless vide ou sans identifiant | lot 1 : introuvable. Lot 2 : image officielle anglaise à filigrane (desktop, mobile) ; introuvable sur le web | AC-3, AC-9, AC-10 |
| Catégorie | `category` | `Leader`, `Character`, `Event`, `Stage` | aucune différence : même format, même orientation | AC-3 |
| Catégorie | DON!! | absente des exports et de punk-records | **hors périmètre** (question 1) | — |
| Langue | `CardLanguage` | `en`, `fr`, `ja` (desktop, mobile) ; `en` seul (web) | proposées ; les autres langues de l'enum ne le sont pas | AC-8, AC-10 |
| Langue | carte absente dans la langue | 993 absentes et 329 « variante seule » en français | repli anglais signalé ; une autre impression qui existe dans la langue est proposée (FT-080) | AC-8 |
| Image | format | JPEG (TCGplayer), PNG à palette (officiel en, ja), WebP (officiel fr) | lus tels quels ; le WebP est déjà géré (Gatherer, FT-082) | AC-5, AC-8 |
| Carte | jetons, zone d'illustration, autre source de scans | — | aucun : `tokens`, `illustration` et `scans` sont nuls | AC-6 |
| Carte | paysage, recto-verso | aucune connue | non géré | — |

## Critères d'acceptation

### Lot 1 — anglais

- [ ] **AC-1 — Lecture des exports.** `OnePieceDecklistParser` lit les deux
  exports de Limitless :
  - `4xOP02-106` (« Copy to Sim ») et `4 Tsuru (OP02-106)` (texte) ;
  - en-têtes `Leader`, `Character (n)`, `Event (n)`, `Stage (n)`, `DON!!`
    ignorés ;
  - une ligne est une carte si elle commence par une quantité non nulle et
    contient un seul identifiant ; sinon elle est non reconnue ;
  - l'entrée porte `setCode` = préfixe en minuscules (`op02`, `st06`, `p`)
    et `number` = le reste, suffixe compris (`106`, `016_p3`). Les zéros
    sont gardés ;
  - suffixes `[fr]`, `[ja]`, `[perso: …]`.

  Fixtures : `limitless_1_sim.txt` (16 lignes, 51 cartes) et
  `limitless_6272_text.txt` (16 lignes de carte, 51 cartes, 3 en-têtes),
  reprises du cadrage.
- [ ] **AC-2 — Signature et écriture d'une impression.**
  - `signatureCount` compte les lignes reconnues : toutes portent un
    identifiant, qu'aucun autre jeu n'écrit.
  - Preuves croisées : la fixture « sim » collée en Magic ou en Pokémon
    donne K5 vers One Piece ; la fixture texte donne K5 ou K6 vers One
    Piece ; une decklist Magic ou Pokémon collée en One Piece donne K5 vers
    son jeu ; une liste « quantité + nom » ne suggère rien.
  - `printingSuffix('op01', '016_p3')` rend ` (OP01-016_p3)`.
    `withoutPrinting` retire l'identifiant, ses parenthèses et l'espace qui
    les précède.
  - Choisir `_p1` réécrit `4 Tsuru (OP02-106)` en `4 Tsuru (OP02-106_p1)`
    et `4xOP02-106` en `4x (OP02-106_p1)`. Les deux se relisent.
  - La decklist imprimée écrit `4 Tsuru (OP02-106_p1)`.
- [ ] **AC-3 — Résolution.**
  - L'index anglais est lu **une fois** par session, à la première
    résolution. La carte est la clé de l'index égale à l'identifiant.
  - Identifiant absent de l'index → `NotFoundCard`.
  - Le nom est celui de l'index (« Tsuru »), y compris pour une ligne
    « sim ».
  - Réseau, 5xx ou délai dépassé sur punk-records ou sur Limitless →
    `SourceNetworkError` (« punk-records injoignable », EN-006).
  - Limitless : une requête toutes les 120 ms, 3 tentatives, réponses
    gardées pour la session (corps vide compris).
- [ ] **AC-4 — Identité et autres impressions.**
  - `identity` vaut l'identifiant de base (`OP01-016`), jamais le nom.
  - `printings(identity)` rend la carte de base, puis les `_pN`, puis les
    `_rN`, dans l'ordre numérique (`_p10` après `_p9`). Aucune requête à
    punk-records de plus. L'édition affichée est le titre du paquet
    (`packs.json`).
  - **Image sans filigrane d'une variante.** Les variantes Limitless sont
    lues de `?v=1` jusqu'au premier corps vide (15 au plus). Une variante
    officielle s'apparie à une variante Limitless quand le premier code du
    label de son paquet, tiret retiré (`OP-05` → `OP05`, `OP15-EB04` →
    `OP15`), égale le `set` de Limitless, et qu'elles sont seules de chaque
    côté pour ce code. Aucun autre rapprochement : dans le doute, pas
    d'image.
  - Lot 1 : une variante non appariée n'est pas proposée.

  Preuve sur fixtures : `OP01-016` propose `_p1` (454536), `_p3` (527619),
  `_p4` (527035), `_p8` (587966) et `_p10` (712884) ; jamais `_p2`, `_p5`,
  `_p7` ni `_p9`. `OP02-102` et `ST06-004` (« Smoker » tous deux) ne se
  proposent jamais l'un l'autre.
- [ ] **AC-5 — Images et cache.**
  - Image `https://tcgplayer-cdn.tcgplayer.com/product/<id>_in_1000x1000.jpg`,
    téléchargée dans le cache disque (web : cache virtuel).
  - Clés préfixées `onepiece_` (`onepiece_op02-106`, `onepiece_op01-016_p3`) :
    aucune collision avec Magic ni Pokémon.
  - 403 ou 404 sur une image : la carte passe par la gestion d'erreur
    d'image existante, sans bloquer les autres.
- [ ] **AC-6 — Jeu.** `onePieceGame()` déclare :
  - `GameId.onePiece`, source « punk-records » sur
    `raw.githubusercontent.com` ;
  - `CardFormat.onePiece` (EN-007) : 63 × 88 mm, coin de 2,5 mm, confirmé
    par une mesure sur les images TCGplayer en fumée ;
  - aucun jeton, aucune zone d'illustration, aucune autre source de scans ;
  - l'espace de cache `onepiece` ;
  - le fond perdu **noir** pour toutes les cartes, sans `edgeSampler`
    (question 4) ;
  - pas de dos « Officiel » (EN-007 AC-6, question 3).

  Les trois racines l'inscrivent dans leur `GameCatalog`. One Piece
  apparaît alors dans le sélecteur.
- [ ] **AC-7 — Textes, exemple, bout en bout.**
  - `presentation/games/one_piece.dart` porte les textes du § « Textes »,
    le deck d'exemple (deck Limitless n° 1 en forme texte, 51 cartes) et la
    planche d'exemple (8 cartes du deck, URL TCGplayer fixes).
  - Un test d'orchestrateur forge la fixture « sim » avec une passerelle
    simulée (fixtures JSON) et produit un PDF au format 63 × 88.
  - Un essai de fumée (`tool/smoke/ft117_one_piece_test.dart`, hors suite)
    résout les deux decks sur les vrais services.

### Lot 2 — langues à filigrane

- [ ] **AC-8 — Français et japonais (desktop, mobile).**
  - Une carte voulue en `fr` ou en `ja` est lue au **même identifiant**
    dans l'index de la langue (lu une fois par session, à la première
    demande). Son nom imprimé est celui de l'index (« Oden Kozuki »), son
    image est l'`img_url` officielle.
  - Identifiant absent de l'index de la langue : repli anglais signalé
    (`LanguageFallback`), comme sur Magic. Une variante de la même carte
    qui existe dans la langue est proposée (« `OP02-106_p1` existe en
    français »).
  - `printLanguages` et `printingsIn` alimentent la bande des langues de
    l'Aperçu.
  - Les images officielles prennent la source `bandai` dans la clé de
    cache : jamais confondues avec l'image TCGplayer de la même carte.

  Preuve : la fixture Nami en français donne 15 cartes françaises et un
  repli (`OP06-104`) ; la fixture Smoker en français donne 16 replis ; les
  deux en japonais, aucun repli.
- [ ] **AC-9 — Filigrane signalé avant l'impression.**
  - Toute image officielle porte le drapeau `watermarked` (carte résolue,
    impression, langue d'une impression). Les images TCGplayer ne le
    portent jamais.
  - Le signalement suit le § « Contrat UI » : mêmes emplacements et mêmes
    composants que la « basse définition » (FT-079), texte « SAMPLE ».
    Jamais bloquant.
  - Desktop et mobile : une carte de base sans `tcgplayer_id`, une variante
    non appariée et une carte dont Limitless ne répond pas (après
    3 tentatives) prennent l'image officielle anglaise, drapeau levé. Le
    lot 2 remplace ainsi « introuvable », « exclue » et l'erreur réseau
    Limitless du lot 1.
- [ ] **AC-10 — Web.**
  - Langues proposées : l'anglais seul. Une ligne `[fr]` ou `[ja]` reste en
    anglais, repli signalé.
  - Aucune requête vers `*.onepiece-cardgame.com` (test : les URL demandées
    par la passerelle et le téléchargeur web).
  - Une variante sans image TCGplayer n'est pas proposée ; une carte de
    base sans `tcgplayer_id` est introuvable (question 2).
  - Fumée dans un vrai navigateur, sur le site de test : le deck d'exemple
    (16 images) et la planche d'exemple se chargent, sans erreur CORS, deux
    fois de suite (cache CloudFront chaud).

## Textes (`presentation/games/one_piece.dart`)

| Champ `GameCopy` | Valeur |
|------------------|--------|
| `name` | `One Piece` |
| `source` | `punk-records` |
| `exampleLines` | `1 Smoker (OP02-093)` / `4xOP02-106` |
| `formatHelp` | `Une carte par ligne : quantité et identifiant, avec ou sans nom. Les exports de Limitless se collent tels quels.` |
| `formatHelpShort` | `Une carte par ligne.` |
| `lineExample` | `4 Tsuru (OP02-106)` |
| `trademark` | `ONE PIECE CARD GAME est une marque de Bandai. ©Eiichiro Oda/Shueisha, Toei Animation ; proxyforge n'y est pas affilié.` |
| `exampleDecklist` | ci-dessous |

```text
Leader
1 Smoker (OP02-093)

Character (42)
4 Tsuru (OP02-106)
4 Monkey.D.Garp (OP02-115)
3 Sengoku (OP02-103)
4 Tashigi (ST06-006)
4 Koby (OP02-098)
3 Smoker (OP02-102)
4 Kuzan (OP02-096)
4 Borsalino (OP02-114)
3 Monkey.D.Garp (ST06-012)
2 Smoker (ST06-004)
4 Sakazuki (OP02-099)
3 Kuzan (OP02-121)

Event (8)
2 Great Eruption (ST06-015)
4 Shockwave (ST06-014)
2 Meteor Volcano (OP02-119)
```

C'est le deck Limitless n° 1 (`/decks/list/1`), mis en forme texte avec les
noms de punk-records.

**Planche d'exemple** — `https://tcgplayer-cdn.tcgplayer.com/product/<id>_in_1000x1000.jpg` :
Smoker 486462, Tsuru 486484, Monkey.D.Garp 486492, Sengoku 486482,
Tashigi 485252, Koby 486474, Kuzan 486468, Borsalino 485246.

**Deux phrases communes deviennent fausses avec `source` seul** :
« Images et données : punk-records » et « seul punk-records est contacté ».
`GameCopy` gagne deux textes facultatifs, vides pour Magic et Pokémon
(phrases actuelles inchangées) :
- crédit : `Données : punk-records. Images : TCGplayer et site officiel
  ONE PIECE CARD GAME.` (web : `Images : TCGplayer.`) ;
- services contactés : `seuls GitHub, Limitless, TCGplayer et le site
  officiel sont contactés.` (web : sans le site officiel).

C'est une retouche de `game_copy.dart`, fichier partagé du socle : à
coordonner avec EN-007 et les autres FT de jeu (Lorcana a le même besoin).

## Contrat UI (lot 2) — aucun écran neuf

Le filigrane réutilise, emplacement par emplacement, le signalement « basse
définition » (FT-079 et FT-080 ; maquette `refs/maquette`, repères H, L2,
G3a). Une carte n'a jamais les deux : une image officielle One Piece n'est
pas « basse définition ».

| Emplacement existant | Composant | Texte |
|----------------------|-----------|-------|
| Vignette d'une carte, Aperçu desktop | `LowResBadge` (badge 22 × 22, contour `wa`, infobulle) | infobulle : `Image officielle ${adjectif} : le mot « SAMPLE » est imprimé en travers de la carte.` |
| Tuile d'une impression, panneau des impressions | puce de `printing_tile.dart` | `Filigrane` |
| Menu des langues d'une carte | suffixe de `language_selector.dart` | `filigrane SAMPLE` |
| Vue grande carte | ligne d'état et note `warn` de `card_zoom_view.dart` | `Image officielle, filigrane SAMPLE` |
| Vignette d'une carte, Aperçu mobile | libellé de `mobile_card_tile.dart` | `Filigrane` |
| Feuille des impressions, mobile | encart de `printings_sheet.dart` | `Image ${adjectif} de ${code} : le mot « SAMPLE » sera imprimé en travers de la carte.` |
| Réglages, sous « Langue préférée » | note existante, par jeu | `En français et en japonais, les images officielles portent le mot « SAMPLE », imprimé tel quel. Les images anglaises n'en ont pas.` |

La note des Réglages demande un troisième texte facultatif dans `GameCopy`
(la note actuelle cite Scryfall et les jetons).

Pas de récapitulatif ni de confirmation avant de forger : ce serait un
élément d'écran neuf, donc une maquette (question 5).

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| 1, 2 | data | `lib/features/forge/data/one_piece/one_piece_decklist_parser.dart` | créer (implémente `DeckParser`, `signatureCount` compris) |
| 3, 4, 8 | data | `data/one_piece/one_piece_gateway.dart` | créer (port, voir ci-dessous) |
| 3, 4, 8 | data | `data/one_piece/http_one_piece_gateway.dart` | créer (throttle `ScryfallThrottle`, `sendUserAgent`) |
| 3, 4, 8 | data | `data/one_piece/one_piece_card_mapper.dart` | créer (fiche d'index → `ResolvedCard`, `Printing`) |
| 3, 4, 8, 9 | data | `data/one_piece/one_piece_source.dart` | créer (`CardResolver`, `PrintingsGateway`, `CardLocalizer`) |
| 6 | data | `data/one_piece/one_piece_game.dart` | créer (`onePieceGame({gateway, officialImages})`) |
| 6 | app | `lib/app/{composition_root,mobile_composition_root,web_composition_root}.dart` | inscrire One Piece (web : `officialImages: false`, `sendUserAgent: false`) |
| 7 | présentation | `presentation/games/one_piece.dart` | remplir (textes, exemple, planche) |
| 7, 9 | présentation | `presentation/game_copy.dart` | trois textes facultatifs (crédit, services contactés, note de langue) |
| 9 | domaine | `models/resolved_card.dart`, `models/printing.dart` | drapeau `watermarked`, faux par défaut |
| 9 | présentation | `cubit/forge_state.dart`, `cubit/forge_cubit.dart`, `formats.dart`, widgets du § Contrat UI | porter et afficher le drapeau |
| — | docs | `AGENTS.md` § Limites | hôtes accordés |
| 1–10 | tests | `test/features/forge/data/one_piece/*`, `test/support/one_piece_fixtures.dart`, `test/fixtures/one_piece/*` | créer |
| 7, 10 | fumée | `tool/smoke/ft117_one_piece_test.dart`, `refs/multi-jeux/qa/ft117-fumee.txt` | créer |

### Port de passerelle

```dart
/// Réponses JSON brutes. Lève un `SourceError` sur réseau coupé, 5xx ou
/// délai dépassé.
abstract interface class OnePieceGateway {
  /// `<langue>/index/cards_by_id.json` ; [language] : `english`, `french`
  /// ou `japanese`.
  Future<Map<String, Object?>> cardIndex(String language);

  /// `english/packs.json`.
  Future<Map<String, Object?>> packs();

  /// `/api/cards/<id>` (variante 0) ou `?v=<variant>` ; `null` : corps vide.
  Future<Map<String, Object?>?> limitlessCard(String id, {int variant = 0});
}
```

### Règles de la source

- **Une carte** : `set` = `op02`, `number` = `106` ou `016_p3`, clé
  `op02-106`. Clé de cache `onepiece_op02-106` ; langue : `~fr`, `~ja`
  (`bindLanguages`, tel quel).
- **Une impression** : pas de date dans l'index. `releasedAt` reçoit une
  date neutre et l'année n'est pas affichée ; l'ordre est celui d'AC-4.
- **Coût réseau** d'un deck de 16 cartes uniques : 1 index (137 Ko en
  gzip), puis 16 appels Limitless (environ 6 s). Ouvrir les impressions
  d'une carte : 1 à 15 appels Limitless de plus, une fois par session.
- **Web** (`officialImages: false`) : `languages` vaut `[en]` ; le
  localisateur répond « absent » à tout ; aucune URL officielle ne sort de
  la source.

### Fixtures (`test/fixtures/one_piece/`), capturées le jour de P3

| Fichier | URL |
|---------|-----|
| `decklists/limitless_1_sim.txt`, `decklists/limitless_6272_text.txt` | texte du cadrage (`onepiece.limitlesstcg.com/decks/list/1` et `/6272`) |
| `punk-records/english.json` | `https://raw.githubusercontent.com/buhbbl/punk-records/main/english/index/cards_by_id.json`, **réduit** aux cartes ci-dessous et à leurs variantes |
| `punk-records/french.json`, `punk-records/japanese.json` | même chemin sous `french/` et `japanese/`, même réduction |
| `punk-records/packs.json` | `https://raw.githubusercontent.com/buhbbl/punk-records/main/english/packs.json`, entier (10 Ko) |
| `limitless/<ID>.json` | `https://onepiece.limitlesstcg.com/api/cards/<ID>` pour les 32 cartes des deux decks |
| `limitless/OP01-016_v<1…9>.json` | `…/api/cards/OP01-016?v=<n>` (`v=9` : corps vide) |
| `limitless/OP09-061_v<1…4>.json`, `limitless/OP14-087_v<1…4>.json`, `limitless/OP09-006_v1.json` | idem (deux appariées et une variante Limitless en trop ; paquet sans label, aucune appariée ; `_r1` sans variante Limitless) |

Cartes gardées dans les index : les 32 des deux decks, plus `OP01-001`,
`OP01-016`, `OP09-006`, `OP09-061`, `OP14-087`, chacune avec toutes ses
variantes. La commande de réduction est notée en tête de
`one_piece_fixtures.dart`. Fichier absent : corps vide ou 404, comme
`FixtureTcgdex`.

**Aucune image réelle dans le dépôt** : les tests d'image utilisent des
images de synthèse.

### Essai de fumée

`flutter test tool/smoke/ft117_one_piece_test.dart`, hors suite, compte
rendu dans `refs/multi-jeux/qa/ft117-fumee.txt` :
- les deux decks résolus, durée, cartes sans `tcgplayer_id` ;
- chaque image TCGplayer demandée en `GET` avec `Origin` : code, dimensions,
  présence de `access-control-allow-origin` ;
- autres impressions de `OP01-016` : variantes appariées et non appariées ;
- rayon du coin mesuré sur trois images ;
- lot 2 : les deux decks en français et en japonais, nombre de replis.

## Précédents réutilisés

| Mécanisme | Précédent | Réutilisé |
|-----------|-----------|-----------|
| Résolution, impressions et langues dans une seule classe, mémo de session | `data/pokemon/tcgdex_source.dart` | même forme, un index au lieu d'un appel par carte |
| Débit et reprises | `data/scryfall_throttle.dart`, `HttpTcgdexGateway` | tel quel (Limitless) |
| Suffixes `[fr]`, `[perso: …]` | `DecklistParser.languageOf`, `designOf`, `stripTags` | tel quel |
| Écriture d'une impression | `DeckParser.withoutPrinting`, `printingSuffix` (FT-112) | tel quel, sans toucher au port |
| Repli de langue, autre impression proposée | `bindLanguages`, `alternativeFor` (FT-079, FT-080) | tel quel |
| Image d'une autre source dans la clé de cache | `CardFace.source` (FT-082) | source `bandai` |
| Signalement par carte, non bloquant | « basse définition » (FT-079) | emplacements et composants |
| Fixtures rejouées, fumée | `test/support/tcgdex_fixtures.dart`, `tool/smoke/ft112_…` | même forme |

## Scénarios BDD de cadrage

```gherkin
Feature: One Piece — exports Limitless

  Scenario: AC-1 - L'export « Copy to Sim » se colle tel quel
    Given l'export « sim » du deck Limitless n° 1
    When je le lis comme une decklist One Piece
    Then aucune ligne n'est « non reconnue »
    And « 4xOP02-106 » donne 4 × l'extension op02, numéro 106

  Scenario: AC-1 - Les en-têtes de section ne sont pas des erreurs
    Given l'export texte du deck Limitless n° 6272
    When je le lis comme une decklist One Piece
    Then « Leader », « Character (50) » et « Event (0) » sont ignorés
    And « 4 Girl (P-096) » donne 4 × l'extension p, numéro 096

  Scenario: AC-2 - Une decklist One Piece collée en Magic
    Given le jeu courant est Magic
    When je colle l'export « sim »
    Then l'app propose de passer à One Piece

  Scenario: AC-4 - Pas d'impression d'une autre carte homonyme
    Given Smoker OP02-102 résolu
    When j'ouvre ses autres impressions
    Then je ne vois ni ST06-004 ni OP02-093

  Scenario: AC-4 - Une variante sans image propre n'est pas proposée (lot 1)
    Given Nami OP01-016 résolue
    When j'ouvre ses autres impressions
    Then je vois _p1, _p3, _p4, _p8 et _p10
    And je ne vois pas _p2

  Scenario: AC-8 - Repli anglais signalé
    Given le deck Smoker, absent en français
    When je forge en français
    Then les 16 cartes sont en anglais et le repli est signalé

  Scenario: AC-9 - Le filigrane est signalé avant l'impression
    Given Nami OP11-041 choisie en français
    When j'ouvre l'Aperçu
    Then sa vignette porte le badge « SAMPLE »
    And la carte anglaise voisine ne le porte pas

  Scenario: AC-10 - Le web ne charge aucune image officielle
    Given l'app web
    When je forge une ligne « 1 Nami (OP11-041) [fr] »
    Then la carte est en anglais, repli signalé
    And aucune requête ne part vers onepiece-cardgame.com
```

## Risques

1. **CORS de TCGplayer intermittent** (relevé ci-dessus). S'il échoue en
   navigateur, le web n'a plus de source : STOP et retour vers Matéo
   (dotgg, question 2).
2. **Limitless non documentée** : elle peut changer ou limiter le débit. Le
   lot 2 dégrade vers l'image officielle sur desktop et mobile ; le web
   reste bloqué.
3. **Appariement des variantes** : une erreur montrerait un autre dessin
   que celui choisi. La fumée liste les paires de `OP01-016` ; Matéo les
   vérifie à l'œil en QA.
4. **punk-records est un dépôt personnel** : structure ou disponibilité
   peuvent changer. Pas d'instantané embarqué en v1.
5. **Coins blancs** des JPEG TCGplayer : recouverts par l'arrondi du
   format ; à vérifier à l'œil sur la planche.
6. **Exports non vérifiés** (OPTCGSim, Bandai TCG+) : la règle « un seul
   identifiant dans la ligne » doit les couvrir ; de vrais exports de
   Matéo restent les bienvenus.

## Questions ouvertes pour Matéo

1. **Cartes DON!!.** Proposition : hors périmètre en v1. Elles sont
   absentes des exports et de punk-records ; la seule source (OPTCG API)
   n'a ni identifiant ni CORS.
2. **Web, quand TCGplayer n'a pas l'image.** Proposition : français et
   japonais absents du web (aucune source tierce à CORS ouvert relevée pour
   ces langues) ; carte de base sans image introuvable, variante non
   proposée. L'autre choix : `static.dotgg.gg` en repli anglais (CORS
   ouvert, filigrane estompé à signaler, conditions non lues, un hôte de
   plus).
3. **Dos de carte.** Aucune image trouvée, donc aucune proposée : pas de
   dos « Officiel » pour One Piece (EN-007 AC-6). Si tu fournis une image
   (photo ou scan à toi), elle s'ajoute en `assets/backs/one_piece.jpg`.
4. **Fond perdu.** Proposition : noir partout. Les bords sont rouges,
   verts, bleus, violets, noirs ou jaunes, et l'illustration va jusqu'au
   bord sur les Leaders et les parallèles ; la palette de `BorderColor`
   n'a pas ces couleurs. L'autre choix : ajouter ces teintes à la palette
   et lire le bord par vote, comme pour Pokémon (touche un fichier
   partagé).
5. **Signalement du filigrane.** Proposition : le badge par carte et les
   textes du § Contrat UI, sans rien de plus. Si tu veux un récapitulatif
   (« 12 cartes avec filigrane ») ou une confirmation avant de forger, il
   faut une maquette.

## Journal de pivot

| Date | Décision | Impacts |
|------|----------|---------|
| 2026-12-10 | **Reporté par Matéo.** Les images TCGplayer portent « SAMPLE » elles aussi (43 sur 48 regardées ; le cadrage n'en avait vu que 3), comme toutes les sources officielles et communautaires contrôlées (`refs/multi-jeux/RECHERCHE-IMAGES-ONEPIECE.md`). DotGG efface le filigrane par traitement d'image, avec des restes sur 26 cartes sur 62 : écarté. Les deux lots sont écrits et commités sur `ft/one-piece` (2215 tests verts d'après l'agent), non fusionnés ; One Piece n'est inscrit dans aucune racine de `ft/nouveaux-jeux`. À reprendre si une source propre apparaît. Voir `refs/multi-jeux/BLOCKED-FT-117.md`. | BLOCKED |
| 2026-12-14 | Spec sortie de `specs/active/` vers `specs/blocked/` sur décision de Matéo : toujours reportée, **non terminée** ; branche `ft/one-piece` gardée, non fusionnée. | rangement |
| 2026-12-10 | Matéo valide la spec, ses propositions et ses hôtes. Web : anglais seul, sans repli DotGG, à juger à l'essai. Pas de dos « Officiel ». Les retouches de fichiers partagés (textes de source, conversion PNG du cache, format de carte dans la planche) sont faites par le socle EN-007 lot 2, pas par cette FT. | APPROVED |
| 2026-12-10 | Spec rédigée d'après le cadrage et les décisions de Matéo. Deux lots : anglais, puis langues à filigrane. | Cette spec |
| 2026-12-10 | Défaut : `raw.githubusercontent.com` seul pour punk-records (un hôte, fraîcheur de 5 min) ; jsDelivr écarté. Index lu une fois par session, pas d'instantané embarqué ni de cache disque. | AC-3 |
| 2026-12-10 | Défaut : une ligne sans identifiant n'est pas reconnue. Le nom ne désigne pas une carte. | AC-1 |
| 2026-12-10 | Défaut : une ligne est reconnue dès qu'elle a une quantité et un seul identifiant, où qu'il soit. Couvre les exports non vérifiés. | AC-1 |
| 2026-12-10 | Défaut : une impression s'écrit ` (ID)`. Une ligne « sim » réécrite devient `4x (OP02-106_p1)` : le port `DeckParser` ne connaît pas le nom, et il n'est pas modifié (fichier partagé). | AC-2 |
| 2026-12-10 | Relevé : les variantes Limitless ne suivent pas les `_pN` officiels. Appariement par le code du paquet, sans autre rapprochement. Le reste n'a pas d'image sans filigrane. | AC-4, AC-9 |
| 2026-12-10 | Défaut : en français, une carte qui n'existe que sous forme de variante (329 cas) reste en anglais, repli signalé, la variante est proposée. Pas de changement de dessin silencieux, comme sur Magic. | AC-8 |
| 2026-12-10 | Défaut : l'anglais passe par TCGplayer sur les trois plateformes ; l'officiel ne sert qu'au français, au japonais et au repli. | AC-5, AC-9 |
| 2026-12-10 | Défaut : pas de date de sortie dans punk-records ; ordre des impressions par suffixe, année non affichée. | AC-4 |
| 2026-12-10 | `GameCopy` gagne trois textes facultatifs (crédit, services contactés, note de langue) : avec plusieurs services, les phrases dérivées de `source` seraient fausses. À coordonner avec EN-007. | AC-7, AC-9 |

## Validation finale

- [ ] `flutter analyze`
- [ ] `flutter test`
- [ ] `flutter build web`
- [ ] Fumée (`tool/smoke/ft117_one_piece_test.dart`), compte rendu collé
- [ ] Lot 2 : fumée web dans un navigateur (AC-10)
- [ ] Essai réel de Matéo : un deck forgé en anglais, puis en français,
  paires de variantes vérifiées à l'œil

### Verdicts QA

| Date | Verdict | Notes |
|------|---------|-------|
| | | |

## Hors scope

- Les cartes DON!! et leur dos (question 1).
- Le dos officiel (question 3).
- Un fond perdu par étirement du bord de l'image.
- Un instantané embarqué de punk-records ; les langues `english-asia`,
  chinois et thaï.
- `optcgapi.com`, `cdn.jsdelivr.net`, `wsrv.nl`.
- Une bulle « Nouveau : One Piece » (EN-007, à décider avec Matéo).
- Tout ce que fait EN-007 : `GameId`, `CardFormat`, teintes, registre de
  présentation, `detectDeckGame`, dos optionnel, sélecteur.
