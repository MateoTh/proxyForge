---
id: FT-118
title: "Yu-Gi-Oh! — .ydk, ydke:// et listes texte, YGOPRODeck sur desktop et mobile (images gardées, jamais redemandées), Yugipedia sur le web, carte 59 × 86 mm"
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

# FT-118 : Yu-Gi-Oh!

## Contexte

EN-007 a déclaré Yu-Gi-Oh! sans l'inscrire : `GameId.yugioh`,
`CardFormat.yugioh` (59 × 86 mm), ses teintes, son fichier de présentation
`lib/features/forge/presentation/games/yugioh.dart` (textes provisoires,
planche d'exemple vide), `DeckParser.signatureCount`, le dos officiel
optionnel. Cette FT fait marcher le jeu. Elle ne refait rien du socle.

Pré-cadrage : `refs/multi-jeux/CADRAGE-YUGIOH.md` (sources testées le
2026-12-10). Il n'est pas recopié ici.

### Décisions de Matéo (à ne pas rouvrir)

1. **Desktop et mobile : YGOPRODeck.** Leur règle : ne télécharger chaque
   image qu'une fois et la garder. L'app doit le garantir.
2. **Web : Yugipedia** (API MediaWiki et images). Donc deux passerelles
   derrière un même port, choisies par la racine de composition.
3. Pas de proxy d'images `wsrv.nl`. Pas de ré-hébergement des images.
4. Même fonctionnement que Magic et Pokémon. Pas de mode « images libres ».
5. Tout nouvel hôte est listé ici ; Matéo les valide en approuvant la spec.
6. Aucune image de dos téléchargée sans son accord.

### Découpage

- **Lot 1 — desktop et mobile** (AC-1 à AC-9) : parseur, fichiers `.ydk`,
  YGOPRODeck, images gardées, planche 59 × 86, présentation. Yu-Gi-Oh! est
  inscrit aux racines desktop et mobile, **pas** à la racine web.
- **Lot 2 — web** (AC-10) : passerelle Yugipedia, inscription à la racine web.

Chaque lot a sa QA. Le lot 2 ne commence qu'après le GO du lot 1.

### Services réseau (à valider par Matéo)

| Hôte | Plateformes | Appels | Règle de la source |
|------|-------------|--------|--------------------|
| `db.ygoprodeck.com` | desktop, mobile | `GET /api/v7/cardinfo.php` (`id=`, `name=`, `language=fr`) | 20 requêtes par seconde, blocage d'une heure au-delà ; garder les données |
| `images.ygoprodeck.com` | desktop, mobile | `GET /images/cards/<passcode>.jpg` (813 × 1185), `GET /images/cards_small/<passcode>.jpg` (268 × 391) | une image demandée une seule fois, puis gardée ; pas de hotlink |
| `yugipedia.com` | web (lot 2) | `GET /api.php` (`action=query`, `origin=*`) | une requête par seconde, en-tête d'identification, cache conseillé |
| `img.yugipedia.com` | web (lot 2) | `GET` de l'image d'origine d'un fichier | même cadence, par prudence |

Aucun autre hôte. Pas de clé, pas de compte. Le web n'appelle jamais
YGOPRODeck ; desktop et mobile n'appellent jamais Yugipedia.

### Relevés complémentaires du 2026-12-10

Faits en plus du cadrage, par quelques `curl` (rien n'est gardé dans le dépôt).

**YGOPRODeck**

- `cardinfo.php?name=A|B|C&language=fr` accepte plusieurs noms français et
  rend `name` (français) et `name_en`. Un nom inconnu est omis.
- L'identifiant d'un artwork alternatif n'est pas toujours « passcode + 1 » :
  Dark Magician a `46986414` à `46986421` **et** `36996508`.
- L'identifiant principal de YGOPRODeck n'est pas toujours le passcode le plus
  courant : Ghost Ogre & Snow Rabbit rend `59438931` puis `59438930`, et le
  deck du YCS cite `59438930`. Les `.ydk` réels citent donc souvent un
  « autre artwork ».
- `?id=<artwork alternatif>` rend la carte avec **ce seul** artwork : ni le
  passcode principal ni les autres artworks. Le regroupement se fait par nom.
- `cards_small` : `cache-control: public, max-age=2678400`.

**Yugipedia**

- **Pas de vignettes hors du site** : `pithumbsize`, `iiurlwidth` et
  `iiurlheight` rendent l'erreur `thumbsize-blocked`. Seule l'image
  d'origine est servie (`piprop=original`, `iiprop=url`).
- Les images d'origine sont des PNG lourds : 0,6 à 1,3 Mo (Ash Blossom
  469 × 694 : 609 Ko ; 687 × 1000 : 1,3 Mo). `img.yugipedia.com` n'envoie
  aucun `cache-control`.
- `titles=46986414|Magicien Sombre&redirects=1` → Dark Magician. Mais
  `titles=46986415` (artwork alternatif de YGOPRODeck) → `missing` : ces
  identifiants n'existent pas chez Yugipedia.
- L'image principale n'est pas toujours la plus grande : Ash Blossom a trois
  fichiers (469, 472 et 687 px de large), le principal fait 469 px.
- Les artworks d'une carte sont dans le wikitexte de sa page, champ `image`
  du gabarit `CardTable2` : une ligne `n; fichier.png; …` par artwork.
  Leurs URL et tailles viennent de `prop=imageinfo` (50 fichiers par appel).
- La règle « une requête par seconde » est écrite pour l'API. Rien n'est dit
  des images.

## Objectif

`yugiohGame()` fournit les mêmes services que `magicGame()` et
`pokemonGame()` :
- lire un fichier `.ydk`, un lien `ydke://`, la liste texte de YGOPRODeck et
  une liste « quantité + nom » ;
- résoudre les cartes en une requête par lot et télécharger leurs images,
  **une seule fois chacune** ;
- proposer les autres artworks de la même carte ;
- forger un PDF au format 59 × 86 mm, upscale compris sur desktop.

## Maquette de référence

Aucun écran nouveau. Les textes qui changent avec le jeu suivent
`refs/multi-jeux/maquette/proxyforge-choix-du-jeu.md` § 6. Seule copy
ajoutée : l'extension du texte « ou déposez un … » de l'en-tête Decklist
(AC-2), qui existe déjà à l'écran.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| Texte | forme | fichier `.ydk` (`#main`, `#extra`, `!side`, un passcode par ligne) | converti en lignes « quantité passcode » (AC-1) | parser AC-1 |
| Texte | forme | lien `ydke://<main>!<extra>!<side>!` | décodé (base64, entiers 32 bits petit-boutiste), puis converti comme un `.ydk` | parser AC-1 |
| Ligne | format | `N passcode` (4 à 9 chiffres) | carte désignée par son passcode | parser AC-1 |
| Ligne | format | `N Nom` | carte résolue par nom anglais exact, puis par nom français | parser AC-1, source AC-4 |
| Ligne | format | `N Nom passcode` | carte désignée par le passcode ; le nom sert de repli | parser AC-1, source AC-4 |
| Ligne | format | `N Nom art:n` | artwork n° n de Yugipedia (web, lot 2) ; ignoré sur desktop et mobile | parser AC-1, AC-10 |
| Ligne | format | passcode seul, hors `.ydk` (aucun en-tête `#main`, `#extra`, `!side`) | **non reconnue** : la quantité manque | parser AC-1 |
| Ligne | en-tête | `#main`, `#extra`, `!side` ; `== … CARDS (n cards) ==`, `== EXTRA DECK (n cards) ==` ; `Main`, `Monsters`, `Spells`, `Traps`, `Extra`, `Side`, suivis ou non de ` Deck`, `:` ou `(n)` | ignorée, jamais « non reconnue » | parser AC-1 |
| Ligne | commentaire | `#created by …`, tout `#` qui n'est pas un en-tête, `//…` | ignorée | parser AC-1 |
| Ligne | code d'extension final | `LOB-EN001`, `LOB-001`, `LDK2-FRK01` | toléré et **ignoré** : la carte est lue par son nom (l'image ne dépend pas de l'extension) | parser AC-1 |
| Ligne | format Magic | `N Nom (SET) NUM` | non reconnue | parser AC-1 |
| Ligne | suffixes | `[perso: nom]` | accepté comme sur Magic (FT-077) | parser AC-1 |
| Ligne | suffixe | `[fr]`, `[de]`… | retiré et sans effet : images en anglais seulement | parser AC-1 |
| Section | Main, Extra, Side | — | **toutes imprimées**. Pas de section dans le domaine : les trois vont dans `DeckSection.main` | parser AC-1 |
| Passcode | zéros en tête | `02729965` | égal à `2729965` (même clé) | parser AC-1 |
| Passcode | longueur | 5 à 9 chiffres dans la base | aucune validation « huit chiffres » | parser AC-1 |
| Carte | inconnue de la source | — | `NotFoundCard` (liste « Introuvables ») | source AC-4 |
| Carte | jeton (`type: Token`) | `4 Sheep Token` | résolue par nom comme une carte ; aucune détection, `tokens` nul | AC-4, AC-7 |
| Carte | Skill Card, Speed Duel | — | résolue si la source la connaît ; rien de promis | — |
| Carte | Rush Duel | — | absent de l'API v7 : introuvable | hors scope |
| Carte | Pendule, Lien | — | même format, même traitement | — |
| Langue | `CardLanguage` | `en` | seule proposée ; `localizer` nul | AC-7 |
| Image web | largeur d'origine < 600 px | — | carte signalée basse définition (`lowRes`) | AC-10 |

## Critères d'acceptation

### Lot 1 — desktop et mobile

- [x] **AC-1 — Lecture des quatre formes.** `YugiohDeckParser` lit :
  - le fichier `.ydk` et le lien `ydke://` ;
  - la liste « Export to List » de YGOPRODeck (blocs `== MONSTER CARDS (n
    cards) ==`) ;
  - la liste « quantité + nom », avec `x` facultatif (`3x Ash Blossom…`).

  Règles :
  - **Conversion.** Un texte qui porte un en-tête `#main`, `#extra` ou
    `!side`, ou qui commence par `ydke://`, est **converti** en lignes
    « quantité passcode » : exemplaires regroupés par section, ordre de
    première apparition, sections titrées `Main Deck`, `Extra Deck`,
    `Side Deck` (section vide omise), fins de ligne `\n`. La conversion est
    pure, sans réseau, et idempotente. Tout autre texte est rendu tel quel.
  - La conversion passe par un port facultatif `DeckNormalizer` que seul ce
    parseur implémente. Le Cubit l'applique chaque fois que le jeu lit le
    texte : saisie ou collage, fichier choisi, fichier déposé, changement de
    jeu. Le champ Decklist montre le texte converti.
  - Une ligne `3 14558127` donne `setCode: ygo`, `number: 14558127`, et le
    passcode en guise de nom tant que la carte n'est pas résolue.
  - Les noms gardent `&`, `:`, `,`, `!`, `-`, les guillemets et les chiffres
    (`Number 90: Galaxy-Eyes Photon Lord`, `Ars Magna "Citrinitas"`).
  - Un passcode final de 4 à 9 chiffres après un nom désigne l'artwork.
  - Un `ydke://` illisible (base64 invalide, longueur non multiple de 4
    octets) : la ligne est « non reconnue », jamais d'exception.

  Fixtures : `test/fixtures/yugioh/ycs_santiago_748906.ydk` (41 + 15 + 15,
  fins de ligne `\r\n`), `….ydke.txt` et `….txt` (liste YGOPRODeck), les trois
  textes du cadrage § 5. Le `.ydk` et le `ydke://` donnent les mêmes
  passcodes et les mêmes quantités ; la liste texte donne les mêmes cartes
  une fois résolue (même identité, AC-5). Elles sont **reconstituées** ; un
  vrai export d'EDOPro ou de Duelingbook collé par Matéo les confirmera.
- [x] **AC-2 — Fichiers `.ydk`.**
  - Les sélecteurs de fichier (desktop, mobile, web) acceptent `txt` **et**
    `ydk`, quel que soit le jeu.
  - Un `.ydk` déposé sur l'accueil est lu comme un `.txt` (UTF-8, BOM
    retiré), puis converti (AC-1).
  - Le nom de base perd `.ydk` comme `.txt` : `elfnote.ydk` → `elfnote.pdf`.
  - Le texte de l'en-tête Decklist suit le jeu : « ou déposez un `.ydk` »
    en Yu-Gi-Oh!, « ou déposez un `.txt` » pour les autres jeux. `GameCopy`
    gagne `dropExtension`, `.txt` par défaut.
  - Un `.ydk` choisi alors qu'un autre jeu est sélectionné : la détection
    propose Yu-Gi-Oh! (AC-3, textes K5 et K6 inchangés).
