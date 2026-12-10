# Pré-cadrage Riftbound — 2026-12-10

Étude de faisabilité pour ajouter Riftbound (le TCG League of Legends de Riot
Games) derrière l'interface `Game`. Ce n'est pas une spec. Tous les relevés
datent du 2026-12-10, faits avec `curl` depuis le Mac (et le navigateur
intégré pour les exports de Piltover Archive).

Convention : **[testé]** = vérifié par une requête réelle ; **[déduit]** =
conclusion tirée des tests ou d'une page lue, non vérifiée directement ;
**[non vérifié]** = à confirmer.

## Verdict

**Faisable avec réserves.** Effort estimé : **1,5 à 2 fois Pokémon**.

Les trois réserves, par ordre d'importance :

1. **Les images officielles n'ont pas d'en-tête CORS.** Toutes les sources de
   données pointent vers `cmsassets.rgpub.io` (CDN de Riot), qui ne renvoie
   aucun `Access-Control-Allow-Origin`. Desktop et mobile ne sont pas
   concernés ; la **version web** a besoin d'un autre chemin pour les images
   (trois options au §3, à trancher).
2. **Les decklists collées n'ont ni extension ni numéro.** L'export texte de
   Piltover Archive ne donne que `quantité + nom`. La résolution se fait par
   nom, et la détection automatique du jeu (`detectDeckGame`, qui compte les
   lignes avec extension + numéro) ne peut pas marcher telle quelle.
3. **Les Battlefields sont en paysage** (image 1039 × 744), ce que la planche
   ne sait pas encore poser.

Rien n'est bloquant pour desktop et mobile.

## 1. Sources de données (relevés du 2026-12-10)

### Tableau de synthèse

