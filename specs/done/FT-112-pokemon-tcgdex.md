---
id: FT-112
title: "Pokémon, côté données — export Pokémon TCG Live, TCGdex, langues et autres artworks, derrière la notion de jeu (EN-006)"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [EN-006]
evolves: "EN-006"
created: 2026-12-10
updated: 2026-12-10
started: 2026-12-10
completed: 2026-12-10
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-112 : Pokémon, côté données

## Contexte

EN-006 a placé Magic derrière l'interface `Game`. Pokémon est le premier
deuxième jeu, avec le même fonctionnement. Matéo a accordé l'appel à TCGdex
(`api.tcgdex.net`, `assets.tcgdex.net`) le 2026-12-10 (`AGENTS.md` § Limites).

La maquette « choix du jeu » est arrivée
(`refs/multi-jeux/maquette/proxyforge-choix-du-jeu.{html,md}`). **Découpage
proposé :**
- **FT-112 (cette spec)** : tout ce qui fait marcher Pokémon sans écran neuf :
  `pokemonGame()` et sa source TCGdex. Pur domaine et données, donc pas bloqué
  par le design-freeze.
- **FT-114** : le sélecteur (A1–A5), les écrans en Pokémon (K1–K15), la
  couleur d'accent, le premier lancement, et le contrat « ce qui change avec
  le jeu » (§ 6 de la maquette).

Pokémon n'est pas choisissable dans l'app avant FT-114. FT-112 l'inscrit dans
le `GameCatalog` des trois racines, mais l'accueil reste sur Magic.

### Relevés TCGdex du 2026-12-10

Pré-cadrage : `refs/multi-jeux/CADRAGE-POKEMON.md`.

- **CORS ouvert** sur l'API et les images. Pas de clé, pas de limite
  documentée.
- **Langues servies** (code 200 sur `sv03-125`) : `en`, `fr`, `de`, `it`,
  `es`, `pt`. Pas de `ja`, `ko`, `zh-tw`, `nl`, `pl` ni `ru` dans la
  numérotation internationale. Le japonais a ses propres extensions.
- **Code d'extension → identifiant** : `/v2/en/sets?abbreviation.official=<CODE>`.
  Vérifié sur un vrai export Limitless : OBF → `sv03`, SVI → `sv01`,
  PAF → `sv04.5`, MEW → `sv03.5`, SVE → `sve`, SVP → `svp`, MEG → `me01`,
  MEE → `mee`, SSP → `sv08`, TWM → `sv06`, PRE → `sv08.5`, JTG → `sv09`,
  DRI → `sv10`, BLK → `sv10.5b`, WHT → `sv10.5w`, POR → `me03`,
  ASC → `me02.5`, DLR → `me06`, TEF → `sv05`, SCR → `sv07`, PFL → `me02`,
  CRI → `me04`, PBL → `me05`, SFA → `sv06.5`.
- **`30C` donne deux extensions** (`30th`, `30th-c`).
- `PR-SV` → aucun résultat. Aucun des 23 decks du méta Limitless du
  2026-12-10 ne contient de promo : le code des promos reste à confirmer sur
  un vrai export.
- **Une carte** : `/v2/<langue>/sets/<set>/<numéro>` ou
  `/v2/<langue>/cards/<id>`. Image : `<image>/high.png`, en 600 × 825 px.
  Certaines cartes n'ont pas de champ `image` (22 « Dracaufeu » sur 113 en
  français).
- **Énergies** : l'export dit `Basic Fire Energy SVE 2` ou `Grass Energy MEE 9`,
  alors que TCGdex nomme `sve/2` « Fire Energy ». On résout donc par extension
  et numéro, jamais par le nom quand le code est donné.
- **Toutes les impressions d'un nom en un appel** : GraphQL
  (`POST /v2/graphql`, `cards(filters:{name:"…"})`), qui renvoie id, PV,
  attaques, talents et image. Deux pièges :
  - le filtre de nom est une **sous-chaîne** : il faut ensuite garder le nom
    exact ;
  - il remonte les cartes de **Pokémon TCG Pocket** (le jeu mobile ; sets
    `A1`, `A2b`, `P-A`…), qui n'existent pas en papier. Il faut les exclure.