- [x] **AC-3 — Signature.** `signatureCount` compte les lignes qu'aucun
  autre jeu n'écrirait :
  - la ligne `ydke://…` ;
  - les en-têtes `#main`, `#extra`, `!side` ;
  - les en-têtes `== … (n cards) ==` ;
  - une ligne faite d'un seul nombre de 4 à 9 chiffres ;
  - `N passcode`, `N Nom passcode`, `N Nom art:n` ;
  - `N Nom` suivi d'un code d'extension d'un bloc (`LOB-EN001`).

  `3 Ash Blossom & Joyous Spring` ne signe rien. Preuves : le `.ydk` et le
  `ydke://` collés en Magic → K5 vers Yu-Gi-Oh! ; la liste « quantité + nom »
  nue → aucune suggestion ; la fixture Limitless (Pokémon) et la decklist
  Magic de test → 0 signature Yu-Gi-Oh!.
- [x] **AC-4 — Résolution YGOPRODeck.**
  - Port `YugiohGateway`, réponses normalisées :
    `cardsByPasscode(List<String>)` et
    `cardsByName(List<String>, {bool french})`. Une carte porte son passcode,
    son nom anglais, son type et ses artworks (passcode, image, vignette,
    largeur si connue). Une carte inconnue est omise.
  - `HttpYgoprodeckGateway` : `cardinfo.php?id=a,b,c` (100 passcodes par
    appel), `?name=A|B|C` (20 noms par appel), puis `?name=…&language=fr`.
  - Ordre : tous les passcodes ; puis les noms en anglais (casse ignorée) ;
    puis, pour les noms restants, en français. Un passcode inconnu
    accompagné d'un nom repasse par le nom. Un nom inconnu suivi d'un nombre
    est réessayé nombre compris. Le reste → `NotFoundCard`.
  - Un deck de 71 cartes en `.ydk` : **une** requête (preuve : compteur de
    la passerelle simulée).
  - La carte résolue porte le nom **anglais**, même trouvée par son nom
    français.
  - HTTP 400 « No card matching » : liste vide, pas une erreur. Réseau, 5xx
    ou délai → `SourceNetworkError` (« YGOPRODeck injoignable »), 3
    tentatives. Autre 4xx → `SourceRejected`, **sans** nouvelle tentative.
  - Débit : une requête toutes les 120 ms au plus. Les cartes lues sont
    gardées pour la session (par passcode et par nom).
