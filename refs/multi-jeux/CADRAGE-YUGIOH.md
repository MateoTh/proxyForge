# Pré-cadrage Yu-Gi-Oh! — 2026-12-10

Notes de cadrage pour un troisième jeu derrière l'interface `Game` (EN-006),
sur le modèle de `CADRAGE-POKEMON.md`. Ce n'est pas une spec : rien n'est
codé, aucun compte ni clé n'a été créé.

**Convention.** « Vérifié » = constaté ce jour par un appel `curl` réel (URL
et résultat notés). « Déduit » = raisonnement ou souvenir, à confirmer. Les
fichiers téléchargés pour les mesures sont dans
`/private/tmp/claude-501/s/377001304623/scratchpad/yugioh/` (dossier
temporaire).

## Verdict

**Faisable avec réserves.**

- **Desktop et mobile : faisable tel quel** avec YGOPRODeck. Une requête par
  deck, images de 813 × 1185 px (350 dpi à 59 mm), artworks alternatifs
  fournis, jetons présents. Effort estimé : **0,6 à 0,8 fois Pokémon**.
- **Web : bloqué avec YGOPRODeck**, pour deux raisons indépendantes : les
  images n'ont **pas d'en-tête CORS** pour notre origine (vérifié), et leur
  règle **interdit le hotlink**. Le web ne passe que par une autre source
  d'images (Yugipedia, CORS ouvert, vraies cartes scannées mais tailles
  inégales et 1 requête/s), ou alors Yu-Gi-Oh! est masqué sur le web.
- **Pas de carte en français imprimable** avec YGOPRODeck : les noms et
  textes existent en fr/de/it/pt, mais les images sont en anglais seulement.

## 1. Sources de données

### Tableau comparatif (tout vérifié le 2026-12-10)

| Source | Gratuite, sans clé | CORS API | CORS images | Images de carte entière | Conditions |
|---|---|---|---|---|---|
| **YGOPRODeck** `db.ygoprodeck.com/api/v7` | oui | `*` | **absent** (réservé à `https://ygoprodeck.com`) | oui, 813 × 1185, rendus anglais | 20 req/s, hotlink interdit |
| **Yugipedia** `yugipedia.com/api.php` (MediaWiki) | oui | `*` | `*` | oui, scans réels, toutes langues, 469 à 2 798 px de large | 1 req/s, User-Agent descriptif, cache 30 jours |
| **YGOResources** `db.ygoresources.com` (ex-YGOrganization) | oui | `*` | `*` | **non** : vignettes d'illustration 200 à 256 px | « ne demandez que le nécessaire », cache par révision |
| yaml-yugi `dawnbrandbots.github.io/yaml-yugi/cards.json` | oui | `*` | — | non (données seules) | fichier unique de **110 Mo** |
| Base officielle Konami `db.yugioh-card.com` | — | absent | — | — | pas d'API, pages HTML |
| ygocdb.com | — | absent | — | — | `/api/?search=` rend du HTML ; écarté |

### YGOPRODeck (recommandée pour desktop et mobile)

Guide lu : `https://ygoprodeck.com/api-guide/` (HTTP 200, v7, « last update
3rd September 2026 »). Textes exacts relevés :

- Débit : « *Rate Limiting on the API is enabled. The rate limit is 20
  requests per 1 second. If you exceed this, you are blocked from accessing
  the API for 1 hour.* »
- Données : « *Please download and store all data pulled from this API
  locally to keep the amount of API calls used to a minimum. Failure to do
  so may result in either your IP address being blacklisted or the API being
  rolled back.* »
- **Images, en tête de page** : « *NOTE ON IMAGES: Do not continually
  hotlink images directly from this site. Please download and re-host the
  images yourself. Failure to do so will result in an IP blacklist.* »
- **Images, section Card Images** : « *You must download and store these
  images yourself! Please only pull an image once and then store it locally.
  If we find you are pulling a very high volume of images per second then
  your IP will be blacklisted and blocked.* »
- Langues : « *Card images are only stored in English.* »
- Gratuité : « *our API is and always will be completely free to use* ».
  Aucune clé. Aucune mention d'attribution obligatoire ni d'interdiction
  d'usage dans une application (je n'ai trouvé ni l'un ni l'autre dans la
  page).

