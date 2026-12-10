# Pré-cadrage One Piece Card Game — 2026-12-10

Étude de faisabilité, pas encore une spec. Même plan que
`CADRAGE-POKEMON.md`. Tous les relevés sont du 2026-12-10, faits avec `curl`
et l'en-tête `Origin: https://mateoth.github.io`.

Convention : **[testé]** = constaté par une requête ou une mesure ;
**[déduit]** = raisonnement ou connaissance générale, à confirmer.

## Verdict

**Faisable avec réserves.** Les données, les variantes, les langues et le
format de decklist sont plus simples que pour Pokémon. La réserve porte sur
les **images**, sur deux points que Matéo doit trancher :

1. toutes les images officielles (anglais, français, japonais) portent un
   filigrane **« SAMPLE »** en travers de la carte ;
2. le site officiel n'envoie **aucun en-tête CORS** sur ses images : elles
   sont inutilisables telles quelles par la version web.

Des images anglaises propres et ouvertes au CORS existent (CDN TCGplayer),
mais elles demandent une seconde source pour retrouver leur identifiant.

Effort estimé : parseur, résolveur et impressions **plus légers que
Pokémon** (identifiant unique, pas de `groupId` à calculer, pas de
correspondance de codes d'extension) ; la chaîne d'images est **plus
lourde** (deux hôtes, repli, cas web). Au total, du même ordre que FT-112.

## Sources testées

| Source | Clé | CORS API | CORS images | Langues | Verdict |
|---|---|---|---|---|---|
| **punk-records** (JSON statique sur GitHub) | non | `*` | sans objet (renvoie aux images officielles) | en, fr, jp, + 4 | **recommandée pour les données** |
| **Site officiel Bandai** (images) | non | pas d'API | **aucun**, `Cross-Origin-Resource-Policy: same-site` | en, fr, jp | images desktop/mobile seulement, filigrane SAMPLE |
| **Limitless** `onepiece.limitlesstcg.com/api/cards/<id>` | non | `*` | CDN limité à l'origine Limitless | en | API non documentée ; utile pour `tcgplayer_id` |
| **CDN TCGplayer** (images) | non | sans objet | `*` | en | **seules images sans filigrane** |
| **OPTCG API** `optcgapi.com` | non | `*` | **aucun** | en | repli pour les données ; seule source des DON!! |
| **dotgg** | non | pas d'`Allow-Origin` sur l'API | `*` sur `static.dotgg.gg` | en | images avec filigrane estompé |
| **apitcg.com** | **oui** | — | — | — | **éliminée** |
| `onepiece-cardgame.dev` | — | — | — | — | éliminée (403, défi Cloudflare) |
| `tcgcsv.com` | non | aucun | — | en | éliminée pour le web |

### punk-records — recommandée pour les données [testé]

Dépôt `github.com/buhbbl/punk-records` : un jeu de données JSON statique,
généré par l'outil `vegapull` à partir du site officiel. Dernière mise à
jour automatique : 2026-12-04.

- `https://raw.githubusercontent.com/buhbbl/punk-records/main/<langue>/…`
  → 200, `access-control-allow-origin: *`, gzip, `cache-control: max-age=300`.
- Même contenu par `https://cdn.jsdelivr.net/gh/buhbbl/punk-records@main/…`
  → 200, `access-control-allow-origin: *`, brotli, cache d'une semaine.
- Pas de clé, pas d'API à proprement parler : ce sont des fichiers. Les
  limites sont celles de GitHub raw et de jsDelivr (non chiffrées ici).
- Dossiers de langue : `english`, `french`, `japanese`, `english-asia`,
  `chinese-hongkong`, `chinese-taiwan`, `thai`.
- Fichiers par langue :
  - `index/cards_by_id.json` — identifiant → fiche courte avec `img_url`
    (anglais : 1,75 Mo, **137 Ko en gzip** ; français : 1,06 Mo) ;
  - `index/by_name.json` — nom en minuscules → liste d'identifiants
    (anglais : 86 Ko, 1 235 noms) ;
  - `cards/<pack_id>/<id>.json` — fiche complète d'une carte ;
  - `data/<pack_id>.json` — toutes les cartes d'un paquet ;
  - `packs.json`, `manifest.json`.
- Volumes : anglais 5 118 entrées (2 969 cartes de base, 1 737 `_pN`,
  412 `_rN`) ; français 3 144 ; japonais 5 273. **Aucune entrée sans
  `img_url`.**
- Licence : le code est en AGPL-3.0 ; les données restent la propriété de
  Bandai (« Use at your own discretion », dit le README).
- Le chemin d'une fiche complète demande le `pack_id` (ex. `569101` pour
  OP01), et un parallèle peut vivre dans un autre paquet que sa carte de
  base (`OP01-001_p2` est dans le paquet `…801`). **Il faut donc charger
  l'index une fois** ; il suffit d'ailleurs à tout le pipeline (nom, image,
  variantes).

