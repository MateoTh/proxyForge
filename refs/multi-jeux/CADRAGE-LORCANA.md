# Pré-cadrage Disney Lorcana — 2026-12-10

Étude de faisabilité, sur le modèle de `CADRAGE-POKEMON.md`. Ce n'est pas une
spec. Rien n'a été codé, aucun compte ni clé créé.

Convention : **[T]** = vérifié par un test le 2026-12-10 (curl, mesure
`sips`, ou script sur les données téléchargées) ; **[D]** = déduit ou connu
de mémoire, à confirmer. Les fichiers de test sont dans
`/private/tmp/claude-501/s/377001304623/scratchpad/lorcana/` (temporaire).

## Verdict

**Faisable avec réserves.** Sur desktop et mobile, rien ne bloque : données
complètes, images officielles en 1468 × 2048. La réserve porte sur le **web** :
une seule source d'images a un CORS ouvert (le CDN de dreamborn.ink), et elle
n'est ni documentée ni assortie de conditions d'utilisation. Effort estimé :
à peu près celui de Pokémon avec une source unique, 1,3 à 1,5 fois avec deux
sources (une par plateforme). Détail au § 8.

## 1. Sources de données (relevés du 2026-12-10)

Toutes les requêtes CORS ont été faites avec
`-H "Origin: https://mateoth.github.io"`.

| Source | Clé | CORS données | CORS images | Langues | Cartes | Avis |
|---|---|---|---|---|---|---|
| **dreamborn.ink** (`/cache/<lang>/cards.json` + `cdn.dreamborn.ink`) | non | `*` [T] | `*` [T] | en, fr, de, it, ja, zh | 3 453 | seule à marcher sur le web ; non documentée |
| **LorcanaJSON** (`lorcanajson.org`) + images Ravensburger | non | **absent** [T] | **403 dès qu'un `Origin` est envoyé** [T] | en, fr, de, it | 3 556 | la plus propre ; desktop et mobile seulement |
| **Lorcast** (`api.lorcast.com/v0`) | non | `*` [T] | **absent** [T] | en seul [T] | 3 519 | vraie API documentée ; anglais seul, images sans CORS |
| lorcana-api.com | non | `*` [T] | absent [T] | en | 2 694 | incomplète : écartée |
| API officielle Ravensburger | jeton | 403 avec `Origin` [T] | idem | — | 0 sans jeton | écartée |

### dreamborn.ink

- `GET https://dreamborn.ink/cache/en/cards.json` → 200, 2,08 Mo,
  `access-control-allow-origin: *`, `cache-control: public, max-age=3600` [T].
  Même fichier en `fr`, `de`, `it`, `ja`, `zh` (200) ; `pt`, `ko` → 404 ;
  `es` rend le fichier anglais (même taille) [T].
- Un tableau de 3 453 cartes, 14 extensions. Champs utiles : `id`, `name`,
  `title` (la version), `setId` (`"001"`), `number` (`"41"`, `"4a"`,
  `"3/P1"` pour une promo), `type`, `rarity`, `language`, `versionId` [T].
- Images : `https://cdn.dreamborn.ink/images/<language>/cards/<id>` (sans
  extension) → `image/webp`, 734 × 1024, `access-control-allow-origin: *`,
  `cache-control: public, max-age=31536000, immutable` [T].
- **L'identifiant n'est pas calculable** : `001-041` pour les premières
  extensions, mais `014/0426f215…` (hachage) à partir de l'extension 10 et
  pour beaucoup de promos (1 343 cartes). `…/en/cards/014-001` → 404 [T]. Il
  faut donc charger l'index pour trouver l'image.
- Le champ `language` de chaque entrée dit dans quelle langue l'image
  existe : le fichier `fr` contient 3 369 cartes `fr` et 83 `en` (promos non
  traduites) ; `it` : 2 999 `it`, 453 `en` ; `ja` : 659 ; `zh` : 1 094 [T].
  `…/fr/cards/001-P1-003` → 404, `…/fr/cards/001-207` → 200 [T].
