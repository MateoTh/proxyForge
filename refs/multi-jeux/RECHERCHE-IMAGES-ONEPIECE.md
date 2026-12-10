# Recherche d'images One Piece sans filigrane « SAMPLE » — 2026-12-10

Recherche seule, aucun code d'app. Relevés du 2026-12-10, faits avec `curl`
(en-tête `Origin: https://mateoth.github.io` pour le CORS) et contrôlés **à
l'œil** sur des planches-contact fabriquées hors dépôt.

Convention : **[vu]** = constaté de mes yeux sur une planche-contact ou dans
une réponse HTTP ; **[déduit]** = raisonnement, à confirmer.

## Conclusion

**Aucune source propre.** Aucune des sources essayées ne fournit des images
One Piece réellement sans filigrane, utilisables par l'app.

- Toutes les sources officielles Bandai (sites anglais, japonais, asiatiques,
  chinois, application Bandai TCG+) portent un filigrane sur **toutes** les
  images regardées.
- Les sites communautaires recopient les images officielles, filigrane
  compris.
- **Une seule source s'en approche : DotGG** (`static.dotgg.gg`). Ses images
  sont les images officielles dont le filigrane a été **effacé par
  traitement d'image**. Sur 62 cartes, 36 ne montrent plus de trace visible,
  26 gardent un reste de « SAMPLE » (14 lisibles, 12 ténus). Ce n'est donc
  pas une source propre au sens de la demande : un filigrane estompé compte
  comme filigrane, et les cartes obligatoires `OP05-067`, `OP01-016`,
  `OP02-114` sont dans le lot à filigrane lisible.

Deux points demandent une décision de Matéo avant tout usage de DotGG
(voir « Ce qui reste incertain »).

## Méthode

- Échantillon de référence : 62 cartes (`OP01` à `OP18`, `ST01` à `ST29`,
  `EB01` à `EB05`, `PRB01`, `PRB02`, promos `P-001` et `P-033`, 12 Leaders,
  8 arts alternatifs `_p1`/`_p2`), dont les six obligatoires `OP02-106`,
  `OP05-067`, `OP01-016`, `OP09-061`, `OP14-087`, `OP02-114`.
- Pour chaque source : d'abord les six cartes obligatoires. Si les six
  portent un « SAMPLE » plein, la source est écartée sans aller plus loin
  (inutile de charger un serveur pour 56 images de plus). **Ces sources n'ont
  donc été vues que sur 6 cartes** ; c'est dit dans chaque tableau.
- Les sources non écartées d'emblée ont eu l'échantillon large (DotGG : 62 ;
  dépôt GitHub op029tcg : 60 ; Bandai TCG+ : 32).