- [x] **AC-5 — Autres artworks.**
  - Une carte se **désigne** par le passcode de son artwork. Son
    **identité** (ce qui regroupe ses artworks) est son nom anglais,
    normalisé.
  - `printings(identity)` : `?name=<nom>` (mémo de session), une impression
    par entrée de `card_images`, dans l'ordre de l'API, la première par
    défaut. `set` vaut `ygo`, `number` le passcode de l'artwork, la vignette
    `image_url_small`, l'image `image_url`.
  - Écriture : `printingSuffix` rend ` <passcode>`. Choisir l'artwork
    `46986415` réécrit `3 Dark Magician` en `3 Dark Magician 46986415`, et
    `3 46986414` en `3 46986415`. La ligne relue donne le même artwork.
  - La decklist imprimée (`<base>.decklist.txt`) écrit `N Nom passcode`,
    sans sections.
  - `printLanguages` et `printingsIn` rendent `[]` : pas de bande de langues.
  - Une carte à un seul artwork n'en propose pas d'autre.

  Preuve : sur la fixture « Dark Magician », 9 artworks, dont `36996508`.
  `?id=46986415` seul → la carte porte cet artwork et propose les 8 autres.
- [x] **AC-6 — Une image n'est demandée qu'une fois.** Sur desktop et
  mobile, **tout** octet de `images.ygoprodeck.com` passe par un magasin
  disque, `KeptImageStore` :
  - une URL présente dans le magasin n'est **jamais** redemandée : ni dans
    la session, ni après un redémarrage, ni par un autre écran ;
  - deux demandes simultanées de la même URL font **une** requête ;
  - au plus une image toutes les 250 ms (4 par seconde). Avec l'API à 120 ms,
    l'app reste sous 13 requêtes par seconde, pour une limite de 20 ;
  - écriture par `.part` puis renommage ; un fichier vide compte pour absent ;
  - un 4xx n'est pas retenté dans la session ; aucune URL n'est modifiée
    (pas de paramètre anti-cache).

  Qui passe par le magasin :
  - **le cache d'images de la forge** : il lit le JPEG du magasin et écrit
    son PNG (clés préfixées `ygoprodeck_`). Le pipeline attend du PNG, comme
    pour le WebP de Gatherer (FT-082) ;
  - **les vignettes de l'Aperçu et du panneau des artworks** : elles
    affichent le fichier `cards_small` du magasin, pas l'URL. Le fournisseur
    de vignettes des racines desktop et mobile route cet hôte vers le
    magasin ; `NetworkImage` ne le voit jamais ;
  - **la vue grande carte** (FT-084) : l'image `cards/<passcode>.jpg` du
    magasin, la même que celle de la forge ;
  - **la planche d'exemple de l'accueil** (AC-7).

  « Vider le cache » vide aussi le magasin : c'est un geste de
  l'utilisateur, et les images seront alors redemandées une fois.

  Preuves, avec un client HTTP simulé qui compte : Aperçu ouvert deux fois,
  puis forge, puis nouvelle instance sur le même dossier → une requête par
  URL ; horloge injectée → 250 ms entre deux images ; garde-fou : aucune
  occurrence de `images.ygoprodeck.com` dans `lib/` hors `data/yugioh/` et
  `presentation/games/yugioh.dart`.
