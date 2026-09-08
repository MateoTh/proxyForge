---
id: FT-008
title: "Catalogue des impressions d'une carte — Scryfall unique=prints, variantes d'artwork, réécriture de la decklist"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-003]
evolves: ""
created: 2026-09-08
updated: 2026-09-08
started: 2026-09-08
completed: 2026-09-08
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-008 : Catalogue des impressions d'une carte

## Contexte

Décision produit du 2026-09-08 : avant de forger, l'utilisateur peut
**choisir l'artwork** de chaque carte (comme Archidekt). C'est un **pivot**
par rapport au brief (« pipeline déterministe, sans décision intermédiaire »,
consigné dans `agents/architecture/overview.md`), cadré ainsi : une étape
**Aperçu, avant Forger** (le pipeline reste d'un seul tenant), et le choix
**réécrit la ligne de decklist** (`(CMR) 136` → `(CMM) 641`) — donc parsing,
résolution, cache, upscale et ZIP ne changent pas, et le choix est persistant
dans le texte que l'utilisateur voit.

Ce chantier livre la partie **sans UI** : le port Scryfall des impressions, le
catalogue pur (variantes d'artwork, langues), la réécriture de decklist.
L'écran Aperçu est FT-009 (maquette requise : `refs/proxyforge/PROMPT-CLAUDE-DESIGN-apercu.md`).

Fait relevé le 2026-09-08 (Nadier's Nightblade, `oracle_id`
`391978f6-…`) : `/cards/search?q=oracleid:<id>&unique=prints` rend **6**
impressions en anglais, **37** avec `include_multilingual=true`, chacune avec
`set`, `collector_number`, `lang`, `printed_name` (hors anglais), `artist`,
`frame_effects`, `games`, `digital`, `released_at`, images. Le format de
decklist et `/cards/collection` **ne portent pas la langue** : V1 = artwork
seulement ; la langue est un chantier ultérieur (voir Hors scope).

## Objectif

`PrintingsGateway.printings(oracleId)` (données) ; `PrintingCatalog` (pur) :
variantes `(set, numéro)` triées, langues disponibles par variante,
impressions non imprimables exclues ; `rewriteDecklist` (pur) : remplace
l'extension et le numéro d'une carte dans le texte sans toucher au reste.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-008-printings-catalog.md` | Source de vérité |
| 2 | Décision produit | échange du 2026-09-08 (Aperçu avant Forger, réécriture de la decklist) | Intention |
| 3 | UX / maquette | `N/A` ici ; FT-009 | |
| 4 | Fixture | `test/fixtures/scryfall/printings_nadiers_nightblade.json` (réponse réelle, 37 impressions) | Contrat |
| 4 | Précédent | Archidekt (bande d'impressions par carte) | inspiration UX, pas de code |

## Référence design canonique / Contrat UI

`N/A` — aucune UI dans ce chantier.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| Requête | | `GET /cards/search?q=oracleid:<id>&unique=prints&order=released&dir=asc&include_multilingual=true` | UA, throttle, timeout, reprise **identiques** au gateway existant (même classe) | AC-1 |
| Réponse | `has_more` | `true` | suivre `next_page` jusqu'à épuisement ; résultats concaténés | AC-1 |
| Réponse | erreur 404 `not_found` (aucune impression) | | liste vide, pas d'erreur | AC-1 |
| Réponse | autre erreur | | `ScryfallError` comme FT-003 | AC-1 |
| `Printing` | champs | `set`, `setName`, `number`, `lang`, `name`, `printedName?`, `artist?`, `frameEffects`, `releasedAt`, `paper`, `digital`, `thumbnailUrl?` (`image_uris.normal`, ou `card_faces[0]` pour une DFC), `layout` | typé, immuable | AC-2 |
| Filtre | `games` | ne contient pas `paper` **ou** `digital == true` | exclue du catalogue (Arena/MTGO seulement : pas imprimable) | AC-3 |
| Filtre | image | aucune `image_uris` ni face avec image | exclue | AC-3 |
| `ArtworkVariant` | clé | `(set, number)` | une variante par impression physique ; `languages` = `lang → Printing` ; `primary` = `en` si présent, sinon première langue | AC-2 |
| `ArtworkVariant` | tri | **ordre Scryfall inversé** (`order=released&dir=asc` → la plus récente d'abord), sans retri : deux impressions d'une même extension partagent leur date, un retri par set/numéro les inverserait (`CMM 175` avant `CMM 641`) | AC-2 |
| `ArtworkVariant` | `isCurrent` | la variante dont `(set, number)` == la clé de la carte résolue | pour le badge « Sélectionnée » de FT-009 | AC-2 |
| `ResolvedCard` | `oracleId` | présent | nouveau champ (`card['oracle_id']`), requis pour interroger les impressions | AC-4 |
| `ResolvedCard` | `oracleId` | absent de la réponse | `null` → pas de catalogue possible pour cette carte (FT-009 affichera « Impressions indisponibles ») | AC-4 |
| `rewriteDecklist` | ligne complète dont la clé == cible | | `(SET) num` remplacés ; quantité, `x`, nom **tels qu'écrits**, espaces de bord conservés | AC-5 |
| `rewriteDecklist` | ligne simple (`1 Sol Ring`) dont la clé == cible | | devient `1 Sol Ring (C21) 263` | AC-5 |
| `rewriteDecklist` | plusieurs lignes de même clé | | toutes réécrites (elles désignent la même carte) | AC-5 |
| `rewriteDecklist` | lignes vides, commentaires, non reconnues, autres cartes | | inchangées, octet pour octet ; fins de ligne conservées | AC-5 |
| `rewriteDecklist` | set écrit | | en **majuscules** (convention des decklists), numéro tel que Scryfall le donne | AC-5 |
| Langue | | toute langue ≠ `en` | **hors V1** : présente dans `languages`, non exploitable par le pipeline (identifiants `/cards/collection` sans `lang`) | Hors scope |

## Persistance / offline

`N/A` — le choix vit dans le texte de la decklist (FT-002 champ de saisie).

## Critères d'acceptation

- [x] AC-1 Gateway : la requête est conforme (URL, paramètres, en-têtes) ; la fixture réelle donne 37 `Printing` ; une réponse `has_more` est suivie via `next_page` ; un 404 `not_found` donne `[]` ; les erreurs réseau se comportent comme FT-003.
- [x] AC-2 Catalogue : la fixture donne **6 variantes** triées de la plus récente à la plus ancienne (`PLST BLC-184`, `BLC 184`, `MH3 275`, `CMM 641`, `CMM 175`, `CMR 136`), `CMR 136` porte 9 langues et `primary` = `en`, `CMM 641` a `frameEffects` = `[inverted]` et `artist` = `Douglas Shuler`, `isCurrent` est vrai pour la clé `cmr-136`.
- [x] AC-3 Filtre : une impression `digital: true` ou sans `paper` dans `games`, ou sans image, n'apparaît pas.
- [x] AC-4 `ResolvedCard.oracleId` renseigné par `ScryfallResolver` (fixtures FT-003 : Lightning Bolt → `oracle_id` de la fixture) ; `null` si absent.
- [x] AC-5 Réécriture : `4x Nadier's Nightblade (CMR) 136` → `4x Nadier's Nightblade (CMM) 641` ; `1 Sol Ring` → `1 Sol Ring (C21) 263` ; lignes étrangères, commentaires, vides, `Sideboard` intacts ; `\r\n` conservés ; deux lignes de même clé toutes réécrites.
- [x] AC-6 Pureté : `domain/` sans `http` / `dart:io` / Flutter (garde FT-001).

## Cible de convergence

### Architecture cible

```
lib/features/forge/
├── domain/
│   ├── models/printing.dart            # Printing, ArtworkVariant
│   ├── models/resolved_card.dart       # + oracleId
│   ├── ports/printings_gateway.dart    # PrintingsGateway.printings(oracleId)
│   ├── printing_catalog.dart           # PrintingCatalog.build(printings, currentKey) → List<ArtworkVariant> (pur)
│   └── decklist_rewriter.dart          # rewriteDecklist(text, key, set, number) (pur)
├── data/
│   └── http_scryfall_gateway.dart      # implements ScryfallGateway, PrintingsGateway (pagination)
└── scryfall_resolver.dart              # oracleId
```

### Reliquats / dépréciations

- Aucun.

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| 1 | données | `http_scryfall_gateway.dart` | étendre (`printings`, pagination, 404 → `[]`) |
| 1 | domaine | `ports/printings_gateway.dart` | créer |
| 2,3 | domaine | `models/printing.dart`, `printing_catalog.dart` | créer |
| 4 | domaine | `models/resolved_card.dart`, `scryfall_resolver.dart` | étendre |
| 5 | domaine | `decklist_rewriter.dart` | créer |
| 1,2 | test | `test/fixtures/scryfall/printings_nadiers_nightblade.json` | ajouter (réponse réelle du 2026-09-08) |

### Décodage `Printing` (JSON → modèle)

| JSON | Champ |
|------|-------|
| `set`, `set_name`, `collector_number`, `lang`, `name`, `printed_name`, `artist`, `released_at` | `set`, `setName`, `number`, `lang`, `name`, `printedName`, `artist`, `releasedAt` (`DateTime`) |
| `frame_effects` (absent → `[]`) | `frameEffects` |
| `games` contient `paper` ; `digital` | `paper`, `digital` |
| `image_uris.normal`, sinon `card_faces[0].image_uris.normal` | `thumbnailUrl` |
| `layout` | `layout` |

## Précédents réutilisés

| Mécanisme | Précédent (fichier:lignes) | Réutilisé tel quel / étendu / aucun |
|-----------|----------------------------|--------------------------------------|
| UA, throttle, timeout, reprise, 4xx | `HttpScryfallGateway` (FT-003) | étendu d'une méthode, même politique |
| Regex de ligne | `DecklistParser._full` / `_simple` (FT-001) | réutilisées pour localiser `(SET) num` |
| `FaceExtractor` (image d'une DFC) | FT-001 | même règle pour la vignette |
| `CardKey` | FT-001 | tel quel |

## Scénarios BDD de cadrage

### Couche données — HttpScryfallGateway.printings

```gherkin
Feature: printings
  Scenario: AC-1 - Request shape and real decoding
    When printings("391978f6-0bbc-41e8-9246-f7d0e21c7900") runs against a MockClient replaying the fixture
    Then the request is GET https://api.scryfall.com/cards/search with q "oracleid:391978f6-…", unique prints, order released, dir asc, include_multilingual true, and the proxyforge User-Agent
    And 37 printings are returned, the first being CMR 136 en by Randy Vargas
  Scenario: AC-1 - Pagination
    Given a first page with has_more true and next_page P, and P answering has_more false
    Then both pages are concatenated and P was requested
  Scenario: AC-1 - Nothing found
    Given a 404 body {"object":"error","code":"not_found"}
    Then the result is []
```

### Couche domaine — PrintingCatalog

```gherkin
Feature: PrintingCatalog
  Scenario: AC-2 - Variants from the real fixture
    When build(printings, currentKey cmr-136) runs
    Then variants are [PLST BLC-184, BLC 184, MH3 275, CMM 641, CMM 175, CMR 136]
    And CMR 136 has 9 languages with primary en, CMM 641 has frameEffects [inverted] and artist Douglas Shuler
    And only CMR 136 isCurrent
  Scenario: AC-3 - Unprintable printings are excluded
    Given a digital-only printing (games [arena], digital true) and a printing without images
    Then neither yields a variant
```

### Couche domaine — rewriteDecklist

```gherkin
Feature: rewriteDecklist
  Scenario: AC-5 - Full line rewritten, everything else intact
    Given "Deck\r\n4x Nadier's Nightblade (CMR) 136\r\n1 Sol Ring (C21) 263\r\n# note\r\n"
    When rewriting key cmr-136 to (cmm, 641)
    Then the text is "Deck\r\n4x Nadier's Nightblade (CMM) 641\r\n1 Sol Ring (C21) 263\r\n# note\r\n"
  Scenario: AC-5 - Simple line gains set and number
    Given "1 Sol Ring" rewritten for key name-Sol Ring to (c21, 263)
    Then "1 Sol Ring (C21) 263"
  Scenario: AC-5 - Every line of the same key is rewritten
    Given "1 Sol Ring (C21) 263\n2 Sol Ring (C21) 263"
    Then both lines point to the new printing
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `http_scryfall_gateway.dart` | données | `http_scryfall_gateway_test.dart` (groupe printings) | 3 cas AC-1 |
| `printing_catalog.dart`, `models/printing.dart` | domaine | `test/features/forge/domain/printing_catalog_test.dart` | AC-2, AC-3 |
| `decklist_rewriter.dart` | domaine | `test/features/forge/domain/decklist_rewriter_test.dart` | 4 cas AC-5 |
| `scryfall_resolver.dart` | domaine | `scryfall_resolver_test.dart` | +1 cas AC-4 |
| `domain/**` | garde | `domain_purity_test.dart` | AC-6 |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests | Code | Preuves |
|----|------------|---------------|-------|------|---------|
| 1 | — | Gateway ×3 | `http_scryfall_gateway_test` | `http_scryfall_gateway.dart`, `printings_gateway.dart` | QA GO |
| 2,3 | — | Catalog ×2 | `printing_catalog_test` | `printing_catalog.dart`, `printing.dart` | QA GO |
| 4 | — | Resolver ×1 | `scryfall_resolver_test` | `resolved_card.dart`, `scryfall_resolver.dart` | QA GO |
| 5 | — | Rewriter ×3 | `decklist_rewriter_test` | `decklist_rewriter.dart` | QA GO |
| 6 | — | garde | `domain_purity_test` | — | QA GO |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|------------------|------------------------|
| 2026-09-08 | Brief : « aucune décision intermédiaire » | étape Aperçu **avant** Forger ; le pipeline reste d'un seul tenant | SoT architecture |
| 2026-09-08 | Spec P2 : tri « date décroissante puis set puis numéro » | ordre Scryfall inversé, sans retri (égalité de dates au sein d'une extension) | variantes, AC-2 |
| 2026-09-08 | Idée : choisir aussi la langue (annoncée le 2026-09-07 comme « bonus gratuit ») | **hors V1** : le format de decklist et `/cards/collection` ne portent pas la langue ; le modèle garde `languages` pour un chantier dédié | variantes, Hors scope |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| Langue non exploitable par le pipeline | `ArtworkVariant.languages` présent mais inerte | chantier « langue » : syntaxe `[fr]` en fin de ligne + `/cards/{set}/{num}/{lang}` dans le résolveur | |

## Validation finale / preuves

- [x] `dart format .`
- [x] `flutter analyze`
- [x] `flutter test`
- [x] Design canonique figé ou `N/A`
- [x] QA exécutée (dont un appel réel `printings` sur une autre carte, hors suite)

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-08 | GO | aucun — 6/6 ACs, 153 tests verts (5 catalogue, 4 réécriture, 4 gateway printings, 2 résolveur, garde), deux appels réels concluants dont une pagination de 23 pages, build macOS vert | `7c9ac33` |

### Preuves collées

```
$ dart format .
Formatted 99 files (0 changed) in 0.22 seconds.
$ flutter analyze
No issues found! (ran in 2.9s)
$ flutter test
00:04 +153: All tests passed!
$ flutter build macos --debug
✓ Built build/macos/Build/Products/Debug/proxyforge.app
```

Appels réels (tests jetables, non versionnés) :

```
Lightning Bolt  165 impressions (1 page), 67 variantes d'artwork, langues max 11, 1 694 ms
                9 impressions exclues (numériques / sans image) ; CURRENT = 2ED 162
                plus récentes : PLST CLB-187 (2026), SLZ 305 / 184 / 63 (2026, MSCHF), SLD 2579 (2026)
Forest          3 963 impressions, 865 variantes, 23 pages suivies via next_page, 44 444 ms
```

**Fait de cadrage pour FT-009** (issu du second appel) : un terrain de base
donne 865 variantes et 44 s de chargement en multilingue. L'écran Aperçu doit
donc : (1) charger les impressions **à la demande** (au clic), (2) demander
l'**anglais d'abord** (`include_multilingual=false`, ~6× moins de pages) et ne
charger les langues que sur demande, et/ou (3) plafonner avec un « Charger
plus ». À arbitrer dans la spec FT-009 ; le port `printings` gagnera alors un
paramètre `multilingual`.

## Hors scope

- **FT-009 — écran Aperçu** : grille des cartes résolues, bande d'impressions, badge « Sélectionnée », réécriture de la decklist à la sélection, vignettes ; maquette requise (`refs/proxyforge/PROMPT-CLAUDE-DESIGN-apercu.md`).
- Choix de la **langue** d'impression (voir dettes).
- Cache disque des vignettes (cache mémoire Flutter suffisant en FT-009).

## Artefacts temporaires

- `plans/printings/` : gitignored.