| Source | Clé | CORS données | CORS images | Complète ? | Verdict |
|---|---|---|---|---|---|
| API officielle Riot | **oui** | — | — | — | **Éliminée** |
| Galerie officielle `playriftbound.com` | non | **non** | **non** | oui (référence) | Source du catalogue, hors navigateur |
| Riftcodex `api.riftcodex.com` | non | **oui (`*`)** | non (images Riot) | **non** (Radiance absente) | Repli |
| Miroir `LouisCourrian/riftbound-cards` (GitHub + Hugging Face) | non | **oui** | non (images Riot) | oui, mis à jour chaque jour | Repli du catalogue |
| Piltover Archive | non | non (API) | **oui (`*`)** | promos absentes | Images web possibles ; API interdite par `robots.txt` |
| DotGG `api.dotgg.gg` | non | non | **oui (`*`)** | oui | Images web possibles |
| `wsrv.nl` (proxy d'images) | non | — | **oui (`*`)** | relaie Riot | Images web possibles |

### API officielle Riot — éliminée

- `https://americas.api.riotgames.com/riftbound/content/v1/contents?locale=en`
  → **401** `apikey or authorization header is empty` **[testé]**.
- La page `https://developer.riotgames.com/policies/riftbound` (lue) : clé
  obligatoire, une clé par produit, interdiction de l'embarquer dans un
  binaire distribué ; les usages approuvés sont les deck builders et les
  bibliothèques de cartes ayant « une audience significative », pas les
  projets personnels. Une clé ne peut pas être cachée dans une app web
  statique : éliminatoire.

### Galerie officielle — la référence, mais pas depuis un navigateur

- `https://riftbound.leagueoflegends.com/<locale>/card-gallery/` redirige
  (301) vers `https://playriftbound.com/<locale>/card-gallery/` **[testé]**.
- La page (≈ 4 Mo) embarque tout le catalogue dans `__NEXT_DATA__`, sous
  `props.pageProps.page.blades[2].cards.items` : **1406 cartes** en `en-us`
  **[testé]**. Le même JSON est servi par
  `https://playriftbound.com/_next/data/<buildId>/<locale>/card-gallery.json`
  (200, 3,9 Mo ; `buildId` relevé : `mbnv0oYHsi_7AJ0BoVzl4`, il change à
  chaque déploiement) **[testé]**.
- **Aucun en-tête CORS** sur la page ni sur le JSON **[testé]**.
- Extensions présentes : OGN Origins 353, SFD Spiritforged 288, UNL Unleashed
  287, VEN Vendetta 237, RAD Radiance 219, OGS Proving Grounds 24 **[testé]**.
- Extrait (carte `ogn-202-298`) :
  ```json
  {"id":"ogn-202-298","collectorNumber":202,"name":"Jinx","subtitle":"Rebel",
   "publicCode":"OGN-202/298","orientation":"portrait",
   "cardImage":{"url":"https://cmsassets.rgpub.io/sanity/images/dsfx7636/game_data_live/a7fe105f40df66525be51bd18e25506945a7b027-744x1039.png?accountingTag=RB",
     "dimensions":{"width":744,"height":1039},"mimeType":"image/png"},
   "cardType":{"type":[{"id":"unit"}],"superType":[{"id":"champion"}]},
   "set":{"value":{"id":"OGN","label":"Origins"}}}
  ```
- C'est du scraping d'une page Next.js, pas une API : le chemin dans le JSON
  peut bouger sans préavis.

### Riftcodex — API propre, CORS ouvert, mais en retard

- `https://api.riftcodex.com`, sans clé ; OpenAPI à `/openapi.json`
  **[testé]**. Site : « An unofficial fan project », FAQ : aucune
  authentification pour la lecture. **Aucune condition d'utilisation ni
  limite de débit publiées** ; 20 requêtes en rafale → 20 × 200, aucun
  en-tête `ratelimit` **[testé]**.
- `Access-Control-Allow-Origin: *` sur `/cards`, `/cards/name`, `/sets`
  **[testé]** avec `Origin: https://mateoth.github.io`.
- **1451 cartes, 8 extensions** (OGN, OGS, SFD, UNL, VEN + promos OPP, PR,
  JDG) **[testé]**. **Radiance (RAD, 219 cartes, sortie le 2026-10-23) est
  absente** ; la dernière mise à jour d'une fiche date du 2026-07-21
  **[testé]**. À l'inverse, Riftcodex a 133 promos que la galerie officielle
  n'a pas.
- Défauts relevés : **147 identifiants `riftbound_id` en double** (ex.
  `ven-168-166` sert à la fois « Jinx, Demolitionist » et sa version
  Overnumbered ; `opp-251-298` normal et Metal) ; nommage hétérogène
  (`Jinx - Rebel` pour 376 cartes, `Vi, Destructive` pour 64) ; la doc
  annonce `/cards/riftbound-id/…` alors que la route réelle est
  `/cards/riftbound/…` **[testé]**.
- Les images sont celles de Riot (`cmsassets.rgpub.io`) : 1451 sur 1451
  **[testé]**.

### Miroir GitHub / Hugging Face du catalogue officiel

- `LouisCourrian/riftbound-cards` (GitHub, 10 étoiles) : scraping quotidien
  de la galerie officielle + errata, publié en release datée (dernière :
  `v2026-12-07`) et sur Hugging Face `Wysme/riftbound-cards` **[testé]**.
- `https://huggingface.co/datasets/Wysme/riftbound-cards/resolve/main/cards.json`
  → 200, 1,6 Mo, **1406 cartes**, `Access-Control-Allow-Origin` qui reprend
  l'origine demandée **[testé]**. Champs : `cardCode` (`rad-sp1-005`),
  `name`, `subtitle`, `fullName` (« Ahri, Confident »), `setCode`,
  `cardNumber`, `cardType`, `imageUrl` (Riot).
- Projet d'une seule personne : à prendre comme repli, pas comme fondation.

### Piltover Archive

- Le site de deckbuilding de référence. Il propose déjà une page « Proxies »
  et un export « Proxies (PDF) » par deck **[testé, vu à l'écran]**.
- Pas d'API publique documentée. Les routes internes
  (`/api/external/v1/…`) ne renvoient **pas d'en-tête CORS** et
  `robots.txt` contient `Disallow: /api/` **[testé]**. Les conditions
  d'utilisation interdisent le scraping par robots. À ne pas utiliser pour
  les données.
- CDN d'images `https://cdn.piltoverarchive.com/cards/<SET>-<NUM><variante>.webp`
  (BunnyCDN) : **`Access-Control-Allow-Origin: *`**, `cache-control` 30 jours
  **[testé]**.

### DotGG

- `https://api.dotgg.gg/cgfw/getcards?game=riftbound&mode=indexed` → 200,
  1937 lignes (impressions, promos et jetons recto-verso compris), mais
  **pas d'`Access-Control-Allow-Origin`** **[testé]**.
- Images `https://static.dotgg.gg/riftbound/cards/<SET>-<NUM><variante>.webp` :
  **`Access-Control-Allow-Origin: *`** **[testé]**.

### Recommandation

- **Source recommandée : un catalogue statique généré à partir de la galerie
  officielle.** Un script hors app (`tool/`) lit le JSON de
  `playriftbound.com` et produit un fichier compact (identifiant, nom,
  sous-titre, extension, numéro, type, orientation, URL d'image ; ≈ 1400
  lignes, quelques centaines de Ko). L'app le charge comme asset, ou la
  version web le lit sur sa propre origine (GitHub Pages) : **plus aucun
  problème de CORS ni de débit pour les données**, recherche par nom
  instantanée et hors ligne, impressions regroupées sans appel réseau.
  Contrepartie : il faut régénérer le fichier à chaque extension (≈ tous les
  trois mois) ; un workflow planifié peut le faire.
- **Source de repli : Riftcodex** (`api.riftcodex.com`) si l'on préfère une
  API vivante comme TCGdex : CORS ouvert, sans clé, mais en retard d'une
  extension aujourd'hui. Le miroir Hugging Face est un second repli pour le
  catalogue.
- **Images** : `cmsassets.rgpub.io` en direct sur desktop et mobile ; pour le
  web, voir §3.

## 2. Requêtes nécessaires

### Avec le catalogue statique (recommandé)

Tout se fait en mémoire, sur les champs de la galerie :

- **Extension + numéro** : `id` = `<set>-<numéro><variante>-<total>` en
  minuscules ; `publicCode` = `OGN-202/298`. Formes relevées **[testé]** :
  `ogn-202-298` (normal), `ogn-202a-298` (alt-art), `ogn-304-star-298`
  (signée, `publicCode` `OGN-304*/298`), `ven-r04` (rune), `rad-r04a` (rune
  alt-art), `unl-t01` (jeton), `ven-sp1-006` (série spéciale).
- **Impressions d'une même carte** : même `name` + `subtitle`.
- **Recherche par nom** : sur `name` + `subtitle`, normalisés.

### Avec Riftcodex (repli)

- **Carte par extension + numéro** :
  `GET https://api.riftcodex.com/cards/riftbound/ogn-001` → 200 (le total
  `-298` est facultatif ; `OGN-001` en majuscules passe aussi) **[testé]** :
  ```json
  [{"id":"69bc5bc6d308c64675ca86b6","name":"Blazing Scorcher",
    "riftbound_id":"ogn-001-298","collector_number":1,
    "classification":{"type":"Unit","supertype":null,"rarity":"Common","domain":["Fury"]},
    "set":{"set_id":"OGN","label":"Origins"},
    "media":{"image_url":"https://cmsassets.rgpub.io/sanity/images/dsfx7636/game_data_live/15ed971e…-744x1039.png?accountingTag=RB"},
    "orientation":"portrait",
    "metadata":{"alternate_art":false,"overnumbered":false,"signature":false}}]
  ```
  La réponse est une **liste** (à cause des identifiants en double).
  `…/cards/riftbound/ogn-202a-298` → l'alt-art **[testé]**.
- **Toutes les impressions** :
  `GET https://api.riftcodex.com/cards/name?fuzzy=volibear%20relentless&size=20`
  → les 5 impressions de « Volibear - Relentless Storm » (OGN-249, OPP-249,
  Metal, Overnumbered OGN-300, Signature OGN-300*) **mais aussi** des
  voisins (« Relentless Pursuit », « Volibear - Imposing ») : il faut
  filtrer côté app sur le nom normalisé **[testé]**. Les suffixes entre
  parenthèses à retirer : `(Alternate Art)` 100, `(Overnumbered)` 72,
  `(Signature)` 36, `(Metal)` 28.
- **Nom exact** : `GET /cards/name?exact=Volibear%20-%20Relentless%20Storm`
  → 2 résultats ; **`exact=Volibear,%20Relentless%20Storm` → 0** : le nom
  exporté par les joueurs (virgule) ne correspond pas au nom Riftcodex
  (tiret) pour 376 cartes **[testé]**. Passer par `fuzzy` + filtre.
- Liste par extension : `GET /cards?set_id=ogn&sort=collector_number&size=100&page=1`
  (100 par page au plus) ; extensions : `GET /sets` **[testé]**.

## 3. Images

### Format et taille **[testé, mesuré avec `sips`]**

- URL : `https://cmsassets.rgpub.io/sanity/images/dsfx7636/game_data_live/<hash>-<L>x<H>.png`
  (le paramètre `?accountingTag=RB` est facultatif).
- **PNG RGBA, 744 × 1039 px** pour 1336 des 1451 images (variantes à 1 px
  près : 744 × 1040, 745 × 1040 en chinois). Poids ≈ 1,1 Mo. Certaines
  alt-art, overnumbered et signées sont en **1488 × 2078** (26 dans
  Riftcodex).
- **744 px sur 63 mm = 300 dpi exactement** (1039 px sur 88 mm = 300 dpi) :
  c'est la taille d'impression, **sans fond perdu**. La qualité est
  suffisante pour imprimer à 63 × 88 mm sans upscale ; l'upscale de la
  carte entière reste possible comme pour Pokémon (`Game.illustration`
  nul).
- **Coins transparents** : alpha 0 sur ≈ 30 px depuis chaque angle, soit un
  rayon d'environ **2,5 mm**. Comme pour TCGdex, il faut remplir les coins
  avant de poser le fond perdu.
- Le CDN (Sanity derrière Akamai) accepte des transformations
  **[testé]** : `?fm=webp` → 65 Ko, `?fm=jpg&q=90` → 172 Ko, `?w=1488` →
  agrandissement serveur (4,7 Mo, sans intérêt).

### CORS **[testé]**

`curl -s -D - -H "Origin: https://mateoth.github.io" <image>` sur
`cmsassets.rgpub.io` : **200, aucun `Access-Control-Allow-Origin`**, y compris
sur la requête `OPTIONS` (204 sans en-tête CORS). `cdn.sanity.io` en direct
→ 403. Le navigateur refusera donc de donner les octets à l'app web.

Trois chemins pour la version web, tous testés avec la même origine :

| Option | URL | CORS | Taille | Limites |
|---|---|---|---|---|
| A. Proxy `wsrv.nl` | `https://wsrv.nl/?url=cmsassets.rgpub.io/sanity/images/…png` | `*` | 744 × 1039 PNG (l'original) | Dépend d'un service tiers gratuit ; couvre toutes les cartes |
| B. CDN Piltover Archive | `https://cdn.piltoverarchive.com/cards/OGN-202a.webp` | `*` | **1030 × 1438** pour OGN (agrandi, un peu doux), 744 × 1039 ailleurs, webp ≈ 90 Ko | Hotlink d'un site tiers ; **promos absentes** (OPP-202, PR-202, JDG-111 → 404), runes `UNL-R01a` → 404 ; Battlefields **tournés à 90°** |
| C. CDN DotGG | `https://static.dotgg.gg/riftbound/cards/OGN-202a.webp` | `*` | 744 × 1039 (OGN-301 : 1488 × 2078 ; `OGN-301s` : **515 × 719**, trop petit) | Hotlink d'un site tiers ; nommage des variantes différent (`s`, `-P`, `A` majuscule selon l'extension) |

Une quatrième voie existe : recopier les images sur GitHub Pages (≈ 1400
images × 65 Ko en webp ≈ 90 Mo). Elle rend le web autonome mais revient à
**redistribuer** les visuels de Riot au lieu de les lier : à éviter sans
avis de Matéo.

**[déduit]** L'option A est la plus simple (une seule règle d'URL, même
image que desktop) ; B et C demandent une table de correspondance des
identifiants et laissent des trous.

## 4. Langues

- **Cartes physiques** (wiki League of Legends, page « Publishing info »,
  lue) : chinois simplifié (2025-08-01), anglais (2025-10-31), **français
  (2026-05-29)**, chinois traditionnel (2026-08-07), coréen (2026-09-18).
- **Galerie officielle** : neuf locales déclarées (`en-us`, `es-es`,
  `de-de`, `fr-fr`, `it-it`, `ja-jp`, `ko-kr`, `zh-cn`, `zh-tw`). Relevé
  par comparaison avec `en-us` **[testé]** :

  | Locale | Noms traduits | Images traduites |
  |---|---|---|
  | `zh-cn` | 1394 / 1407 | 1373 (745 × 1040) |
  | `ko-kr` | 651 / 1408 | 651 |
  | `zh-tw` | 651 / 1408 | 651 |
  | **`fr-fr`** | **0** | **0** |
  | `de-de`, `ja-jp` | 0 | 0 |

  **La galerie `fr-fr` sert les cartes en anglais** : seuls les libellés
  d'interface sont traduits (« Déchaînement », « Peu commun »). Il n'existe
  donc **aucune image française officielle en ligne** aujourd'hui, alors
  que les cartes françaises sont imprimées depuis mai 2026.
- Riftcodex, DotGG, Piltover Archive : anglais seul **[testé pour
  Riftcodex ; déduit pour les deux autres]**.
- **Conséquence** : première version en **anglais seul** (`languages:
  [en]`, `localizer: null`). Le chinois et le coréen sont techniquement
  possibles plus tard par la galerie officielle. Le français est une
  inconnue à resurveiller.

## 5. Format de decklist

### Ce que collent les joueurs

**a) « Text list » de Piltover Archive** — le format dominant. Deux exports
réels, obtenus le 2026-12-10 par le menu Export → Text list
**[testé]** :