En-têtes relevés avec `Origin: https://mateoth.github.io` :

- API, `GET` et `OPTIONS` sur `cardinfo.php` : `access-control-allow-origin: *`,
  `access-control-allow-methods: GET`, `cache-control: max-age=1800`.
- Images, `https://images.ygoprodeck.com/images/cards/46986414.jpg` :
  **aucun** `access-control-allow-origin`, seulement `vary: Origin`. Avec
  `Origin: https://ygoprodeck.com`, la réponse porte
  `access-control-allow-origin: https://ygoprodeck.com`. Le CORS est donc
  volontairement limité à leur site.

**Ce que cela implique.**

- *Desktop et mobile, cache local.* Télécharger chaque image une fois puis la
  relire du cache est exactement ce que le texte demande (« pull an image
  once and then store it locally »). Le cache disque de proxyforge joue ce
  rôle. Deux précautions (déduit) : cadencer les téléchargements d'images
  (quelques images par seconde, pas 60 d'un coup, la sanction visant le
  « very high volume of images per second ») et ne jamais retélécharger une
  image déjà en cache. Le blocage se fait par IP : c'est l'IP de chaque
  utilisateur qui est exposée, pas un serveur à nous.
- *Web statique.* Afficher les images depuis leur serveur est le hotlink
  interdit, et de toute façon le navigateur refuse de livrer les octets à
  l'app (pas de CORS), alors que la planche PDF en a besoin. Les
  ré-héberger nous-mêmes représente 14 886 images, environ 2,2 Go (calcul
  sur la base complète téléchargée, à 150 Ko l'image) : au-delà de ce que
  porte GitHub Pages, et cela revient à republier sous notre nom des
  visuels Konami. **Écarté.**

### Yugipedia (repli, et seule piste pour le web)

- `https://yugipedia.com/api.php?...&origin=*` : `access-control-allow-origin: *`.
  Images `https://img.yugipedia.com/...` : `access-control-allow-origin: *`.
- Règles (page `Yugipedia:API`, lue par l'API) : User-Agent descriptif avec
  contact, **une requête par seconde au plus**, regrouper les titres avec
  `|`, cache conseillé de 30 jours, blocage sans préavis sinon. Depuis un
  navigateur, l'en-tête `Api-User-Agent` est accepté au preflight (vérifié).
  Une requête sans User-Agent a tout de même répondu 200.
- Contenu sous Creative Commons BY-SA (`siteinfo`) ; les images de cartes
  sont des scans de cartes Konami.
- Des redirections résolvent presque tout en **une** requête (vérifié) :
  `titles=46986414|LOB-EN001|LDD-F003|25TH-FR001|Magicien Sombre&redirects=1&prop=pageimages&piprop=original`
  rend Dark Magician, Blue-Eyes White Dragon, Dark Magician, Dark Magician,
  Dark Magician, avec l'image principale de chaque page. Passcode, code
  d'extension anglais **et français**, nom français : tout redirige.
- Limites : l'image principale varie (Ash Blossom : 469 × 694, soit 202 dpi ;
  Dark Magician : 686 × 1000, 295 dpi). Les scans par langue sont listés
  sur la page `Card Gallery:<nom>` (plus de 500 fichiers pour Dark
  Magician, dont 35 en français, de 508 à 824 px de large), à retrouver par
  le nom de fichier `<Nom>-<EXT>-<LANGUE>-<Rareté>-<Édition>.png`. C'est
  plus de travail et plus de requêtes que YGOPRODeck.

### YGOResources (complément éventuel, pas une source d'images)

- `https://db.ygoresources.com/data/card/4041` : fiche par identifiant
  Konami, en dix langues (`en, fr, de, it, pt, es, ja, ko, ae, cn`), avec
  les codes d'impression par langue (`LDD-F003` pour le français).
- `https://db.ygoresources.com/data/idx/card/name/fr` : index nom français →
  identifiant Konami (14 034 noms, 470 Ko ; « Magicien Sombre » → 4041).
- L'index `…/data/meta/index/printcode`, pourtant documenté, répond 404.
- `https://artworks.ygoresources.com/manifest.json` (21 Mo) : illustrations
  seules, 256 × 372 et 200 × 290 px mesurés. Inutilisable à l'impression.
- À noter : YGOPRODeck renvoie lui-même vers `proxies.ygoresources.com`, un
  générateur de proxies qui redessine les cartes. Le besoin existe déjà
  ailleurs.

**Recommandation : YGOPRODeck en source principale (desktop et mobile),
Yugipedia en repli et pour le web si Matéo veut Yu-Gi-Oh! sur le web.**

## 2. Requêtes nécessaires (YGOPRODeck, toutes vérifiées)

Base : `https://db.ygoprodeck.com/api/v7/cardinfo.php`. Une carte inconnue
rend HTTP **400** et `{"error":"No card matching your query was found in the
database. …"}`.

| Besoin | URL | Résultat |
|---|---|---|
| Nom exact | `?name=Dark%20Magician` | 200, 1 carte ; la casse est ignorée (`dark magician` → 200) ; `&` encodé accepté |
| Plusieurs noms | `?name=Baby%20Dragon%7CTime%20Wizard%7CNope` | 200 ; le nom inconnu est **omis sans erreur** |
| Passcode | `?id=14558127` | 200 ; `id=02729965` (zéro en tête) accepté |
| Plusieurs passcodes | `?id=14558127,46986415,89631139` | 200, 3 cartes ; un identifiant inconnu est omis ; tous inconnus → 400 |
| Code d'extension | `/api/v7/cardsetsinfo.php?setcode=LOB-EN001` | `{"id":89631146,"name":"Blue-Eyes White Dragon","set_name":"Legend of Blue Eyes White Dragon","set_code":"LOB-EN001","set_rarity":"Ultra Rare",…}` |
| Code d'extension français | `…?setcode=LOB-FR001`, `LDK2-FRK01` | **400** : seuls les codes anglais sont connus |
| Nom partiel | `?fname=Ash%20Blossom` | 1 carte ; `fname=blue-eyes&num=3&offset=0` → 3 cartes sur 24, avec un bloc `meta` de pagination |
| Identifiant Konami | `?konami_id=4041` | Dark Magician |
| Version de la base | `/api/v7/checkDBVer.php` | `[{"database_version":"148.16","last_update":"2026-12-09 00:01:16"}]` |
| Base entière | `cardinfo.php` sans paramètre | 14 714 cartes, 21,5 Mo (2,9 Mo compressé) |

`fname` est une recherche par **sous-chaîne**, pas une recherche floue :
`fname=dark magicain` rend 400.

Extrait de `?name=Dark%20Magician` :

```json
{"id":46986414,"name":"Dark Magician","type":"Normal Monster",
 "frameType":"normal","race":"Spellcaster","atk":2500,"def":2100,"level":7,
 "card_sets":[{"set_name":"2016 Mega-Tins","set_code":"CT13-EN003",
   "set_rarity":"Ultra Rare","set_rarity_code":"(UR)","set_price":"6.97"}, …],
 "card_images":[
  {"id":46986414,
   "image_url":"https://images.ygoprodeck.com/images/cards/46986414.jpg",
   "image_url_small":"https://images.ygoprodeck.com/images/cards_small/46986414.jpg",
   "image_url_cropped":"https://images.ygoprodeck.com/images/cards_cropped/46986414.jpg"},
  {"id":46986415, …}, {"id":46986416, …}]}
```

**Artworks alternatifs.** `card_images` les porte tous : 9 pour Dark
Magician, 8 pour Blue-Eyes White Dragon. Sur la base entière, 125 cartes sur
14 714 ont plusieurs artworks. `card_sets` (59 entrées pour Dark Magician)
liste les impressions, mais **il n'y a pas une image par impression** :
l'image dépend de l'artwork, pas de l'extension.

**Piège vérifié.** Chaque artwork a son propre passcode. `?id=46986415`
rend la carte avec `id: 46986415` et **ce seul artwork** dans `card_images`.
Un `.ydk` qui cite un artwork alternatif donne donc directement la bonne
image ; pour lister tous les artworks, il faut reposer la question par nom.

**Conséquence pour l'app.** Un deck entier se résout en **une requête**
(`id=` ou `name=` groupés), contre une requête par carte chez TCGdex. Le
regroupement « même carte » est immédiat : c'est la carte elle-même (son
nom anglais). Le piège des homonymes de Pokémon n'existe pas.