- `robots.txt` interdit `/api/` mais pas `/cache/` ni les pages [T]. **Aucune
  documentation, aucune condition d'utilisation, aucune limite de débit
  annoncée** : c'est le fichier interne du site. Il peut changer sans
  préavis. Il n'y a qu'un fichier par langue à télécharger (plus une image
  par carte), donc la charge imposée est faible.

### LorcanaJSON + images officielles

- `https://lorcanajson.org/files/current/<lang>/allCards.json` → 200,
  9,7 Mo (en), 10,2 Mo (fr, de), 8,7 Mo (it) ; `ja`, `zh` → 404 [T].
  `metadata.json` (90 octets : `formatVersion` 2.4.1, `generatedOn`
  2026-11-08) sert à savoir s'il faut retélécharger [T]. Il existe aussi un
  fichier par extension (`setdata.<code>.json`) [T, lu sur la page].
- **Aucun en-tête `Access-Control-Allow-Origin`**, en GET comme en OPTIONS
  [T] : inutilisable depuis le navigateur, sauf à republier un index avec le
  site.
- Projet fait pour les développeurs, gratuit, sans clé ; les données
  viennent de l'application officielle [T, lu sur la page].
- 3 556 cartes en anglais, 3 463 en français, 3 460 en allemand, 3 020 en
  italien ; **toutes ont une image** [T]. `id` identique d'une langue à
  l'autre (41 = « Elsa - Snow Queen » = « Elsa - Reine des Neiges ») [T].
- Liens entre impressions fournis : `enchantedId` (240), `epicId` (108),
  `iconicId` (12), `promoIds` (249), `reprintedAsIds` / `reprintOfId` (180),
  `baseId`, `variantIds` [T].
- Images : `https://api.lorcana.ravensburger.com/images/<lang>/set<N>/<numéro>_<hachage>.jpg`,
  JPEG **1468 × 2048** [T]. Sans en-tête `Origin` → 200 ; avec
  `Origin: https://mateoth.github.io` ou `http://localhost:8080` → **403
  « Invalid CORS request »** ; avec `Origin: https://www.disneylorcana.com`
  → 200 [T]. Un `Referer` seul ne gêne pas (200) [T]. Conséquence : desktop
  et mobile passent, le navigateur non.

### Lorcast

- Gratuit, sans clé, API « v0 » en bêta [T, doc `lorcast.com/docs/api`].
- Débit demandé : 50 à 100 ms entre deux requêtes (10 par seconde), sinon
  429 puis bannissement d'IP ; cache conseillé 24 h ; le CDN `*.lorcast.io`
  n'a pas de limite [T, doc].
- `access-control-allow-origin: *` sur `api.lorcast.com` [T].
- **Images** : `image_uris.digital.{small,normal,large}` en **AVIF
  seulement** (146 × 204, 488 × 681, 674 × 940 mesurés) [T]. La doc cite une
  taille `full` 1468 × 2048 JPG ; elle n'est pas dans `image_uris`, mais
  `https://cards.lorcast.io/card/digital/full/<id>.jpg` → 200, 1468 × 2048
  [T]. `.jpg`, `.png`, `.webp` en `large` → 404 [T].
- **Aucun en-tête CORS sur `cards.lorcast.io`** (HEAD et GET) [T].
- Anglais seul : les 3 519 cartes ont `lang: "en"` ; `lang:fr` → 0 résultat ;
  « Reine des Neiges » → 0 [T].

### Écartées

- **lorcana-api.com** (`api.lorcana-api.com/cards/fetch`, `/cards/all`) :
  CORS `*`, mais 2 694 cartes seulement, 204 par extension (ni promos, ni
  la plupart des enchantées), extension 14 absente ; les images pointent
  tantôt chez Ravensburger, tantôt sur `lorcana-api.com/images/…` (PNG
  859 × 1200, sans CORS) [T].
- **API officielle** `api.lorcana.ravensburger.com/v2/catalog/en` : 200 mais
  catalogue vide sans jeton ; 403 avec `Origin` [T].
