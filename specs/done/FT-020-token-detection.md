---
id: FT-020
title: "Détection et résolution des jetons — all_parts Scryfall → cartes-jetons résolues (domaine pur)"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-003, FT-008]
evolves: "FT-003 (résolution Scryfall : nature et parties liées d'une carte)"
created: 2026-09-09
updated: 2026-09-09
started: 2026-09-09
completed: 2026-09-09
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-020 : Détection et résolution des jetons

## Contexte

Demande utilisateur du 2026-09-09 : **gérer les jetons** (tokens) — objets
créés par l'effet d'une carte, absents de la decklist, que l'utilisateur veut
imprimer avec son deck. Cadrage arbitré le même jour (ne pas rouvrir) :

- source : **détection automatique** via Scryfall **et** ajout manuel dans la
  decklist ;
- quantité proposée : **1 par jeton distinct**, ajustable à l'Aperçu ;
- périmètre : jetons **+ emblèmes + donjons + cartes d'aide** (The Ring…) ;
- place dans l'app : **section « Jetons » de l'Aperçu** (maquette requise —
  prompt `refs/proxyforge/PROMPT-CLAUDE-DESIGN-jetons.md`).

Le chantier est découpé en trois : **FT-020** (ce document) — le domaine pur
de détection et de résolution ; **FT-021** — intégration au pipeline (section
`// Jetons` de la decklist, orchestrateur, ordre d'impression, export) ;
**FT-022** — la section Jetons de l'Aperçu (UI, maquette).

Faits Scryfall relevés le 2026-09-09 (fixtures `test/fixtures/scryfall/`) :

- chaque objet carte porte `all_parts` : liste de `{id, component, name,
  type_line, uri}` ; les jetons stricts ont `component: "token"` ; les
  **emblèmes, donjons, The Ring et les checklists** sont des `combo_piece`,
  comme la carte elle-même et ses versions Alchemy (`A-…`, `digital`) ;
- les objets jeton ont `set_type: "token"`, `layout` `token` / `emblem` /
  `double_faced_token` / **`normal` pour un donjon**, un `oracle_id` partagé
  par toutes les impressions d'un même jeton (Treasure d'AFR et de 2X2 :
  même `oracle_id`) ;
- `/cards/collection` accepte l'identifiant `{"id": …}` ; `/cards/search?q=
  oracleid:` rend bien les impressions d'un jeton (97 pour Treasure) — le
  port `PrintingsGateway` marche donc tel quel pour changer l'illustration ;
- The Ring est un `double_faced_token` à deux faces : `FaceExtractor` le
  traite déjà (recto + verso).

Écart au script de référence : `proxyforge.py` ignore `all_parts` ; c'est une
extension, pas un écart de comportement sur les cartes.

## Objectif

1. La résolution d'une carte (FT-003) conserve désormais sa **nature**
   (`CardKind` : carte, jeton, emblème, donjon, aide) et ses **parties
   liées** (`RelatedPart`, depuis `all_parts`).
2. `TokenDetector.detect(resolved)` (pur) : les parties liées **à proposer**,
   distinctes par `id`, dans l'ordre de première apparition.
3. `ScryfallTokenResolver` (pur, sur `ScryfallGateway`) : parties → cartes
   résolues via `/cards/collection` par `id`, **dédoublonnées par
   `oracle_id`**, moins celles déjà dans la decklist.

Aucune UI, aucun changement de pipeline : le cubit et l'orchestrateur n'y
touchent pas encore (FT-021 / FT-022).

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-020-token-detection.md` | Source de vérité |
| 2 | Demande produit | cadrage du 2026-09-09 (§ Contexte) | Intention |
| 3 | UX / maquette | N/A (domaine) | |
| 4 | Refs | fixtures `test/fixtures/scryfall/parts_*.json`, `collection_tokens.json` | Réponses réelles |

## Référence design canonique (si UI)