Extrait de `english/cards/569101/OP01-001.json` :

```json
{"attributes":["Slash"],"block_number":1,"category":"Leader","colors":["Red"],
 "cost":5,"counter":null,"effect":"[DON!! x1] [Your Turn] All of your Characters gain +1000 power.",
 "id":"OP01-001",
 "img_full_url":"https://en.onepiece-cardgame.com/images/cardlist/card/OP01-001.png",
 "name":"Roronoa Zoro","pack_id":"569101","power":5000,"rarity":"Leader",
 "trigger":null,"types":["Supernovas","Straw Hat Crew"]}
```

### Site officiel Bandai [testé]

- Pas d'API : `https://en.onepiece-cardgame.com/cardlist/` est une page HTML
  (302 vers `?series=569118`).
- Images à URL prévisible :
  - anglais : `https://en.onepiece-cardgame.com/images/cardlist/card/OP01-001.png` → 200 ;
  - japonais : `https://www.onepiece-cardgame.com/images/cardlist/card/OP01-001.png` → 200 ;
  - français : `https://fr.onepiece-cardgame.com/images/cardlist/card/OP09-001.webp` → 200
    (en `.webp` ; `…/OP01-001.png` → 404).
- **Aucun `Access-Control-Allow-Origin`**, et
  `cross-origin-resource-policy: same-site` : un navigateur refuse ces
  images depuis une autre origine. Desktop et mobile ne sont pas concernés.
- Pas de `robots.txt` (404). Conditions d'utilisation : non trouvées sur la
  page d'accueil ; à lire avant de s'engager.

### Limitless [testé]

- `https://onepiece.limitlesstcg.com/api/cards/OP01-001` → 200, JSON,
  `access-control-allow-origin: *`. Fonctionne aussi pour `ST01-001`,
  `P-001`, `EB01-001`, `PRB01-001`, `OP18-001`.
- Variante : `?v=1`, `?v=2`. Au-delà de la dernière, ou pour un identifiant
  inconnu : **200 avec un corps vide** (pas de 404).
- Chaque réponse donne `tcgplayer_id` (454512 pour OP01-001, 454513 pour sa
  variante 1).
- **Non documentée.** `/api/cards` et `/api/cards?q=Zoro` → 500. Pas de
  recherche par nom, pas de liste des variantes. Elle peut changer sans
  préavis.
- Images Limitless : `https://limitlesstcg.nyc3.cdn.digitaloceanspaces.com/one-piece/OP01/OP01-001_EN.webp`
  → 200 mais **sans** `Allow-Origin` pour notre origine (l'en-tête n'est
  renvoyé que pour `https://onepiece.limitlesstcg.com`). Filigrane SAMPLE.
- La numérotation des variantes ne recoupe pas toujours l'officielle :
  `OP09-006?v=1` est vide alors que l'officiel a `OP09-006_r1`.

Extrait :

```json
{"id":69,"card_id":"OP01-001","variant":0,"set":"OP01","number":"1","language":"en",
 "category":"leader","color":"red","name":"Roronoa Zoro","rarity":"L",
 "tcgplayer_id":454512,"set_name":"Romance Dawn","release_date":"2022-12-02"}
```

### CDN TCGplayer [testé]

- `https://tcgplayer-cdn.tcgplayer.com/product/454512_in_1000x1000.jpg` →
  200, `access-control-allow-origin: *`, JPEG 600 × 838, **sans filigrane**.
- Trois cartes vérifiées à l'œil (OP01-001, sa variante 1, OP13-001) :
  propres. Une variante (485262) sort en 716 × 1000.