- Vus en passant, non étudiés : `images.lorcania.com` (WebP 716 × 1000, CORS
  `*`) et `tcgplayer-cdn.tcgplayer.com` (JPEG 716 × 1000, CORS `*`) [T]. Ils
  pourraient servir de repli d'images sur le web, mais il faudrait leur
  index.

### Recommandation

Deux montages cohérents ; le choix dépend de la place donnée au web (§ 9).

- **Recommandé si Lorcana doit sortir sur les trois plateformes : dreamborn
  seul.** Un index par langue (2 Mo, mis en cache), des images WebP déjà
  gérées par `DiskImageCache.toPng`, six langues, CORS partout. Une seule
  implémentation. Contrepartie : source non documentée.
- **Repli (ou premier choix si le web attend) : LorcanaJSON + images
  Ravensburger**, desktop et mobile seulement. Données documentées, quatre
  langues, images deux fois plus grandes.
- Lorcast reste utile comme vérification croisée, pas comme source : anglais
  seul, et ses images n'apportent rien de plus que celles de Ravensburger.

Dans les deux cas le modèle diffère de TCGdex : **on télécharge un index une
fois et toutes les recherches sont locales** (pas de requête par carte).

## 2. Requêtes nécessaires

### Avec un index (dreamborn ou LorcanaJSON)

Tout se fait en mémoire après un seul téléchargement.

| Besoin | dreamborn | LorcanaJSON |
|---|---|---|
| Extension + numéro | `setId == "009" && number == "53"` ; clé unique sur les 3 453 cartes [T] | `setCode == "9" && number == 53` ; pour une promo, ajouter `promoGrouping == "P1"` |
| Nom complet | `name == "Elsa" && title == "Snow Queen"` | `fullName == "Elsa - Snow Queen"` (ou `simpleName`) |
| Toutes les impressions | même `versionId` | même `fullName`, ou suivre `enchantedId`, `promoIds`, `reprintedAsIds` |
| Recherche par nom | sous-chaîne sur `name` + `title` | sous-chaîne sur `simpleName` |

Extrait dreamborn [T] :

```json
{"id":"001-041","name":"Elsa","setId":"001","title":"Snow Queen","type":"character",
 "number":"41","rarity":"uncommon","language":"en","versionId":5, …}
```

« Elsa - Snow Queen » a quatre impressions chez dreamborn (`001-041`,
`001-P1-003` promo, `009-053`, `009-210` épique) et cinq chez Lorcast (une
promo P2 n° 38 en plus) [T].

`versionId` est fiable comme identifiant de groupe : aucun groupe ne mélange
deux noms, aucun nom n'a deux `versionId` [T]. Et sur LorcanaJSON, aucun
`fullName` n'a deux jeux de valeurs (coût, force, volonté, lore, type)
différents [T]. **Le piège Pokémon (même nom, autre carte) n'existe pas** :
le nom complet suffit comme `groupId`.

Extrait LorcanaJSON [T] :

```json
{"id":41,"fullName":"Elsa - Snow Queen","name":"Elsa","version":"Snow Queen",
 "setCode":"1","number":41,"rarity":"Uncommon","promoIds":[661],"reprintedAsIds":[1989],
 "fullIdentifier":"41/204 • EN • 1",
 "images":{"full":"https://api.lorcana.ravensburger.com/images/en/set1/41_23da67….jpg", …}}
```

### Avec Lorcast (pour mémoire) [T]

- Extension + numéro : `GET https://api.lorcast.com/v0/cards/1/42` → la
  carte ; `/cards/1/999` → 404 `{"error":"Card 1/999 not found"}`. Les zéros
  ne passent pas : `/cards/1/041` et `/cards/001/41` → 404.
- Nom complet et impressions :
  `GET /v0/cards/search?q=name:"Elsa" version:"Snow Queen"&unique=prints`
  → 5 impressions (1/41, P1/3, 9/53, 9/210, P2/38).
- **Piège** : `q=Elsa - Snow Queen` et `q="Elsa - Snow Queen"` → 0 résultat
  (le tiret est lu comme un opérateur). `q=elsa snow queen&unique=prints`
  → 5. Sans `unique=prints`, une seule carte (la dernière réimpression).