- Planches-contact assemblées par un script Dart (paquet `image` du projet),
  6 × 3 cartes de 256 px de large ; pour DotGG, en plus, la bande centrale de
  chaque carte agrandie à 500 px de large (c'est là que passe le filigrane).
- Téléchargements espacés de 0,3 à 0,8 s, une passe par source. Tout est dans
  `/private/tmp/claude-501/s/377001304623/scratchpad/onepiece-propre/`
  (rien dans le dépôt, sauf ce rapport).
- Aucun compte, aucune clé, aucun retrait de filigrane, aucun mandataire.

## Résultat par source

### DotGG — `static.dotgg.gg` (site onepiece.gg)

| Point | Relevé |
|---|---|
| Échantillon | **62 cartes sur 62 trouvées** [vu] |
| Sans trace visible | **36 sur 62 (58 %)** [vu, bande agrandie à 500 px] |
| Reste lisible de « SAMPLE » | **14** : `OP05-067`, `OP01-016`, `OP02-114`, `OP01-001`, `OP03-001`, `OP05-060`, `OP07-019`, `ST10-001`, `OP01-025`, `OP02-004`, `OP03-044`, `OP06-086`, `OP05-067_p1`, `OP02-114_p1` |
| Reste ténu (bouts de lettres, taches) | **12** : `OP02-106`, `OP11-001`, `OP13-001`, `ST01-001`, `EB01-001`, `OP01-006`, `OP05-015`, `OP06-022`, `OP10-005`, `OP12-015`, `ST29-004`, `OP09-061_p1` |
| Six obligatoires | `OP09-061` et `OP14-087` sans trace ; `OP02-106` ténu ; `OP05-067`, `OP01-016`, `OP02-114` lisibles |
| Tendance | Les restes sont surtout sur les extensions anciennes (`OP01` à `OP07`, vieux `ST`) ; de `OP14` à `OP18`, `EB02` à `EB05`, `PRB`, `P-` : aucune trace vue [vu sur l'échantillon, déduit au-delà] |
| Nature | Images officielles retouchées : même cadrage, mêmes 600 × 838, filigrane gommé. Qui a fait la retouche (DotGG ou une source en amont) n'est pas établi [déduit] |
| Dimensions, format | 600 × 838, WebP sans alpha, 150 à 300 Ko |
| Identifiant → URL | `https://static.dotgg.gg/onepiece/card/<id>.webp`, l'identifiant tel quel (`OP02-106`, `OP01-016_p1`, `P-001`). `_p3` et `_p8` répondent 200 ; `_r1` répond 404 ; `DON-001` répond 404 |
| Couverture | Index `api.dotgg.gg/cgfw/getcards?game=onepiece&mode=indexed` : 5 880 entrées, `OP01` à `OP18`, `ST01` à `ST36`, `EB01` à `EB05`, `PRB01`, `PRB02`, 159 promos, 2 119 `_pN`. Cet index n'est pas nécessaire : l'URL se déduit de l'identifiant |
| Langues | **Anglais seul** pour les images. `/jp/`, `/fr/`, `_jp` : 404 |
| CORS images | `access-control-allow-origin: *`, avec ou sans agent de navigateur [vu] |
| CORS index | pas d'`Access-Control-Allow-Origin` (inutilisable par le web, et inutile) |
| Clé, compte | aucun |
| Débit | aucune limite publiée ; Cloudflare, `cache-control: max-age=86400` |
| Conditions | `robots.txt` de `static.dotgg.gg` : conditions « content signals » de Cloudflare ; `robots.txt` de onepiece.gg : interdit les robots d'IA et plusieurs robots d'indexation. Aucune page lue n'autorise ni n'interdit le hotlink ; **conditions d'utilisation non lues** |
| Stabilité | site actif (réseau DotGG, publicité Raptive) ; `last-modified` de `OP02-106.webp` : 2026-06-07 ; cartes `OP18` présentes |

### Sites officiels Bandai

| Source | Échantillon | Filigrane | Notes |
|---|---|---|---|
| `en.onepiece-cardgame.com` | 6 | **6 sur 6**, « SAMPLE » blanc plein [vu] | 600 × 838 PNG ; `OP02-106` et `OP02-114` en 868 × 1213 (1,9 Mo). Un paramètre d'URL (`?sample=0`) ne change rien ; `/original/`, `_o`, `card_nosample/` : 404. Pas de CORS |
| `www.onepiece-cardgame.com` (japonais) | 6 | **6 sur 6**, « SAMPLE » translucide [vu] | 600 × 838 PNG |
| `asia-en.`, `asia-hk.`, `asia-tw.`, `asia-th.` | 1 (`OP02-106`) | même fichier que le japonais | `asia-en` identique à `www` à l'octet près [vu] ; les trois autres ont la même taille (194 020 octets). `Cross-Origin-Resource-Policy: same-site` |
| `www.onepiece-cardgame.cn` (chinois simplifié) | 5 | **5 sur 5**, filigrane en chinois en travers [vu] | Images 454 × 635 sur `source.windoent.com` (CORS `*`), listées par une API ouverte `webadmin.windoent.com/front/op-public/cardList/cardlist/weblist`. **Échantillon limité à 5** : le relevé complet de la liste a été refusé par le garde-fou de l'outil, je n'ai pas insisté |
| `onepiece-cardgame.kr` (coréen) | 0 | **non vu** | La page de liste charge les images par script ; je n'ai pas trouvé l'URL des images |
| `fr.onepiece-cardgame.com` | 0 ici | « SAMPLE » translucide d'après le cadrage | Non revu ; `OP02-106.webp` et `.png` répondent 404 (carte hors catalogue français) |
| **Bandai TCG+** `api.bandai-tcg-plus.com/api/user/card/list?game_title_id=4&card_number=<id>` | **32** (toutes les impressions des six obligatoires) | **32 sur 32**, « SAMPLE » plein [vu] | API ouverte, sans clé, CORS qui renvoie l'origine. Images `files.bandai-tcg-plus.com/card_image/OP-EN/…` en 640 × 894 PNG, **sans** en-tête CORS. Intéressant pour la liste des impressions, pas pour les images |

### Sites et bases communautaires

| Source | Échantillon | Filigrane | Notes |
|---|---|---|---|
| **CDN TCGplayer** | non refait | 43 sur 48 d'après `BLOCKED-FT-117.md` | Repris tel quel, pas recontrôlé ici |
| **Limitless** `limitlesstcg.nyc3.cdn.digitaloceanspaces.com/one-piece/<SET>/<id>_EN.webp` | 6 | **6 sur 6**, « SAMPLE » plein [vu] | Copie de l'officiel anglais, 600 × 838 WebP. Pas d'en-tête CORS pour notre origine |
| Limitless `…_JP.webp` | 6 | **6 sur 6**, translucide [vu] | Copie de l'officiel japonais |
| **OPTCG API** `optcgapi.com/media/static/Card_Images/<id>.jpg` | 6 | **6 sur 6** [vu] | Identique à l'officiel anglais à l'octet près. Pas de CORS |
| **Egman** `img.egmanevents.com/optcg/<id>.webp` | 6 | **6 sur 6**, « SAMPLE » plein [vu] | 600 × 838 WebP, CORS `*`. URL devinée, non documentée |
| **TCG Stacked** `images.tcgstacked.com/cards/onepiece/<id>.jpg` | 6 | **6 sur 6**, « SAMPLE » [vu] | Site de proxies ; 600 × 838 JPEG ; l'image servie pour un identifiant n'est pas toujours l'impression de base. Pas de CORS |
| **Yuyu-tei** `card.yuyu-tei.jp/opc/front/<set>/<n>.jpg` | 6 | pas de « SAMPLE », mais **filigrane de la boutique** en travers [vu] | Vrais scans japonais, 500 × 700 JPEG, CORS `*`. Numérotation propre à la boutique : `op02/10106` n'est pas `OP02-106`. Japonais seul |
| **Car D. Kaizoku** `cdn.cardkaizoku.com/cards_en/<SET>/<id>.png` | 0 | non vu | **403** sans référent du site : accès fermé aux tiers |
| gumgum.gg (`tcgfan.com`) | 0 | non vu | URL des images de cartes non trouvée dans la page |
| optcg.gg | — | — | Pointe vers `asia-en.onepiece-cardgame.com` : images officielles |
| onepiecetopdecks, Cardmarket, wiki Fandom, pricecharting, onepiece-cardgame.dev | 0 | non vu | **403** (défi anti-robot) dès la première requête ; pas insisté |
| CardTrader | 0 | non vu | Images sous identifiants internes ; l'API demande un jeton (éliminatoire) |
| nakamadecks.com | — | — | Domaine à vendre |
| grandlinetcg.com | — | — | Page « Coming Soon » |
| `optcg-api` d'arjunkai (Workers) | 0 | non vu | D'après son README : images servies depuis l'officiel et TCGplayer, scans seulement pour les DON!! et quelques variantes japonaises ; API réservée à deux sites, clé exigée ailleurs (éliminatoire) |

### Dépôts et jeux de données

| Source | Échantillon | Filigrane | Notes |
|---|---|---|---|
| GitHub `op029tcg/optcg-images` | **60** | **57 sur 60** « SAMPLE » [vu] ; 3 sans (`EB03-001`, `EB04-007`, `P-150`) | Images **japonaises**, 527 cartes seulement, tailles mêlées (600 × 838, 416 × 580…), dernier envoi 2026-06-28, sans licence ni README utile. CORS `*` par raw.githubusercontent |
| GitHub `xfreedomdota/OPTCG-Tracker` | 0 | — | 32 images d'un seul personnage : pas une base |
| GitHub `Sparklight-TL/OPTCGSim_FR` | 0 | non vu | Ancien patch français d'OPTCGSim : une archive, pas des images adressables une à une |
| GitHub `commanderpepper/OPTCGSimCardArtChooser` | — | — | Prend ses images sur OPTCG API, donc officielles |
| Hugging Face | — | — | Recherche « optcg », « one piece tcg » : deux jeux de **texte** (`t22000t/optcg-en-cards` et ses plongements), aucune image de carte |
| Kaggle | — | — | Non exploré : téléchargement soumis à un compte (éliminatoire) |
| **OPTCGSim** (paquet d'images du simulateur) | 0 | **non vu** | Les images sont livrées dans l'archive du jeu (site ou Google Drive), pas servies carte par carte : inutilisable par l'app même si elles étaient propres. Archive non téléchargée |

## Ce que j'ai vu, ce que je déduis

**Vu de mes yeux** (planches-contact) :

- 62 images DotGG : aucun « SAMPLE » plein ; 26 avec reste, 36 sans.
- 32 images Bandai TCG+, 6 officielles anglaises, 6 japonaises, 5 chinoises,
  6 Limitless anglaises, 6 Limitless japonaises, 6 OPTCG API, 6 Egman,
  6 TCG Stacked : filigrane sur toutes.
- 60 images du dépôt op029tcg : 57 avec « SAMPLE ».
- 6 images Yuyu-tei : filigrane de la boutique.

**Déduit, à confirmer** :

- Qu'aucune région officielle ne publie sans filigrane : le coréen n'a pas
  été vu, le chinois sur 5 images seulement, le français n'a pas été revu.
- Que les sources écartées sur 6 cartes le seraient sur 50 : elles recopient
  l'officiel (OPTCG API à l'octet près), donc très probable, mais non
  mesuré.
- Que les images DotGG récentes sont toutes sans trace : vu sur une
  vingtaine de cartes de `OP14` à `OP18`, `EB`, `PRB`, `P-`, pas au-delà.
- Le décompte DotGG « sans trace » est fait à 500 px de large. Une trace
  plus fine peut apparaître à l'impression en 63 × 88 mm après upscale ;
  **aucun essai d'impression n'a été fait**.

## Ce qui reste incertain

1. **DotGG est une décision, pas une trouvaille.** Ses images sont des
   images officielles dont quelqu'un a retiré le filigrane par traitement.
   La consigne interdit de le faire nous-mêmes ; s'appuyer sur un tiers qui
   l'a fait revient à en profiter. À toi de dire si c'est acceptable.
2. **Conditions de DotGG non lues.** Pas d'autorisation de hotlink trouvée,
   pas d'interdiction non plus ; le site vit de publicité et son
   `robots.txt` écarte les robots. Un usage par l'app demanderait au moins
   de lire leurs conditions, au mieux de leur demander.
3. **Qualité variable** : 42 % de l'échantillon garde un reste, sans moyen
   pour le code de savoir lesquelles. Le drapeau `watermarked` resterait
   impossible à poser carte par carte.
4. **Anglais seul.** Français et japonais restent sur l'officiel, avec
   filigrane.
5. **Coréen officiel** et **OPTCGSim** : non vus.
6. **TCGplayer** : chiffres repris de `BLOCKED-FT-117.md`, non recontrôlés.

## Fichiers de travail (hors dépôt)

Dans `/private/tmp/claude-501/s/377001304623/scratchpad/onepiece-propre/` :
un dossier par source (`dotgg/`, `tcgplus-six/`, `github-op029tcg/`,
`officiel-en/`, `officiel-jp/`, `officiel-cn/`, `limitless-en/`,
`limitless-jp/`, `optcgapi/`, `egman/`, `tcgstacked/`, `yuyutei/`) et
`_tools/` (liste `sample.txt`, scripts `dl.sh`, `sheet.dart`, `band.dart`,
planches `sheet-*.jpg`, `band-dotgg-*.jpg`, `six-*.jpg`). Dossier
temporaire : il peut disparaître au redémarrage.
