---
id: EN-006
title: "Socle multi-jeux — Magic derrière une notion de « jeu », sans changement visible, pour accueillir Pokémon (FT-112)"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [EN-005]
created: 2026-12-10
updated: 2026-12-10
started: 2026-12-10
completed: 2026-12-10
sdd_pipeline: proxyforge-sdd
phase: P7
---

# EN-006 : Socle multi-jeux

## Contexte

Matéo veut ouvrir proxyforge à d'autres jeux de cartes, **avec le même
fonctionnement que Magic** : decklist → résolution → choix d'artwork →
upscale → planche. Le jeu se choisit à l'accueil et s'applique à toute l'app,
comme sur Cardmarket. Le premier jeu après Magic est **Pokémon** (FT-112,
source TCGdex). Un mode « images libres » (déposer ses images et choisir le
format) a été **écarté** par Matéo le 2026-12-10.

Le format de carte n'est pas le vrai travail : Pokémon fait 63 × 88 mm comme
Magic. Le travail, c'est que le pipeline est branché sur Scryfall de bout en
bout. Cartographie du 2026-12-10 (sur `main`, b400543) :

1. **Identité des cartes.** `oracleId` sert de clé de regroupement : Aperçu,
   designs, langues, catalogues. Il apparaît 69 fois dans 18 fichiers, dont
   `forge_cubit.dart` (3 059 lignes) et `design_codec.dart` (persisté).
   `set`/`number` forment la `CardKey` et la syntaxe de la decklist.
2. **Ports qui renvoient du JSON Scryfall brut.** `ScryfallGateway`,
   `LocalizedCardGateway`, `PrintingsGateway` et `TokenSearchGateway`
   renvoient des `Map`. Le domaine parse ensuite ce JSON lui-même :
   `ScryfallCardMapper`, `FaceExtractor`, `Printing.fromJson`,
   `IllustrationBox.detect`, `BorderColor.fromScryfall`. Une seule classe,
   `HttpScryfallGateway`, implémente les quatre ports.
3. **Jetons.** `RelatedPart`, `CardKind`, `TokenDetector`, la section
   `// Jetons`, l'appariement recto-verso et les propositions de l'Aperçu sont
   propres à Magic.
4. **Langues.** L'orchestrateur dépend de la classe concrète
   `LanguageLocalizer`, qui fait elle-même l'affinage par Gatherer (FT-082).
   S'y ajoutent l'enum `CardLanguage` (codes Scryfall) et les clés de cache
   `@gatherer`.
5. **Format.** 63 × 88 et l'arrondi de 2,7 mm sont codés en dur dans
   `PrintPlanner`, `CropFrame`, `SilhouetteLayout` et une dizaine de ratios
   `63/88` dans l'UI.
6. **Rendu.** `IllustrationBox` est une table de cadres Magic (1993, 2003,
   2015). La couleur du fond perdu vient de `borderColor` (métadonnée
   Scryfall).
7. **Erreurs et branchement.** `ScryfallError` devient `ScryfallUnreachable`
   dans l'orchestrateur, le cubit et les textes UI. Les trois racines de
   composition (desktop, mobile, web) instancient Scryfall directement. Le
   cache disque s'appelle `scryfall/`, et ses clés `<set>-<num>` n'ont pas de
   préfixe de jeu : sans changement, elles entreraient en collision avec
   celles de Pokémon.

Cet enabler fait **uniquement** le socle : Magic passe derrière une notion de
« jeu », sans aucun changement visible. Pokémon, le sélecteur et l'UI
viennent dans FT-112. Pour que l'abstraction ne soit pas seulement « Magic
sous un autre nom », elle est conçue avec les besoins de Pokémon en tête
(voir `refs/multi-jeux/CADRAGE-POKEMON.md`). Un **jeu factice de test**
(AC-9) prouve qu'un deuxième jeu traverse tout le pipeline.

