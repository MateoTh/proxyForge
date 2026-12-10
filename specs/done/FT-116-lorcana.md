---
id: FT-116
title: "Lorcana — export dreamborn.ink, LorcanaJSON et images Ravensburger sur desktop et mobile, dreamborn.ink sur le web, langues et autres artworks, sur le socle EN-007"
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

# FT-116 : Lorcana

## Contexte

EN-007 a déclaré `GameId.lorcana`, `CardFormat.lorcana`, le fichier de
présentation `presentation/games/lorcana.dart` (textes provisoires, planche
d'exemple vide), la détection par signature (`DeckParser.signatureCount`) et
le dos officiel optionnel. Lorcana n'est inscrit dans aucun catalogue : il
n'apparaît pas encore au sélecteur.

FT-116 fait marcher Lorcana comme Magic et Pokémon : decklist → résolution →
choix de l'artwork → planche. Pas de mode « images libres ».

Pré-cadrage : `refs/multi-jeux/CADRAGE-LORCANA.md`. Branche : `ft/lorcana`.

### Décisions de Matéo (2026-12-10, à ne pas rouvrir)

1. **Desktop et mobile** : données LorcanaJSON, images officielles
   Ravensburger.
2. **Web** : dreamborn.ink, données et images. C'est la seule source qu'un
   navigateur peut charger.
3. Donc **deux passerelles derrière un même port**, choisies par la racine
   de composition.
4. Le proxy d'images `wsrv.nl` n'est pas retenu.
5. Aucune image de dos téléchargée sans son accord.

### Nouveaux services réseau (validés en approuvant cette spec)

| Hôte | Plateforme | Usage | URL exactes |
|------|------------|-------|-------------|
| `lorcanajson.org` | desktop, mobile | index des cartes, par langue | `https://lorcanajson.org/files/current/<lang>/metadata.json` (90 octets), `https://lorcanajson.org/files/current/<lang>/allCards.json` ; `<lang>` = `en`, `fr`, `de`, `it` |
| `api.lorcana.ravensburger.com` | desktop, mobile | images des cartes | `https://api.lorcana.ravensburger.com/images/<lang>/<dossier>/<numéro>_<hachage>.jpg`, telles que LorcanaJSON les donne (`images.full`, `images.thumbnail`) ; jamais construites à la main |
| `dreamborn.ink` | web | index des cartes et noms d'extension | `https://dreamborn.ink/cache/<lang>/cards.json`, `https://dreamborn.ink/cache/en/sets.json` |
| `cdn.dreamborn.ink` | web | images des cartes | `https://cdn.dreamborn.ink/images/<language>/cards/<id>` (sans extension) |

Aucun autre hôte. Aucune clé, aucun compte. Le desktop et le mobile ne
contactent jamais dreamborn ; le web ne contacte jamais LorcanaJSON ni
Ravensburger. `AGENTS.md` § Limites et `agents/architecture/overview.md`
sont mis à jour en P0.

### Relevés du 2026-12-10

Ceux du cadrage, plus ces précisions (curl et scripts sur les fichiers
téléchargés ; rien n'est gardé dans le dépôt).

**LorcanaJSON**

- `allCards.json` : un objet `{metadata, sets, cards}`. 3 556 cartes en
  anglais, 3 463 en français, 3 460 en allemand, 3 020 en italien.
- Poids : 9,7 Mo en clair, **1,7 Mo transférés** avec
  `Accept-Encoding: gzip` (1 723 845 octets mesurés). Il existe un
  `allCards.json.zip` (1,2 Mo), inutile avec gzip. Les fichiers par
  extension (`setdata.9.json`) rendent 404.
- `metadata.json` : `{"formatVersion":"2.4.1","generatedOn":"2026-11-08T19:41:39","language":"en"}`.
- `sets` : 19 entrées (`1` à `16`, `Q1` à `Q3`), avec `name` et
  `releaseDate` (`16` n'a pas encore de date).
- Une carte : `id` (entier, **le même dans toutes les langues**),
  `fullName`, `name`, `version`, `setCode`, `number` (entier), `variant`
  (`a` à `e`, `A`, `B` : 7 cartes), `promoGrouping` (`P1` à `P4`, `C1`,
  `C2`, `D23`, `DIS`, `CC1`, `PD1`, `RPH` : 215 cartes), `rarity`, `type`,
  `artistsText`, `images.full` (1468 × 2048), `images.thumbnail`
  (367 × 512 mesuré).
- Raretés : Common, Uncommon, Rare, Super Rare, Legendary (les « normales »),
  Enchanted (240), Epic (108), Iconic (12), Special (319 : les 215 promos et
  les 104 cartes de Quête).
- **Clé d'une impression** : (`promoGrouping`, sinon `setCode`) + `number` +
  `variant`. Unique sur les 3 556 cartes, à deux exceptions :
  - `P2` n° 26 existe deux fois : « Moana - Adventurer of Land and Sea » et
    « Vaiana - … », le même artwork sous son nom européen ;
  - « Vine Tendril » (Quête 3) n'a pas de numéro.
- Une promo garde le `setCode` de son extension d'attache (`1`) : sa date de
  sortie est celle de cette extension.
- 93 cartes anglaises n'existent pas en français (toutes des promos).
- L'en-tête `User-Agent` de proxyforge passe sur `lorcanajson.org` et sur
  `api.lorcana.ravensburger.com` (200).

**dreamborn.ink**

- `cards.json` : un tableau de 3 453 cartes, 2,08 Mo en clair, **358 Ko
  transférés** en gzip. Mêmes champs que dans le cadrage, plus
  `illustrator` et `rarity` (`common` … `legendary`, `enchanted`, `epic`,
  `iconic`, `promo`).
- `sets.json` : 532 octets, `[{"id":"001","name":"The First Chapter"}, …]`,
  14 extensions, CORS `*`. **Ni date de sortie, ni nom de groupe de
  promos.**
- Numéro : `"41"`, `"4a"`, `"3/P1"` (promo), `"24A/P2"`. La clé (groupe,
  numéro) se déduit donc de `setId` et `number` ; elle est unique.
- **3 451 clés communes** avec LorcanaJSON. Manquent chez dreamborn : les
  104 cartes de Quête. Manquent chez LorcanaJSON : `P2` n° 15 et `P1`
  n° 25.
- Trois noms s'écrivent autrement d'une source à l'autre : « Tweedledee &
  Tweedledum » / « Tweedle Dee & Tweedle Dum », « Has Set My
  Heaaaaaaart... » / « … . . . », Moana / Vaiana. Les deux premiers
  redeviennent égaux si l'on ne garde que lettres et chiffres.
- Pas de vignette : `?width=200` rend la même image (67 Ko).
- L'image est un WebP **servi sans extension**. `DiskImageCache` ne
  convertit en PNG que les URL qui finissent par `.webp`, et `WebImageCache`
  ne convertit rien.

**Noms**

- Réduit à ses lettres et chiffres, en minuscules, un nom complet ne désigne
  jamais deux cartes de valeurs différentes (coût, force, volonté, lore,
  type), dans aucune des quatre langues. La même carte a parfois deux
  graphies (« Let It Go » / « Let it Go », « Stitch - Rock Star » / « Rock
  star ») : cette réduction les réunit.
- 723 cartes anglaises sur 3 556 n'ont pas de ` - ` (actions, chansons,
  objets).
- Aucun nom français n'est le nom anglais d'une autre carte.

**Dos de carte** : aucune source utilisable. Rien sur Wikimedia Commons
(0 résultat), rien chez Ravensburger, dreamborn ni Lorcast (404), wikis de
fans fermés aux robots (403) et sans licence affichée.

## Objectif

`lorcanaGame()` fournit les mêmes services que `magicGame()` et
`pokemonGame()` :
- lire l'export texte de dreamborn.ink ;
- résoudre les cartes et télécharger leurs images ;
- proposer les autres artworks de la même carte (normale, enchantée,
  épique, iconique, promo, réimpression) ;
- localiser en `fr`, `de` et `it`, avec repli anglais signalé ;
- forger un PDF au format 63 × 88, upscale compris sur desktop.

Lorcana est inscrit aux trois racines : il devient choisissable au
sélecteur.

## Référence design canonique

Aucun écran neuf. Le sélecteur à six jeux et la teinte de Lorcana viennent
de `refs/multi-jeux/maquette/proxyforge-choix-du-jeu.md` (§ 5, § 6), déjà
implémentés par FT-114 et EN-007. FT-116 n'ajoute que des textes dans des
emplacements existants (`GameCopy`, étiquette de cadre d'une impression).

## Règles

### Modèle : un index par langue, recherches locales

Contrairement à TCGdex, aucune requête par carte. Le port rend **toutes les
cartes d'une langue**, déjà normalisées ; résolution, artworks et langues se
font en mémoire.

```dart
abstract interface class LorcanaGateway {
  String get sourceName;            // « LorcanaJSON », « dreamborn.ink »
  String get sourceHost;            // « lorcanajson.org », « dreamborn.ink »
  List<CardLanguage> get languages; // en, fr, de, it
  Future<List<LorcanaCard>> cards(CardLanguage lang);
}
```

`LorcanaCard` (donnée pure) : `ref` (identifiant de la source, le même dans
toutes ses langues), `group` (`9`, `p1`), `number` (`53`, `4a`), `name`,
`version` (nulle pour une action ou un objet), `kind` (normale, enchantée,
épique, iconique, promo, quête), `artist`, `setName`, `releasedAt`,
`imageUrl`, `thumbnailUrl`, `imageLang`, `location`.

`cards` lève un `SourceError` sur réseau coupé, 5xx ou délai dépassé, et
garde chaque langue pour la session. Une requête en échec n'est pas gardée.

### Passerelle desktop et mobile : `LorcanaJsonGateway`

- Index gardé **sur disque**, un fichier par langue, hors du cache d'images
  (ni compté dans sa taille, ni vidé avec lui).
- Une fois par session et par langue : lire `metadata.json`. Si
  `generatedOn` est celui du fichier gardé, on lit le disque. Sinon on
  télécharge `allCards.json` (gzip) et on le remplace.
- `metadata.json` injoignable mais index sur disque : on lit le disque.
  Lorcana marche donc hors ligne pour la résolution.
- Ni index ni réseau : `SourceNetworkError`, donc « LorcanaJSON
  injoignable » (`lorcanajson.org`).
- Décodage hors du fil de l'interface.
- Délai 60 s, 3 tentatives, en-tête `User-Agent` de proxyforge.
- Une carte sans `number` ou sans `images.full` est écartée.
- `setName` : `sets[setCode].name` ; pour une promo, « Promo P1 ».
  `releasedAt` : `sets[setCode].releaseDate`.

### Passerelle web : `DreambornGateway`

- `cards.json` une fois par session et par langue, en mémoire. Le cache HTTP
  du navigateur fait le reste (`max-age=3600`). Pas d'en-tête `User-Agent`.
- `sets.json` une fois par session. S'il échoue, rien ne bloque :
  l'extension porte son numéro.
- Échec de `cards.json` : `SourceNetworkError`, donc « dreamborn.ink
  injoignable ».
- Image : `https://cdn.dreamborn.ink/images/<language>/cards/<id>`, avec le
  champ `language` **de l'entrée** (une promo non traduite pointe déjà sur
  l'image anglaise). Vignette : la même URL.
- `releasedAt` : dreamborn n'a pas de date. Une table en dur donne les dates
  des extensions 1 à 14 (relevées dans LorcanaJSON). Une extension absente
  de la table prend la date du jour (horloge injectée) : elle est forcément
  récente.
- `setName` : `sets.json` ; pour une promo, « Promo P1 ».

### Identité et groupe d'impressions

- `identity` = le nom complet anglais réduit à ses lettres et chiffres, en
  minuscules (`elsasnowqueen`). Pas de piège d'homonymes : une identité, une
  carte.
- Les impressions d'une identité : toutes les cartes de l'index anglais de
  même identité. « Elsa - Snow Queen » : `1` n° 41, `P1` n° 3, `9` n° 53,
  `9` n° 210 (épique).
- Tri : le plus récent d'abord ; à date égale, les normales d'abord, puis le
  plus petit numéro.
- Étiquette de cadre d'une impression (emplacement existant, FT-009 AC-5) :
  « Enchantée », « Épique », « Iconique », « Promo ». Rien pour une normale
  ni pour une carte de Quête.
- `P2` n° 26 : la clé désigne la première des deux cartes dans l'ordre du
  fichier (Moana). Vaiana reste accessible par son nom.

### Résolution

- **Ligne avec impression** (` #9-53`) : la carte de ce groupe et de ce
  numéro. Inconnue → `NotFoundCard`, même si le nom existe.
- **Ligne sans impression** : par nom, comparé en lettres et chiffres. La
  virgule (`Elsa, Snow Queen`) et le tiret long passent donc aussi.
  - Impression retenue : la **normale la plus récente** (ni enchantée, ni
    épique, ni iconique, ni promo, ni quête) ; à défaut, la plus récente
    tout court. C'est la première du tri des impressions.
- **Nom introuvable en anglais** : on le cherche dans les autres langues du
  jeu, dans l'ordre `fr`, `de`, `it`, chargées à la demande. La première qui
  le connaît donne la carte (`ref`). Le nom ne change pas la langue
  d'impression : elle reste celle du réglage ou du suffixe `[fr]`.
- Introuvable partout → `NotFoundCard`.
- Clé de la carte résolue : `<groupe>-<numéro>` (`9-53`, `p1-3`, `3-4a`).

### Langues

- Proposées : `en`, `fr`, `de`, `it`, sur les trois plateformes.
- La carte garde son groupe et son numéro dans toutes les langues. La
  localiser, c'est lire le même `ref` dans l'index de la langue.
- Repli anglais signalé (`LanguageFallback`) quand la carte manque dans
  l'index de la langue, ou (dreamborn) quand son `language` n'est pas la
  langue demandée.
- `printedName` : le nom complet dans la langue (« Elsa - Reine des
  Neiges »).
- `printLanguages` et `printingsIn` lisent les index des quatre langues,
  chargés à la demande.

### Decklist

Format de référence : l'export texte de dreamborn.ink, `quantité Nom -
Version`, sans extension ni numéro.

```
ligne      = quantité [ "x" ] espace nom [ impression ] [ suffixes ]
impression = " #" groupe "-" numéro        ; #9-53, #P1-3, #3-4a, #Q1-12
suffixes   = "[fr]", "[perso: nom]"        ; comme Magic et Pokémon
```

- Le nom est gardé tel qu'écrit, ` - ` compris. Les actions et objets n'ont
  pas de version.
- Lignes vides, `#…` et `//…` en début de ligne : ignorées.
- Aucun en-tête connu dans cet export. Une ligne sans quantité est « non
  reconnue ».
- `0 Nom` : non reconnue.
- Une ligne que Magic ou Pokémon **signe** (`4 Lightning Bolt (2ED) 162`,
  `3 Charizard ex OBF 125`) n'est pas reconnue en Lorcana.
- `printingSuffix('9', '53')` → ` #9-53` ; le groupe s'écrit en majuscules
  (` #P1-3`), se lit sans casse et se range en minuscules.
- `withoutPrinting('4 Elsa - Snow Queen #9-53')` → `4 Elsa - Snow Queen`.
- **Signature** (`signatureCount`) : une ligne reconnue dont le nom contient
  ` - `, ou qui porte une impression ` #groupe-numéro`. Une action seule
  (`4 Let It Go`) ne signe rien.

Ni Magic ni Pokémon ne lisent ` #9-53` comme une impression : la ligne ne
les signe pas.

### Images

- Desktop et mobile : `images.full`, JPEG 1468 × 2048 (592 dpi). Web : WebP
  734 × 1024 (296 dpi).
- **Toute image qui n'est pas un PNG est convertie en PNG à l'entrée du
  cache**, reconnue à sa signature et non à l'extension de l'URL. La suite
  du pipeline (upscale, planche) attend un fichier `.png`. Cela vaut pour
  `DiskImageCache` et `WebImageCache` ; Gatherer (`.webp`) garde son
  comportement.
- Cadrage : carte entière, bord à bord, coins carrés et opaques. Rien à
  détourer.
- Clés de cache préfixées `lorcana_` (`cacheNamespace: 'lorcana'`) :
  `lorcana_9-53`.
- Débit : celui de `ScryfallImageDownloader`, inchangé.

### Fond perdu

**Noir, toujours.** Pas d'`EdgeColorSampler`.
- Carte normale : sa bordure est noire (pixel de bord `(1,1,1)` mesuré).
- Enchantée, épique, iconique : l'illustration va jusqu'au bord. La palette
  fermée de `BorderColor` n'a pas de teinte pour elle ; on applique la règle
  de Magic pour « sans bordure » : noir.

### Cartes Lieu

124 cartes. Toutes les sources donnent l'image **en portrait**, tournée d'un
quart de tour. Elle occupe une case portrait comme les autres : rien à
pivoter, ni sur la planche ni à l'Aperçu (la carte y paraît couchée).

### Jeu

`lorcanaGame({required LorcanaGateway gateway})` :
- `GameId.lorcana`, `sourceName` et `sourceHost` de la passerelle ;
- `CardFormat.lorcana` (63 × 88, coin 3 mm : les images ont des coins
  carrés, rien à mesurer dessus) ;
- aucun jeton, aucune zone d'illustration (upscale de la carte entière),
  aucune autre source d'images, aucun `edgeSampler` ;
- langues de la passerelle, espace de cache `lorcana`.

Racines : `LorcanaJsonGateway` sur desktop et mobile, `DreambornGateway` sur
le web.

### Dos officiel

Aucune image proposée (voir Relevés). Lorcana est livré **sans** dos
« Officiel » : la vignette n'est pas proposée (EN-007 AC-6). Voir question
ouverte 1.

### Textes (`presentation/games/lorcana.dart`)

| Champ | Desktop et mobile | Web |
|-------|-------------------|-----|
| `name` | Lorcana | Lorcana |
| `source` | LorcanaJSON | dreamborn.ink |
| `imageSource` | Ravensburger | — |
| `exampleLines` | `4 Elsa - Snow Queen` / `4 Let It Go` | idem |
| `formatHelp` | Une carte par ligne : quantité, nom et version. L’export de dreamborn.ink se colle tel quel. | idem |
| `formatHelpShort` | Une carte par ligne. | idem |
| `lineExample` | `4 Elsa - Snow Queen` | idem |
| `trademark` | Disney Lorcana est une marque de Disney, éditée par Ravensburger ; proxyforge n'y est ni affilié ni approuvé. | idem |

Le fichier choisit la colonne avec `kIsWeb`.

`GameCopy` gagne un champ facultatif `imageSource`. Nul : rien ne change
(Magic, Pokémon, les autres jeux). Renseigné :
- `onlySource` → « seuls LorcanaJSON et Ravensburger sont contactés. » ;
- mentions → « Données : LorcanaJSON. Images : Ravensburger. » à la place de
  « Images et données : … ».

Les autres textes dérivés gardent `source` : « Résolution LorcanaJSON »,
« Introuvables sur LorcanaJSON », « Revenir à LorcanaJSON ».

**Deck d'exemple** (extrait du deck réel « Sonic Boom Infinity »,
`dreamborn.ink/decks/41C8dslTkaqNHLEYAFM0`, 25 cartes) :

```
4 Tipo - Growing Son
4 Tinker Bell - Giant Fairy
4 Ariel - Sonic Warrior
2 Cogsworth - Grandfather Clock
2 Hades - Infernal Schemer
4 Sail the Azurite Sea
3 Strength of a Raging Fire
2 Grab Your Sword
```

**Planche d'exemple** : les neuf premières cases de cet exemple (Tipo × 2,
Tinker Bell × 2, Ariel × 2, Cogsworth, Hades, Sail the Azurite Sea), à
l'impression que la résolution retient :

| Carte | Impression | Web (`cdn.dreamborn.ink/images/en/cards/…`, 200 vérifié) |
|-------|------------|------|
| Tipo - Growing Son | `5` n° 157 | `005-157` |
| Tinker Bell - Giant Fairy | `9` n° 188 | `009-188` |
| Ariel - Sonic Warrior | `9` n° 195 | `009-195` |
| Cogsworth - Grandfather Clock | `2` n° 142 | `002-142` |
| Hades - Infernal Schemer | `9` n° 151 | `009-151` |
| Sail the Azurite Sea | `6` n° 163 | `006-163` |

Hors web, la planche prend les `images.thumbnail` de ces mêmes cartes
(Ravensburger, URL relevées dans LorcanaJSON à l'implémentation). Jamais un
hôte de l'autre plateforme. Une URL qui ne répond plus laisse une place
neutre (EN-007).

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| Ligne de decklist | format | `N Nom - Version` | carte, résolue par nom | parser AC-1, source AC-3 |
| Ligne de decklist | format | `N Nom` (action, chanson, objet) | carte, résolue par nom ; ne signe rien | AC-1, AC-2 |
| Ligne de decklist | format | `N Nom #G-NUM` | carte, résolue par groupe et numéro | AC-1, AC-3 |
| Ligne de decklist | format | `N Nom, Version` | carte (nom comparé en lettres et chiffres) | AC-3 |
| Ligne de decklist | format Magic ou Pokémon signé | `(SET) n`, `CODE n` | non reconnue | AC-1 |
| Ligne de decklist | suffixes | `[fr]`, `[perso: nom]` | acceptés | AC-1 |
| Ligne de decklist | marqueurs tiers | `*E*`, `*PROMO*`, `*P2-15*` | non lus : ils restent dans le nom, carte introuvable | hors scope |
| Ligne de decklist | nom | `4 4*Town - …`, `Angel - Experiment 624`, `Besties, Assemble!` | carte | AC-1 |
| Impression | `kind` | normale | proposée ; retenue par défaut | AC-3, AC-4 |
| Impression | `kind` | enchantée, épique, iconique | proposée, étiquetée ; jamais retenue par défaut s'il existe une normale | AC-4 |
| Impression | `kind` | promo | proposée, « Promo » ; groupe `P1`, `C1`, `D23`… | AC-4 |
| Impression | `kind` | quête (`Q1` à `Q3`) | desktop et mobile seulement (absente de dreamborn) ; sans étiquette | AC-5 |
| Impression | variante | `4a` à `4e`, `24A`, `24B` | la lettre fait partie du numéro | AC-3 |
| Impression | clé en double | `P2` n° 26 | première carte du fichier | AC-3 |
| Impression | sans numéro ou sans image | « Vine Tendril » | écartée de l'index | AC-5 |
| Carte | type | Lieu | image portrait telle quelle, aucune rotation | AC-8 |
| Carte | jetons | — | aucun : `tokens` est nul | AC-8 |
| Carte | zone d'illustration | — | nulle : upscale de la carte entière | AC-8 |
| Carte | fond perdu | — | noir | AC-8 |
| Langue | `CardLanguage` | `en`, `fr`, `de`, `it` | proposées | AC-7 |
| Langue | `CardLanguage` | `ja`, `zh` (dreamborn seul, partielles) | non proposées | question 2 |
| Langue | carte non traduite | promos | repli anglais signalé | AC-7 |
| Source | plateforme | desktop, mobile | LorcanaJSON + Ravensburger | AC-5, AC-9 |
| Source | plateforme | web | dreamborn.ink | AC-6, AC-9 |
| Dos | « Officiel » | — | non proposé | AC-9 |

## Critères d'acceptation

- [x] **AC-1 — Lecture de l'export.** `LorcanaDecklistParser` lit :
  - `N Nom - Version`, `N Nom`, `Nx Nom`, avec ou sans ` #G-NUM` ;
  - suffixes `[fr]` et `[perso: …]` ;
  - commentaires et lignes vides ignorés ; ligne sans quantité, `0 Nom`,
    ligne signée par Magic ou Pokémon : non reconnues ;
  - `parseLine`, `withoutPrinting` et `printingSuffix` se relisent entre
    eux : `4 Elsa - Snow Queen` + ` #9-53` → extension `9`, numéro `53`.

  Fixture : `test/fixtures/lorcana/dreamborn_sonic_boom.txt`, le deck
  « Sonic Boom Infinity » (60 cartes, 21 lignes), **reconstruit** depuis la
  page publique. Un vrai export collé par Matéo le confirmera ou le
  corrigera.
- [x] **AC-2 — Signature et détection.**
  - `signatureCount` compte les lignes à ` - ` et celles à ` #G-NUM` : 14
    sur les 21 de la fixture.
  - Le deck collé en Magic ou en Pokémon : « Cette decklist est au format
    Lorcana. » (K6), avec « Passer à Lorcana ».
  - Un export Magic ou Pokémon collé en Lorcana : aucune ligne reconnue, le
    jeu d'origine est proposé (K5).
  - Une liste faite seulement d'actions ne propose rien.
  - Les signatures de Magic et de Pokémon valent 0 sur la fixture Lorcana,
    et celle de Lorcana vaut 0 sur les fixtures Magic et Pokémon.
- [x] **AC-3 — Résolution.** `LorcanaSource` (sur un `LorcanaGateway`) :
  - par nom : la normale la plus récente (`Elsa - Snow Queen` → `9` n° 53,
    pas l'épique `9` n° 210) ; à défaut la plus récente ;
  - par impression : ` #P1-3` → la promo ; ` #3-4b` → la variante ;
    ` #9-999` → `NotFoundCard` ;
  - nom comparé en lettres et chiffres (`Elsa, Snow Queen`, `let it go`) ;
  - nom français sans équivalent anglais (`Elsa - Reine des Neiges`) →
    la même carte, l'index français n'étant chargé que dans ce cas ;
  - introuvable → `NotFoundCard` ; passerelle en échec → `SourceError`
    remonté tel quel ;
  - aucune requête par carte : un seul appel `cards(en)` pour toute la
    fixture.
- [x] **AC-4 — Identité et autres artworks.**
  - `identity` = nom complet anglais en lettres et chiffres.
  - `printings(identity)` rend toutes les impressions du groupe, la plus
    récente d'abord. Preuve : « Elsa - Snow Queen » → `9` n° 53, `9`
    n° 210, `1` n° 41, `P1` n° 3 ; jamais « Elsa - Spirit of Winter ».
  - `frameEffects` porte `enchanted`, `epic` ou `iconic` ; `promo` est vrai
    pour une promo. `frameLabelOf` rend « Enchantée », « Épique »,
    « Iconique », « Promo ».
  - Choisir un artwork réécrit la ligne avec ` #G-NUM`, et la decklist
    imprimée se relit avec le même parser.
- [x] **AC-5 — Passerelle LorcanaJSON.** `LorcanaJsonGateway` (client HTTP
  et stockage injectés) :
  - premier appel : `metadata.json` puis `allCards.json`, écrit sur disque ;
  - session suivante, même `generatedOn` : `metadata.json` seul, puis
    lecture du disque ;
  - `generatedOn` changé : nouveau téléchargement ;
  - `metadata.json` en échec avec index sur disque : lecture du disque ;
    sans index : `SourceNetworkError` après 3 tentatives ; 4xx :
    `SourceRejected` ;
  - une langue est demandée une seule fois par session ;
  - le mapper donne groupe, numéro (variante comprise), `kind`, artiste,
    nom d'extension (« Promo P1 » pour une promo), date, image et
    vignette ; il écarte une carte sans numéro ou sans image ; il rend les
    cartes de Quête.
- [x] **AC-6 — Passerelle dreamborn.** `DreambornGateway` :
  - `cards.json` une fois par langue et par session, `sets.json` une fois ;
  - pas d'en-tête `User-Agent` ;
  - le mapper lit `"3/P1"` → groupe `p1`, numéro `3` ; `"4a"` → numéro
    `4a` ; identifiant haché (`010/8384b5…`) → URL d'image avec ce même
    identifiant ;
  - `imageLang` = le champ `language` de l'entrée ;
  - date d'extension depuis la table ; extension inconnue → date du jour ;
  - `sets.json` en échec : les cartes sont rendues, l'extension porte son
    numéro ; `cards.json` en échec : `SourceNetworkError`.
  - **Parité** : sur les fixtures, les deux passerelles donnent pour le
    deck de la fixture les mêmes clés d'impression et les mêmes identités.
- [x] **AC-7 — Langues.**
  - Une carte en `fr`, `de` ou `it` : même groupe, même numéro, image et
    nom imprimé de la langue (« Elsa - Reine des Neiges »).
  - Absente de la langue (promo `P1` n° 3 en français) : image anglaise,
    repli signalé, sur les deux passerelles.
  - `printLanguages('9', '53')` rend les quatre langues ;
    `printingsIn(identity, fr)` rend les impressions françaises.
  - `Game.languages` vaut `en`, `fr`, `de`, `it`.
- [x] **AC-8 — Images, cache et jeu.**
  - Un JPEG ou un WebP téléchargé est écrit en PNG dans le cache, sur disque
    et sur le web, même si l'URL n'a pas d'extension. Un PNG est écrit tel
    quel. Les tests de Gatherer et de TCGdex ne changent pas.
  - Clés préfixées `lorcana_`.
  - `lorcanaGame()` déclare : `GameId.lorcana`, la source et l'hôte de la
    passerelle, `CardFormat.lorcana`, ni jetons, ni zone d'illustration, ni
    `edgeSampler`, l'espace de cache `lorcana`.
  - Toute carte résolue a un fond perdu noir. Un Lieu est une carte comme
    une autre.
- [x] **AC-9 — Inscription et textes.**
  - Desktop et mobile inscrivent Lorcana avec `LorcanaJsonGateway`, le web
    avec `DreambornGateway`. Lorcana apparaît au sélecteur, à sa place
    (troisième).
  - `GameCopy` de Lorcana : les textes du tableau, par plateforme. Avec
    `imageSource`, « seuls LorcanaJSON et Ravensburger sont contactés. » et
    « Données : LorcanaJSON. Images : Ravensburger. » ; sans, les textes de
    Magic et de Pokémon sont identiques à aujourd'hui.
  - « Essayer avec un exemple » colle le deck d'exemple ; toutes ses lignes
    sont reconnues.
  - La planche d'exemple a neuf cases ; ses URL sont sur
    `cdn.dreamborn.ink` sur le web, sur `api.lorcana.ravensburger.com`
    ailleurs.
  - Le dos « Officiel » n'est pas proposé en Lorcana.
- [x] **AC-10 — Bout en bout.**
  - Un test d'orchestrateur forge la fixture avec chaque passerelle
    simulée (fixtures JSON) et produit un PDF au format 63 × 88.
  - Un essai de fumée (`tool/smoke/ft116_lorcana_test.dart`, hors suite)
    passe sur les vraies sources. Voir ci-dessous.

### Essai de fumée (AC-10)

`flutter test tool/smoke/ft116_lorcana_test.dart`, lancé à la main. Compte
rendu dans `refs/multi-jeux/qa/ft116-fumee.txt`. Rien n'est écrit dans le
dépôt hormis ce compte rendu.

Pour chaque passerelle (dreamborn est appelé avec un en-tête
`Origin: https://mateoth.github.io`, pour vérifier le CORS) :
- temps et poids du premier chargement de l'index anglais ; temps du second
  (disque ou mémoire) ;
- le deck de la fixture résolu : 21 lignes sur 21, 60 cartes ;
- le même en français : nombre de replis anglais ;
- autres artworks de « Elsa - Snow Queen » et de « Tinker Bell - Giant
  Fairy » ;
- langues de `9` n° 53 ;
- trois images téléchargées (normale, enchantée, Lieu) : code HTTP, format,
  taille en pixels, poids du PNG converti et temps de conversion ; bord lu
  avec `ImageEdgeSampler` (attendu : noir sur la normale) ;
- la clé `P2` n° 26 et le nombre de clés en double.

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| 1, 2 | data | `lib/features/forge/data/lorcana/lorcana_decklist_parser.dart` | créer (implémente `DeckParser`) |
| 3, 4, 7 | data | `data/lorcana/lorcana_gateway.dart` (port et `LorcanaCard`), `lorcana_source.dart` (`CardResolver`, `PrintingsGateway`, `CardLocalizer`) | créer |
| 5 | data | `data/lorcana/lorcanajson_gateway.dart`, `lorcanajson_card_mapper.dart`, `lorcana_index_store.dart` (port : lire et écrire un index par langue ; disque) | créer |
| 6 | data | `data/lorcana/dreamborn_gateway.dart`, `dreamborn_card_mapper.dart` (table des dates) | créer |
| 8 | data | `data/lorcana/lorcana_game.dart` | créer |
| 8 | data | `data/disk_image_cache.dart`, `data/web/web_image_cache.dart`, `data/webp_header.dart` | étendre : conversion PNG à la signature |
| 4 | présentation | `presentation/formats.dart` (`frameLabelOf`) | étendre : trois étiquettes |
| 9 | présentation | `presentation/games/lorcana.dart` | remplir (textes, exemple, planche) |
| 9 | présentation | `presentation/game_copy.dart` | étendre : `imageSource` facultatif |
| 9 | app | `lib/app/{composition_root,mobile_composition_root,web_composition_root}.dart` | inscrire Lorcana |
| — | docs | `AGENTS.md` § Limites, `agents/architecture/overview.md` | hôtes accordés |
| 1–10 | tests | `test/features/forge/data/lorcana/*`, `test/support/lorcana_fixtures.dart`, `test/fixtures/lorcana/*`, `tool/smoke/ft116_lorcana_test.dart` | créer |

**Fichiers partagés avec les autres FT de jeux** (FT-117 à FT-119), à
signaler à la fusion : `game_copy.dart`, `formats.dart`, les deux caches
d'images, les trois racines. Tous les ajouts sont additifs.

`LorcanaSource` tient en une classe, comme `TcgdexSource`. Les deux
passerelles ne partagent que le port et `LorcanaCard`.

### Fixtures à capturer (`test/fixtures/lorcana/`)

Les fichiers réels sont trop gros (10 Mo) : chaque fixture est un
**extrait** du vrai fichier, de même structure, réduit aux cartes listées
plus bas. Capturées en P3, une seule fois. Aucune image de carte n'entre
dans le dépôt : les tests d'image utilisent des images fabriquées
(`test/support/images.dart`).

| Fichier | URL |
|---------|-----|
| `lorcanajson/metadata_en.json` | `https://lorcanajson.org/files/current/en/metadata.json` (entier) |
| `lorcanajson/allCards_en.json` | `https://lorcanajson.org/files/current/en/allCards.json` (extrait ; `metadata` et `sets` entiers) |
| `lorcanajson/allCards_fr.json` | `https://lorcanajson.org/files/current/fr/allCards.json` (extrait) |
| `lorcanajson/allCards_de.json` | `https://lorcanajson.org/files/current/de/allCards.json` (extrait) |
| `lorcanajson/allCards_it.json` | `https://lorcanajson.org/files/current/it/allCards.json` (extrait) |
| `dreamborn/sets.json` | `https://dreamborn.ink/cache/en/sets.json` (entier, 532 octets) |
| `dreamborn/cards_en.json` | `https://dreamborn.ink/cache/en/cards.json` (extrait) |
| `dreamborn/cards_fr.json` | `https://dreamborn.ink/cache/fr/cards.json` (extrait) |
| `dreamborn/cards_de.json` | `https://dreamborn.ink/cache/de/cards.json` (extrait) |
| `dreamborn/cards_it.json` | `https://dreamborn.ink/cache/it/cards.json` (extrait) |
| `dreamborn_sonic_boom.txt` | reconstruit depuis `https://dreamborn.ink/decks/41C8dslTkaqNHLEYAFM0` |

Cartes gardées dans chaque extrait, avec **toutes leurs impressions** :
- les 21 cartes du deck « Sonic Boom Infinity » ;
- « Elsa - Snow Queen » (normale, promo `P1` n° 3 non traduite, réimpression,
  épique) et « Elsa - Spirit of Winter » (autre carte, avec son enchantée) ;
- « Never Land - Mermaid Lagoon » (Lieu) ;
- « Dalmatian Puppy - Tail Wagger » (variantes `4a` à `4e`) ;
- « Moana » et « Vaiana - Adventurer of Land and Sea » (`P2` n° 26) ;
- « Tweedledee & Tweedledum - Strange Storytellers » (nom écrit autrement) ;
- « Anna - Ensnared Sister » (Quête, LorcanaJSON seul) et « Vine Tendril »
  (sans numéro) ;
- `P2` n° 15 (dreamborn seul).

### Découpe en lots

Une seule QA à la fin ; chaque lot se termine vert.

- **Lot 1 — desktop et mobile** : parser, port, `LorcanaSource`,
  `LorcanaJsonGateway`, conversion PNG du cache disque, étiquettes,
  `lorcanaGame`, textes, inscription desktop et mobile. AC-1 à AC-5, AC-7,
  AC-8, AC-9 (hors web).
- **Lot 2 — web** : `DreambornGateway`, conversion PNG du cache web,
  planche d'exemple, inscription web, parité. AC-6, fin de AC-7 à AC-9.
- AC-10 clôt les deux lots.

## Précédents réutilisés

| Mécanisme | Précédent | Réutilisé |
|-----------|-----------|-----------|
| Résolution, localisation et impressions dans une classe | `data/pokemon/tcgdex_source.dart` | même forme ; mémo de session par langue au lieu de par carte |
| Port à réponses rejouées par fixtures | `test/support/tcgdex_fixtures.dart` (`FixtureTcgdex`) | même forme : `FixtureLorcanaJson`, `FixtureDreamborn` sur un client HTTP simulé |
| Suffixes `[fr]`, `[perso: …]` | `DecklistParser.designOf`, `languageOf`, `stripTags` | tels quels |
| Écriture d'une impression | `DeckParser.parseLine`, `withoutPrinting`, `printingSuffix` (FT-112) | même port |
| Reprises, délai, `SourceError` | `HttpTcgdexGateway._send` | même politique, délai porté à 60 s pour l'index |
| WebP → PNG | `DiskImageCache.toPng` (FT-082), `webp_header.dart` | étendu au JPEG et à la signature |
| Repli de langue | `domain/language_binding.dart`, `bindLanguages` | tel quel |
| Fumée hors suite | `tool/smoke/ft112_pokemon_tcgdex_test.dart` | même forme |

## Scénarios BDD de cadrage

```gherkin
Feature: Lorcana — export dreamborn.ink

  Scenario: AC-1 - Une action sans version est une carte
    Given le deck « Sonic Boom Infinity » de la fixture
    When je le lis comme une decklist Lorcana
    Then aucune ligne n'est « non reconnue »
    And « 4 Sail the Azurite Sea » donne 4 × « Sail the Azurite Sea »

  Scenario: AC-2 - Un deck Lorcana collé en Magic
    Given le jeu courant est Magic
    When je colle le deck de la fixture
    Then je lis « Cette decklist est au format Lorcana. »
    And le bouton « Passer à Lorcana » est proposé

  Scenario: AC-3 - La normale la plus récente par défaut
    Given la ligne « 4 Elsa - Snow Queen »
    When elle est résolue
    Then la carte est l'impression 9 n° 53
    And pas l'épique 9 n° 210 ni la promo P1 n° 3

  Scenario: AC-4 - Les autres artworks sont ceux de la même carte
    Given Elsa - Snow Queen résolue
    When j'ouvre ses autres artworks
    Then je vois 9 n° 53, 9 n° 210 « Épique », 1 n° 41 et P1 n° 3 « Promo »
    And je ne vois pas Elsa - Spirit of Winter

  Scenario: AC-4 - Un artwork choisi s'écrit dans la decklist
    Given la ligne « 4 Elsa - Snow Queen »
    When je choisis l'impression P1 n° 3
    Then la ligne devient « 4 Elsa - Snow Queen #P1-3 »
    And elle se relit comme la promo P1 n° 3

  Scenario: AC-5 - L'index n'est téléchargé qu'une fois
    Given un index anglais déjà sur disque, de même date que la source
    When je résous un deck
    Then seul metadata.json est demandé

  Scenario: AC-7 - Repli anglais signalé
    Given la promo P1 n° 3, qui n'existe pas en français
    When je forge en français
    Then la carte est en anglais et le repli est signalé

  Scenario: AC-9 - Une passerelle par plateforme
    Given l'app web
    When je forge un deck Lorcana
    Then seuls dreamborn.ink et cdn.dreamborn.ink sont contactés
```

## Questions ouvertes pour Matéo

1. **Dos « Officiel ».** Aucune image trouvée avec une source et une licence
   affichées. **Proposition** : livrer Lorcana sans dos « Officiel »
   (vignette absente, EN-007). Si tu en veux un, tu fournis toi-même une
   image (scan ou photo de ta carte) : je ne télécharge rien.
2. **Langues.** **Proposition** : `en`, `fr`, `de`, `it` sur les trois
   plateformes. Le japonais (659 cartes) et le chinois (1 094, simplifié ou
   traditionnel non établi) n'existent que chez dreamborn : écartés.
3. **Écriture d'une impression et impression par défaut.**
   **Proposition** : ` #9-53` (promo ` #P1-3`), et par défaut la normale la
   plus récente. Autre choix possible pour le défaut : la première
   impression (`1` n° 41).
4. **Mention légale et nom des sources.** **Proposition** : « Disney Lorcana
   est une marque de Disney, éditée par Ravensburger ; proxyforge n'y est ni
   affilié ni approuvé. », précédée de « Données : LorcanaJSON. Images :
   Ravensburger. » (desktop, mobile) ou « Images et données :
   dreamborn.ink. » (web). Rappel du cadrage : aucune licence de contenu de
   fans trouvée chez Ravensburger ; le risque est plus fort sur le site
   public.
5. **Vrais exports.** La fixture est reconstruite. **Proposition** : partir
   ainsi, et corriger le parser sur deux exports que tu colles (dreamborn en
   anglais, dreamborn en français) : ils diront s'il y a des en-têtes et si
   les noms sortent traduits. D'ici là, un nom français est résolu par repli
   (AC-3).

## Journal de pivot

| Date | Décision | Impacts |
|------|----------|---------|
| 2026-12-10 | Implémenté (62d7d43 rouge, d32afa4 code, fumée ensuite). Les deux lots sont dans un seul commit de code : les tests de parité et le support de test importent les deux passerelles, un lot 1 seul n'aurait pas été vert. | AC-1 à AC-10 |
| 2026-12-10 | Écart : `printings(identity)` rend la plus **ancienne** d'abord, et non la plus récente. C'est le contrat du port (`PrintingsGateway`, comme Scryfall et TCGdex) : `PrintingCatalog.build` inverse la liste. À l'écran l'ordre est bien celui de la spec (9 n° 53, 9 n° 210, 1 n° 41, P1 n° 3) ; le test le prouve à travers le catalogue. `printingsIn` rend la plus récente d'abord, comme son port le demande. | AC-4 |
| 2026-12-10 | Écart : la clé d'une carte résolue par son nom reste celle de la ligne (`name-…`), comme pour Magic et Pokémon ; `set` et `number` portent `9` et `53`, et la decklist imprimée écrit ` #9-53`. La clé `9-53` (et le cache `lorcana_9-53`) vaut pour une ligne qui porte son impression. | AC-3, AC-8 |
| 2026-12-10 | Précision : le numéro est rangé en minuscules (`24a` pour `P2` n° 24A), comme le groupe. Le parser lit sans casse. | AC-1, AC-5, AC-6 |
| 2026-12-10 | Précision : une extension LorcanaJSON sans date de sortie (`16`) sort « aujourd'hui » (horloge injectée), comme une extension inconnue chez dreamborn. | AC-5 |
| 2026-12-10 | Ajout : si le téléchargement d'`allCards.json` échoue alors qu'un index plus ancien est sur disque, cet index sert (la spec ne couvrait que `metadata.json` injoignable). Un fichier illisible sur disque est retéléchargé. Un 4xx sur `metadata.json` avec un index sur disque : le disque sert aussi. | AC-5 |
| 2026-12-10 | Ajout : `data/lorcana/lorcana_http.dart`, la reprise réseau (60 s, 3 tentatives) et le mémo de session, communs aux deux passerelles, pour ne pas les écrire deux fois. Pas de débit imposé : un fichier par langue et par session. | AC-5, AC-6 |
| 2026-12-10 | `presentation/games/lorcana.dart` expose `lorcanaCopyFor(web:)` et `lorcanaShowcaseFor(web:)` pour tester les deux colonnes ; `lorcanaCopy` n'est plus `const` (`kIsWeb`). `game_copy.dart` et les caches n'ont pas été touchés : le socle les avait déjà étendus. | AC-9 |
| 2026-12-10 | Test du socle adapté : `game_presentation_test.dart` n'attend plus une planche d'exemple vide pour Lorcana. | AC-9 |
| 2026-12-10 | Limites connues, non corrigées. (1) « Vaiana - Adventurer of Land and Sea » se résout par son nom, mais la decklist imprimée écrit ` #P2-26`, qui se relit comme Moana (clé en double, première carte du fichier) ; en français, c'est aussi l'image de Moana. (2) AC-2 est prouvé au niveau du domaine (`detectDeckGame` et les textes K5/K6), sans test d'écran propre à Lorcana. (3) L'inscription desktop et mobile est prouvée par lecture du source des racines (elles ont besoin de `path_provider`) ; la racine web est montée en test. (4) La fumée lit un bord « silver » sur l'enchantée 1 n° 207 : le fond perdu reste noir, comme décidé. (5) Un PNG converti pèse 2,2 à 2,4 Mo (Ravensburger) ou 0,8 à 0,9 Mo (dreamborn), 150 à 370 ms par carte sur le Mac. | AC-2, AC-3, AC-8, AC-9 |
| 2026-12-10 | Matéo valide la spec, ses propositions et ses hôtes. Pas de dos « Officiel ». Les retouches de fichiers partagés (textes de source, conversion PNG du cache, format de carte dans la planche) sont faites par le socle EN-007 lot 2, pas par cette FT. | APPROVED |
| 2026-12-10 | Spec rédigée sur le cadrage et les décisions de Matéo (deux passerelles, pas de `wsrv.nl`). En attente d'approbation. | Cette spec |
| 2026-12-10 | Défaut : le port rend des cartes **normalisées** (`LorcanaCard`), et non du JSON brut comme `TcgdexGateway`. Les deux sources n'ont pas le même format ; la logique commune reste dans `LorcanaSource`. | AC-3 à AC-6 |
| 2026-12-10 | Défaut : identité = nom complet anglais en lettres et chiffres. Elle réunit les graphies d'une même carte et les écarts entre sources, et accepte `Elsa, Snow Queen`. Vérifié : aucune collision entre deux cartes différentes, dans les quatre langues. | AC-3, AC-4 |
| 2026-12-10 | Défaut : clé d'impression = groupe de promo, sinon extension, plus numéro et variante. C'est la seule clé commune aux deux sources (3 451 cartes sur 3 453). `P2` n° 26 en double : première carte du fichier. | AC-3, AC-6 |
| 2026-12-10 | Défaut : fond perdu noir, sans lecture de l'image. La bordure normale est noire ; la palette de `BorderColor` n'a pas de teinte pour une enchantée, et Magic met déjà du noir sous une carte sans bordure. Écart avec la piste du cadrage (`ImageEdgeSampler`). | AC-8 |
| 2026-12-10 | Défaut : les Lieux ne sont pas redressés à l'Aperçu. Les redresser serait un changement d'écran, donc une maquette. | AC-8, hors scope |
| 2026-12-10 | Défaut : un nom introuvable en anglais est cherché en `fr`, `de`, `it`. Le résolveur ne connaît pas la langue du réglage ; charger ces index seulement en cas d'échec évite 5 Mo de téléchargement à tout le monde. Une faute de frappe coûte donc, une fois, le chargement des trois index. | AC-3 |
| 2026-12-10 | Défaut : conversion PNG à l'entrée du cache, à la signature. Le cache nomme ses fichiers `.png` et l'upscale les lit sous ce nom ; dreamborn sert du WebP sans extension, Ravensburger du JPEG. Coût : un PNG de 1468 × 2048 pèse plusieurs Mo par carte ; la fumée le mesure. | AC-8 |
| 2026-12-10 | Défaut : `GameCopy.imageSource`, pour ne pas écrire « seul LorcanaJSON est contacté » alors que Ravensburger l'est aussi. Seul ajout au fichier partagé `game_copy.dart`. | AC-9 |
| 2026-12-10 | Défaut : dates d'extension en dur pour le web (dreamborn n'en donne pas), extension inconnue datée du jour. L'année s'affiche sur la tuile d'une impression. | AC-6 |
| 2026-12-10 | Défaut : index LorcanaJSON gardé tel quel sur disque, revalidé par `metadata.json` une fois par session. Pas d'index allégé. | AC-5 |
| 2026-12-10 | Défaut : les marqueurs `*E*`, `*PROMO*` d'un outil tiers ne sont pas lus (le cadrage proposait de les tolérer). Ils ne désignent pas une impression précise. | Hors scope |
| 2026-12-10 | Défaut : coin de 3 mm gardé (EN-007). Les images ont des coins carrés : à vérifier sur une vraie carte lors de l'essai. | AC-8 |

## Validation finale

- [x] `flutter analyze` : ni erreur ni avertissement (173 infos, toutes
  antérieures : `deprecated_member_use`, `avoid_print` sous `tool/`).
- [x] `flutter test` : 2170 verts ; seul `process_upscale_runner_test`
  « AC-7 - Kill » échoue (instable, connu).
- [x] `flutter build web` : `✓ Built build/web`.
- [x] Fumée sur les vraies sources
  (`flutter test tool/smoke/ft116_lorcana_test.dart`, compte rendu dans
  `refs/multi-jeux/qa/ft116-fumee.txt`) : OK sur les deux passerelles.
  21 lignes sur 21, 60 cartes ; 0 repli en français ; index LorcanaJSON
  1 683 Ko transférés, 627 ms au premier chargement, 203 ms depuis le
  disque ; dreamborn 350 Ko, CORS `*` sur les données et les images ;
  images 1468 × 2048 (JPEG) et 734 × 1024 (WebP) ; une seule clé en double
  (`P2` n° 26).
- [ ] Essai de Matéo : un deck forgé sur macOS, sur téléphone et sur le
  web ; une enchantée choisie ; un Lieu sur la planche ; une carte en
  français ; coin de 3 mm comparé à une vraie carte.

### Verdicts QA

| Date | Verdict | Notes |
|------|---------|-------|
| 2026-12-10 | En attente de l'essai de Matéo | Preuves automatiques ci-dessus. L'app n'a pas été lancée : rien n'a été vu à l'écran (sélecteur, Aperçu, étiquettes de cadre, planche d'exemple, Lieu couché, coin de 3 mm), sur aucune des trois plateformes. Le vrai export de dreamborn.ink reste à coller (question 5). |
| 2026-12-10 | **GO** | Verdict de Matéo après son essai sur macOS (app lancée depuis `ft/nouveaux-jeux`, 881f579, decklists réelles des fixtures). Non essayés à ce jour : le web, le mobile, une impression sur papier. |

## Hors scope

- Le dos « Officiel » Lorcana (question 1).
- Le japonais et le chinois (question 2).
- Redresser les Lieux à l'Aperçu.
- Les marqueurs d'impression d'outils tiers (`*E*`, `*PROMO*`, `*P2-15*`),
  les exports d'inkdecks, de Lorcanito et de Pixelborn.
- Les cartes de Quête sur le web (absentes de dreamborn).
- Un repli d'images pour le web si dreamborn ferme (`images.lorcania.com`,
  Lorcast) : risque connu du cadrage, à traiter s'il se produit.
- L'impression thermique (masquée, comme pour Pokémon).
- Une bulle « Nouveau : Lorcana » (EN-007 : à décider avec Matéo).
- Tout autre jeu.