## 3. Images

Mesures `sips` sur les fichiers téléchargés :

| Fichier | Dimensions | Poids |
|---|---|---|
| `images/cards/46986414.jpg` (Dark Magician) | **813 × 1185** | 153 Ko |
| `images/cards/46986415.jpg` (artwork alternatif) | 813 × 1185 | 149 Ko |
| `images/cards/14558127.jpg`, `16178681` (Pendule), `1861629` (Lien), `73915052` (jeton), `89631139`, `27551`, `10000` | 813 × 1185 toutes | 105 à 203 Ko |
| `images/cards_small/46986414.jpg` | 268 × 391 | 28 Ko |
| `images/cards_cropped/46986414.jpg` | 624 × 624 | 134 Ko |

- **Résolution.** 813 px sur 59 mm = **350 dpi** ; le rapport 813/1185 =
  0,686 est celui de 59/86. Suffisant pour imprimer sans upscale (Pokémon :
  242 dpi). `Game.illustration` nul, upscale facultatif.
- **Ce sont des rendus, pas des scans** (constaté en ouvrant les images).
  Le pied de carte porte « Replica - Not For Use in Sanctioned
  Tournaments. » à la place du code d'extension et de l'édition ; il n'y a
  ni passcode imprimé ni pastille holographique. Pour des proxies, c'est
  plutôt une qualité.