- **Cartes homonymes** : `sv03-125` et `sv03.5-006` s'appellent toutes deux
  « Charizard ex » mais n'ont pas les mêmes attaques. `sv03-125`,
  `sv04.5-054`, `svp-056` et `svp-074` sont la même carte (Burning Darkness,
  talent Infernal Reign, 330 PV).

## Objectif

`pokemonGame()` fournit les mêmes services que `magicGame()` :
- lire l'export de Pokémon TCG Live ;
- résoudre les cartes et télécharger leurs images ;
- proposer les autres artworks **de la même carte** ;
- localiser en `fr`, `de`, `it`, `es` et `pt`, avec repli anglais signalé ;
- forger un PDF au format 63 × 88, upscale compris.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| Ligne de decklist | format | `N Nom CODE NUM` (Pokémon TCG Live, Limitless) | carte, résolue par extension et numéro | parser AC-1 |
| Ligne de decklist | format | `N Nom` sans code | carte, résolue par nom exact : impression papier la plus récente, avec image | parser + résolveur AC-1, AC-2 |
| Ligne de decklist | en-tête | `Pokémon: n`, `Trainer: n`, `Energy: n`, `Total Cards: n` | ignorée, jamais « non reconnue » | parser AC-1 |
| Ligne de decklist | format Magic | `N Nom (SET) NUM` | non reconnue en Pokémon. La suggestion « Passer à Magic » est pour FT-114 | parser AC-1 |
| Ligne de decklist | suffixes | `[fr]`, `[perso: nom]` | acceptés comme sur Magic (langue par carte FT-080, designs perso FT-077) | parser AC-1 |
| Ligne de decklist | préfixe | `* ` (ancien Pokémon TCG Online) | toléré | parser AC-1 |
| Extension | code inconnu de TCGdex | — | carte introuvable (liste « Introuvables ») | résolveur AC-2 |
| Extension | code à plusieurs extensions TCGdex | `30C` → `30th`, `30th-c` | essayées dans l'ordre rendu ; la première qui a ce numéro gagne | résolveur AC-2 |
| Impression | série Pokémon TCG Pocket | sets `A…`, `P-A` | exclue des artworks et des résolutions par nom | catalogue AC-3 |
| Impression | sans image | — | exclue des artworks ; en résolution directe, introuvable si aucune langue n'a d'image | AC-3, AC-4 |
| Langue | `CardLanguage` | `en`, `fr`, `de`, `it`, `es`, `pt` | proposées ; les autres langues de l'enum ne le sont pas pour Pokémon | AC-4 |
| Carte | jetons | — | aucun : `tokens` est nul | AC-6 |
| Carte | zone d'illustration | — | nulle : upscale de la carte entière | AC-6 |

## Critères d'acceptation

- [x] **AC-1 — Lecture de l'export.** `PokemonDecklistParser` lit le format
  Pokémon TCG Live tel que l'exportent Pokémon TCG Live et Limitless :
  - en-têtes ignorés ;
  - `N Nom CODE NUM` et `N Nom` ;
  - suffixes `[fr]` et `[perso: …]`, préfixe `* ` toléré ;
  - lignes au format Magic non reconnues.

  Fixture : `test/fixtures/pokemon/limitless_32026.txt`, le deck Limitless
  n° 32026 (60 cartes, 29 lignes, 13 extensions, énergies MEE). Elle est
  **reconstruite** au format Pokémon TCG Live à partir des données de la page
  (quantité, nom, extension, numéro), et non copiée du presse-papiers. Un vrai
  export collé par Matéo la confirmera ou la corrigera.
- [x] **AC-2 — Résolution TCGdex.**
  - Le code d'extension est traduit en identifiant TCGdex (une requête par
    code, mémorisée pour la session), puis la carte est lue par
    `/v2/en/sets/<set>/<numéro>`.
  - Sans code, la résolution passe par le nom exact (AC-3).
  - Introuvable → `NotFoundCard`.
  - Réseau, 5xx ou timeout → `SourceNetworkError`, et donc « TCGdex
    injoignable » (EN-006).
  - Débit borné comme Scryfall (une requête toutes les 120 ms, 3 tentatives).