Deck `piltoverarchive.com/decks/7206c312-8b52-4b83-bb7d-b82c9466c432` :

```
Legend:
1 Volibear, Relentless Storm

Champion:
1 Volibear, Furious

MainDeck:
3 Blazing Scorcher
3 Brazen Buccaneer
3 Disintegrate
3 Challenge
3 Stormclaw Ursine
3 Catalyst of Aeons
3 Carnivorous Snapvine
3 Deadbloom Predator
3 Stormbringer
2 Legion Rearguard
3 Vi, Destructive
3 Warwick, Hunter
3 Miss Fortune, Captain
1 Volibear, Imposing

Battlefields:
1 Obelisk of Power
1 Sigil of the Storm
1 Windswept Hillock

Runes:
8 Body Rune
4 Fury Rune
```

Deck `piltoverarchive.com/decks/ada7f2f1-88e8-4757-9d45-276c52da1051`
(avec réserve, et des alt-art dans le deck) :

```
Legend:
1 Akali, Rogue Assassin

Champion:
1 Akali, Deadly Weapon

MainDeck:
3 Defy
3 Discipline
3 Long Sword
3 Guardian Angel
3 Scuttle Crab
3 Shuriken Flip
2 Falling Star
2 Ferrous Forerunner
2 Lonely Poro
1 Find Your Center
1 Block
1 Blood Rush
1 Back Off
1 Twilight Shroud
1 Hunker Down
3 Kai'Sa, Survivor
3 Irelia, Fervent
2 Blitzcrank, Impassive
1 Darius, Trifarian

Battlefields:
1 Void Gate
1 Abandoned Hall
1 Packed Amphitheater

Runes:
6 Fury Rune
6 Calm Rune

Sideboard:
2 Tomb-Raider Barbara
2 Decree of Focus
2 Hush
1 Tryndamere, Barbarian
1 Not So Fast
1 Twilight Shroud
1 Akali, Silent
```