- **Cadrage et coins.** La carte remplit toute l'image, **coins carrés**
  (les pixels des quatre coins sont de la couleur de la bordure). C'est à
  l'app d'arrondir. Bordure d'environ 27 px, soit 2 mm.
- **JPEG « web optimized »**, recompressé par Cloudflare (`cf-bgj: imgq:85`).
  Net à l'écran à 100 % ; **à valider sur une vraie impression**.
- **`cards_cropped`** : l'illustration seule, carrée. Pas utile à
  l'impression ; possible pour une vignette.
- **Yugipedia, pour comparaison** : `DarkMagician-25TH-FR-UR-1E.png`,
  824 × 1200, scan réel en français avec code `25TH-FR001`, passcode et
  « 1ère Édition » ; coins carrés aussi, rendu de scan (trame, reflets de
  la rareté).

## 4. Langues

- Paramètre `language` : **`fr`, `de`, `it`, `pt`** (documenté et vérifié :
  « Magicien Sombre », « Dunkler Magier », « Mago Nero », « Mago Negro »).
  `es` est refusé avec un message qui liste les quatre codes. `ja` répond
  (« ブラック・マジシャン ») sans être documenté : ne pas s'y fier.
- La réponse localisée porte `name` traduit, `name_en`, `desc` traduit ;
  `card_sets` reste en codes **anglais**.
- `?name=Magicien%20Sombre&language=fr` → 200. Sans `language`, le même nom
  → 400. Et `?name=Dark%20Magician&language=fr` → **400** : avec
  `language=fr`, il faut le nom français.
- `?language=fr&fname=Floraison%20de%20Cendres` trouve « Floraison de
  Cendres et Joyeux Printemps » (`name_en` : Ash Blossom & Joyous Spring).
- **Les images restent en anglais** (texte du guide, et l'URL d'image est la
  même quelle que soit la langue).

Conséquence : `Game.languages` = anglais seul avec YGOPRODeck, `localizer`
nul. On peut en revanche **accepter une decklist en noms français** (essai
en anglais, puis `language=fr`) et imprimer la carte anglaise. Une vraie
carte française n'existe que chez Yugipedia, en qualité inégale.

## 5. Format de decklist

Les joueurs de Yu-Gi-Oh! échangent surtout des **identifiants**, pas des
noms. Quatre formes à lire.

### a) Fichier `.ydk` (EDOPro, Duelingbook, YGOPRODeck, Omega)

Vérifié dans le code de YGOPRODeck (`/js/deck/deck.js`, fonction
`downloadYDK`) : en-têtes `#main`, `#extra`, `!side`, un passcode par
ligne, une ligne par exemplaire, fins de ligne `\r\n`, espace après
l'en-tête. La ligne `#created by …` en tête est d'usage dans les autres
outils (déduit, non vérifié ce jour).

