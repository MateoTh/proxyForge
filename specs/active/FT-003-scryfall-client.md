---
id: FT-003
title: "Résolution Scryfall — lots de 75, appariement par identifiant, rate limit, reprise, faces"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-001, FT-002]
evolves: ""
created: 2026-09-07
updated: 2026-09-07
started: 2026-09-07
completed: 2026-09-07
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-003 : Résolution Scryfall

## Contexte

Étape 2 du pipeline. Le script (`resolve`, l. 165-203) apparie la réponse
**par position** (`zip(batch, data)`) : dès qu'une carte est `not_found`,
`data` est plus court et toutes les cartes suivantes reçoivent la mauvaise
image. La fixture réelle `test/fixtures/scryfall/collection_with_not_found.json`
(5 identifiants → 3 `data`, 2 `not_found`) le prouve. Arbitrage utilisateur
(EN-000) : **corriger dans le port**. Le brief impose aussi : 75 identifiants
par requête, User-Agent explicite, ~100 ms entre requêtes, une résolution par
carte unique (`set-numéro`).

## Objectif

Un `CardResolver` réel : dédoublonne par `CardKey`, découpe en lots de 75,
interroge `/cards/collection` via un port HTTP, **apparie chaque carte
renvoyée à son identifiant**, extrait les faces (FT-001), remonte les
introuvables et la progression. Le client HTTP (données) porte User-Agent,
rate limit, timeout et reprise. Le pipeline provisoire enchaîne parsing +
résolution avant d'échouer, pour que l'app montre le client à l'œuvre.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-003-scryfall-client.md` | Source de vérité |
| 2 | Brief | `refs/proxyforge/PORTAGE.md` § 2 | Contraintes Scryfall |
| 3 | UX / maquette | FT-002 : étape 2 « U cartes uniques, lot i/n », section « Introuvables sur Scryfall », erreur « Scryfall injoignable » | copy figée |
| 4 | Script | `proxyforge.py` `resolve` (l. 165-203), `HEADERS`, `RATE_LIMIT_S`, `CHUNK` | référence, sauf l'appariement |
| 4 | Fixtures | `test/fixtures/scryfall/*.json` | réponses réelles |

## Référence design canonique / Contrat UI