À noter : **ni extension ni numéro**, et l'alt-art choisie dans le deck
(la Legend signée à 321 $) **disparaît** du texte. Une variante plus
ancienne du même format, sans en-têtes (blocs séparés par des lignes
vides), est documentée par l'outil silhouette-card-maker.

**b) « Tabletop Simulator code » de Piltover Archive** — le seul export
texte qui porte l'impression. Les deux mêmes decks **[testé]** :

```
OGN-249-1 OGN-036-1 OGN-036-1 OGN-036-1 OGN-159-1 … OGN-126-1 OGN-007-1 OGN-007-1
```
```
VEN-139-2 OGN-039-1 OGN-039-1 OGN-039-1 SFD-057-1 … RAD-164-1 UNL-R01a UNL-R01a … VEN-038-2
```

Une carte par exemplaire, séparées par des espaces, sur une ligne :
`SET-NUM-V` où `V` est l'indice de variante (`-1` normale, `-2` autre
impression) ; runes et jetons sans indice (`UNL-R01a`). Ordre : Legend,
champion, deck, Battlefields, runes, réserve. Pas de nom.

**c) « Deck code » de Piltover Archive** : chaîne base32 binaire
(`CIAAAAAAAAAQCAAAA4AAC…`), décrite dans le paquet npm
`@piltoverarchive/riftbound-deck-codes`. Codes de carte `OGN-007a`
(extension, numéro à 3 chiffres, variante `a` / `b` / `s`). Décodable en
Dart, mais c'est un portage à part.