Exemple réel complet : « Ars Magna Elfnote », Julian D'Angelo, Top 32 du
YCS Santiago du 28 novembre 2026 (deck 748906 de YGOPRODeck, 41 + 15 + 15).

```
#main
13597785
13597785
13597785
56651978
56651978
85976588
12375297
12375297
97556336
97556336
90875418
36270527
36270527
99753860
62368221
70488851
70488851
67750322
67750322
67750322
42141493
42141493
42141493
14558127
14558127
14558127
59438930
59438930
59438930
94145021
97268402
97268402
97268402
74733322
25661743
37279096
37279096
2729965
2729965
2729965
24092792
#extra
27184601
59400890
5559570
42302563
5041348
60465049
37706769
8165596
73082255
35103106
86066372
4063756
31822037
29301450
98978921
!side
84192580
84192580
84192580
34267821
34267821
34267821
24203749
24203749
24203749
40366667
40366667
40366667
14883228
14883228
14883228
```

Les 41 identifiants distincts ont été résolus en **une** requête
`cardinfo.php?id=…` (41 cartes rendues, aucune manquante). Les passcodes
n'ont pas toujours huit chiffres (`2729965`, `5559570`).

### b) Liste texte « quantité + nom » (export « Export to List » de YGOPRODeck)

Format vérifié dans le même code (`exportDeck`) : quatre blocs titrés
`== MONSTER CARDS (N cards) == `, `== SPELL CARDS …`, `== TRAP CARDS …`,
`== EXTRA DECK …`, puis `quantité nom`. Le texte ci-dessous est le même
deck, **reconstitué** en appliquant ce format aux noms rendus par l'API (je
n'ai pas pu cliquer le bouton) ; le Side Deck est ajouté à la main, à la
façon des listes de forum.

```
== MONSTER CARDS (33 cards) ==
3 Elfnote Lucina
2 Elfnote Regina
1 Elfnote Fortuna
2 Elfnote Power Patron
2 Medius the Pure
1 Theorealized Medius
2 Ars Magna the Finite and the Infinite
1 Ars Magna the Division and the Union
1 Ars Magna the Corruption and the Purification
2 Vidolium the Unstable Power Patron of Unity
3 Skull Meister
3 Mulcharmy Fuwalos
3 Ash Blossom & Joyous Spring
3 Ghost Ogre & Snow Rabbit
1 Droll & Lock Bird
3 Effect Veiler
== SPELL CARDS (7 cards) ==
1 Theorealize
1 Prohibited Power Patron Portal - Terminus
2 Ars Magna "Citrinitas"
3 Hey, Space Trunade!
== TRAP CARDS (1 cards) ==
1 Elfnotes: Rhapsodia of Madness
== EXTRA DECK (15 cards) ==
1 Artmage Diactorus
1 Dark Magician of Destruction
1 Elfnote June Pride
1 Elfnote Seraphim Strelitzia
1 Draco Berserker of the Tenyi
1 Psychic End Punisher
1 The Executor of the Underworld - Pluto
1 Number 90: Galaxy-Eyes Photon Lord
1 The Zombie Vampire
1 Evolzar Lars
1 Accesscode Talker
1 Mediclius the Extraordinary Power Patron
1 Purification Power Patron
1 S:P Little Knight
1 Link Spider
Side Deck
3 Mulcharmy Purulia
3 Artifact Lancea
3 The Great Gallant Bandit
3 Dominus Impulse
3 Typhoon
```

Les noms contiennent des `&`, `:`, `,`, `!`, `-`, des guillemets et des
chiffres (`Number 90: …`).

### c) URL `ydke://`

Vérifié dans le code de YGOPRODeck (`createYdkeUri`) :
`ydke://<main>!<extra>!<side>!`, chaque partie étant le base64 des
passcodes en entiers 32 bits petit-boutiste. Le même deck :

```
ydke://WXzPAFl8zwBZfM8AynBgA8pwYAMM5h8FAdW8AAHVvABwl9AFcJfQBRqmagW/cSkCv3EpAoQf8gXdqbcDE5MzBBOTMwSyyQkEsskJBLLJCQQ1B4MCNQeDAjUHgwKvI94AryPeAK8j3gBS94oDUveKA1L3igP9iZwFsjLMBbIyzAWyMswFCld0BC+RhwF41TgCeNU4Au2nKQDtpykA7acpAHigbwE=!2c2eAbpiigMS1VQAY3yFAsTsTACZn5oDEVw/AtyYfACPJVsEgqEXAsREIQUMAj4A1ZDlAcoavwFpTOYF!RK0EBUStBAVErQQFreIKAq3iCgKt4goC5VFxAeVRcQHlUXEBS/JnAkvyZwJL8mcCnBnjAJwZ4wCcGeMA!
```