- Recherche : `q=elsa&unique=prints` → 32 cartes. Une action n'a pas de
  version (`"version": null`) : `q=name:"Be Prepared"`.
- Extension entière : `GET /v0/sets/1/cards` → tableau de 216 cartes.
- Numéros non entiers : `4a` à `4e` (Dalmatian Puppy), `25ja`, `24B`, `1f`.

## 3. Images

| Source | URL | Format | Taille mesurée [T] | dpi à 63 mm |
|---|---|---|---|---|
| Ravensburger (via LorcanaJSON) | `api.lorcana.ravensburger.com/images/en/set1/41_….jpg` | JPEG | 1468 × 2048 (≈ 290 Ko) | 592 |
| Lorcast `full` | `cards.lorcast.io/card/digital/full/<id>.jpg` | JPEG | 1468 × 2048 | 592 |
| dreamborn | `cdn.dreamborn.ink/images/en/cards/001-041` | WebP | 734 × 1024 (≈ 70 Ko) | 296 |
| Lorcast `large` | `cards.lorcast.io/card/digital/large/<id>.avif` | AVIF | 674 × 940 | 272 |

Mesuré avec `sips` sur Elsa - Snow Queen (1/41), Elsa - Spirit of Winter
enchantée (1/207), Never Land - Mermaid Lagoon (3/32, Lieu), la promo P1 n° 3,
une carte de l'extension 14 et la version française de 1/41.

- **Cadrage** : la carte entière, bord à bord, **sans fond perdu**. Rapport
  1468 / 2048 = 0,7168 pour 63 / 88 = 0,7159 : pas de recadrage à faire [T].
- **Coins** : **carrés et opaques**, remplis du noir de la bordure (pixel
  d'angle `(1,1,1)`) [T]. Rien à détourer ; le rayon de coupe vient du
  `CardFormat`.
- **Qualité** : 296 dpi (dreamborn) suffit pour imprimer, mieux que Pokémon
  (242 dpi) ; l'upscale desktop reste utile. 592 dpi (Ravensburger) n'en a
  pas besoin.
- **Formats** : `package:image` 4.9.2 (celui du projet) décode JPEG, PNG,
  WebP ; **il n'a pas de décodeur AVIF** (vérifié dans le dossier `formats`
  du paquet) [T]. Le moteur Flutter ne décode pas l'AVIF nativement sur
  desktop et mobile [D]. Les tailles AVIF de Lorcast sont donc à éviter ;
  c'est sans conséquence puisque JPEG et WebP existent.

## 4. Langues

| Langue | dreamborn (données + images) | LorcanaJSON + Ravensburger |
|---|---|---|
| en | 3 453 | 3 556 |
| fr | 3 369 traduites, 83 en anglais | 3 463, toutes avec image |
| de | 3 366 traduites | 3 460 |
| it | 2 999 traduites | 3 020 |
| ja | 659 traduites | — |
| zh | 1 094 traduites | — |

Tous ces chiffres sont des comptages [T]. Image française de Ravensburger :
`…/images/fr/set1/41_b6998a….jpg`, 1468 × 2048 [T]. Lorcast : anglais seul.

Contrairement à TCGdex, **la carte garde la même extension et le même numéro
dans toutes les langues** (identifiant imprimé « 41/204 • EN • 1 », seule la
langue change) [T sur fr/de/it ; D pour ja/zh]. Le repli vers l'anglais est
simple : chez dreamborn, le champ `language` de l'entrée dit déjà quelle
image prendre.

`CardLanguage` a `zhs` et `zht`, dreamborn un seul `zh` (non vérifié :
simplifié ou traditionnel).

## 5. Format de decklist

### Ce qui est établi