**d) Articles officiels de Riot** (« Lille's Top Decks », lu) : même forme
`1 Ornn, Fire Below the Mountain`, avec les en-têtes `Legend`, `Champion`,
`Main Deck`, `Battlefields`, **`Rune Pool`**, `Sideboard`.

**e) Mobalytics, RiftMana** : en-têtes `Legend`, `Runes (12)`,
`Battlefields`, `Main Deck` ; mêmes lignes `N Nom` **[lu dans les résultats
de recherche, non testé]**.

**Non vérifiés** : l'export du deck builder officiel (Riftbound Play
Network de UVS, derrière un compte), RiftDecks (protégé contre les robots,
403), riftbound.gg, TCG Arena. **Il faudra de vrais exports fournis par
Matéo comme fixtures**, comme pour Pokémon.

### Grammaire proposée

```
ligne      := quantité ["x"] espace nom [suffixes]
nom        := Nom | Nom ", " Sous-titre | Nom " - " Sous-titre
en-tête    := (Legend | Champion | MainDeck | Main Deck | Battlefields |
               Runes | Rune Pool | Sideboard) [":"] [ "(" n ")" ]
impression := " " SET "-" NUM[variante]        (écriture par l'app)
```

- En-têtes ignorés, sauf `Sideboard` (à décider : imprimer ou non).
- Nom normalisé avant recherche : casse, apostrophes, `", "` et `" - "`
  équivalents.