- [x] **AC-3 — Identité et autres artworks.**
  - `identity` vaut le nom normalisé, les PV, les attaques et les talents
    (dresseurs et énergies : le nom seul).
  - Le catalogue d'impressions (`PrintingsGateway`) tient en **une** requête
    GraphQL par nom. Il garde le nom exact et la même identité, et exclut
    Pokémon TCG Pocket et les cartes sans image.

  Preuve : sur la fixture « Charizard ex », `sv03-125` propose `sv04.5-054`,
  `svp-056` et `svp-074`, et jamais `sv03.5-006`.
- [x] **AC-4 — Langues.**
  - Une carte en `fr`, `de`, `it`, `es` ou `pt` est lue à la même extension et
    au même numéro dans cette langue, avec son nom imprimé (« Dracaufeu-ex »).
  - Sans image dans cette langue : repli anglais signalé (`LanguageFallback`),
    comme sur Magic.
  - `printLanguages` et `printingsIn` alimentent la bande des langues de
    l'Aperçu.
- [x] **AC-5 — Images et cache.**
  - Image `<image>/high.png`, téléchargée dans le cache disque (web : cache
    virtuel).
  - Clés préfixées `tcgdex_` (EN-006) : aucune collision avec Magic.
  - Pas d'en-tête User-Agent sur le web.
- [x] **AC-6 — Jeu.** `pokemonGame()` déclare :
  - `GameId.pokemon`, source « TCGdex » sur `api.tcgdex.net` ;
  - format 63 × 88 avec un coin de 2,5 mm (mesuré en P5 : 24 px sur une
    image de 600) ;
  - aucun jeton, aucune zone d'illustration ;
  - les langues de AC-4, l'espace de cache `tcgdex` ;
  - le fond perdu **échantillonné sur l'image** (arbitrage 4) : sur
    l'anneau le plus extérieur de l'image téléchargée (0,2 % à 1,2 % de la
    largeur, tiers central de la hauteur), chaque pixel vote pour la couleur
    la plus proche d'une palette fermée (noir, blanc, argent, or, et
    **jaune** ajouté pour les anciennes bordures Pokémon). Port `EdgeColorSampler` porté par
    le jeu (nul pour Magic, qui garde `border_color`), appelé par
    l'orchestrateur après le téléchargement.

  Les trois racines l'inscrivent dans leur `GameCatalog`, et l'accueil reste
  sur Magic jusqu'à FT-114.
- [x] **AC-7 — Bout en bout.**
  - Un test d'orchestrateur forge la fixture Limitless avec une source TCGdex
    simulée (fixtures JSON) et produit un PDF au format 63 × 88.
  - Un script de fumée (`tool/smoke/pokemon_tcgdex.dart`, hors suite) résout
    la même decklist sur le vrai TCGdex, en anglais et en français.

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| 1 | data | `lib/features/forge/data/pokemon/pokemon_decklist_parser.dart` | créer (implémente `DeckParser`) |
| 2, 4, 5 | data | `data/pokemon/http_tcgdex_gateway.dart` | créer (throttle partagé avec `ScryfallThrottle`) |
| 2 | data | `data/pokemon/tcgdex_resolver.dart`, `tcgdex_card_mapper.dart` | créer |
| 3 | data | `data/pokemon/tcgdex_printings.dart`, `pokemon_identity.dart` | créer |
| 4 | data | `data/pokemon/tcgdex_localizer.dart` | créer (implémente `CardLocalizer`) |
| 6 | data | `data/pokemon/pokemon_game.dart` | créer |
| 6 | domaine | `domain/game/game.dart` (`edgeSampler`), `domain/ports/edge_color_sampler.dart`, `models/border_color.dart` (`yellow`), `forge_orchestrator.dart` | étendre |
| 6 | data | `data/image_edge_sampler.dart` (paquet `image`, déjà en dépendance) | créer |
| 6 | app | `lib/app/{composition_root,mobile_composition_root,web_composition_root}.dart` | inscrire Pokémon |
| 1–7 | tests | `test/features/forge/data/pokemon/*`, `test/fixtures/pokemon/*` | créer |

Le throttle est partagé avec Scryfall : `ScryfallThrottle` est générique en
dehors de son nom. Il sera renommé `SourceThrottle` si la relecture le
demande.

## Précédents réutilisés