- **Le format de référence est l'export texte de dreamborn.ink : `quantité
  Nom - Version`, un nom par ligne, sans extension ni numéro.** Limitless
  (`docs.limitlesstcg.com/player/decklists`) écrit que les cartes Lorcana
  sont ajoutées « exclusively by their name » et recommande cet export, avec
  l'exemple `4 Aladdin - Street Rat` [T, page lue].
- Les actions, chansons et objets **n'ont pas de version** : `4 Sail the
  Azurite Sea` [T].
- Un outil d'impression tiers (Silhouette Card Maker) lit le même format et
  tolère aussi la virgule : `1 Elsa, Spirit of Winter` ; il ajoute ses
  propres marqueurs `*E*`, `*EPIC*`, `*PROMO*`, `*P2-15*` pour choisir une
  impression, précisément parce que dreamborn n'en exporte pas [T, page lue].
- **Non vérifié** : je n'ai pas pu cliquer sur l'export de dreamborn (pas
  d'en-têtes de section d'après l'exemple de Limitless, à confirmer), ni
  voir un export d'inkdecks (403 anti-robot), de Lorcanito ou de Pixelborn
  (fermé en 2024 ; de mémoire, même grammaire plus un code base64) [D].
  L'application officielle n'a pas d'export texte à ma connaissance [D]. Le
  Play Network de Ravensburger a un import texte, format non montré dans
  l'aide [T].

### Deux decks réels

Contenu relevé sur les pages publiques de dreamborn le 2026-12-10 (cartes et
quantités exactes) ; la mise en forme est celle de la grammaire ci-dessus,
pas un export cliqué. **Il faudra de vrais exports fournis par Matéo comme
fixtures.**

« Sonic Boom Infinity » (`dreamborn.ink/decks/41C8dslTkaqNHLEYAFM0`) :

```
3 Mulan - Disguised Soldier
4 Tipo - Growing Son
4 Cinderella - Dream Come True
2 Kida - Creative Thinker
2 Angel - Experiment 624
2 Cogsworth - Grandfather Clock
3 Merida - Formidable Archer
2 Namaari - Single-Minded Rival
4 Goliath - Clan Leader
4 Tinker Bell - Giant Fairy
4 Ariel - Sonic Warrior
2 Cinderella - Unintentional Icon
2 Hades - Infernal Schemer
2 Cinderella - Stouthearted
4 Sail the Azurite Sea
2 Three Arrows
3 Strength of a Raging Fire
4 And Then Along Came Zeus
3 Let It Go
2 Grab Your Sword
2 Beyond the Horizon
```

« DLC London Main Event 1 Winner » (`dreamborn.ink/decks/4gBonqmvVfiWetkHPS0o`) :

```
2 Judy Hopps - Helpful Officer
4 Higgins - Undercover Officer
3 Eilonwy - Princess of Llyr
4 Nick Wilde - Providing Backup
2 Hamm - Piggy Bank
2 Grandmother Willow - Ancient Advisor
2 Mowgli - Man Cub
4 Judy Hopps - Day Camp Instructor
2 Judy Hopps - On the Case
4 Nick Wilde - Toy Drive Officer
4 Elisa Maza - Hardworking Detective
4 Judy Hopps - Always Vigilant
2 Mickey Mouse - Expedition Leader
2 Belle - Snowfield Strategist
4 Judy Hopps - Uncovering Clues
3 Gaston - Superior Archer
3 Fangmeyer - Icy Officer
3 Judy Hopps - Lead Detective
3 Besties, Assemble!
3 The Horseman Strikes!
```

Chaque liste fait 60 cartes [T].

### Grammaire

```
ligne    = quantité [ "x" ] espace nom [ " - " version ] [ impression ] [ suffixes ]
quantité = 1 à 4 en général (quelques cartes sans limite)
```

Noms à surveiller, tous présents dans les données [T] :
`Angel - Experiment 624` et `Omnidroid - V.10` (finissent par un nombre),
`Besties, Assemble!` (virgule dans une action), `Lilo & Stitch - Fun-Loving
Friends`, `Iago - Loud-Mouthed Parrot` (tiret sans espaces dans la version),
`4*Town - Hottest Band of the Year` (astérisque et chiffre en tête : la ligne
est `4 4*Town - …`). Aucun nom ne contient deux fois ` - `, ni crochets ni
parenthèses [T].

### Distinguer Lorcana de Magic et de Pokémon

- **Le signal fiable est ` - ` (espace, tiret, espace) dans le nom.**
  - Scryfall : `name:/ - / -is:token` → **0 carte** [T].
  - TCGdex : `cards?name= - ` → **0 carte** [T].
  - 78 % des noms anglais Lorcana le portent (2 182 sur 2 789) [T].
- Les 22 % restants (607 actions, chansons, objets) sont indiscernables
  d'une ligne Magic sans extension. Il faut donc décider **sur la liste
  entière**, pas ligne par ligne : une liste dont au moins une ligne porte
  ` - ` et aucune ne porte `(SET) n` ni `CODE n` est du Lorcana. Un deck
  Lorcana sans aucun personnage n'existe pas en pratique [D].
- Dans l'autre sens, aucun des 10 828 noms Lorcana (quatre langues),
  précédé de `4 `, n'est pris pour une ligne complète par la regex Magic
  (`DecklistParser.fullLine`) ni par celle de Pokémon (`_full`) [T, regex
  rejouées en Python].
- **Conséquence pour le socle** : `detectDeckGame` ne compte que les lignes
  « complètes » (extension + numéro). Un export Lorcana n'en a aucune : la
  détection actuelle ne proposera jamais Lorcana. Il faut lui ajouter une
  notion de signature propre au jeu (ici ` - `).

### Écrire une impression choisie

`DeckParser.printingSuffix` doit produire quelque chose que les autres
parsers ne lisent pas. `(P1) 3` et `(10) 53` seraient lus comme du Magic
(`\w{2,6}` entre parenthèses) [T, lecture de la regex]. Proposition :
` #9-53` (extension, tiret, numéro), en tolérant aussi à la lecture `*E*`
et consorts. À trancher (§ 9).