(Encodé par mes soins selon ce code ; à recoller dans EDOPro pour le
valider.) C'est ce que copie le bouton « YDKE » de YGOPRODeck, et ce
qu'échangent les joueurs d'EDOPro (déduit pour EDOPro).

### d) Autres

- **Master Duel / Neuron** : pas d'export texte. YGOPRODeck passe par une
  extension de navigateur et la base officielle Konami (lu sur la page du
  deck). Hors périmètre.
- **Duelingbook** : export `.ydk` (déduit, non vérifié).
- Listes libres de forum : `3x Ash Blossom & Joyous Spring`, titres
  `Monsters`, `Spells`, `Traps`, `Extra`, `Side` (déduit).

### Grammaire proposée

```
decklist   = ydke | lignes
ydke       = "ydke://" b64 "!" b64 "!" b64 "!"
ligne      = entête | passcode | carte | vide | commentaire
entête     = "#main" | "#extra" | "!side"                      (ydk)
           | "==" titre "(" n "cards)" "=="                    (YGOPRODeck)
           | ("Main"|"Monsters"|"Spells"|"Traps"|"Extra"|"Side") [" Deck"] [":"|"(n)"]
passcode   = 1 à 9 chiffres, seuls sur la ligne               → quantité 1
carte      = quantité ["x"] espace (passcode | nom) [espace code] [suffixes]
code       = 2 à 4 alphanumériques "-" [2 lettres] 3 alphanumériques   (LOB-EN001, LOB-001, SDY-006)
commentaire= "#" autre chose qu'un entête | "//…"
```

Deux points d'attention dans le parser :

1. `#main` et `#extra` commencent par `#`, que les parsers Magic et Pokémon
   traitent comme un commentaire. Ici ce sont des en-têtes. `#created by`
   reste un commentaire.
2. En `.ydk`, la quantité est le **nombre de lignes répétées** : il faut
   regrouper les passcodes identiques.

### Faut-il accepter `.ydk` ?

**Oui.** C'est le format d'échange natif, et un `.ydk` est un fichier texte.
Aujourd'hui `file_picker_pickers.dart` n'autorise que `txt` : il faut
ajouter `ydk` (sélecteur de fichier et glisser-déposer, desktop, mobile et
web).

### Distinguer de Magic et de Pokémon

- **Signatures sûres** : préfixe `ydke://` ; en-têtes `#main`, `#extra`,
  `!side` ; lignes faites d'un seul nombre ; en-têtes `== … CARDS (n cards) ==` ;
  code `XXX-EN001` collé d'un bloc. Aucun de ces motifs n'existe dans une
  liste Magic (`4 Lightning Bolt (2ED) 162`) ni Pokémon
  (`3 Charizard ex OBF 125`). Une ligne `13597785` n'est reconnue ni par
  l'un ni par l'autre (pas de « quantité + nom »).
- **Ambiguïté réelle** : `3 Ash Blossom & Joyous Spring` a la forme d'une
  ligne Magic ou Pokémon sans extension. `detectDeckGame` ne compte que les
  lignes « complètes » (extension et numéro) : une telle liste ne déclenche
  donc **aucune suggestion**, dans aucun sens. Collée alors que Magic est
  sélectionné, elle part chez Scryfall et échoue carte par carte.
- **Pour que la détection propose Yu-Gi-Oh!**, il faut qu'une ligne passcode
  compte comme « complète ». `DeckEntry` n'a que `setCode` et `number` :
  proposition, `LOB-EN001` → `setCode: lob`, `number: EN001` ; passcode →
  un `setCode` conventionnel et `number` = passcode. À trancher en spec.
- **Écriture d'une impression** (`DeckParser.printingSuffix`) : l'artwork
  choisi à l'Aperçu se désigne par son passcode. La forme la plus simple
  est de réécrire la ligne en `3 46986415`, ou d'ajouter le passcode après
  le nom. À trancher aussi.