- Suffixes `[perso: nom]` conservés comme sur Magic. `[fr]` sans objet tant
  que le jeu est en anglais seul.
- **`printingSuffix`** : il n'existe pas de convention de joueur. Proposition
  **[déduit]** : ` OGN-202a` (le code du deck code de Piltover Archive et le
  `publicCode` officiel sans le total), ce qui donne
  `3 Jinx, Rebel OGN-202a`.
- Accepter aussi le code Tabletop Simulator : une ligne faite uniquement de
  jetons `SET-NUM(-V)` → une entrée par code, quantité = nombre de
  répétitions.

### Distinguer ce format de Magic et de Pokémon

- Magic `4 Lightning Bolt (2ED) 162` : parenthèses. Pokémon
  `3 Charizard ex OBF 125` : code puis numéro séparés par une espace.
- Riftbound : **aucune ligne « complète »**. `detectDeckGame` compte les
  entrées qui ont `setCode` et `number` : sur un export Piltover Archive il
  trouvera 0 pour Riftbound comme pour les autres, et les parseurs Magic et
  Pokémon accepteront chaque ligne comme un simple `N Nom`
  **[déduit de la lecture de `deck_detection.dart` et
  `pokemon_decklist_parser.dart`]**.
- Signatures utilisables à la place :
  1. un en-tête `Legend:`, `MainDeck:`, `Battlefields:`, `Runes:` ou
     `Rune Pool` — absent des exports Magic et Pokémon ;
  2. une ligne `N <Domaine> Rune` (Fury, Calm, Mind, Body, Chaos, Order) ;
  3. des codes `SET-NUM` avec tiret (`OGN-202a`, `OGN-249-1`).
- Cela demande d'**étendre la détection** (par exemple un score de
  « lignes signées » fourni par chaque `DeckParser`), donc une petite
  évolution du socle EN-006, pas seulement un nouveau parseur.

## 6. Particularités des cartes

- **Dimensions** : 63 × 88 mm (wiki League of Legends, « officially 63 mm
  wide × 88 mm tall ») **[lu]** ; les images à 744 × 1039 px confirment ce
  rapport à 300 dpi **[testé]**. Épaisseur ≈ 0,39 mm, non officielle.
- **Rayon des coins** : ≈ 2,5 mm, **mesuré sur les images** (30 px
  transparents sur 744) ; pas de valeur officielle trouvée.
  `CardFormat.riftbound` = 63 × 88, coin 2,5 : identique à Pokémon.
- **Battlefields : paysage.** 77 cartes dans la galerie, champ
  `orientation: "landscape"`, image **1039 × 744, non tournée** (texte
  lisible à l'horizontale ; le texte d'effet est répété tête-bêche en haut
  pour l'adversaire) **[testé, image vue]**. Piltover Archive sert au
  contraire la même carte **tournée de 90° en 744 × 1039**. Trois par deck.
  Pour la planche : tourner l'image de 90° à la pose (la carte découpée est
  la même), en gardant l'aperçu à l'horizontale. C'est le principal
  développement propre à ce jeu.
- **Legend** : carte portrait ordinaire (744 × 1039), une par deck, dans la
  section `Legend:`.
- **Champion choisi** : une carte Unit du deck, sortie dans la section
  `Champion:` ; elle compte dans les 40 cartes.