`N/A` — aucun écran nouveau (FT-002).

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| `CardIdentifier` | | `SetNumberIdentifier(set, number)` | depuis une entrée complète ; `set` minuscule ; JSON `{"set","collector_number"}` | AC-1, AC-6 |
| `CardIdentifier` | | `NameIdentifier(name)` | depuis une entrée simple ; JSON `{"name"}` | AC-1, AC-6 |
| Entrées | doublons | même `CardKey` | **un seul** identifiant ; toutes les entrées partagent la carte résolue | AC-1 |
| Lot | taille | > 75 identifiants | découpage en lots de 75, ordre conservé ; progression `(uniques, i, n)` **avant** chaque lot | AC-2 |
| Appariement | `SetNumberIdentifier` | | carte dont `set` == set (insensible à la casse) **et** `collector_number` == number (insensible à la casse) | AC-3 |
| Appariement | `NameIdentifier` | | carte dont `name` ou l'un des `card_faces[].name` == name, insensible à la casse et aux espaces de bord | AC-4 |
| Appariement | carte renvoyée sans identifiant correspondant | | ignorée | AC-3 |
| Appariement | identifiant sans carte **ni** entrée `not_found` | | traité comme introuvable (défensif) | AC-3 |
| `not_found` | | présent | `NotFoundCard(name de l'entrée, set, number)` — le nom vient de la decklist (Scryfall ne le connaît pas) | AC-3 |
| Carte trouvée | faces (FT-001) | `[]` (aucune image) | comptée **introuvable** (« carte ignorée dans le ZIP » — copy FT-002 exacte) ; écart consigné : le script la jetait en silence | AC-5 |
| Carte trouvée | nom | `name` Scryfall | nom canonique retenu (le script fait pareil) | AC-1 |
| HTTP | méthode / URL | `POST https://api.scryfall.com/cards/collection` | corps `{"identifiers": [...]}` ; `User-Agent: proxyforge/<version> (usage perso, impression proxy)`, `Accept: application/json`, `Content-Type: application/json` | AC-6 |
| HTTP | intervalle | < 120 ms depuis la requête précédente | attente du reliquat (horloge et attente **injectées**) | AC-7 |
| HTTP | réponse | 2xx | décodée : `data` (cartes), `not_found` (identifiants) | AC-6 |
| HTTP | réponse | 5xx, erreur réseau (`SocketException`, `http.ClientException`), timeout 30 s | **reprise** : jusqu'à 3 tentatives ; épuisées → `ScryfallNetworkError(attempts: 3, timeoutSeconds: 30)` | AC-8 |
| HTTP | réponse | 4xx | **pas de reprise** → `ScryfallRejected(status, details)` (`details` du JSON d'erreur Scryfall si présent) | AC-8 |
| Erreurs | propagation | | le résolveur ne les avale pas ; le pipeline (provisoire ici, FT-007 ensuite) mappe `ScryfallNetworkError` → `ForgeFailure.ScryfallUnreachable(3, 30)`, `ScryfallRejected` → `ScryfallUnreachable` aussi (même carte d'erreur, cause dans les logs) — pas de nouvelle copy | AC-9 |
| Pipeline provisoire | | parse OK | `ParseCompleted` → `ResolveProgress`… → `ResolveCompleted(notFound)` → `Failed(PipelineUnavailable)` | AC-9 |
| Pipeline provisoire | | résolution en erreur | `Failed(ScryfallUnreachable(3, 30))` | AC-9 |
| Sandbox macOS | réseau | | entitlement `com.apple.security.network.client` (Debug + Release) | AC-10 |

## Persistance / offline

`N/A` (le cache des images est FT-004).

## Critères d'acceptation

- [x] AC-1 Dédoublonnage : 4× et 1× la même carte → **un** identifiant ; le résultat porte une carte par `CardKey`, avec le nom canonique Scryfall.
- [x] AC-2 Lots : 160 uniques → 3 requêtes (75, 75, 10), progression `(160,1,3)`, `(160,2,3)`, `(160,3,3)`.
- [x] AC-3 Appariement : sur `[A, B, C]` avec `data = [A, C]`, `not_found = [B]`, C reçoit **sa** carte et B est introuvable avec le nom de la decklist ; une carte renvoyée sans identifiant est ignorée ; un identifiant sans carte ni `not_found` est introuvable.
- [x] AC-4 Par nom : `NameIdentifier('delver of secrets')` apparie la carte `Delver of Secrets // Insectile Aberration` via le nom de face.
- [x] AC-5 Sans image : une carte trouvée sans `image_uris` exploitables est comptée introuvable ; une transform donne 2 faces.
- [x] AC-6 Requête : URL, en-têtes, corps JSON conformes ; réponse réelle (`collection_with_not_found.json`) décodée en 3 cartes + 2 introuvables typés.
- [x] AC-7 Rate limit : deux requêtes consécutives → attente du reliquat de 120 ms ; aucune attente si l'intervalle est déjà écoulé.
- [x] AC-8 Reprise : 2 échecs réseau puis succès → 3 tentatives, résultat rendu ; 3 échecs → `ScryfallNetworkError(3, 30)` ; 5xx repris ; 4xx → `ScryfallRejected` sans reprise ; timeout 30 s compté comme échec.
- [x] AC-9 Pipeline provisoire : enchaîne parsing puis résolution (événements FT-002) avant `PipelineUnavailable` ; mappe les erreurs Scryfall en `ScryfallUnreachable(3, 30)`.
- [x] AC-10 Câblage : `composition_root` construit `HttpScryfallGateway(http.Client())` → `ScryfallResolver` → pipeline provisoire ; entitlement réseau ajouté ; garde de pureté verte (`http` reste en `data/`).

## Cible de convergence

### Architecture cible

```
lib/features/forge/
├── domain/
│   ├── models/card_identifier.dart     # sealed + extension DeckEntry.identifier
│   ├── models/resolved_card.dart       # ResolvedCard, ResolveResult
│   ├── models/scryfall_error.dart      # sealed ScryfallError : NetworkError, Rejected
│   ├── ports/scryfall_gateway.dart     # CollectionResponse + ScryfallGateway.collection(ids)
│   ├── ports/card_resolver.dart        # CardResolver.resolve(entries, onProgress)
│   └── scryfall_resolver.dart          # ScryfallResolver implements CardResolver (pur)
├── data/
│   ├── http_scryfall_gateway.dart      # http, UA, rate limit, timeout, reprise, JSON
│   └── provisional/unavailable_pipeline.dart  # + résolution réelle
lib/app/composition_root.dart
macos/Runner/{DebugProfile,Release}.entitlements  # network.client
```

### Reliquats / dépréciations

- `UnavailablePipeline` reste provisoire (dette FT-002) mais couvre désormais
  les étapes 1–2 ; FT-007 le remplace.

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| 1–5 | domaine | `scryfall_resolver.dart`, `models/card_identifier.dart`, `models/resolved_card.dart`, `models/scryfall_error.dart`, `ports/scryfall_gateway.dart`, `ports/card_resolver.dart` | créer |
| 6–8 | données | `data/http_scryfall_gateway.dart` | créer |
| 9 | données | `data/provisional/unavailable_pipeline.dart` | étendre |
| 10 | app | `composition_root.dart`, entitlements | câbler |
| 8 | test | `pubspec.yaml` | `fake_async` en **dev_dependency** (déjà transitive via `flutter_test`, rendue directe pour le test de timeout — hors EN-000, dev seulement) |

### Constantes (script → Dart)

| Script | Dart |
|--------|------|
| `CHUNK = 75` | `ScryfallResolver.batchSize = 75` |
| `RATE_LIMIT_S = 0.12` | `HttpScryfallGateway.minInterval = 120 ms` |
| `timeout=30` | `timeout = 30 s` |
| `HEADERS` | `User-Agent: proxyforge/0.1 (usage perso, impression proxy)`, `Accept: application/json` |
| — | `maxAttempts = 3`, pause 500 ms entre tentatives |

## Précédents réutilisés

| Mécanisme | Précédent (fichier:lignes) | Réutilisé tel quel / étendu / aucun |
|-----------|----------------------------|--------------------------------------|
| Dédoublonnage par clé, lots de 75, identifiants set/num ou name | `proxyforge.py:165-203` | étendu : appariement par identifiant (correction), progression |
| `extract_faces` | `FaceExtractor` (FT-001) | tel quel |
| Port pur + adaptateur I/O injectable | FT-005 (`FileProbe` / `IoFileProbe`) | pattern |
| `UnrecognizedLine` / `NotFoundCard` | FT-001 / FT-002 | tel quel |

## Scénarios BDD de cadrage

### Couche domaine — ScryfallResolver (gateway factice)

```gherkin
Feature: ScryfallResolver

  Scenario: AC-1 - Duplicates are resolved once and get the canonical name
    Given entries "4 Lightning Bolt (2ED) 162" and "1 lightning bolt (2ED) 162"
      and a gateway answering the real normal.json card
    When resolve runs
    Then the gateway received exactly one identifier {set 2ed, number 162}
    And the result has one card for key "2ed-162" named "Lightning Bolt" with one face

  Scenario: AC-2 - 160 unique cards go out in three batches with progress
    Given 160 entries with distinct numbers
    When resolve runs
    Then the gateway received batches of 75, 75 and 10 identifiers in order
    And onProgress was called with (160,1,3), (160,2,3), (160,3,3)

  Scenario: AC-3 - Not-found in the middle does not shift the following cards
    Given entries A (otj 211 "Kambal"), B (pmid 999zz "Slaughter Specialist"), C (2ed 162 "Lightning Bolt")
      and a gateway answering data [Kambal card, Bolt card], not_found [pmid 999zz]
    When resolve runs
    Then "2ed-162" is Lightning Bolt (not Kambal's data) and notFound is [NotFoundCard("Slaughter Specialist", pmid, 999zz)]

  Scenario: AC-3 - Unmatched response card is ignored, unanswered identifier is not found
    Given entries A and B, a gateway answering only an unrelated card and an empty not_found
    Then A and B are both not found and nothing is resolved

  Scenario: AC-4 - Name identifier matches through a face name
    Given entry "1 delver of secrets" (no set) and the transform.json card
    Then the entry resolves to key "name-delver of secrets" with two faces

  Scenario: AC-5 - A found card without images counts as not found
    Given the normal.json card stripped of image_uris
    Then the entry is in notFound and resolved is empty

  Scenario: AC-8 - Gateway errors propagate untouched
    Given a gateway throwing ScryfallNetworkError(3, 30)
    Then resolve throws that same error
```

### Couche données — HttpScryfallGateway (MockClient)

```gherkin
Feature: HttpScryfallGateway

  Scenario: AC-6 - Request shape and real response decoding
    When collection([SetNumber(2ed,162), SetNumber(pmid,999zz), SetNumber(otj,211), Name("Sol Ring"), Name("Carte Qui N Existe Pas")]) runs
      against a MockClient replaying collection_with_not_found.json
    Then the request is POST https://api.scryfall.com/cards/collection with the three headers
    And the body is {"identifiers":[{"set":"2ed","collector_number":"162"},…,{"name":"Sol Ring"},…]}
    And the response has 3 cards and notFound [SetNumber(pmid,999zz), Name("Carte Qui N Existe Pas")]

  Scenario: AC-7 - Rate limit between consecutive requests
    Given a fake clock at t0 and a recording delay
    When two requests run back to back (second at t0 + 20 ms)
    Then delay was asked for 100 ms before the second request
    When a third request runs at t0 + 500 ms
    Then no delay was asked

  Scenario: AC-8 - Retries and give-up
    Given a client failing twice with SocketException then succeeding
    Then collection returns the response after 3 attempts
    Given a client failing three times
    Then collection throws ScryfallNetworkError(attempts 3, timeoutSeconds 30)
    Given a client answering 503 then 200
    Then collection succeeds on the second attempt
    Given a client answering 400 with {"details":"..."}
    Then collection throws ScryfallRejected(400, details) after a single request
    Given a client that never answers (fakeAsync)
    Then after 3 × 30 s collection throws ScryfallNetworkError(3, 30)
```

### Couche données — UnavailablePipeline

```gherkin
Feature: UnavailablePipeline with resolution

  Scenario: AC-9 - Parse then resolve then honest failure
    Given a decklist with 2 recognized lines and a fake resolver reporting one not-found and one progress tick
    Then the events are ParseCompleted(2, cards), ResolveProgress(2,1,1), ResolveCompleted([notFound]), Failed(PipelineUnavailable)

  Scenario: AC-9 - Scryfall error becomes ScryfallUnreachable
    Given a fake resolver throwing ScryfallNetworkError(3, 30)
    Then the events end with Failed(ScryfallUnreachable(3, 30))
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `scryfall_resolver.dart` + modèles | domaine | `test/features/forge/domain/scryfall_resolver_test.dart` | 7 scénarios AC-1..5, 8 |
| `http_scryfall_gateway.dart` | données | `test/features/forge/data/http_scryfall_gateway_test.dart` | 7 cas AC-6..8 |
| `unavailable_pipeline.dart` | données | `test/features/forge/data/unavailable_pipeline_test.dart` | 3 cas AC-9 (+ « aucune carte ») |
| `domain/**` | garde | `domain_purity_test.dart` | AC-10 |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests | Code | Preuves |
|----|------------|---------------|-------|------|---------|
| 1–5 | FT-002 (étape 2, introuvables) | Resolver ×6 | `scryfall_resolver_test` | `scryfall_resolver.dart`, modèles, ports | QA GO |
| 6–8 | — | Gateway ×3 | `http_scryfall_gateway_test` | `http_scryfall_gateway.dart`, `scryfall_error.dart` | QA GO |
| 9 | FT-002 (erreur Scryfall) | Pipeline ×2 | `unavailable_pipeline_test` | `unavailable_pipeline.dart` | QA GO |
| 10 | — | garde | `domain_purity_test` | `composition_root.dart`, entitlements | QA GO |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-09-07 | Script : `zip(batch, data)` positionnel | appariement par identifiant (set+numéro / nom ou nom de face) | AC-3, AC-4 |
| 2026-09-07 | Script : carte sans image jetée en silence (`entries = [e for e if e.faces]`) | comptée introuvable, visible dans les avertissements | AC-5 |
| 2026-09-07 | Script : `raise_for_status()` sans reprise | 3 tentatives sur réseau/5xx/timeout, aucune sur 4xx | AC-8 |
| 2026-09-07 | Pipeline provisoire = parsing seul | parsing + résolution réelle avant `PipelineUnavailable` | AC-9 |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| `ScryfallRejected` affiché comme « Scryfall injoignable » (copy FT-002 réutilisée) | AC-9 | copy dédiée si le cas se présente réellement (4xx = corps malformé = bug) | |
| Version dans le User-Agent codée `0.1` | — | lire `pubspec` via `package_info_plus` si l'app est distribuée | |

## Validation finale / preuves

- [x] `dart format .`
- [x] `flutter analyze`
- [x] `flutter test`
- [x] Design canonique figé ou `N/A`
- [x] QA exécutée (dont un appel **réel** à Scryfall depuis le gateway, hors suite de tests)

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-07 | GO | aucun — 10/10 ACs, 96 tests verts (7 résolveur, 7 gateway dont timeout `fakeAsync`, 4 pipeline provisoire, garde de pureté), appel réel Scryfall concluant, build macOS debug vert avec l'entitlement réseau | `31649af` |

### Preuves collées

```
$ dart format .
Formatted 72 files (0 changed) in 0.17 seconds.
$ flutter analyze
No issues found! (ran in 3.1s)
$ flutter test
00:02 +96: All tests passed!
$ flutter build macos --debug
✓ Built build/macos/Build/Products/Debug/proxyforge.app
```

Appel réel (test jetable, `ScryfallResolver` + `HttpScryfallGateway` + `http.Client`, non versionné) — 5 entrées dont un introuvable **au milieu** :

```
PROGRESS 5 uniques, lot 1/1
RESOLVED 2ed-162 → Lightning Bolt (1 face)
RESOLVED otj-211 → Kambal, Profiteering Mayor (1 face)        ← pas décalée par l'introuvable
RESOLVED name-Delver of Secrets → Delver of Secrets // Insectile Aberration (2 faces)
RESOLVED c21-336 → Adrix and Nev, Twincasters (1 face)       ← nom canonique anglais (comme le script)
NOTFOUND (pmid) 999zz — Slaughter Specialist
ELAPSED 555 ms
```

Fait relevé pour FT-006 : une decklist française produit des noms de fichiers
**anglais** (nom canonique Scryfall), comme le script. À arbitrer au cadrage du
nommage (garder le nom de la decklist ? le nom Scryfall ? réglage ?).

## Hors scope

- Téléchargement des PNG, cache disque → FT-004.
- ZIP → FT-006 ; orchestrateur réel, upscale → FT-007.

## Artefacts temporaires

- `plans/scryfall-client/` : gitignored.