## 6. Particularités des cartes

1. **Format physique.** 59 × 86 mm (« taille japonaise ») : cohérent avec
   le rapport des images (vérifié par le calcul), valeur elle-même déduite.
   Rayon des coins : **environ 1 mm**, estimé sur le scan Yugipedia
   (fond visible sur 4 à 6 px en diagonale pour 824 px de large) ; à
   mesurer sur une vraie carte. Le socle a déjà un jeu factice 59 × 86 qui
   traverse le pipeline en test. Il faut `CardFormat.yugioh` et vérifier le
   nombre de cartes par planche (9 en A4 portrait, sans doute plus).
2. **Main, Extra et Side Deck.** 40 à 60, 0 à 15, 0 à 15 cartes (déduit).
   Les trois s'impriment. À décider : imprimer le Side par défaut, et
   garder ou non les sections à l'Aperçu.
3. **Jetons.** Présents dans l'API (vérifié) : `?type=Token` rend 106
   jetons avec image 813 × 1185 (`Sheep Token`, 4 artworks ; 18 ont un code
   d'extension ; 7 ont plusieurs artworks). `?name=Sheep%20Token` → 200.
   En revanche, **rien ne relie une carte au jeton qu'elle crée** : pas de
   champ, seulement le texte d'effet. Donc pas de détection automatique en
   première version (`Game.tokens` nul) ; l'utilisateur ajoute
   `4 Sheep Token` à sa liste. Une détection par lecture du texte
   (`"Sheep Tokens"`) est envisageable plus tard.
4. **Pendule et Lien.** Même format, même image (vérifié sur Odd-Eyes
   Pendulum Dragon et un monstre Lien). Rien de spécial à l'impression.
   Aucune carte recto-verso.
5. **Rush Duel.** Absent de l'API v7 : `?format=rush%20duel` → 400
   (vérifié). Exclu de fait, à écrire dans la spec.
6. **Speed Duel.** `?format=speed%20duel` → 1 685 cartes : ce sont des
   cartes normales, plus 124 « Skill Card » (identifiants à 9 chiffres,
   `300302022`). Même taille : rien à exclure, mais à ne pas promettre.
7. **Identifiants hors norme.** 1 495 passcodes ont moins de 8 chiffres et
   197 en ont 9 (jetons, Skill, cartes sans passcode officiel). 536 cartes
   n'ont pas de `card_sets`. Ne pas valider « exactement 8 chiffres ».
8. **Dos de carte.** Le dos TCG et le dos OCG diffèrent (vérifié : Yugipedia
   a `Back-EN.png` 927 × 1353, `Back-JP.png` 930 × 1350, `Back-KR.png`,
   `Back-AE.png`). Il faut un `assets/backs/yugioh.jpg` : prendre le dos
   TCG (EN), puisque les images sont anglaises.
9. **Fond perdu.** La bordure n'est pas un aplat mais un marbré gris-bleu.
   Sur YGOPRODeck elle est **identique sur toutes les cartes** (mêmes
   pixels de coin sur deux cartes de cadres différents ; moyenne du bord
   RVB 92, 97, 124, soit `#5C617C`). Une couleur constante suffit, ou
   `ImageEdgeSampler` comme pour Pokémon. Les scans Yugipedia sont plus
   sombres (RVB 39, 55, 63) : là, l'échantillonnage s'impose.
10. **Impression thermique** : masquée, comme pour Pokémon.

## 7. Mention légale

La ligne de copyright imprimée sur les cartes (lue sur les images) :
« ©2020 Studio Dice/SHUEISHA, TV TOKYO, KONAMI ».

Proposition pour `GameCopy.trademark`, sur le modèle des deux autres :

> Yu-Gi-Oh! est une marque de Konami Digital Entertainment et de Shueisha ;
> © Studio Dice/SHUEISHA, TV TOKYO, KONAMI. proxyforge n'y est pas affilié.

Le titulaire exact de la marque « Yu-Gi-Oh! » par territoire n'a **pas** été
vérifié dans un registre : à confirmer avant publication. Citer aussi la
source dans l'app (« Données et images : YGOPRODeck »), comme pour Scryfall
et TCGdex ; le guide ne l'exige pas mais c'est l'usage.

## 8. Risques et inconnues

1. **Web sans source d'images** (bloquant pour le web seul). Voir le
   verdict. Trois sorties : Yugipedia sur le web, Yu-Gi-Oh! masqué sur le
   web, ou attendre.
2. **Blocage d'IP chez YGOPRODeck.** La règle vise le volume par seconde.
   Un deck de 71 cartes, c'est 41 images la première fois, puis zéro. Il
   faut un cadenceur d'images et un cache jamais contourné. Le seuil exact
   n'est pas publié.
3. **Lecture stricte de « re-host the images yourself ».** La phrase vise
   les sites. Une app qui télécharge une fois et garde en cache suit la
   seconde formulation du guide, mais ce n'est écrit nulle part pour une
   app. Un message à YGOPRODeck (Discord ou GitHub) lèverait le doute ;
   cela demande l'accord de Matéo.
4. **Images en anglais seulement.** Pas de proxy français, sauf Yugipedia.
5. **Rendus, pas scans.** La mention « Replica » est imprimée sur chaque
   carte, et le rendu peut différer d'une vraie carte (polices, cartes
   récentes « leakées »). À juger sur une impression réelle.