- Pas de taille supérieure : `_in_2000x2000` et `_1000w` → 403.
- Anglais seulement. L'identifiant de produit n'est pas dérivable du numéro
  de carte : il faut Limitless (ou un autre intermédiaire).
- Conditions d'utilisation du hotlink : non vérifiées.

### OPTCG API — repli pour les données [testé]

- `https://optcgapi.com/api/sets/card/OP01-001/` → 200, JSON,
  `Access-Control-Allow-Origin: *`. Sans clé. La documentation demande
  seulement de ne pas faire « an insane amount of API calls » (serveur
  personnel de l'auteur). Douze appels d'affilée : douze 200, environ 0,38 s
  chacun, aucun en-tête de quota.
- **Trois familles de routes selon l'origine de la carte** :
  `/api/sets/card/<id>/` (OP, EB), `/api/decks/card/<id>/` (ST),
  `/api/promos/card/<id>/` (P). `ST01-001` sur la route `sets` → 404.
- Une réponse est un tableau : la carte et ses parallèles
  (`card_image_id` : `OP01-001`, `OP01-001_p1`).
- Recherche par nom : `/api/sets/filtered/?card_name=Roronoa%20Zoro` → 49
  résultats ; la même requête sur `decks` → 14, sur `promos` → 34.
- Anglais seulement ; base annoncée de OP-01 à OP-15.
- **Images** `https://optcgapi.com/media/static/Card_Images/OP01-001.jpg` :
  le fichier est **identique à l'octet près** au PNG officiel (153 213
  octets, `cmp` égal), donc avec filigrane, et **sans en-tête CORS**.
- DON!! : `/api/allDonCards/` → 187 cartes avec image (voir plus bas).

### Éliminées [testé]

- **apitcg.com** : la page d'accueil demande de créer un compte et d'envoyer
  la clé dans `x-api-key` ; offre gratuite de 1 000 requêtes par mois.
  `https://www.apitcg.com/api/one-piece/cards?id=OP01-001` → 404.
  Clé obligatoire : éliminatoire.
- **dotgg** : `https://api.dotgg.gg/cgfw/getcards?game=onepiece&mode=indexed`
  → 200 (3,4 Mo) mais sans `Access-Control-Allow-Origin`. Ses images
  `https://static.dotgg.gg/onepiece/card/OP01-001.webp` ont `*` (35
  identifiants sur 35 testés présents, parallèles compris), en 600 × 838,
  avec un filigrane **estompé mais visible**. Conditions non vérifiées.