- [x] **AC-7 — Jeu et présentation.** `yugiohGame()` déclare :
  - `GameId.yugioh`, source « YGOPRODeck » sur `db.ygoprodeck.com` ;
  - `CardFormat.yugioh`, 59 × 86 mm, coin de 1 mm (les rendus ont des coins
    carrés : la valeur se mesure sur une vraie carte, à l'essai
    d'impression) ;
  - aucun jeton, aucune zone d'illustration (upscale de la carte entière),
    aucun localisateur, l'anglais seul, pas de `scans` ;
  - `cacheNamespace: 'ygoprodeck'` ;
  - le fond perdu : constant, `#5C617C`, le gris-bleu du cadre des rendus
    YGOPRODeck. `BorderColor` gagne `slate(0x5C617C)`, posée par le mapper.
    `BorderColor.nearest` ne la propose pas par défaut : Pokémon ne change
    pas. Pas d'`edgeSampler` sur desktop et mobile.

  Les racines desktop et mobile l'inscrivent au `GameCatalog`. La racine web
  ne l'inscrit pas (lot 2).

  `presentation/games/yugioh.dart` (seul fichier de présentation modifié,
  hors AC-2 et AC-8) :
  - source : « YGOPRODeck » ;
  - aide du champ : `3 Ash Blossom & Joyous Spring`, `1 Accesscode Talker`,
    puis « Une carte par ligne : quantité et nom. Un fichier .ydk ou un lien
    ydke:// se colle tel quel. » ; forme courte : « Une carte par ligne, ou
    un .ydk. » ;
  - ligne type : `3 Ash Blossom & Joyous Spring` ;
  - deck d'exemple, extrait du deck réel du YCS Santiago (deck 748906) :

    ```
    == MONSTER CARDS (16 cards) ==
    3 Elfnote Lucina
    3 Ash Blossom & Joyous Spring
    3 Ghost Ogre & Snow Rabbit
    3 Effect Veiler
    3 Mulcharmy Fuwalos
    1 Droll & Lock Bird
    == EXTRA DECK (2 cards) ==
    1 Accesscode Talker
    1 S:P Little Knight
    ```
  - planche d'exemple : ces huit cartes, vignettes
    `https://images.ygoprodeck.com/images/cards_small/<passcode>.jpg` pour
    `13597785`, `14558127`, `59438931`, `97268402`, `42141493`, `94145022`,
    `86066372`, `29301450`, servies par le magasin (AC-6) ;
  - mention légale : voir la question 4.

  Dos « Officiel » : **aucun** tant que Matéo n'a pas approuvé une image
  (question 1). `BackPreset.assetFor(yugioh)` reste `null` (EN-007).

  L'impression thermique de jetons reste masquée, comme pour Pokémon.
- [x] **AC-8 — Planche 59 × 86 partout.** La planche du PDF suit déjà
  `CardFormat` (`PrintPlanner(format: game.format)` dans l'orchestrateur et
  le Cubit, repères arrondis sur `cornerRadiusMm`, cadrage des designs,
  vignettes par `CardFormatScope`). Restent en 63 × 88, à corriger :
  - `PrintPlanner.grid(…)` appelé **sans** `format` : `gridSlug`,
    `gridIndication` et `duplexFlipPhrase` (`presentation/formats.dart`),
    `webSheetSlug` (`web/web_formats.dart`), `WebSheet._perPage` et
    `WebSheet.build` (`web/web_sheet.dart`), `web/web_home_view.dart`. La
    planche de l'accueil et les lignes de grille dessinent donc des cartes
    Magic ;
  - `cropCutLegend` (« 63 × 88 mm ») et `cropStatus` (« 63:88 », deux fois),
    dans `formats.dart` ;
  - la marge de sécurité du cadrage, `card.width * 3 / 63`
    (`widgets/design_dialogs.dart`).

  Preuves : en Yu-Gi-Oh!, la cellule de la planche d'accueil a le rapport
  59/86 ; la légende du cadrage dit « 59 × 86 mm » et « 59:86 » ; A4 portrait
  et A3 paysage donnent 9 et 18 cartes par feuille ; Magic et Pokémon ne
  changent pas (tests existants verts).

  Signalés, hors de cette FT :
  - « 745 × 1040 » dans `warnings_panel.dart`, `done_view.dart` et
    `webOnWebNote` : c'est la taille d'une image Magic (Yu-Gi-Oh! :
    813 × 1185) ;
  - les dos `Classique uni` et `Proxy` sont au rapport 63:88 ;
  - l'année de la tuile d'impression (`printing_tile.dart`) : un artwork n'a
    pas de date. Elle n'est pas affichée en Yu-Gi-Oh! ; le moyen est laissé
    à P5, sans nouvel élément d'écran.
- [x] **AC-9 — Bout en bout, fumée, essai d'impression.**
  - Un test d'orchestrateur forge la fixture `.ydk` avec une passerelle
    simulée et produit un PDF dont les cartes font 59 × 86 mm, fond perdu
    `#5C617C`.
  - Fumée hors suite, `tool/smoke/ft118_yugioh_ygoprodeck_test.dart`, compte
    rendu dans `refs/multi-jeux/qa/ft118-fumee.txt` : le deck entier résolu
    en une requête ; les artworks de Dark Magician ; deux noms français ;
    trois images téléchargées dans un dossier temporaire, mesurées
    (813 × 1185), redemandées (zéro requête) ; le nombre total de requêtes.
  - **Essai d'impression par Matéo** : les rendus YGOPRODeck portent, au
    pied de la carte, « Replica - Not For Use in Sanctioned Tournaments. » à
    la place du code d'extension. À juger sur papier, avec la netteté du
    JPEG, la teinte du fond perdu, la taille 59 × 86 sous pochette et le
    rayon du coin.

### Lot 2 — web

- [x] **AC-10 — Yugipedia sur le web.** `HttpYugipediaGateway` implémente
  `YugiohGateway`, et la racine web inscrit Yu-Gi-Oh!.
  - **Résolution** : `api.php?action=query&format=json&formatversion=2&origin=*&redirects=1&prop=pageimages&piprop=original|name&titles=T1|…|T50`.
    Un titre est un passcode (sur huit chiffres) ou un nom : les redirections
    de Yugipedia couvrent les passcodes réels et les noms français. Page
    `missing`, sans image, ou dont l'image ne suit pas le nommage des scans
    (`<Nom>-<EXT>-<LANGUE>-…`) : introuvable.
  - **Identité** : le titre de la page (le nom anglais).
  - **Image** : l'image d'origine, pour l'impression **et** pour la vignette
    (Yugipedia ne sert pas de vignettes). Elle est téléchargée une fois par
    visite dans le cache du web ; les vignettes l'affichent depuis ce cache,
    jamais par son URL.
  - **Basse définition** : largeur d'origine sous 600 px (258 ppp) →
    `lowRes`, signalée par le badge existant.
  - **Autres artworks**, à la demande, deux requêtes par carte : le
    wikitexte de la page (`prop=revisions&rvprop=content&rvslots=main`),
    champ `image`, puis `prop=imageinfo&iiprop=url|size|mime` sur les
    fichiers listés. `set` vaut `art`, `number` le numéro d'artwork ;
    `printingSuffix` rend ` art:<n>`.
  - **Cadence** : un seul cadenceur pour l'API et les images, une requête
    toutes les 1 100 ms. Un deck de 40 cartes distinctes : une requête d'API,
    puis environ 45 s d'images.
  - **Identification** : en-tête `Api-User-Agent` (nom de l'app et URL du
    site publié). Pas d'en-tête `User-Agent` sur le web.
  - **Fond perdu** : lu sur l'image (`edgeSampler`), vote entre noir et
    `slate`.
  - **Présentation** : sur le web, la source affichée est « Yugipedia »
    (`yugipedia.com`), `cacheNamespace: 'yugipedia'`, et la planche
    d'exemple est vide (places neutres d'EN-007).
  - **Écarts assumés avec desktop** : un passcode d'artwork propre à
    YGOPRODeck (`46986415`) est inconnu ; avec un nom, la carte est lue par
    son nom, artwork principal ; seul, il va aux « Introuvables ». `art:n`
    est ignoré sur desktop et mobile. L'image principale peut être un scan
    non anglais (jetons, cartes jamais sorties en anglais).
  - Fumée : `tool/smoke/ft118_yugioh_yugipedia_test.dart`, sur le deck
    d'exemple et le `.ydk` (introuvables listés, tailles relevées, durée).

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| 1, 3 | data | `lib/features/forge/data/yugioh/yugioh_deck_parser.dart` | créer (`DeckParser`, `DeckNormalizer`, décodage `ydke://`) |
| 1 | domaine | `domain/game/deck_normalizer.dart` | créer (port facultatif) |
| 1, 2 | présentation | `presentation/cubit/forge_cubit.dart`, `cubit/forge_state.dart` (`baseName`) | étendre |
| 2 | data | `data/file_picker_pickers.dart`, `data/web/web_pickers.dart`, `domain/ports/pickers.dart` (commentaire) | `txt` et `ydk` |
| 2 | présentation | `presentation/game_copy.dart` (`dropExtension`), `web/web_formats.dart`, `web/web_home_view.dart` | étendre |
| 4 | data | `data/yugioh/yugioh_gateway.dart` (port), `http_ygoprodeck_gateway.dart`, `yugioh_card_mapper.dart` | créer |
| 4, 5 | data | `data/yugioh/yugioh_source.dart` (`CardResolver`, `PrintingsGateway`) | créer |
| 6 | data | `data/yugioh/kept_image_store.dart`, `data/disk_image_cache.dart` (hôte gardé, JPEG → PNG) | créer, étendre |
| 6 | app | `lib/app/composition_root.dart`, `mobile_composition_root.dart`, fournisseur de vignettes des pages desktop et mobile | brancher le magasin |
| 7 | data | `data/yugioh/yugioh_game.dart` | créer |
| 7 | domaine | `domain/models/border_color.dart` (`slate`, palette de `nearest`) | étendre |
| 7 | présentation | `presentation/games/yugioh.dart` | remplir |
| 8 | présentation | `presentation/formats.dart`, `web/web_formats.dart`, `web/web_sheet.dart`, `web/web_home_view.dart`, `widgets/design_dialogs.dart` | passer le format du jeu |
| 10 | data | `data/yugioh/http_yugipedia_gateway.dart`, `yugipedia_wikitext.dart` | créer |
| 10 | app | `lib/app/web_composition_root.dart`, `web_thumbnail.dart` | inscrire, vignettes depuis le cache |
| 1–10 | tests | `test/features/forge/data/yugioh/*`, `test/support/yugioh_fixtures.dart`, `test/fixtures/yugioh/*`, `tool/smoke/ft118_*` | créer |