## 6. Particularités des cartes

1. **Dimensions** : 63 × 88 mm, le format standard [D ; cohérent avec le
   rapport des images, T]. Rayon des coins : environ 3 mm [D]. Les images
   ont des coins carrés, donc **rien à mesurer dessus** : à mesurer sur une
   vraie carte.
2. **Lieux (Location), imprimés en paysage.** Dans toutes les sources,
   l'image est **en portrait, tournée d'un quart de tour** (1468 × 2048 chez
   Ravensburger, 734 × 1024 chez dreamborn, 674 × 940 chez Lorcast ; le haut
   de la carte est à droite) [T, image regardée]. **Rien à pivoter pour la
   planche** : elle occupe une case portrait comme les autres. Seule
   question : l'Aperçu la montre couchée ; la redresser à l'écran est du
   confort. 124 Lieux chez LorcanaJSON, `layout: "landscape"` chez Lorcast,
   `type: "location"` chez dreamborn [T].
3. **Pas de recto-verso** : aucun champ de seconde face dans les trois
   sources ; types = Character, Action (dont Song), Item, Location [T].
4. **Pas de jetons** : aucun type jeton dans les données [T]. `Game.tokens`
   est nul.
5. **Dos de carte** : aucune source ne le fournit (quelques URL devinées →
   404, rien sur Wikimedia Commons) [T]. Il faut une image pour
   `assets/backs/` (comme `pokemon.jpg`).
6. **Fond perdu** : bordure noire sur les cartes normales (pixels de bord
   `(1,1,1)`), illustration jusqu'au bord sur les enchantées (bord violet
   sur 1/207) [T]. Les sources ne donnent pas la couleur : on réutilise
   `ImageEdgeSampler`, comme pour Pokémon.
7. **Upscale** : carte entière, `illustration` nulle, comme Pokémon.
8. **Extensions** : numérotées (`1` à `14` aujourd'hui), plus promos (`P1` à
   `P4`, `C1`, `C2`, `D23`, `DIS`, `CC1`, `PD1`, `RPH`…) et « Illumineer's
   Quest » (`Q1` à `Q3`, absentes de dreamborn) [T]. Les codes de promo
   diffèrent un peu d'une source à l'autre (`cp` chez Lorcast, `C1` ailleurs).