- **tcgcsv.com** : `/tcgplayer/68/groups` → 200 sans CORS.
- **wsrv.nl** (mandataire d'images public) :
  `https://wsrv.nl/?url=en.onepiece-cardgame.com/images/cardlist/card/OP01-001.png`
  → 200, `access-control-allow-origin: *`, PNG 600 × 838. Fonctionne aussi
  pour l'image française. Ce n'est pas une source mais un contournement du
  CORS ; dépendance à un tiers, à ne retenir que sur décision de Matéo.

## Requêtes nécessaires

Avec punk-records, une seule requête par langue suffit pour tout résoudre :

| Besoin | Requête |
|---|---|
| Carte par identifiant | `GET …/english/index/cards_by_id.json`, puis lecture de la clé `OP01-001` |
| Toutes les impressions | les clés de l'index qui commencent par `OP01-001` : `OP01-001`, `OP01-001_p1`, `OP01-001_p2` |
| Recherche par nom | `GET …/english/index/by_name.json`, clé `roronoa zoro` → liste d'identifiants |
| Fiche complète (texte) | `GET …/english/cards/<pack_id>/<id>.json` — inutile au pipeline |

**Identification des variantes [testé].** Suffixe sur l'identifiant de
base :

- `_pN` : parallèle ou art alternatif (`OP01-016` a `_p1` à `_p10`) ;
- `_rN` : réimpression avec un autre cadre ou logo (`OP09-006_r1`).

Le suffixe est le même sur le site officiel, punk-records, OPTCG API et
dans le nom des images. Les listes diffèrent selon la langue : le japonais
a `OP01-001_p3`, l'anglais non.

**`groupId` [déduit].** L'identifiant de base (`OP01-001`) désigne une carte
de jeu unique : toutes ses variantes ont le même texte. C'est l'équivalent
direct de l'oracle_id, sans le piège de Pokémon. À l'inverse, **le nom ne
suffit pas** : « Roronoa Zoro » couvre des dizaines de cartes différentes.
Les « autres impressions » se cherchent donc par identifiant de base, pas
par nom.

Repli en anglais sans punk-records : `optcgapi.com/api/{sets|decks|promos}/card/<id>/`
(la famille se déduit du préfixe de l'identifiant).

## Images

Mesures avec `sips` sur les fichiers téléchargés dans
`/private/tmp/claude-501/s/377001304623/scratchpad/onepiece/img/` [testé] :

| Fichier | Format | Dimensions | Filigrane |
|---|---|---|---|
| officiel anglais `OP01-001.png`, `OP01-001_p1.png`, `OP09-001.png` | PNG palette + alpha | 600 × 838 | SAMPLE blanc opaque |
| officiel japonais `OP01-001.png` | PNG palette + alpha | 600 × 838 | SAMPLE translucide |
| officiel français `OP09-001.webp` | WebP + alpha | 600 × 838 | SAMPLE translucide |
| Limitless `OP01-001_EN.webp` | WebP | 600 × 838 | SAMPLE blanc opaque |
| dotgg `OP01-001.webp` | WebP sans alpha | 600 × 838 | SAMPLE estompé |
| TCGplayer `454512_in_1000x1000.jpg` | JPEG | 600 × 838 | **aucun** |

- **Résolution** : 600 px pour 63 mm, soit environ **242 dpi**, comme
  TCGdex. L'upscale de la carte entière a du sens, comme pour Pokémon.
  Le rapport 600 / 838 = 0,716 correspond à 63 / 88.
- **Recadrage** : l'image est coupée au bord de la carte, sans marge.
- **Coins** : arrondis, **transparents** sur les PNG officiels. Le premier
  pixel opaque de la première ligne est à x = 21, 23 ou 25 selon le
  fichier, soit un rayon de 2,2 à 2,6 mm. Les JPEG TCGplayer ont des coins
  blancs. Dans les deux cas il faut remplir les coins.
- **Qualité** : les PNG officiels sont en **palette (256 couleurs)**, avec
  un tramage visible à fort grossissement. Le JPEG TCGplayer est en
  couleurs vraies mais compressé (96 à 158 Ko). Suffisant pour un proxy à
  63 × 88 mm, pas mieux que Pokémon.
- **Cartes sans image** : aucune dans les index punk-records (anglais,
  français, japonais). Chez TCGplayer, à vérifier carte par carte : un
  `tcgplayer_id` absent ou une 403 demandent un repli vers l'officielle.

## Langues

- **Anglais, japonais, français** : tous trois servis par punk-records et le
  site officiel [testé]. Le français s'appelle « Oden Kozuki » là où
  l'anglais dit « Kouzuki Oden » : les noms sont bien localisés.
- **Français incomplet** [testé] : 1 976 identifiants de base contre 2 969
  en anglais, et **329 cartes n'existent en français que sous forme de
  variante** (`OP01-016_p1` existe, pas `OP01-016`). Il faut un repli vers
  l'anglais, signalé, comme pour Pokémon.
- Les **identifiants sont communs** aux trois langues : passer d'une langue
  à l'autre revient à changer d'index. C'est plus simple que TCGdex et le
  japonais.
- Les images sans filigrane n'existent qu'en anglais.

## Format de decklist

Deux exports de Limitless, reconstitués à partir de la page et du script
d'export de `onepiece.limitlesstcg.com/decks/list/1` et `/decks/list/6272`
[testé : contenu réel, format lu dans `decklist-2eb85c1b.js`].

**Export « Copy to Sim »** — une ligne `<quantité>x<identifiant>`, sans nom,
sans section, le Leader en premier :

```
1xOP02-093
4xOP02-106
4xOP02-115
3xOP02-103
4xST06-006
4xOP02-098
3xOP02-102
4xOP02-096
4xOP02-114
3xST06-012
2xST06-004
4xOP02-099
3xOP02-121
2xST06-015
4xST06-014
2xOP02-119
```

**Export texte** — sections, puis `<quantité> <nom> (<identifiant>)` :

```
Leader
1 Nami (OP11-041)

Character (50)
4 Kumacy (OP14-102)
4 Zeus (OP11-106)
4 Girl (P-096)
1 Sanji (OP15-047)
4 Dr. Hogback (OP14-110)
4 Perona (OP14-111)
3 Kikunojo (OP06-104)
2 Baby 5 (OP12-112)
2 Roronoa Zoro (OP15-113)
4 Nami (EB03-053)
4 Borsalino (EB04-058)
2 Silvers Rayleigh (OP14-108)
4 Nico Robin (EB03-055)
4 Gecko Moria (OP14-104)
4 Edward.Newgate (OP13-042)

Event (0)
```

**Grammaire proposée :**

- identifiant : `(OP|ST|EB|PRB)\d{2}-\d{3}` ou `P-\d{3}`, avec un suffixe
  facultatif `_p\d+` ou `_r\d+` — les 5 118 identifiants anglais et les
  5 273 japonais suivent ce motif, sans exception [testé] ;
- ligne « sim » : `^(\d+)\s*x\s*(<id>)$` ;
- ligne « texte » : `^(\d+)\s*x?\s+(.+?)\s+\((<id>)\)$` ;
- en-têtes ignorés : `Leader`, `Character (42)`, `Event (8)`, `Stage (n)`,
  et probablement `DON!!` ;
- suffixes `[fr]` et `[perso: nom]` comme pour les autres jeux.

**Les exports ne disent pas quelle variante** : c'est toujours l'identifiant
de base. Pour écrire un choix d'artwork dans la decklist
(`DeckParser.printingSuffix`), on peut garder le suffixe officiel :
`4xOP01-016_p3`.

**Non vérifié** : l'export exact d'OPTCGSim, de l'application officielle
Bandai TCG+ et des autres constructeurs de deck. Le bouton de Limitless
s'appelle « Copy to Sim », ce qui laisse penser que `NxID` est le format du
simulateur [déduit]. Il faut de **vrais exports fournis par Matéo** comme
fixtures.

**Distinction avec les autres jeux :**

- l'identifiant One Piece est très typé : un préfixe de lettres collé à
  deux chiffres, un tiret, trois chiffres. Ni Magic (`(2ED) 162`) ni
  Pokémon (`OBF 125`) n'écrivent l'extension et le numéro en un seul mot ;
- `4xOP02-106` n'est reconnu ni par `_full` ni par `_simple` du parseur
  Pokémon, qui exigent un espace après la quantité [lu dans le code] ;
- `1 Smoker (OP02-093)` sera pris par les parseurs Magic et Pokémon comme
  une ligne « simple » (nom seul), donc **non complète** : comme
  `detectDeckGame` ne compte que les lignes complètes, One Piece l'emporte
  [déduit, à couvrir par un test] ;
- à l'inverse, le parseur One Piece doit refuser toute ligne sans
  identifiant, pour ne pas reconnaître une decklist Magic.

## Particularités des cartes

- **Dimensions** : 63 × 88 mm, le format standard [déduit ; cohérent avec le
  rapport des images]. Rayon des coins : **2,5 mm** d'après les images
  (2,2 à 2,6 mm mesurés) ; la valeur physique n'a pas été vérifiée.
  `CardFormat` identique à celui de Pokémon.
- **Leader** : une carte au format et à l'orientation ordinaires, présente
  dans la decklist en quantité 1, avec la même forme d'identifiant
  [testé sur les exports]. Rien de particulier pour l'impression. Le Leader
  ne va pas dans le deck de 50 cartes [déduit].
- **DON!!** :
  - **absentes des decklists** exportées [testé sur deux listes] ;
  - **absentes de punk-records** : aucune entrée de catégorie `Don` dans les
    trois index, alors que le schéma la prévoit [testé] ;
  - **présentes dans OPTCG API** : `/api/allDonCards/` renvoie 187 cartes
    avec image (714 × 1000 pour celle testée), sans identifiant de carte
    (`don_id` nul), nommées en clair (« DON!! Card (Egghead) »). Images sans
    en-tête CORS [testé] ;
  - un deck DON!! compte 10 cartes identiques en jeu [déduit] ;
  - c'est l'équivalent le plus proche des jetons : une section facultative
    « 10 DON!! », avec un choix de design. `TokenSupport` ne convient pas
    tel quel (rien à détecter dans le texte des cartes).
- **Paysage, recto-verso** : aucune carte de ce type à ma connaissance
  [déduit, non vérifié dans les données, qui n'ont pas de champ pour cela].
- **Dos** : un dos unique pour les cartes du deck et le Leader, un dos
  différent pour les DON!! [déduit, non vérifié]. Aucune image de dos
  trouvée dans les sources testées : il faudra en fournir une, comme
  `pokemon.jpg`.
- **Fond perdu** : aucune source ne donne la couleur de bordure. Les cartes
  ordinaires ont un bord de la couleur de la carte (rouge uni sur
  `OP09-001` : les quatre bords à environ (178, 28, 32)). Sur les Leaders
  et les parallèles, **l'illustration va jusqu'au bord** : sur `OP01-001`,
  le milieu du bord haut est vert (les cheveux), le bord gauche gris clair,
  le bas rouge [testé]. L'`EdgeColorSampler` de Pokémon s'applique, mais le
  résultat sera moins propre sur ces cartes ; un fond perdu par étirement
  du bord serait plus juste.

## Mention légale

Relevé sur les sites officiels anglais et français [testé] :

> ©Eiichiro Oda/Shueisha — ©Eiichiro Oda/Shueisha, Toei Animation

Le README de punk-records ajoute Bandai Namco Entertainment Inc. ; le bord
des cartes porte « BANDAI ».

Proposition, sur le modèle des mentions existantes : « ONE PIECE CARD GAME
est une marque de Bandai. ©Eiichiro Oda/Shueisha, Toei Animation. proxyforge
n'est ni affilié à Bandai, Shueisha ou Toei Animation, ni approuvé par
eux. » La formulation exacte est à valider par Matéo.

## Risques et inconnues

1. **Filigrane SAMPLE.** Toutes les images officielles en portent un. Pour
   le français et le japonais, il n'y a pas d'alternative trouvée.
2. **CORS des images.** Le web ne peut charger ni les images officielles ni
   celles d'OPTCG API ou de Limitless. Seuls TCGplayer et dotgg sont
   ouverts, en anglais.
3. **Chaîne « image propre » fragile.** Elle repose sur l'API non
   documentée de Limitless pour obtenir `tcgplayer_id`, avec une
   numérotation des variantes qui ne recoupe pas toujours l'officielle.
4. **punk-records est un dépôt personnel.** Il peut s'arrêter ou changer de
   structure (le manifeste est déjà en version 2.0). Parade possible :
   embarquer un instantané de l'index dans l'app et ne lire le dépôt que
   pour les nouveautés.
5. **Conditions d'utilisation non lues** pour le site Bandai, le CDN
   TCGplayer, dotgg et Limitless (hotlink, usage automatisé).
6. **Limites de débit** : aucune n'est publiée. OPTCG API tourne sur le
   serveur personnel de son auteur.
7. **Formats de decklist** : seuls les deux exports Limitless sont
   vérifiés.
8. **DON!!, dos de carte, rayon physique des coins** : non vérifiés.
9. **Réseau** : `AGENTS.md` demande l'accord de Matéo pour tout nouvel
   hôte. Selon les choix : `raw.githubusercontent.com` ou
   `cdn.jsdelivr.net`, `en.` / `fr.` / `www.onepiece-cardgame.com`,
   `onepiece.limitlesstcg.com`, `tcgplayer-cdn.tcgplayer.com`,
   `optcgapi.com`.

## Points à arbitrer par Matéo

1. **Le filigrane SAMPLE est-il acceptable** sur un proxy ? Si oui, tout se
   simplifie (images officielles, trois langues). Si non, anglais seulement,
   par TCGplayer.
2. **Images sur le web** : (a) TCGplayer via Limitless, anglais seul ;
   (b) dotgg, anglais, filigrane estompé ; (c) mandataire wsrv.nl sur les
   images officielles, trois langues ; (d) One Piece absent du web.
3. **Données** : punk-records lu en ligne, ou instantané embarqué.
4. **Langues proposées** : anglais seul, ou anglais + français + japonais
   avec repli.
5. **DON!!** : hors périmètre, ou section facultative de 10 cartes.
6. **Dos de carte** : quelle image, et faut-il un dos DON!! distinct.
7. **Fixtures** : de vrais exports (OPTCGSim, application officielle).
8. **Sélecteur à l'accueil** : maquette et copy du troisième jeu.