Fichiers partagés avec les autres FT de jeu (FT-116, FT-117, FT-119) :
`game_copy.dart`, `border_color.dart`, `forge_cubit.dart`, les racines. Les
ajouts y sont petits et à valeur par défaut.

### Fixtures à capturer (P3)

Réponses JSON seulement. **Aucune image de carte dans le dépôt** : les tests
d'images utilisent des images synthétiques de 813 × 1185.

Sous `test/fixtures/yugioh/ygoprodeck/` (base
`https://db.ygoprodeck.com/api/v7/cardinfo.php`) :

| Fichier | URL |
|---------|-----|
| `ids_ycs.json` | `?id=` suivi des 41 passcodes distincts du `.ydk` (cadrage § 5 a), séparés par des virgules |
| `id_46986415.json` | `?id=46986415` |
| `name_dark-magician.json` | `?name=Dark%20Magician` |
| `names_exemple.json` | `?name=Elfnote%20Lucina%7CAsh%20Blossom%20%26%20Joyous%20Spring%7CGhost%20Ogre%20%26%20Snow%20Rabbit%7CEffect%20Veiler%7CMulcharmy%20Fuwalos%7CDroll%20%26%20Lock%20Bird%7CAccesscode%20Talker%7CS%3AP%20Little%20Knight%7CNope` |
| `names_fr.json` | `?name=Floraison%20de%20Cendres%20et%20Joyeux%20Printemps%7CMagicien%20Sombre%7CNope&language=fr` |
| `name_sheep-token.json` | `?name=Sheep%20Token` |
| `none_400.json` | `?name=Nope` (HTTP 400) |

Sous `test/fixtures/yugioh/yugipedia/` (lot 2, base
`https://yugipedia.com/api.php?action=query&format=json&formatversion=2&origin=*`) :

| Fichier | URL |
|---------|-----|
| `pages_ycs.json` | `&redirects=1&prop=pageimages&piprop=original%7Cname&titles=` suivi des 41 passcodes sur huit chiffres, séparés par `%7C` |
| `pages_mixte.json` | `&redirects=1&prop=pageimages&piprop=original%7Cname&titles=46986414%7CMagicien%20Sombre%7C46986415%7CSheep%20Token%7C99999999` |
| `wikitext_dark-magician.json` | `&prop=revisions&rvprop=content&rvslots=main&titles=Dark%20Magician` |
| `wikitext_ash-blossom.json` | `&prop=revisions&rvprop=content&rvslots=main&titles=Ash%20Blossom%20%26%20Joyous%20Spring` |
| `imageinfo_ash-blossom.json` | `&prop=imageinfo&iiprop=url%7Csize%7Cmime&titles=File:AshBlossomJoyousSpring-LAVD-EN-C-1E.png%7CFile:AshBlossomJoyousSpring-RA04-EN-SR-1E.png%7CFile:AshBlossomJoyousSpring-RA05-EN-UR-1E.png` |
| `erreur_thumbsize.json` | la requête de `pages_mixte` avec `&pithumbsize=300` |

Decklists, sous `test/fixtures/yugioh/` : `ycs_santiago_748906.ydk`,
`ycs_santiago_748906.ydke.txt`, `ycs_santiago_748906.txt`.