9. **Impression thermique** : masquée, comme pour Pokémon.

## 7. Mention légale

- Texte proposé, sur le modèle de `GameCopy` : « Disney Lorcana est une
  marque de Disney, éditée par Ravensburger ; proxyforge n'y est ni affilié
  ni approuvé. » Les cartes portent « Disney Lorcana ©Disney » [T, lu sur
  l'image].
- Lorcast et LorcanaJSON affichent tous deux une mention disant utiliser les
  marques « under Ravensburger's Community Code Policy », être interdits de
  faire payer l'accès, et n'être ni publiés ni approuvés par Disney ou
  Ravensburger [T].
- **Attention** : le document à l'adresse citée
  (`cdn.ravensburger.com/lorcana/community-code-en`, daté de 2023) est un
  **code de conduite de la communauté**, pas une licence de contenu de fans.
  Il range parmi les comportements interdits la création ou la diffusion de
  produits Ravensburger contrefaits ou non autorisés [T, texte extrait du
  PDF]. Je n'ai trouvé aucun texte autorisant la réutilisation des images.

## 8. Risques et inconnues

1. **Web et images (le risque principal).** Ravensburger refuse toute
   origine étrangère, Lorcast n'envoie pas de CORS sur ses images. Seul
   dreamborn passe. Si dreamborn ferme `/cache/` ou son CDN, la version web
   de Lorcana tombe.
2. **dreamborn n'est pas une API.** Ni doc, ni conditions, ni engagement de
   stabilité ; identifiants en partie hachés. À qui demander la permission :
   non identifié.
3. **Juridique.** Disney est plus prompt à réagir que Wizards. Aucune
   licence de contenu de fans trouvée ; les proxys sont une zone grise, et
   l'app sert ici les images officielles de l'éditeur. Risque à assumer par
   Matéo, plus fort pour la version web publique.
4. **Détection du jeu** : le socle (`deck_detection.dart`) est à faire
   évoluer, puisque l'export n'a ni extension ni numéro.
5. **Exports réels non vus** : en-têtes éventuels, export français (noms
   traduits ?), autres sites. Fixtures à fournir.
6. **Couverture inégale** : 3 453 (dreamborn), 3 519 (Lorcast), 3 556
   (LorcanaJSON). Quêtes absentes de dreamborn ; promos non traduites.
7. **Taille de l'index** : 2 Mo par langue (dreamborn), 10 Mo
   (LorcanaJSON ; un index allégé ou les fichiers par extension réduiraient).
8. **Réseau** : `AGENTS.md` demande l'accord de Matéo pour tout nouvel hôte.
   Ici : `dreamborn.ink` et `cdn.dreamborn.ink`, et/ou `lorcanajson.org` et
   `api.lorcana.ravensburger.com`.
9. **Nouvelles extensions** : LorcanaJSON ne suit que l'application
   officielle (quelques jours de retard) ; dreamborn non mesuré.

### Effort par rapport à Pokémon

- Plus simple : pas de piège d'homonymes (`groupId` = nom complet ou
  `versionId`), même numérotation dans toutes les langues, pas d'image
  manquante à contourner, parser trivial, recherches locales.
- Plus lourd : passerelle « index téléchargé et mis en cache » (nouveau
  modèle), détection de jeu à revoir, dos de carte à trouver, écriture d'une
  impression à inventer, entrée de sélecteur et copy.
- **Estimation** : environ 1 × Pokémon avec dreamborn seul ; 1,3 à 1,5 × si
  l'on fait LorcanaJSON pour desktop et mobile et dreamborn pour le web.

## 9. Points à trancher par Matéo

1. **Web ou pas ?** Lorcana sur les trois plateformes (dreamborn, source non
   documentée), ou desktop et mobile d'abord (LorcanaJSON + Ravensburger,
   propre et en 592 dpi) avec le jeu masqué sur le web.
2. **Accepter une source non documentée**, et si oui, tenter de demander
   l'accord de dreamborn (ou demander à Lorcast d'ouvrir le CORS de
   `cards.lorcast.io`, via leur Discord).