**Fidélité à `proxyforge.py` :** aucun écart de comportement. C'est un
refactoring à iso-fonctionnalité pour Magic.

## Objectif

À la fin d'EN-006 :
- l'orchestrateur et le `ForgeCubit` ne connaissent plus que l'interface
  `Game` ;
- tout ce qui est propre à Scryfall, Gatherer et Magic vit dans
  l'implémentation `MagicGame` ;
- ajouter Pokémon revient à écrire `PokemonGame` sans toucher au pipeline ;
- pour l'utilisateur, rien ne change sur aucune plateforme.

## Variantes de domaine (arbitrées)

| Variante | Valeurs | Arbitrage |
|----------|---------|-----------|
| `GameId` | `magic`, `pokemon` | L'enum contient les deux valeurs dès EN-006. Seul `magic` est implémenté ; le cas `pokemon` du catalogue lève `UnimplementedError` jusqu'à FT-112. Aucun chemin produit n'y mène. |
| Capacité jetons | présente / absente | `Game.tokens` peut être nul. Absente, les étapes jetons de l'orchestrateur et la section Jetons de l'Aperçu sont sautées. Magic : présente. |
| Capacité langues | liste de langues + localisateur / anglais seul | `Game.languages`. Magic garde ses 11 langues et Gatherer (sauf sur le web, comme aujourd'hui). |
| Zone d'illustration (upscale) | boîte relative / carte entière | `Game.illustration` peut être nul : on upscale alors la carte entière, sans fondu. Magic garde sa table de cadres. |
| Couleur du fond perdu | métadonnée / échantillonnée | Stratégie fournie par le jeu. Magic : `borderColor` Scryfall, inchangé. |
| Mise en page | 63 × 88 et 2,7 mm / autre | `Game.format` (`CardFormat`). Magic : 63 × 88 et 2,7 mm. |

## Critères d'acceptation

- [x] **AC-1 — Notion de jeu.** Le domaine expose `GameId` et `Game`.
  `Game` regroupe : `id`, `sourceName` (« Scryfall »), `format`
  (`CardFormat` : largeur, hauteur, rayon de coin), le parser de decklist, le
  résolveur, le catalogue d'impressions, `languages`, `tokens?`,
  `illustration?`, la stratégie de fond perdu et `cacheNamespace`.
  `MagicGame` regroupe les classes existantes, sans réécrire leur logique.
- [x] **AC-2 — Pipeline découplé.** `forge_orchestrator.dart`,
  `forge_cubit.dart` et `forge_state.dart` n'importent plus aucun fichier
  `scryfall_*`, `gatherer_*` ou `http_*`. Un test d'architecture lit leurs
  imports et échoue sinon.
- [x] **AC-3 — Ports typés.** Les ports réseau du domaine renvoient des
  types du domaine (`ResolvedCard`, `Printing`, `CardFace`…), plus de `Map`.
  Le parsing du JSON Scryfall part sous `data/magic/` : mapper, extraction
  des faces, `Printing.fromJson`, `IllustrationBox.detect`,
  `BorderColor.fromScryfall`. `LanguageLocalizer` passe derrière un port
  `CardLocalizer`.
- [x] **AC-4 — Identité générique.** `oracleId` devient `identity` dans le
  domaine et la présentation. Pour Magic, `identity` vaut l'oracle_id. Les
  designs déjà enregistrés se rechargent sans perte : le JSON garde la clé
  `oracleId`, et un champ `game` facultatif vaut `magic` s'il est absent.
- [x] **AC-5 — Format porté par le jeu.** `PrintPlanner`, `CropFrame`,
  `SilhouetteLayout` et les ratios d'UI lisent `game.format`. Pour Magic, les
  PDF, les planches et les cadrages restent identiques : les tests existants
  du planificateur et de l'écrivain PDF passent sans modification.
- [x] **AC-6 — Erreurs génériques.** `ScryfallUnreachable` devient
  `SourceUnreachable(sourceName)`. Les textes UI qui citent Scryfall prennent
  `game.sourceName`, et la copy reste identique pour Magic.
- [x] **AC-7 — Cache par jeu.** Le répertoire et les clés de cache dépendent
  de `game.cacheNamespace`. Magic garde exactement le répertoire `scryfall/`
  et les clés actuelles : aucun cache existant n'est invalidé.
- [x] **AC-8 — Branchement.** Les trois racines de composition (desktop,
  mobile, web) obtiennent `MagicGame` par un `GameCatalog`. Le `ForgeCubit`
  reçoit le jeu au lieu de cinq dépendances Scryfall séparées (résolveur,
  impressions, jetons, localisateur, gateway).
- [x] **AC-9 — Jeu factice.** Dans les tests, un `FakeGame` (sans jetons,
  sans langues, sans zone d'illustration, format 59 × 86 mm) traverse tout
  l'orchestrateur sur des fixtures. On vérifie :
  - les cellules de la planche mesurent 59 × 86 ;
  - aucune étape jetons ou langue n'est émise ;
  - l'upscale se fait sans fondu ;
  - les clés de cache sont préfixées par son espace de noms.
- [x] **AC-10 — Non-régression.** La suite existante reste verte. Une
  modification de test n'est admise que pour un renommage ou un import, et
  chacune est listée au journal de pivot. Aucune assertion n'est affaiblie.

## Spécification technique

### Fichiers impactés

| AC | Zone | Fichier | Action |
|----|------|---------|--------|
| 1 | domaine | `lib/features/forge/domain/game/{game_id,game,card_format,game_catalog}.dart` | créer |
| 1, 3 | data | `lib/features/forge/data/magic/magic_game.dart` + mappers déplacés depuis `domain/` | créer / déplacer |
| 2, 8 | domaine | `domain/forge_orchestrator.dart` | dépendre de `Game` |
| 2, 8 | présentation | `presentation/cubit/forge_cubit.dart`, `forge_state.dart` | dépendre de `Game` |
| 3 | domaine | `domain/ports/*` (`printings_gateway`, `scan_source`, localisateur) | typer |
| 4 | domaine / data | `models/{resolved_card,design}.dart`, `design_binding.dart`, `design_library.dart`, `data/design_codec.dart` + 10 widgets | renommer en `identity`, garder la compatibilité JSON |
| 5 | domaine / UI | `print_planner.dart`, `crop_frame.dart`, silhouette, ~10 widgets `63/88` | lire `game.format` |
| 6 | domaine / UI | `models/forge_failure.dart`, `presentation/formats.dart`, `mobile_formats.dart`, `warnings_panel.dart` | générique |
| 7 | data | `disk_image_cache.dart`, `image_cache_naming.dart`, `web_image_cache` | espace de noms |
| 8 | app | `lib/app/{composition_root,mobile_composition_root,web_composition_root}.dart` | `GameCatalog` |
| 9, 2 | tests | `test/features/forge/domain/game/fake_game_pipeline_test.dart`, `test/architecture/pipeline_imports_test.dart` | créer |

`token_print` (impression thermique, mobile) **reste branché sur Scryfall**.
C'est une fonction Magic à part ; FT-112 la masquera quand le jeu courant
n'est pas Magic.

### Ordre de réalisation proposé

Chaque étape laisse la suite verte et fait l'objet d'un commit :
1. `CardFormat` et `GameId`/`Game`/`MagicGame` en simple façade (AC-1).
2. Format (AC-5).
3. Renommage en `identity` (AC-4).
4. Ports typés et déplacement des mappers (AC-3).
5. Erreurs (AC-6).
6. Cache (AC-7).
7. Branchement de l'orchestrateur, du cubit et des racines (AC-2, AC-8).
8. Jeu factice (AC-9).

## Tests / preuves

| AC | Preuve | Commande / artefact |
|----|--------|---------------------|
| 1, 9 | Pipeline complet avec `FakeGame` | `flutter test test/features/forge/domain/game/` |
| 2 | Test d'architecture sur les imports | `flutter test test/architecture/` |
| 4 | Un design enregistré avant EN-006 (fixture) se recharge | test `design_codec` |
| 5, 6, 7, 10 | Suite existante verte, sans test affaibli | `flutter analyze`, `flutter test` (collés) |
| 8 | L'app se lance et forge une decklist Magic sur macOS et sur le web | web : captures (purgées en P7) ; macOS : essai de Matéo |

## Journal de pivot

| Date | Décision | Impacts |
|------|----------|---------|
| 2026-12-10 | Images libres écartées par Matéo ; même fonctionnement que Magic pour chaque jeu ; sélecteur à l'accueil façon Cardmarket. | Cet enabler, puis FT-112. |
| 2026-12-10 | Le socle ne contient ni Pokémon ni UI. Le sélecteur demande une maquette (design-freeze) et passe dans FT-112. | Pas de STOP design pour EN-006. |
| 2026-12-10 | Spec validée par Matéo (« Je valide les deux »), arbitrages compris. Il a aussi donné son accord pour appeler TCGdex (`api.tcgdex.net`, `assets.tcgdex.net`) dans FT-112 ; `AGENTS.md` § Limites est mis à jour. | APPROVED |
| 2026-12-10 | P5 : `groupId` est déjà pris (`PreviewCard.groupId`, groupes de la répartition FT-065, qui vaut l'oracle_id ou la clé de ligne). Le nouveau nom est donc `identity`, et `excludeOracleIds` devient `excludeIdentities`. Les tests ne changent que par ce renommage (paramètres nommés, matchers mocktail) ; `FakeDesignStore.add` reçoit en plus le paramètre `game`, pour suivre le port. | AC-4 |
| 2026-12-10 | P5 AC-3 : ce qui part sous `data/magic/` : mapper, extraction des faces, résolveurs, `gatherer_naming`, ports `ScryfallGateway` et `LocalizedCardGateway`, les deux gateways HTTP, `LanguageLocalizer` (désormais derrière le port `CardLocalizer`), `ScryfallPrinting.fromJson`, `ScryfallIllustration.detect` (table des cadres) et `ScryfallCardMapper.borderColorOf`. `ScryfallError` devient `SourceError` (`SourceNetworkError`, `SourceRejected`). `TokenDetector` reste dans le domaine : c'est de la logique pure sur `RelatedPart`, portée par `TokenSupport`. Une garde ajoutée interdit au domaine d'importer la couche data. Les tests ne changent que par leurs imports et ces renommages. | AC-3 |
| 2026-12-10 | P5 AC-6 : `SourceUnreachable` porte `source` et `host` (par défaut Scryfall et api.scryfall.com, donc les tests ne changent que par le renommage). `Game` gagne `sourceHost`, et le test du jeu factice attend `host: 'api.fakedex.test'`. Seuls le titre et le corps de l'erreur réseau suivent le jeu. Les autres textes qui citent Scryfall ou Magic (« Résolution Scryfall », « Revenir à Scryfall », « Introuvables sur Scryfall », mentions légales du web, exemple de ligne dans « Aucune carte reconnue ») restent ceux de Magic : leur version par jeu viendra du contrat UI de FT-112 (design-freeze). | AC-6 |
| 2026-12-10 | P5 AC-1 : la zone d'illustration et la couleur du fond perdu ne sont pas des champs de `Game`. Elles arrivent avec chaque carte résolue (`ResolvedCard.illustration`, `borderColor`), remplies ou non par le résolveur du jeu. | AC-1 |
| 2026-12-10 | P5 AC-2, 7, 8 : l'orchestrateur reçoit `game` à la place de `resolver`, `tokenResolver`, `localizer`, `parser`, `detector` et `printPlanner` (planche construite au format du jeu). Le cubit reçoit `game` à la place de `cardResolver`, `printingsGateway`, `tokenResolver`, `languageLocalizer` et `detector`, et les images Gatherer de l'Aperçu viennent de `game.scans`. Les trois racines construisent Magic par `GameCatalog` et `magicGame`. Le format est donné aux widgets par `CardFormatScope`, au-dessus du navigateur (`MaterialApp.builder`). Le répertoire du cache reste unique : les clés d'un autre jeu sont préfixées (`fakedex_…`), celles de Magic ne changent pas. **Écart à AC-10 :** 7 fichiers de test changent aussi par leur construction. Leurs arguments de jeu sont regroupés dans `game: testGame(...)` (`test/support/game_fakes.dart`), sans toucher aux assertions. Le test du jeu factice vérifie le préfixe de la clé, et non le facteur d'upscale (×2 par défaut). | AC-2, 7, 8, 10 |
| 2026-12-10 | P7 : clôture validée par Matéo. Les captures de QA sont purgées. `refs/multi-jeux/CADRAGE-POKEMON.md` est gardé : c'est l'entrée de FT-112. | P7 |
| 2026-12-10 | `FT-083-build-windows.md` reste dans `specs/active/`. Il n'est pas clos : il attend l'essai réel sous Windows (AC-3, Phase 2.3) et vit sur sa propre branche. Exception admise à la règle « une seule spec active » : les deux chantiers ne touchent pas les mêmes fichiers. | P0 |

## Validation finale

- [x] `flutter analyze` : 153 remarques, autant que sur `main` (b400543), toutes de dépréciation de `material.dart` ; ni erreur ni warning.
- [x] `flutter test` : `+1797 -1`. Le seul échec est `process_upscale_runner_test.dart: AC-7 - Kill` (timeout de 30 s), déjà en échec sur `main` (référence : `+1771 -1`, même test). Les 26 tests d'EN-006 sont verts.
- [x] Docs synchronisées : `agents/architecture/overview.md` (§ Jeux, § Réseau, arborescence) ; `AGENTS.md` § Limites (TCGdex).

### Verdicts QA

| Date | Verdict | Notes |
|------|---------|-------|
| 2026-12-10 | **En attente de validation** | Preuves : analyse identique à `main` ; suite `+1797 -1` (Kill, déjà en échec avant) ; `flutter build web` OK. **Web, en vrai** (`build/web` servi en local, Scryfall réel) : l'exemple de l'accueil ouvre l'Aperçu (8 lignes, 25 cartes, 3 jetons détectés), puis « Forger » donne 4 planches, 27 cartes, un PDF de 4 Mo, sans erreur en console ; captures dans `refs/multi-jeux/qa/` (purgées à la clôture P7, voir l'historique git avant la clôture). **macOS** : `flutter build macos --debug` OK, l'app démarre et tourne sans erreur (Impeller, VM Dart). Le parcours dans la fenêtre n'a pas été fait (pas d'outil pour la piloter). Reste à faire par Matéo : forger une decklist dans l'app macOS (upscale et mélange compris), et vérifier qu'un design perso enregistré avant EN-006 se recharge. |
| 2026-12-10 | **GO** | Essai de Matéo dans l'app macOS (`flutter run -d macos` depuis le worktree) : « c'est bon tout marche ». La forge Magic avec upscale, Mes designs et une carte en français se comportent comme avant. Clôture demandée par Matéo. |

## Hors scope

- Pokémon : parser PTCGL, TCGdex, langues, règle des artworks → **FT-112**.
- Le sélecteur de jeu à l'accueil et la mémorisation du jeu courant → FT-112
  (maquette requise).
- `token_print` (impression thermique) multi-jeux.
- Tout autre jeu (Yu-Gi-Oh, Riftbound, Lorcana…).