| Mécanisme | Précédent | Réutilisé |
|-----------|-----------|-----------|
| Résolution, `NotFoundCard`, `ResolveResult` | `data/magic/scryfall_resolver.dart` | étendu (un appel par carte au lieu de lots de 75) |
| Localisation, mémo de session, repli | `data/magic/scryfall_localizer.dart`, `domain/language_binding.dart` | même port, `bindLanguages` réutilisé tel quel |
| Débit et reprises | `data/scryfall_throttle.dart`, `HttpScryfallGateway` | tel quel |
| Suffixes `[fr]`, `[perso: …]` | `domain/decklist_parser.dart` | extraits dans une fonction partagée, sans changer Magic |

## Scénarios BDD de cadrage

```gherkin
Feature: Pokémon — export Pokémon TCG Live

  Scenario: AC-1 - Les en-têtes de section ne sont pas des erreurs
    Given l'export Limitless de la fixture
    When je le lis comme une decklist Pokémon
    Then aucune ligne n'est « non reconnue »
    And « 6 Grass Energy MEE 9 » donne 6 × l'extension mee, numéro 9

  Scenario: AC-3 - Pas d'artwork d'une autre carte homonyme
    Given Charizard ex OBF 125 résolu
    When j'ouvre ses autres artworks
    Then je vois sv04.5-054, svp-056 et svp-074
    And je ne vois ni sv03.5-006 (autres attaques) ni A2b-010 (Pocket)

  Scenario: AC-4 - Repli anglais signalé
    Given une carte dont l'image française manque
    When je forge en français
    Then la carte est en anglais et le repli est signalé
```

## Arbitrages (Matéo, 2026-12-10)

1. **Deux specs** : FT-112 (données), puis FT-114 (sélecteur et écrans).
2. **Accent par jeu**, comme la maquette (Pokémon en bleu, le logo reste
   orange). C'est un écart assumé à la charte Forge. → FT-114.
3. **Dos « Officiel » Pokémon embarqué**, comme le dos Magic. → FT-114.
4. **Fond perdu lu sur l'image** (AC-6).
5. **Mention légale Pokémon** : la question reste ouverte pour FT-114.
   Proposition : citer aussi The Pokémon Company, comme Limitless.
6. **Fixtures** : le deck Limitless reconstruit sert de fixture. Un vrai
   export de Pokémon TCG Live, et un deck avec une promo, restent les
   bienvenus.

## Journal de pivot

| Date | Décision | Impacts |
|------|----------|---------|
| 2026-12-10 | Maquette « choix du jeu » importée (c037aae). Découpage FT-112 / FT-114 proposé. | Cette spec |
| 2026-12-10 | Matéo tranche les quatre questions posées : deux specs, accent par jeu, dos officiel embarqué, fond perdu lu sur l'image. Spec figée. | APPROVED |
| 2026-12-10 | P3/P4 : le choix d'un artwork réécrit la decklist et la decklist imprimée était écrite au format Magic (` (SET) n`). `DeckParser` gagne `parseLine`, `withoutPrinting` et `printingSuffix` ; `rewriteDecklist`, `rewriteCardLines` et `printedDecklist` écrivent au format du jeu. Magic est inchangé. | AC-1, AC-7 |
| 2026-12-10 | P3/P4 : TCGdex n'a **aucune image** pour les énergies de base récentes (MEE, SVE : 404 sur `assets.tcgdex.net`). Une carte trouvée sans image prend l'impression papier la plus récente **de la même carte** qui en a une (`6 Grass Energy MEE 9` → `PAL 278`). L'identité d'une énergie de base est son nom sans « Basic », pour que « Grass Energy » et « Basic Grass Energy » soient la même carte. | AC-2, AC-3 |
| 2026-12-10 | P3/P4 : ensemble, « Pocket » se reconnaît à la série `tcgp` de l'extension, et la date de sortie vient de l'extension (GraphQL ne la rend pas) : une requête par extension, gardée pour la session. Résolution, impressions et localisation tiennent dans une seule classe `TcgdexSource`, sur un port `TcgdexGateway` (au lieu de quatre fichiers). Le code d'une extension sans abréviation officielle est son identifiant TCGdex. | AC-2 à AC-4 |
| 2026-12-10 | P5 : les images TCGdex sont rognées au ras de la carte, et il ne reste que quelques pixels de bordure (environ 6 sur 600 pour une bordure jaune Soleil et Lune, aucun sur une carte XY). La moyenne d'une bande à 0,5–2,5 % lisait « or » une bordure jaune. On lit donc l'anneau extérieur (0,2–1,2 %) par vote, pixel par pixel. Coin mesuré : 2,5 mm (24 px sur 600) au lieu des 3 mm prévus. | AC-6 |
| 2026-12-10 | Essai de Matéo : le jeu de départ se choisit au lancement (`PROXYFORGE_GAME`, Magic par défaut), le temps qu'arrive le sélecteur de FT-114. Correctifs de la carte d'erreur : voir § Verdicts QA. | Racines, `ForgeCubit` |
| 2026-12-10 | EN-006 avait renvoyé la couleur du fond perdu à la carte résolue. Pour Pokémon, elle n'est connue qu'après le téléchargement : `Game` gagne un `EdgeColorSampler` facultatif, et `BorderColor` gagne la valeur `yellow`. | AC-6 |