3. **Risque Disney** : publier ou non Lorcana sur le site public.
4. **Langues proposées** : en, fr, de, it (sûres) ; ja et zh en plus
   (dreamborn seulement, partielles).
5. **Suffixe d'impression** : ` #9-53` ou autre.
6. **Règle de détection** : ` - ` sur la liste entière ; accepter qu'une
   liste Lorcana faite seulement d'actions ne soit pas reconnue.
7. **Lieux** : les redresser dans l'Aperçu, ou les laisser couchés.
8. **Dos de carte** : source de l'image.
9. **Fixtures** : deux ou trois vrais exports (dreamborn en anglais et en
   français, plus un autre site).

## Annexe — URL testées

| URL | Résultat |
|---|---|
| `api.lorcast.com/v0/sets` | 200, 27 extensions, CORS `*` |
| `api.lorcast.com/v0/cards/1/42` | 200, Elsa - Spirit of Winter, CORS `*` |
| `api.lorcast.com/v0/cards/1/999`, `/1/041`, `/001/41` | 404 |
| `api.lorcast.com/v0/cards/search?q=name:"Elsa" version:"Snow Queen"&unique=prints` | 200, 5 impressions |
| `api.lorcast.com/v0/cards/search?q="Elsa - Snow Queen"&unique=prints` | 200, 0 résultat |
| `api.lorcast.com/v0/cards/search?q=elsa lang:fr&unique=prints` | 200, 0 résultat |
| `api.lorcast.com/v0/sets/<id>/cards` (27 extensions) | 3 519 cartes, toutes `en` |
| `cards.lorcast.io/card/digital/large/<id>.avif` | 200, 674 × 940, pas de CORS |
| `cards.lorcast.io/card/digital/full/<id>.jpg` | 200, 1468 × 2048, pas de CORS |
| `cards.lorcast.io/card/digital/large/<id>.{jpg,png,webp}` | 404 |
| `api.lorcana-api.com/cards/fetch?search=name=…`, `?strict=…`, `/cards/all` | 200, CORS `*`, 2 694 cartes |
| `lorcana-api.com/images/elsa/snow_queen/elsa-snow_queen-large.png` | 200, 859 × 1200, pas de CORS |
| `lorcanajson.org/files/current/{en,fr,de,it}/allCards.json` | 200, 8,7 à 10,2 Mo, pas de CORS |
| `lorcanajson.org/files/current/{ja,zh}/metadata.json` | 404 |
| `api.lorcana.ravensburger.com/images/en/set1/41_….jpg` | 200 sans `Origin` (1468 × 2048) ; 403 avec |
| `api.lorcana.ravensburger.com/v2/catalog/en` | 200 vide ; 403 avec `Origin` |
| `dreamborn.ink/cache/{en,fr,de,it,ja,zh}/cards.json` | 200, 2,1 Mo, CORS `*` |
| `dreamborn.ink/cache/{pt,ko}/cards.json` | 404 |
| `cdn.dreamborn.ink/images/en/cards/001-041` | 200, WebP 734 × 1024, CORS `*` |
| `cdn.dreamborn.ink/images/{fr,de,it,ja,zh}/cards/001-041` | 200 |
| `cdn.dreamborn.ink/images/en/cards/014-001` | 404 (identifiant haché) |
| `cdn.dreamborn.ink/images/{en,fr}/cards/014/0426f215…` | 200, 734 × 1024 |
| `dreamborn.ink/decks/<id>` (4 decks) | 200, liste lisible dans le HTML |
| `inkdecks.com/lorcana-metagame/deck-…` | 403 (anti-robot) |
| `images.lorcania.com/cards/tfc/41_en_elsa-716.webp` | 200, 716 × 1000, CORS `*` |
| `api.scryfall.com/cards/search?q=name:/ - / -is:token` | 0 carte |
| `api.tcgdex.net/v2/en/cards?name= - ` | `[]` |
| `cdn.ravensburger.com/lorcana/community-code-en` | 200, PDF, code de conduite |