Les captures Yugipedia se font à une requête par seconde.

## Précédents réutilisés

| Mécanisme | Précédent | Réutilisé |
|-----------|-----------|-----------|
| Source unique (résolveur et impressions), port de passerelle, fixtures rejouées | `data/pokemon/tcgdex_source.dart`, `tcgdex_gateway.dart`, `test/support/tcgdex_fixtures.dart` | même forme, sans localisateur |
| Débit et reprises | `data/scryfall_throttle.dart`, `HttpTcgdexGateway` | tel quel, deux intervalles (120 ms, 250 ms ; 1 100 ms sur le web) |
| Suffixes `[perso: …]` | `DecklistParser.designOf`, `stripTags` | tels quels |
| Écriture d'une impression | `DeckParser.withoutPrinting`, `printingSuffix` (FT-112) | étendu au passcode |
| Conversion à l'écriture du cache | WebP → PNG de Gatherer (FT-082) | étendu au JPEG |
| Détection d'un autre jeu | `signatureCount`, `detectDeckGame` (EN-007) | tel quel |
| Badge basse définition | `ResolvedCard.lowRes` (FT-079) | tel quel (web) |
| Fumée hors suite | `tool/smoke/ft112_pokemon_tcgdex_test.dart` | même forme |

## Scénarios BDD de cadrage

```gherkin
Feature: Yu-Gi-Oh! — decklists et images gardées

  Scenario: AC-1 - Un .ydk devient une liste lisible
    Given le fichier ycs_santiago_748906.ydk
    When je le dépose sur l'accueil en Yu-Gi-Oh!
    Then le champ montre « Main Deck », « Extra Deck » et « Side Deck »
    And « 3 13597785 » remplace trois lignes « 13597785 »
    And aucune ligne n'est « non reconnue »

  Scenario: AC-1 - Le lien ydke:// donne le même deck
    Given le lien ydke:// de la fixture
    When je le colle
    Then j'obtiens les mêmes cartes et les mêmes quantités que le .ydk

  Scenario: AC-3 - Un .ydk déposé en Magic
    Given Magic est sélectionné
    When je dépose le .ydk
    Then l'accueil dit que ces lignes sont au format Yu-Gi-Oh!

  Scenario: AC-4 - Un deck, une requête
    Given le .ydk de 71 cartes
    When je lance l'Aperçu
    Then la passerelle reçoit une seule requête
    And les 41 cartes distinctes sont résolues

  Scenario: AC-4 - Un nom français donne la carte anglaise
    Given la ligne « 3 Floraison de Cendres et Joyeux Printemps »
    When je lance l'Aperçu
    Then la carte s'appelle « Ash Blossom & Joyous Spring »

  Scenario: AC-5 - Choisir un autre artwork
    Given « 3 Dark Magician » résolu
    When je choisis l'artwork 46986415
    Then la ligne devient « 3 Dark Magician 46986415 »
    And la relire donne ce même artwork

  Scenario: AC-6 - Une image n'est demandée qu'une fois
    Given un deck déjà affiché à l'Aperçu puis forgé
    When je relance l'app et je forge le même deck
    Then aucune requête ne part vers images.ygoprodeck.com

  Scenario: AC-10 - Image trop petite sur le web
    Given Ash Blossom, dont l'image Yugipedia fait 469 px de large
    When je l'affiche à l'Aperçu du web
    Then la carte est signalée en basse définition
```

## Questions ouvertes pour Matéo

1. **Dos « Officiel ».** Source proposée :
   `https://img.yugipedia.com/e/e5/Back-EN.png`, le dos TCG, 927 × 1353 px,
   PNG de 2,2 Mo (page `https://yugipedia.com/wiki/File:Back-EN.png`).
   Licence affichée : **aucune** sur la page du fichier (gabarit
   `{{Backing}}` seul) ; le texte du site est sous CC BY-SA, le dessin est à
   Konami. C'est la même situation que le dos Pokémon. *Proposition* :
   l'accepter, le réduire à 813 × 1185 en JPEG dans
   `assets/backs/yugioh.jpg`. Sans accord : pas de dos « Officiel ».
2. **Écrire à YGOPRODeck avant la publication ?** Leur règle dit
   « re-host the images yourself », écrite pour les sites. Le cache local
   suit l'autre phrase (« pull an image once and then store it locally »),
   mais rien n'est écrit pour une app. *Proposition* : oui, un court message
   (Discord ou GitHub) avant la mise en ligne ; il ne bloque ni le
   développement ni la QA.
3. **Web : les limites relevées sont-elles acceptables ?** Pas de vignettes
   chez Yugipedia, donc des originaux de 0,6 à 1,3 Mo ; à une image par
   seconde, un deck de 40 cartes prend environ 45 s et 30 Mo ; images
   parfois petites (469 px, 202 ppp) ; passcodes d'artwork de YGOPRODeck
   inconnus. *Proposition* : les accepter pour le lot 2, garder la cadence
   d'une image par seconde, et juger à l'essai. L'autre voie serait
   d'autoriser l'API `db.ygoprodeck.com` (données seules, CORS ouvert) sur
   le web : je ne la propose pas, elle ajoute un hôte et ne règle ni le
   poids ni la taille des images.
4. **Mention légale.** *Proposition* : « Yu-Gi-Oh! est une marque de Konami
   Digital Entertainment et de Shueisha ; © Studio Dice/SHUEISHA, TV TOKYO,
   KONAMI. proxyforge n'y est pas affilié. » Le titulaire de la marque n'a
   pas été vérifié dans un registre.
5. **Side Deck imprimé par défaut ?** *Proposition* : oui, les trois
   sections s'impriment ; qui n'en veut pas efface ses lignes sous
   « Side Deck ».

### État des critères après implémentation (2026-12-10)

Cochés : prouvés par des tests de la suite. AC-9 reste ouvert : son test
d'orchestrateur et sa fumée sont faits, l'essai d'impression est à Matéo.