- **Runes** : deck de 12 runes, **présent dans les decklists** (`8 Body
  Rune`). Six runes de base (Fury, Calm, Mind, Body, Chaos, Order) ; images
  disponibles comme les autres cartes, plusieurs impressions (OGN-007,
  OGN-007a alt-art en 1488 × 2078, OPP-007b, VEN-R01, RAD-R01, RAD-R01a)
  **[testé]**. Par nom seul, il faut une règle de choix de l'impression par
  défaut.
- **Composition d'un deck** (règles de tournoi, lues) : 1 Legend, 40 cartes
  de deck dont le champion, 3 Battlefields de noms différents, 12 runes,
  réserve de 10 cartes au plus. Soit **56 cartes à imprimer** hors
  réserve.
- **Jetons** : ils existent (Recruit, Sprite, Gold, Bird, Baron Pit, Brush,
  Buff, Reflection, Bomb…). Dans la galerie officielle : `unl-t01` à
  `unl-t07`, `sfd-t03`, `ven-t04`, `ogn-271` à `ogn-274`, type vide (15
  cartes) **[testé]**. Ils sont **recto-verso** : DotGG en liste 43 avec
  une image de dos (`Bird // Buff`, `Baron Pit // Gold`,
  `…/UNL-T02.2.webp`) **[testé]**. Aucune source ne donne le lien « cette
  carte crée ce jeton » : il faudrait le lire dans le texte des cartes.
  **Proposition : `Game.tokens` nul** en première version, comme Pokémon ;
  un joueur peut ajouter `3 Recruit` à la main.
- **Cartes recto-verso jouables** : aucune trouvée hors jetons
  **[déduit]** de l'absence de champ de dos dans la galerie et Riftcodex.
- **Dos de carte : trois dos différents** (guide cardgamer.com et résumé
  des règles, lus, **non vérifiés sur image**) : deck principal (bleu),
  **runes (blanc)**, Legend et Battlefields (noir). Le réglage « dos
  officiel » (`BackPreset.classic`, un seul fichier par jeu) ne couvre pas
  ce cas. Aucune source d'image de dos relevée.
- **Fond perdu** : aucune source ne donne de couleur de bordure. Relevé sur
  les images **[testé]** : bord noir sur les cartes courantes et les
  Battlefields (`(7,0,0)`, `(11,14,11)`), mais illustration **à bord
  perdu** sur les champions et alt-art (bords de couleurs différentes sur
  les quatre côtés de `ogn-202`). Même réponse que Pokémon :
  `ImageEdgeSampler`. Les cartes à bord perdu donneront un fond uni
  approximatif.

## 7. Mention légale

- **Titulaire** : Riot Games, Inc. (Riftbound, League of Legends et les
  noms de champions sont ses marques ; les cartes portent « ©2025RGI »).
  Le jeu est distribué par UVS Games.
- **Formule exigée** par la politique « Legal Jibber Jabber »
  (`https://www.riotgames.com/en/legal`, lue), section 6, à placer à un
  endroit visible :

  > ProxyForge was created under Riot Games' "Legal Jibber Jabber" policy
  > using assets owned by Riot Games. Riot Games does not endorse or
  > sponsor this project.

- **Ce que la politique impose** :
  - projet **gratuit**, non commercial ; pas de financement participatif,
    pas de paywall (publicité passive et dons tolérés) ;
  - **pas de logo ni de marque Riot** dans le projet ou sa promotion sans
    licence écrite ; pas de nom de domaine ni de compte reprenant ces
    noms. Le sélecteur de jeu ne doit donc pas afficher le logo Riftbound :
    le nom en texte seulement ;
  - Riot peut retirer l'autorisation à tout moment ;
  - utiliser l'IP de Riot dans une **app distribuée sur un store** est
    interdit sans licence écrite ou clé d'API valide. Point à regarder
    pour la version mobile si elle est publiée sur un store.
- **Politique des outils numériques Riftbound**
  (`developer.riotgames.com/policies/riftbound`, lue) : galeries de cartes
  et gestionnaires de decks « généralement encouragés » ; simulateurs de
  jeu interdits (fermeture de Pixelborn le 2025-08-07). **Ni cette page ni
  « Legal Jibber Jabber » ne parlent des proxies ni de l'impression.**
  Piltover Archive, DotGG et tcgstacked proposent tous une impression de
  proxies ; c'est un usage toléré de fait, pas autorisé par écrit.

## 8. Risques et inconnues

