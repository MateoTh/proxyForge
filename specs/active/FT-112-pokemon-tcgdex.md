---
id: FT-112
title: "Pokémon, côté données — export Pokémon TCG Live, TCGdex, langues et autres artworks, derrière la notion de jeu (EN-006)"
status: backlog
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [EN-006]
evolves: "EN-006"
created: 2026-12-10
updated: 2026-12-10
started:
completed:
sdd_pipeline: proxyforge-sdd
phase: P2
---

# FT-112 : Pokémon, côté données

> **Brouillon à valider par Matéo.** Les arbitrages sont listés en § Arbitrages
> ouverts.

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
  DRI → `sv10`, BLK → `sv10.5b`, WHT → `sv10.5w`. `PR-SV` → aucun résultat :
  le code des promos reste à confirmer sur un vrai export.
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
| Impression | série Pokémon TCG Pocket | sets `A…`, `P-A` | exclue des artworks et des résolutions par nom | catalogue AC-3 |
| Impression | sans image | — | exclue des artworks ; en résolution directe, introuvable si aucune langue n'a d'image | AC-3, AC-4 |
| Langue | `CardLanguage` | `en`, `fr`, `de`, `it`, `es`, `pt` | proposées ; les autres langues de l'enum ne le sont pas pour Pokémon | AC-4 |
| Carte | jetons | — | aucun : `tokens` est nul | AC-6 |
| Carte | zone d'illustration | — | nulle : upscale de la carte entière | AC-6 |

## Critères d'acceptation

- [ ] **AC-1 — Lecture de l'export.** `PokemonDecklistParser` lit le format
  Pokémon TCG Live tel que l'exportent Pokémon TCG Live et Limitless :
  - en-têtes ignorés ;
  - `N Nom CODE NUM` et `N Nom` ;
  - suffixes `[fr]` et `[perso: …]`, préfixe `* ` toléré ;
  - lignes au format Magic non reconnues.

  Fixtures : de **vrais exports** (Limitless et, si possible, Pokémon TCG Live),
  copiés dans `test/fixtures/pokemon/`.
- [ ] **AC-2 — Résolution TCGdex.**
  - Le code d'extension est traduit en identifiant TCGdex (une requête par
    code, mémorisée pour la session), puis la carte est lue par
    `/v2/en/sets/<set>/<numéro>`.
  - Sans code, la résolution passe par le nom exact (AC-3).
  - Introuvable → `NotFoundCard`.
  - Réseau, 5xx ou timeout → `SourceNetworkError`, et donc « TCGdex
    injoignable » (EN-006).
  - Débit borné comme Scryfall (une requête toutes les 120 ms, 3 tentatives).
- [ ] **AC-3 — Identité et autres artworks.**
  - `identity` vaut le nom normalisé, les PV, les attaques et les talents
    (dresseurs et énergies : le nom seul).
  - Le catalogue d'impressions (`PrintingsGateway`) tient en **une** requête
    GraphQL par nom. Il garde le nom exact et la même identité, et exclut
    Pokémon TCG Pocket et les cartes sans image.

  Preuve : sur la fixture « Charizard ex », `sv03-125` propose `sv04.5-054`,
  `svp-056` et `svp-074`, et jamais `sv03.5-006`.
- [ ] **AC-4 — Langues.**
  - Une carte en `fr`, `de`, `it`, `es` ou `pt` est lue à la même extension et
    au même numéro dans cette langue, avec son nom imprimé (« Dracaufeu-ex »).
  - Sans image dans cette langue : repli anglais signalé (`LanguageFallback`),
    comme sur Magic.
  - `printLanguages` et `printingsIn` alimentent la bande des langues de
    l'Aperçu.
- [ ] **AC-5 — Images et cache.**
  - Image `<image>/high.png`, téléchargée dans le cache disque (web : cache
    virtuel).
  - Clés préfixées `tcgdex_` (EN-006) : aucune collision avec Magic.
  - Pas d'en-tête User-Agent sur le web.
- [ ] **AC-6 — Jeu.** `pokemonGame()` déclare :
  - `GameId.pokemon`, source « TCGdex » sur `api.tcgdex.net` ;
  - format 63 × 88 avec un coin de 3 mm (à mesurer sur une image TCGdex en
    P5) ;
  - aucun jeton, aucune zone d'illustration ;
  - les langues de AC-4, l'espace de cache `tcgdex` ;
  - le fond perdu selon l'arbitrage 4.

  Les trois racines l'inscrivent dans leur `GameCatalog`, et l'accueil reste
  sur Magic jusqu'à FT-114.
- [ ] **AC-7 — Bout en bout.**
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

## Arbitrages ouverts (à valider par Matéo)

1. **Découpage FT-112 / FT-114**, comme proposé en § Contexte.
2. **Couleur d'accent par jeu** (maquette § 5 : Pokémon en bleu `#5AA9FF` /
   `#3B7BFF`, teintes réservées pour d'autres jeux). La maquette rouvre la
   charte Forge, où l'orange était le seul accent. Concerne FT-114.
3. **Dos « Officiel » Pokémon** (maquette § 6) : embarquer l'image du dos
   officiel, comme le dos Magic, ou ne proposer que le dos proxy. Concerne
   FT-114.
4. **Couleur du fond perdu Pokémon.** TCGdex ne donne pas la couleur de
   bordure. Proposé : l'échantillonner sur le bord de l'image téléchargée,
   plutôt qu'une couleur fixe.
5. **Mention légale Pokémon** (maquette § 8) : citer aussi « The Pokémon
   Company », comme Limitless : « Pokémon est une marque de The Pokémon
   Company, Nintendo, Creatures Inc. et GAME FREAK inc. ». Concerne FT-114.
6. **Fixtures** : 2 ou 3 vrais exports fournis par Matéo (Pokémon TCG Live,
   Limitless), dont un avec une carte promo pour trancher `PR-SV`.

## Journal de pivot

| Date | Décision | Impacts |
|------|----------|---------|
| 2026-12-10 | Maquette « choix du jeu » importée (125efbe). Découpage FT-112 / FT-114 proposé. | Cette spec |

## Validation finale

- [ ] `flutter analyze`
- [ ] `flutter test`
- [ ] Script de fumée TCGdex (anglais, français)

### Verdicts QA

| Date | Verdict | Notes |
|------|---------|-------|
| | | |

## Hors scope

- Le sélecteur, les écrans en Pokémon, l'accent, le premier lancement et la
  copy par jeu → FT-114.
- Le japonais (extensions à part), Pokémon TCG Pocket.
- Les cartes LÉGENDE en deux moitiés (HeartGold SoulSilver).
- Tout autre jeu.