| AC | Preuve | Reste à voir à la main |
|----|--------|------------------------|
| 1 | `yugioh_deck_parser_test`, `yugioh_cubit_test` | un vrai `.ydk` d'EDOPro ou de Duelingbook |
| 2 | `yugioh_cubit_test` (extensions, nom de base, BOM), `web_io_test`, `yugioh_presentation_test` | le sélecteur de fichiers d'iOS et d'Android avec `ydk` ; le dépôt réel sur l'accueil |
| 3 | `yugioh_deck_parser_test` (signature, K5, K6) | — |
| 4 | `yugioh_source_test`, `http_ygoprodeck_gateway_test` | — |
| 5 | `yugioh_source_test`, `yugioh_cubit_test` (choix à l'Aperçu), `yugioh_deck_parser_test` | — |
| 6 | `kept_image_store_test`, `yugioh_wiring_test` (compteurs de requêtes), garde-fous de `yugioh_presentation_test` | une relance réelle de l'app |
| 7 | `yugioh_game_test`, `yugioh_presentation_test`, `yugioh_wiring_test` | les racines desktop et mobile elles-mêmes (non testables : `path_provider`) ; l'impression thermique, inchangée |
| 8 | `yugioh_format_test` ; tests existants de Magic et de Pokémon verts, sans attente modifiée | la marge de sécurité du cadrage et les Réglages, à l'œil |
| 9 | `yugioh_game_test` (71 cartes, 59 × 86, `#5C617C`) ; fumée `refs/multi-jeux/qa/ft118-fumee.txt` | **essai d'impression** |
| 10 | `http_yugipedia_gateway_test`, `yugipedia_wikitext_test`, `yugioh_web_test`, `yugioh_web_wiring_test` ; fumée | l'essai dans un navigateur (CORS réel, durée, poids) |

## Journal de pivot

| Date | Décision | Impacts |
|------|----------|---------|
| 2026-12-10 | **Implémenté** (P3 à P5) : lot 1 rouge `0a59a2b`, code `754973d`, fumée `ae4f779` ; lot 2 rouge `9351eaa`, code `33b7ce8`. Le lot 2 a été fait à la suite du lot 1, **sans attendre son GO** : consigne du superviseur pour ce chantier (les deux lots dans la même passe). Chaque lot garde sa QA à faire par Matéo. | AC-1 à AC-10 |
| 2026-12-10 | **Écart, AC-10 — désignation d'un artwork sur le web.** La spec demandait `set: art`, `number: n` et le suffixe ` art:<n>`. Impossible tel quel : l'Aperçu identifie une impression par la clé `set-number`, la même pour toutes les cartes (`art-2` pour Dark Magician et pour Ash Blossom), d'où des images et des caches croisés. L'app écrit donc ` art:<page>.<n>` (`art:480286.3`), `<page>` étant l'identifiant de la page Yugipedia, toujours présent ; `number` vaut `<page>.<n>`. `<page>.0` désigne l'image principale : c'est le numéro d'une carte résolue sans `art`, et celui de son artwork dans le panneau (il reste ainsi « sélectionné »). Un `art:n` écrit à la main reste lu (sa clé porte le nom de la carte). | AC-10, variantes |
| 2026-12-10 | **Écart, AC-10 — le passcode reste sur la ligne.** Sur le web un passcode désigne la carte, pas son artwork : choisir un artwork réécrit `3 14558127` en `3 14558127 art:480286.3` (et non `3 art:…`, illisible sur desktop). Le parseur a un drapeau `yugipedia` qui ne change que `withoutPrinting`. Relue sur desktop, la ligne donne la carte du passcode ; `art` y est ignoré. | AC-5, AC-10 |
| 2026-12-10 | **Écart, AC-5 — identité à la casse du nom.** « Nom anglais, normalisé » : espaces réduits, casse gardée. Le titre d'une page Yugipedia est sensible à la casse ; une identité en minuscules n'y retrouvait pas la carte. La comparaison reste sans casse. | AC-5, AC-10 |
| 2026-12-10 | **Écart, AC-6 — vignettes.** Plutôt qu'un fournisseur passé par chaque racine à sa page (il fallait modifier `main.dart` et le type de retour des racines), `cardThumbnail` consulte un registre d'hôtes gardés, `thumbnailHosts` (`widgets/card_tile.dart`), que le câblage de Yu-Gi-Oh! remplit (`lib/app/yugioh_wiring.dart`, `yugioh_web_wiring.dart`). Tout affichage par défaut y passe, Réglages compris (`settings_panel.dart` retombait sur `NetworkImage`). Un garde-fou interdit `NetworkImage` hors de `card_tile.dart` et de `web_thumbnail.dart`. | AC-6, AC-10 |
| 2026-12-10 | **Écart, AC-8.** `SheetView` (le papier et ses traits, sous les cellules) appelait aussi `PrintPlanner.grid` sans format : corrigé, sans quoi les cellules 59 × 86 ne tombaient pas sur les traits. `cropCutLegend` n'est affichée nulle part dans `lib/` : la constante reste (Magic), `cropCutLegendOf(format)` l'accompagne. `printNote`, `settingsPrintNote` et `duplexNote` (mobile) prennent le format, puisqu'ils citent le bord de retournement. | AC-8 |
| 2026-12-10 | **Année de la tuile d'impression** (laissée à P5) : `Printing.undated` et `Printing.dated` ; la tuile et la vue grande carte n'écrivent pas l'année d'une impression sans date. Magic et Pokémon ont toujours une date. | AC-5, AC-8 |
| 2026-12-10 | **Ordre de résolution** : le nom « nombre compris » est réessayé en anglais **avant** le passage en français (une requête de moins quand il aboutit). Les cartes inconnues sont gardées pour la session comme les autres (pas de requête répétée pour une faute de frappe). | AC-4 |
| 2026-12-10 | **Attentes de tests existants adaptées** (trois, toutes voulues par cette spec) : `web_io_test` (le sélecteur web demande `txt` et `ydk`), `image_edge_sampler_test` (la palette par défaut de `BorderColor.nearest` est `cardBorders`, sans `slate`), `game_presentation_test` (la planche d'exemple de Yu-Gi-Oh! n'est plus vide). Aucune attente de planche, de légende ou de rendu de Magic ou de Pokémon n'a changé. | AC-2, AC-7 |
| 2026-12-10 | **Fixtures** : réponses réelles capturées par `curl` le 2026-12-10, réduites aux champs lus (`id`, `name`, `name_en`, `type`, `frameType`, `card_images`) pour YGOPRODeck ; wikitexte coupé après le champ `password` pour Yugipedia ; `pages_ash.json` est extraite de `pages_ycs.json`. Relevé : `?name=` rend aujourd'hui `59438930` en premier pour Ghost Ogre (la spec disait `59438931`), et `?id=` d'un lot ne rend que l'artwork demandé. | tests |
| 2026-12-10 | **Relevés de la fumée, à juger par Matéo.** Web : sur le deck du YCS, **34 cartes sur 41** ont une image de moins de 600 px de large chez Yugipedia (badge basse définition). Le vote du fond perdu donne `slate` à un scan sombre moyen (RVB 39, 55, 63) : il n'est noir que pour un bord franchement noir. Un nom tapé sans sa casse (`ash blossom…`) n'est pas trouvé sur le web, sauf redirection du wiki. | AC-10 |
| 2026-12-10 | Matéo valide la spec, ses propositions et ses hôtes. Dos : téléchargement de `Back-EN.png` (img.yugipedia.com) approuvé, intégré par le socle. Web via Yugipedia accepté, à juger à l'essai. Faits par le socle EN-007 lot 2, pas par cette FT : `GameCopy.dropExtension`, la conversion JPEG → PNG du cache et le dos (`assets/backs/yugioh.jpg`). Le format de carte dans la planche (AC-8) reste dans cette FT. | APPROVED |
| 2026-12-10 | Spec rédigée d'après le cadrage et les décisions de Matéo. Deux lots : desktop et mobile, puis web. | Cette spec |
| 2026-12-10 | Défaut : un `.ydk` ou un `ydke://` est **converti** en lignes « quantité passcode » dès sa lecture. Le réécrivain de decklist (`rewriteDecklist`, `rewriteCardLines`) travaille ligne à ligne avec une quantité en tête ; une ligne « passcode seul » répétée ne s'y prête pas. Conséquence : un passcode seul n'est reconnu que dans un `.ydk`. | AC-1 |
| 2026-12-10 | Défaut : le champ garde les passcodes après la résolution (`3 14558127`) ; les noms se lisent à l'Aperçu et dans la decklist imprimée. Remplacer les passcodes par les noms dans le champ est une suite possible. | AC-1, AC-5 |
| 2026-12-10 | Défaut : l'identité est le nom anglais, pas le passcode. `?id=<artwork>` ne rend ni le passcode principal ni les autres artworks. | AC-5 |
| 2026-12-10 | Défaut : noms français acceptés en entrée, en second essai (une requête de plus au pire). Pas de recherche approchée (`fname` est une sous-chaîne). | AC-4 |
| 2026-12-10 | Défaut : codes d'extension tolérés et ignorés. `cardsetsinfo.php` coûterait une requête par code pour une image identique. | AC-1 |
| 2026-12-10 | Défaut : un seul magasin par URL pour `images.ygoprodeck.com`, plutôt qu'un cache de vignettes à côté du cache de la forge : c'est ce qui garantit « une seule fois » quand l'Aperçu, la vue grande carte et la forge veulent la même image. Les données de l'API ne sont gardées que pour la session (une à trois requêtes par deck). | AC-6 |
| 2026-12-10 | Défaut : fond perdu constant `#5C617C` sur desktop et mobile. La palette actuelle donnerait « argent », trop clair. Nouvelle valeur `slate`, hors du vote de Pokémon. | AC-7 |
| 2026-12-10 | Relevé : hors vignettes et légendes, plusieurs appels de `PrintPlanner.grid` ignorent le format du jeu. Sans effet tant que tous les jeux faisaient 63 × 88. Corrigé ici, Yu-Gi-Oh! étant le premier format différent. | AC-8 |
| 2026-12-10 | Relevé : Yugipedia refuse les vignettes hors de son site et ne connaît pas les passcodes d'artwork de YGOPRODeck. Sur le web, l'artwork se désigne par son numéro Yugipedia (`art:n`), et la planche d'exemple est vide. | AC-10, question 3 |

## Validation finale

Lot 1 :

- [x] `flutter analyze` : ni erreur ni avertissement (« 171 issues found », des « info » seulement).
- [x] `flutter test` : 2231 verts ; seul `process_upscale_runner_test`
  « AC-7 - Kill » échoue (instable, connu).
- [x] `flutter build web` : « ✓ Built build/web » (fait après le lot 2 :
  Yu-Gi-Oh! y est inscrit).
- [x] Fumée YGOPRODeck, exécutée une fois : 41 cartes en 1 requête, 9
  artworks de Dark Magician, 2 noms français, 3 images (813 × 1185 et
  268 × 391) redemandées sans requête ; 11 requêtes en tout.
- [ ] Essai de Matéo sur macOS et sur téléphone : `.ydk` déposé, `ydke://`
  collé, artwork changé, app relancée sans nouvelle requête d'image
- [ ] Essai d'impression : mention « Replica », netteté, fond perdu, taille
  sous pochette, coin

Lot 2 :

- [x] `flutter analyze`, `flutter test`, `flutter build web` : comme ci-dessus.
- [x] Fumée Yugipedia, exécutée une fois : deck d'exemple et `.ydk` résolus
  en 1 requête chacun, aucun introuvable, 34 basses définitions sur 41,
  3 artworks d'Ash Blossom, 2 images ; 6 requêtes en 5 s.
- [ ] Essai de Matéo sur le web : durée et poids d'un deck, cartes en basse
  définition

### Verdicts QA

| Date | Verdict | Notes |
|------|---------|-------|
| 2026-12-10 | **En attente de l'essai de Matéo** (pas de verdict de l'agent) | Suite, analyse, build web et fumées collés ci-dessus. Restent : l'essai sur macOS, sur téléphone et sur le web, et l'essai d'impression (AC-9). |
| 2026-12-10 | **GO** | Verdict de Matéo après son essai sur macOS (app lancée depuis `ft/nouveaux-jeux`, 881f579, decklists réelles des fixtures). Non essayés à ce jour : le web, le mobile, une impression sur papier. |

## Hors scope

- Détection des jetons (lecture du texte d'effet). L'utilisateur écrit
  `4 Sheep Token`.
- Cartes en français ou dans une autre langue : images en anglais seulement.
- Rush Duel (absent de l'API). Speed Duel et Skill Cards : non promis.
- Résolution par code d'extension seul (`1 LOB-EN001`).
- Recherche approchée d'un nom mal écrit.
- Sections Main, Extra et Side à l'Aperçu et dans la decklist imprimée.
- Exports de Master Duel et de Neuron ; ouverture d'un `.ydk` depuis le
  Finder ou « Ouvrir avec ».
- Sur le web : chercher un scan plus grand dans la `Card Gallery` de
  Yugipedia ; réduire les images très grandes ; garder les images d'une
  visite à l'autre.
- Les tailles « 745 × 1040 » des textes d'upscale, et les dos `Classique
  uni` et `Proxy` au rapport 63:88.
- Une bulle « Nouveau : Yu-Gi-Oh! » : à décider avec Matéo (EN-007).