6. **Une image par artwork, pas par impression.** L'écran des autres
   impressions montrera 1 à 9 artworks, jamais « la version de telle
   extension ». Un code `LOB-EN001` ne sert qu'à identifier la carte.
7. **Codes d'extension non anglais inconnus** de YGOPRODeck (`LOB-FR001` →
   400). Yugipedia les résout.
8. **Noms ambigus avec Magic** : voir § 5. Le sélecteur de jeu reste le
   garde-fou.
9. **Droits.** Mêmes questions que pour Magic et Pokémon (proxies à usage
   personnel) ; Konami n'a pas de politique de contenu de fans connue de
   moi (non vérifié).
10. **Réseau.** `AGENTS.md` demande l'accord de Matéo pour tout nouvel
    hôte : `db.ygoprodeck.com`, `images.ygoprodeck.com`, et le cas échéant
    `yugipedia.com` et `img.yugipedia.com`.
11. **Non testé** : le comportement réel au-delà de 20 req/s, la tenue de
    l'API dans le temps (elle se dit « subject to change »), la qualité
    d'impression, un vrai `.ydk` sorti d'EDOPro ou de Duelingbook.

## Effort par rapport à Pokémon

| Lot | Par rapport à FT-112 |
|---|---|
| Résolveur et impressions (une requête par deck, pas d'homonymes, `card_images`) | **plus simple** |
| Parser (quatre formes : ydk, ydke, texte, codes) et réécriture d'une impression | **un peu plus lourd** |
| Langues | **rien** (anglais seul) |
| Format 59 × 86, coin 1 mm, dos, fond perdu, `GameId`, `GameCopy`, sélecteur | équivalent, déjà balisé par EN-006 et FT-114 |
| Extension `.ydk` dans les sélecteurs de fichier | petit, nouveau |
| Web par Yugipedia (seconde source, 1 req/s, tailles inégales) | **en plus**, environ la moitié de FT-112 |

Total desktop et mobile : 0,6 à 0,8 fois Pokémon. Avec le web par
Yugipedia : 1,1 à 1,3 fois.

## Points à trancher par Matéo

1. **Web** : Yugipedia comme source web, Yu-Gi-Oh! masqué sur le web, ou
   reporté ?
2. Accord pour appeler `db.ygoprodeck.com` et `images.ygoprodeck.com` ; et
   faut-il écrire à YGOPRODeck avant de publier ?
3. Anglais seul en première version, en acceptant les noms français en
   entrée ?
4. Formats acceptés en v1 : `.ydk` + `ydke://` + liste texte, ou seulement
   les deux premiers ?
5. Jetons : pas de détection en v1 (ajout à la main) ?
6. Side Deck imprimé par défaut ?
7. Rendus YGOPRODeck avec la mention « Replica » : acceptables, après un
   essai d'impression ?
8. Forme de la désignation d'un artwork dans la decklist réécrite.
9. Fixtures : de vrais `.ydk` et `ydke://` sortis d'EDOPro ou de
   Duelingbook, à fournir.