1. **CORS des images** (certain) : le web dépend d'un proxy ou d'un CDN
   tiers. Si ce tiers tombe ou ferme le hotlink, Riftbound est en panne sur
   le web seulement.
2. **Catalogue scrappé** : la galerie officielle n'est pas une API ; sa
   structure peut changer. Riftcodex, lui, a déjà une extension de retard.
   Prévoir un test qui échoue clairement quand le script ne trouve plus les
   cartes.
3. **Résolution par nom seul** : dépend de la normalisation
   (`Kai'Sa, Survivor` existe en OGN-039, OGN-039a et VEN-SP1). Règle par
   défaut à fixer : l'impression normale la plus récente ? la plus
   ancienne ? Les noms de jetons à suffixe (`Recruit (DE)`) sont un cas à
   part.
4. **Regroupement des impressions** : hypothèse « même nom + sous-titre =
   même carte » **[déduit]**, vérifiée sur une dizaine de cartes, pas sur
   tout le catalogue. Pas d'équivalent de l'`oracle_id`.
5. **Paysage** : la planche, l'Aperçu, les vignettes et « Agrandir une
   carte » supposent une carte portrait. Ampleur réelle à mesurer dans le
   code.
6. **Trois dos** : hors du modèle actuel « un dos par jeu ».
7. **Promos** : absentes de la galerie officielle (133 chez Riftcodex,
   plus encore chez DotGG). Avec le catalogue officiel, pas de promos.
8. **Français** : aucune image en ligne aujourd'hui.
9. **Juridique** : politique révocable, proxies non mentionnés, règle des
   stores pour le mobile.
10. **Non vérifiés** : export du deck builder officiel, RiftDecks,
    riftbound.gg, TCG Arena ; conditions d'utilisation de `wsrv.nl` et de
    DotGG ; limite de débit de Riftcodex (aucune observée sur 20 requêtes).
11. **Réseau** : `AGENTS.md` demande l'accord de Matéo avant d'appeler un
    nouveau service. Ici : `cmsassets.rgpub.io` (images), plus selon les
    choix `wsrv.nl`, `api.riftcodex.com`, `playriftbound.com` (script de
    build seulement).

## Points à arbitrer par Matéo

1. **Données** : catalogue statique généré depuis la galerie officielle
   (recommandé) ou API Riftcodex en direct ?
2. **Images sur le web** : proxy `wsrv.nl`, CDN de Piltover Archive ou de
   DotGG, ou Riftbound réservé à desktop et mobile dans un premier temps ?
3. **Battlefields** : tournés de 90° sur la planche (recommandé) ou
   exclus de la première version ?
4. **Dos** : un seul dos (deck principal), ou les trois ? Et d'où viennent
   les images ?
5. **Détection du jeu** : étendre `detectDeckGame` aux en-têtes et aux
   runes, ou laisser le joueur choisir Riftbound à la main ?
6. **Impression par défaut** d'une carte nommée sans code, et écriture de
   l'impression choisie (` OGN-202a` proposé).
7. **Réserve (`Sideboard:`)** : imprimée ou ignorée ?
8. **Formats acceptés** : texte seul, ou aussi le code Tabletop Simulator
   (qui garde les alt-art) et le deck code ?
9. **Jetons** : `Game.tokens` nul en première version ?
10. **Mobile sur store** : la règle de Riot sur les apps publiées
    s'applique-t-elle au projet ?
11. **Fixtures** : de vrais exports (Piltover Archive avec réserve, deck
    builder officiel, autres sites utilisés par Matéo).

## Effort par rapport à Pokémon

| Lot | Pokémon | Riftbound |
|---|---|---|
| Parseur de decklist | 1 format, lignes complètes | Noms seuls + en-têtes + code TTS éventuel : **un peu plus** |
| Résolveur / impressions | API TCGdex | Catalogue en mémoire : **équivalent**, plus le script de génération |
| Langues | 6 langues, repli | Anglais seul : **moins** |
| Images | CORS ouvert | Chemin distinct pour le web : **plus** |
| Format de carte | portrait | **Paysage pour les Battlefields : nouveau** |
| Détection du jeu | lignes complètes | **Évolution du socle** |
| Dos | 1 dos | 3 dos : **à décider** |
| Mention légale | simple | Formule imposée, pas de logo |

Sans les Battlefields en paysage ni les trois dos, l'effort est celui de
Pokémon. Avec eux : **1,5 à 2 fois**.