## Validation finale

- [x] `flutter analyze` : 155 infos, autant que main (31bc502), toutes des
  dépréciations de `material.dart` et `cupertino.dart` ; ni erreur ni
  avertissement.
- [x] `flutter test` : +1890 −1. Le seul échec, `process_upscale_runner_test
  AC-7 Kill` (délai dépassé), échoue aussi sur main. Les 56 tests FT-112
  passent : parser 18, source TCGdex 19, jeu et passage complet 9, fond
  perdu 5, et le rewriter et la decklist imprimée au format Pokémon.
- [x] `flutter build web` : OK.
- [x] Fumée sur le vrai TCGdex
  (`flutter test tool/smoke/ft112_pokemon_tcgdex_test.dart`, compte rendu
  dans `refs/multi-jeux/qa/ft112-fumee.txt`) :
  - le deck Limitless 32026 entier est résolu : 29 lignes sur 29, 60 cartes,
    en 10 s ;
  - les 5 énergies MEE sans image prennent PAL 278, MEW 207, SVI 258,
    SVI 257 et PAL 279 ;
  - les 29 lignes passent en français sans repli anglais, en 4 s (exemple :
    Miaouss-ex) ;
  - autres artworks de Charizard ex OBF 125 : SVP 56, SVP 74, OBF 125,
    OBF 215, OBF 223, OBF 228, PAF 54 et PAF 234, sans la carte de 151 ni
    celles de Pocket ;
  - six langues pour OBF 125 ;
  - bordures lues : argent (OBF), noir (XY rognée), jaune (Soleil et Lune,
    Set de base).

Hors de portée de FT-112 : Pokémon ne se choisit pas encore dans l'app, donc
pas d'essai à la main avant le sélecteur (FT-114).

### Verdicts QA

| Date | Verdict | Notes |
|------|---------|-------|
| 2026-12-10 | En attente du verdict de Matéo | Preuves ci-dessus. Seuls les tests automatiques et la fumée peuvent exercer FT-112 : aucun écran ne choisit Pokémon avant FT-114. |
| 2026-12-10 | **GO** (Matéo) | Essai réel sur macOS, lancé en Pokémon (`--dart-define=PROXYFORGE_GAME=pokemon`, 9975c11). Une liste de 16 cartes forgée sur 2 planches : énergies MEE remplacées par PAL 278, fond perdu argent ou jaune. Cartes en français et choix des artworks « parfaits ». L'essai a révélé un blocage après « Aucune carte reconnue », présent aussi en Magic, corrigé en deux temps : modifier la decklist referme l'erreur (9f9eb71) ; « Modifier la decklist » referme l'erreur et vide le champ après « Aucune carte reconnue » (ff91b40). Suite : +1896 −1, avec l'échec connu `AC-7 Kill`. « Clôture et fusionne » (Matéo). |

## Hors scope

- Le sélecteur, les écrans en Pokémon, l'accent, le premier lancement et la
  copy par jeu → FT-114.
- Le japonais (extensions à part), Pokémon TCG Pocket.
- Les cartes LÉGENDE en deux moitiés (HeartGold SoulSilver).
- Tout autre jeu.