`N/A` — domaine pur.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| `CardKind` | `set_type` / `layout` | `set_type` ≠ `token` **et** `layout` ∉ {token, double_faced_token, emblem} | `card` | AC-1 |
| `CardKind` | `layout` | `double_faced_token` avec `set_type: promo` (Human // Wolf) | extra → `token` | AC-1 |
| `CardKind` | `type_line` (objet `set_type: token`) | commence par `Emblem` (`Emblem — Elspeth`, `Emblem // Card`) | `emblem` | AC-1 |
| `CardKind` | `type_line` | commence par `Dungeon` | `dungeon` | AC-1 |
| `CardKind` | `type_line` | `Card` (checklist, aide) | `helper` | AC-1 |
| `CardKind` | `type_line` | autre (`Token Artifact — Treasure`, `Token Creature — Soldier`, `Token Creature — Dinosaur // Token Artifact — Treasure`) | `token` | AC-1 |
| `RelatedPart` | `all_parts` | absent / non liste | `parts = []` | AC-1 |
| `RelatedPart` | élément | sans `id` ou sans `name` (string) | ignoré | AC-1 |
| Détection | `component` | `token` | **proposé** | AC-2 |
| Détection | `component` | `combo_piece` et `type_line` commence par `Emblem` ou `Dungeon` | **proposé** (emblème, donjon, The Ring) | AC-2 |
| Détection | `component` | `combo_piece` autre (la carte elle-même, `A-…`, checklist `Card`, cartes liées), `meld_part`, `meld_result` | **exclu** | AC-2 |
| Détection | doublon | même `id` cité par deux cartes | une seule proposition, première apparition | AC-2 |
| Détection | ordre | | ordre des cartes résolues, puis ordre d'`all_parts` | AC-2 |
| `CardIdentifier` | `IdIdentifier` | `{"id": …}` | encodé / décodé par le gateway ; apparié par `card['id']` (`ScryfallCardMapper.matches`) | AC-3 |
| Résolution jetons | `oracle_id` | deux parties → même `oracle_id` (Treasure AFR / 2X2) | **une** carte, la première | AC-4 |
| Résolution jetons | `excludeOracleIds` | `oracle_id` déjà résolu par la decklist | **absent** (l'utilisateur l'a déjà écrit) | AC-4 |
| Résolution jetons | `not_found` | partie introuvable | ignorée en silence (c'est une suggestion) | AC-4 |
| Résolution jetons | sans image | faces vides | ignorée | AC-4 |
| Résolution jetons | clé | | `CardKey('<set>-<numéro>')` de l'impression rendue (même convention que l'Aperçu) | AC-4 |
| Résolution jetons | lots | > 75 parties | plusieurs appels de 75 | AC-4 |
| Résolution jetons | `ScryfallError` | | propagé (l'appelant décide) | AC-4 |
| `ScryfallResolver` | `kind` / `parts` | | renseignés depuis le JSON ; comportement FT-003 inchangé | AC-5 |

## Critères d'acceptation

- [x] AC-1 `ScryfallCardMapper` (pur) : `kindOf` — Lightning Bolt → `card` ;
  Treasure `tafr 15` → `token` ; `Elspeth, Sun's Champion Emblem` → `emblem` ;
  `Dungeon of the Mad Mage` (layout `normal`, `set_type token`) → `dungeon` ;
  `The Ring // The Ring Tempts You` (`Emblem // Card`) → `emblem` ; `Innistrad
  Checklist` (`Card`) → `helper` ; `Human // Wolf` (`double_faced_token.json`) → `token`. `partsOf` — Prosperous Innkeeper → 2 parties
  (`token` Treasure `a3a684b7…`, `combo_piece` lui-même) ; Bolt (sans
  `all_parts`) → `[]` ; élément sans `id` → ignoré.
- [x] AC-2 `TokenDetector.detect` sur {Innkeeper, Raise the Alarm, Elspeth,
  Cloister Gargoyle, Frodo, Delver} résolus (dans cet ordre) → ids, dans
  l'ordre : Treasure `a3a684b7…`, Soldier `23b4c4d7…`, Elspeth Emblem
  `dffbc23b…`, Soldier `3a14b1a7…` (ordre d'`all_parts` d'Elspeth : emblème
  avant jeton), Dungeon of the Mad Mage `6f509dbe…`, Lost Mine `59b11ff8…`,
  Tomb of Annihilation `70b284bd…`, The Ring `7215460e…` ; **ni**
  Innistrad Checklist, **ni** `A-Cloister Gargoyle`, **ni** les cartes
  elles-mêmes. Deux cartes citant le même `id` → une proposition. Sans
  parties → `[]`.
- [x] AC-3 `IdIdentifier('abc')` : `HttpScryfallGateway.collection` envoie
  `{"identifiers":[{"id":"abc"}]}` ; un `not_found` `{"id":"abc"}` est décodé
  en `IdIdentifier('abc')` ; `ScryfallCardMapper.matches(IdIdentifier, card)`
  apparie par `card['id']` (partagé par les deux résolveurs).
- [x] AC-4 `ScryfallTokenResolver.resolve` avec les 7 parties de
  `collection_tokens.json` (Treasure ×2 ids, Soldier, Emblème, Donjon, The
  Ring, Checklist) → **un** appel `collection` de 7 `IdIdentifier` ; **6**
  cartes dans l'ordre : `tafr-15` Treasure (`token`), `tmkc-3` Soldier
  (`token`), `tcmm-80` (`emblem`), `tafr-20` (`dungeon`), `tltr-H13` The Ring
  (`emblem`, **2 faces**), `tisd-13` Checklist (`helper`) ; `oracleId`,
  `thumbnailUrl`, `set`, `number`, `borderColor` renseignés.
  `excludeOracleIds: {oracle de Treasure}` → 5 cartes, sans Treasure. Partie
  dont l'id n'est pas dans `data` → absente. 80 parties → 2 appels (75 + 5).
  `ScryfallNetworkError` du gateway → propagée. `[]` → aucun appel, `[]`.
- [x] AC-5 `ScryfallResolver` : Bolt résolu → `kind == card`, `parts` = ses 4
  `combo_piece` (aucun `token`) ;
  Innkeeper résolu → `parts.length == 2` ; tous les tests FT-003 existants
  restent verts ; `domain_purity_test` vert (aucun import interdit).

## Cible de convergence

### Architecture cible

- `domain/models/related_part.dart` : `RelatedPart {id, name, typeLine,
  component}` (Equatable) + `enum CardKind {card, token, emblem, dungeon,
  helper}` avec `bool get isExtra => this != card`.
- `domain/models/resolved_card.dart` : `+ kind` (défaut `card`), `+ parts`
  (défaut `[]`).
- `domain/models/card_identifier.dart` : `+ IdIdentifier(id)`.
- `domain/scryfall_card_mapper.dart` : `abstract final class
  ScryfallCardMapper { static CardKind kindOf(json); static List<RelatedPart>
  partsOf(json); static Uri? thumbnailOf(json); static ResolvedCard?
  toResolved(json, {required CardKey key, required FaceExtractor faces, String?
  fallbackName}) }` — factorise `_thumbnail` et la construction de
  `ResolvedCard` aujourd'hui dans `ScryfallResolver`.
- `domain/token_detector.dart` : `TokenDetector.detect(Iterable<ResolvedCard>)
  → List<RelatedPart>`.
- `domain/ports/token_resolver.dart` : `abstract interface class TokenResolver
  { Future<List<ResolvedCard>> resolve(List<RelatedPart> parts, {Set<String>
  excludeOracleIds}) }`.
- `domain/scryfall_token_resolver.dart` : `ScryfallTokenResolver implements
  TokenResolver` (gateway, faces, batchSize 75).
- `data/http_scryfall_gateway.dart` : encode / décode `IdIdentifier`.
- `domain/scryfall_resolver.dart` : utilise le mapper ; apparie
  `IdIdentifier`.

### Reliquats / dépréciations

- Câblage (`composition_root`), cubit, orchestrateur, parser : FT-021.

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| 1 | domain | `models/related_part.dart` | créer |
| 1, 5 | domain | `models/resolved_card.dart` | `kind`, `parts` |
| 1 | domain | `scryfall_card_mapper.dart` | créer |
| 2 | domain | `token_detector.dart` | créer |
| 3 | domain | `models/card_identifier.dart` | `IdIdentifier` |
| 3 | data | `http_scryfall_gateway.dart` | encode / décode `id` |
| 5 | domain | `scryfall_resolver.dart` | mapper (appariement partagé) |
| 4 | domain | `ports/token_resolver.dart`, `scryfall_token_resolver.dart` | créer |

## Précédents réutilisés

| Mécanisme | Précédent | Réutilisé |
|-----------|-----------|-----------|
| Résolution par lots de 75 + appariement par identifiant | `scryfall_resolver.dart` | étendu (mapper partagé, id) |
| Faces depuis `layout` | `face_extractor.dart` | tel quel |
| Vignette racine ou première face | `scryfall_resolver.dart:_thumbnail`, `printing.dart:_thumbnail` | déplacé dans le mapper |
| Fixtures réelles, gateway scriptée | `scryfall_resolver_test.dart:FakeGateway` | tel quel |

## Scénarios BDD de cadrage

```gherkin
Feature: Détection des jetons

  Scenario: AC-2 - Les jetons, emblèmes et donjons d'un deck sont proposés une fois chacun
    Given Innkeeper, Raise the Alarm, Elspeth, Cloister Gargoyle, Frodo et Delver résolus
    When je détecte les parties à proposer
    Then j'obtiens Treasure, deux Soldier distincts, l'emblème d'Elspeth, trois donjons et The Ring
    And ni la checklist Innistrad, ni A-Cloister Gargoyle, ni les cartes elles-mêmes

Feature: Résolution des jetons

  Scenario: AC-4 - Deux Treasure d'extensions différentes donnent un seul jeton
    Given les parties Treasure (AFR) et Treasure (2X2), même oracle_id
    When je résous les jetons
    Then j'obtiens un seul Treasure, celui d'AFR

  Scenario: AC-4 - Un jeton déjà écrit dans la decklist n'est pas reproposé
    Given l'oracle_id de Treasure exclu
    When je résous les jetons
    Then Treasure est absent du résultat
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `scryfall_card_mapper.dart` | domaine | `test/features/forge/domain/scryfall_card_mapper_test.dart` | 7 natures, parties, sans `all_parts`, élément invalide |
| `token_detector.dart` | domaine | `test/features/forge/domain/token_detector_test.dart` | ordre, exclusions, doublon d'id, vide |
| `scryfall_token_resolver.dart` | domaine | `test/features/forge/domain/scryfall_token_resolver_test.dart` | 7 → 6, exclusion oracle, not_found, lots, erreur, vide |
| `http_scryfall_gateway.dart` | data | `test/features/forge/data/http_scryfall_gateway_test.dart` | encodage / décodage `id` |
| `scryfall_resolver.dart` | domaine | `test/features/forge/domain/scryfall_resolver_test.dart` | `kind`, `parts`, appariement par id |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Scénarios BDD | Tests unitaires | Code | Preuves |
|----|---------------|-----------------|------|---------|
| 1 | — | mapper_test | `scryfall_card_mapper.dart`, `related_part.dart` | QA |
| 2 | Détection | token_detector_test | `token_detector.dart` | QA |
| 3 | — | gateway_test, resolver_test | `card_identifier.dart`, gateway, resolver | QA |
| 4 | Résolution ×2 | token_resolver_test | `scryfall_token_resolver.dart`, port | QA |
| 5 | — | resolver_test, purity | `scryfall_resolver.dart`, `resolved_card.dart` | QA |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| | | | |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| Soldier 1/1 de Raise the Alarm et d'Elspeth : deux `id`, `oracle_id` peut-être distinct (vigilance ou non) → deux propositions légitimes ; si identique, dédoublonné | AC-4 | — | |

## Validation finale / preuves

- [x] `dart format .`
- [x] `flutter analyze`
- [x] `flutter test`
- [x] Design canonique `N/A`
- [x] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-09 | GO | aucun — 5/5 ACs, 277 tests verts (+21), analyze clean, build macOS vert | `dda791f` |

### Preuves collées

```
$ dart format lib test
Formatted 137 files (0 changed) in 0.26 seconds.
$ flutter analyze
No issues found! (ran in 3.4s)
$ flutter test --timeout 30s
00:06 +277: All tests passed!
$ flutter build macos --debug
✓ Built build/macos/Build/Products/Debug/proxyforge.app
```

Faits relevés en écrivant les tests : Lightning Bolt porte quatre
`combo_piece` (cartes qui le citent), Kambal cite un jeton `Copy` — la
détection ne doit jamais supposer qu'une carte « normale » est sans parties.
`Human // Wolf` est un `double_faced_token` d'extension **promo**
(`set_type: promo`) : c'est le layout qui le classe jeton.

## Hors scope

Section `// Jetons` du parser, orchestrateur, ordre d'impression, export
decklist (FT-021) ; UI Aperçu (FT-022) ; quantité par carte créatrice ;
recherche de jeton dans l'app.

## Artefacts temporaires

- fixtures `parts_*.json`, `collection_tokens.json` : **canoniques**, restent
  dans `test/fixtures/scryfall/`.
