---
id: FT-001
title: "Parsing de la decklist et extraction des faces (domaine pur)"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [EN-000]
evolves: ""
created: 2026-09-07
updated: 2026-09-07
started: 2026-09-07
completed: 2026-09-07
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-001 : Parsing de la decklist et extraction des faces (domaine pur)

## Contexte

Les étapes 1 (parse) et 3 (faces) du script de référence concentrent les
pièges signalés par le brief : numéros de collection non numériques (`★`,
`†`, `122p`, `12a`), `x` optionnel, et la règle « c'est `layout` qui décide,
pas `card_faces` » dont la violation produit des doublons dans le ZIP. Ces deux
étapes sont **pures** (aucune I/O), donc portables et testables avant toute
maquette et avant tout client réseau.

## Objectif

Un module `features/forge/domain/` qui, sans Flutter ni `dart:io` ni `http` :

1. transforme le texte d'une decklist en entrées typées + liste des lignes
   rejetées ;
2. calcule la clé d'unicité d'une entrée ;
3. transforme un objet carte Scryfall (JSON décodé) en liste de faces
   imprimables.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-001-parser-faces.md` | Source de vérité exécutable |
| 2 | Brief | `refs/proxyforge/PORTAGE.md` § 1, § 3 | Contraintes à préserver |
| 3 | UX / maquette | `N/A` | Pas d'UI dans ce chantier |
| 4 | Script de référence | `refs/proxyforge/proxyforge.py` (`LINE_RE`, `LINE_RE_SIMPLE`, `parse_decklist`, `slug`, `Entry.key`, `extract_faces`) | Comportement de référence ; écarts consignés au journal de pivot |

## Référence design canonique (si UI)

`N/A` — domaine pur.

## Contrat UI / copy / responsive (si UI)

`N/A`.

## Invariants de cohérence (si UI)

`N/A`.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| Ligne | forme | `<qty> x? <nom> (<SET>) <num>` | entrée complète ; `SET` → minuscules ; `num` tel quel | AC-1 |
| Ligne | forme | `<qty> x? <nom>` | entrée simple (`setCode` / `number` nuls) | AC-2 |
| Ligne | forme | vide / espaces | ignorée **silencieusement** | AC-3 |
| Ligne | forme | commence par `#` ou `//` | commentaire, ignorée silencieusement | AC-3 |
| Ligne | forme | en-tête de section (`Deck`, `Sideboard`, `Commander`…) | **non reconnue, remontée** — comme le script (pas de liste blanche inventée ; réarbitrable) | AC-4 |
| Ligne | forme | autre (pas de quantité en tête, `qty` = 0) | non reconnue, remontée avec son numéro de ligne et son texte brut | AC-4 |
| Ligne | `qty` | `0` | **rejetée** (non reconnue) — écart avec le script, cf. journal | AC-4 |
| Ligne | `x` | présent / absent, collé ou séparé | équivalent ; ne fait jamais partie du nom | AC-1 |
| Ligne | `num` | lettres, chiffres, `-`, `★` (U+2605), `†` (U+2020), lettres non ASCII | accepté tel quel, jamais converti en entier | AC-1 |
| Ligne | `SET` | 2 à 6 caractères `[A-Za-z0-9_]` | accepté, minuscules | AC-1 |
| Entrée | clé | `setCode` + `number` présents | `"<set>-<num>"` | AC-5 |
| Entrée | clé | absents | `"name-<slug(nom)>"` | AC-5 |
| Carte Scryfall | `layout` | `transform`, `modal_dfc`, `double_faced_token`, `reversible_card` | **deux faces** : `card_faces[i].image_uris`, `front` puis `back` | AC-6 |
| Carte Scryfall | `layout` | `split`, `adventure`, `flip`, `aftermath` | **une face** depuis `image_uris` racine, malgré `card_faces`. `aftermath` est un layout historique : au 2026-09-07 Scryfall renvoie `split` pour *Dusk // Dawn* et `layout:aftermath` ne retourne aucune carte — conservé par défense, la fixture `aftermath.json` porte donc `layout: split` | AC-7 |
| Carte Scryfall | `layout` | `meld` | une face racine (le verso meld est un objet distinct, hors `card_faces`) — exclusion explicite | AC-7 |
| Carte Scryfall | `layout` | toute autre valeur (`normal`, `saga`, `leveler`, `class`, `token`, `emblem`, inconnue…) | une face racine | AC-7 |
| Carte Scryfall | `layout` | absent | traité comme « autre » (une face racine) — pas de valeur inventée : la décision est la même pour toute valeur inconnue | AC-7 |
| Image | `image_uris` | `png` présent | retenu | AC-8 |
| Image | `image_uris` | `png` absent, `large` présent | repli sur `large` | AC-8 |
| Image | `image_uris` | ni l'un ni l'autre / clé absente | face ignorée ; carte sans aucune face → **liste vide** (l'appelant décide du signalement) | AC-8 |
| Face | `side` | `front` / `back` | enum ; le **suffixe** de nom (` (back)` par défaut) n'est **pas** décidé ici — c'est un réglage (brief § « Point non résolu ») | AC-6 |

## Persistance / offline (si applicable)

`N/A`.

## Critères d'acceptation

- [x] AC-1 : une ligne complète produit une entrée `(qty, name, setCode minuscule, number brut)` ; `x` optionnel ; `number` non numérique préservé (`122p`, `12a`, `★`, `†`, `CH-3`).
- [x] AC-2 : une ligne `<qty> <nom>` sans extension produit une entrée simple (`setCode`, `number` nuls).
- [x] AC-3 : lignes vides et commentaires (`#`, `//`) sont ignorés sans apparaître dans les rejets.
- [x] AC-4 : toute autre ligne (en-tête, texte libre, `qty` 0) est remontée dans `unrecognized` avec numéro de ligne (1-based) et texte brut, dans l'ordre du fichier ; aucune ligne n'est jetée silencieusement.
- [x] AC-5 : `CardKey` vaut `<set>-<num>` si les deux sont présents, sinon `name-<slug(nom)>` ; `slug` retire `<>:"/\|?*` et les caractères de contrôle, trim, et réduit un double espace.
- [x] AC-6 : pour `layout` ∈ {`transform`, `modal_dfc`, `double_faced_token`, `reversible_card`}, l'extracteur renvoie une face `front` puis une face `back` prises dans `card_faces`.
- [x] AC-7 : pour `split`, `adventure`, `flip`, `aftermath`, `meld`, `normal` et tout `layout` inconnu ou absent, l'extracteur renvoie exactement **une** face `front` depuis `image_uris` racine, même si `card_faces` est présent.
- [x] AC-8 : `png` prioritaire, repli `large`, sinon face omise ; carte sans image → liste vide.
- [x] AC-9 : `lib/features/forge/domain/` n'importe ni `package:flutter`, ni `dart:io`, ni `package:http` (garde exécutable).

## Cible de convergence

### Architecture cible

```
lib/features/forge/domain/
├── models/
│   ├── deck_entry.dart        # DeckEntry (Equatable) + CardKey
│   ├── card_face.dart         # CardFace { FaceSide side; Uri imageUrl }
│   └── decklist_parse_result.dart  # entries + unrecognized (UnrecognizedLine)
├── decklist_parser.dart       # DecklistParser.parse(String) → DecklistParseResult
├── face_extractor.dart        # FaceExtractor.extract(Map<String, Object?>) → List<CardFace>
└── file_name_slug.dart        # slug(String) — sanitize commun clé / futur nommage
```

### Reliquats / dépréciations

- Aucun (premier chantier fonctionnel).

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| 1,2,5 | domaine | `lib/features/forge/domain/models/deck_entry.dart` | créer |
| 4 | domaine | `lib/features/forge/domain/models/decklist_parse_result.dart` | créer |
| 6,7,8 | domaine | `lib/features/forge/domain/models/card_face.dart` | créer |
| 1–4 | domaine | `lib/features/forge/domain/decklist_parser.dart` | créer |
| 5 | domaine | `lib/features/forge/domain/file_name_slug.dart` | créer |
| 6–8 | domaine | `lib/features/forge/domain/face_extractor.dart` | créer |
| 6–8 | test | `test/fixtures/scryfall/*.json` | réponses Scryfall réelles enregistrées (une par layout arbitré) |

### Regex de parsing (transposition)

Python `LINE_RE` utilise `\w` Unicode. En Dart, `\w` est ASCII : le groupe
`num` devient `[\p{L}\p{N}_★†\-]+` avec `unicode: true` pour
conserver l'acceptation des lettres non ASCII. `SET` reste `\w{2,6}` (codes
Scryfall ASCII).

```
^\s*(?<qty>\d+)\s*x?\s+(?<name>.+?)\s+\((?<set>\w{2,6})\)\s+(?<num>[\p{L}\p{N}_★†\-]+)\s*$
^\s*(?<qty>\d+)\s*x?\s+(?<name>.+?)\s*$
```

## Précédents réutilisés

| Mécanisme | Précédent (fichier:lignes) | Réutilisé tel quel / étendu / aucun |
|-----------|----------------------------|--------------------------------------|
| Regex ligne complète / simple | `refs/proxyforge/proxyforge.py:61-69` | transposé (cf. § Regex) |
| Boucle de parsing, commentaires, rejets | `proxyforge.py:99-133` | étendu : rejets typés avec numéro de ligne, plus de `print` |
| `slug` | `proxyforge.py:57, 90-91` | tel quel |
| `Entry.key` | `proxyforge.py:83-87` | tel quel, en value object `CardKey` |
| `extract_faces` | `proxyforge.py:141-162` | tel quel ; suffixe ` (back)` remplacé par `FaceSide.back` |

## Scénarios BDD de cadrage

### Couche domaine — DecklistParser

```gherkin
Feature: DecklistParser

  Scenario: AC-1 - Full line with x and a non-numeric collector number
    Given the line "4x Slaughter Specialist (PMID) 122p"
    When the decklist is parsed
    Then one entry has qty 4, name "Slaughter Specialist", setCode "pmid", number "122p"
    And there are no unrecognized lines

  Scenario: AC-1 - Star and dagger collector numbers survive
    Given the lines "1 Cathar Commando (SLD) 1052★" and "1 Sol Ring (C21) 263†"
    When the decklist is parsed
    Then the numbers are "1052★" and "263†" exactly

  Scenario: AC-1 - Name containing parentheses is not confused with the set
    Given the line "1 Borrowing 100,000 Arrows (Fo) (PTK) 7"
    When the decklist is parsed
    Then the name is "Borrowing 100,000 Arrows (Fo)", setCode "ptk", number "7"

  Scenario: AC-2 - Simple line without set
    Given the line "2 Lightning Bolt"
    When the decklist is parsed
    Then one entry has qty 2, name "Lightning Bolt", no setCode and no number

  Scenario: AC-3 - Blank and comment lines are silently ignored
    Given the lines "", "   ", "# commander", "// notes"
    When the decklist is parsed
    Then there are no entries and no unrecognized lines

  Scenario: AC-4 - Section header and free text are reported, in order, with line numbers
    Given the lines "Deck", "1 Sol Ring (C21) 263", "Sideboard", "hello world"
    When the decklist is parsed
    Then one entry exists
    And unrecognized contains (1, "Deck"), (3, "Sideboard"), (4, "hello world") in this order

  Scenario: AC-4 - Zero quantity is rejected
    Given the line "0 Sol Ring (C21) 263"
    When the decklist is parsed
    Then there are no entries and unrecognized contains (1, "0 Sol Ring (C21) 263")

  Scenario: AC-1..4 - The reference decklist parses without rejects
    Given the content of refs/proxyforge/deck-test.txt
    When the decklist is parsed
    Then every non-blank, non-comment line yields an entry and unrecognized is empty
```

### Couche domaine — CardKey / slug

```gherkin
Feature: CardKey

  Scenario: AC-5 - Key from set and number
    Given an entry with setCode "c21" and number "336"
    Then its key is "c21-336"

  Scenario: AC-5 - Key from name when set is missing
    Given an entry named 'Fire // Ice' with no set
    Then its key is "name-Fire  Ice" collapsed to "name-Fire Ice"

  Scenario: AC-5 - Slug strips forbidden characters and control chars
    Given the text 'A<b>c:d"e/f\g|h?i*j' followed by a tab
    Then slug returns "Abcdefghij"
```

### Couche domaine — FaceExtractor

```gherkin
Feature: FaceExtractor

  Scenario: AC-6 - Transform card yields front then back
    Given the fixture scryfall/transform.json
    When faces are extracted
    Then two faces are returned, sides [front, back], urls taken from card_faces[0..1].image_uris.png

  Scenario: AC-6 - Modal DFC, double-faced token and reversible card behave the same
    Given the fixtures modal_dfc.json, double_faced_token.json, reversible_card.json
    When faces are extracted
    Then each yields exactly two faces [front, back]

  Scenario: AC-7 - Split, adventure, flip, aftermath yield one root face despite card_faces
    Given the fixtures split.json, adventure.json, flip.json, aftermath.json (each has card_faces)
    When faces are extracted
    Then each yields exactly one face, side front, url = root image_uris.png

  Scenario: AC-7 - Meld and normal yield one root face
    Given the fixtures meld.json and normal.json
    When faces are extracted
    Then each yields exactly one front face

  Scenario: AC-7 - Unknown or missing layout falls back to one root face
    Given a card map with layout "some_future_layout", and another with no layout key, both with root image_uris
    When faces are extracted
    Then each yields exactly one front face

  Scenario: AC-8 - png preferred, large as fallback
    Given a normal card whose image_uris has only "large"
    When faces are extracted
    Then the single face url is the large url

  Scenario: AC-8 - No image at all yields an empty list
    Given a normal card without image_uris
    When faces are extracted
    Then the result is empty

  Scenario: AC-8 - Two-sided card with one imageless face keeps only the face that has an image
    Given a transform card whose back face has no image_uris
    When faces are extracted
    Then exactly one face is returned, side front
```

### Garde d'architecture

```gherkin
Feature: DomainPurity

  Scenario: AC-9 - Domain has no I/O or Flutter imports
    Given every .dart file under lib/features/forge/domain/
    Then none imports package:flutter, dart:io or package:http
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `decklist_parser.dart` | domaine | `test/features/forge/domain/decklist_parser_test.dart` | 8 scénarios AC-1..4 |
| `models/deck_entry.dart`, `file_name_slug.dart` | domaine | `test/features/forge/domain/card_key_test.dart` | 3 scénarios AC-5 |
| `face_extractor.dart` | domaine | `test/features/forge/domain/face_extractor_test.dart` | 8 scénarios AC-6..8 |
| `domain/**` | garde | `test/features/forge/domain/domain_purity_test.dart` | 1 scénario AC-9 |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests unitaires | Code | Preuves |
|----|------------|---------------|-----------------|------|---------|
| 1 | N/A | Parser ×3 + decklist de réf | `decklist_parser_test` | `decklist_parser.dart`, `deck_entry.dart` | QA GO |
| 2 | N/A | Parser simple | idem | idem | QA GO |
| 3 | N/A | Blank/comment | idem | idem | QA GO |
| 4 | N/A | Header/free text, qty 0 | idem | `decklist_parse_result.dart` | QA GO |
| 5 | N/A | CardKey ×3 | `card_key_test` | `deck_entry.dart`, `file_name_slug.dart` | QA GO |
| 6 | N/A | Transform, MDFC/token/reversible | `face_extractor_test` | `face_extractor.dart`, `card_face.dart` | QA GO |
| 7 | N/A | Split & co, meld/normal, unknown | idem | idem | QA GO |
| 8 | N/A | png/large, none, imageless back | idem | idem | QA GO |
| 9 | N/A | DomainPurity | `domain_purity_test` | — | QA GO |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-09-07 | Script : `qty` 0 accepté (produit zéro fichier en silence) | `qty` 0 → ligne non reconnue, remontée | AC-4, variantes |
| 2026-09-07 | Script : rejets imprimés sur stderr, 5 max, sans position | Rejets typés `(lineNumber, raw)`, exhaustifs, dans l'ordre | AC-4 |
| 2026-09-07 | Script : suffixe ` (back)` figé dans `extract_faces` | `FaceSide.back` ; le suffixe devient un réglage (chantier ZIP) | AC-6, variantes |
| 2026-09-07 | Python `\w` Unicode pour `num` | `[\p{L}\p{N}_★†-]` avec `unicode: true` | § Regex |
| 2026-09-07 | Brief : `aftermath` cité comme layout vivant | Layout disparu côté Scryfall (fusionné dans `split`) ; conservé dans la liste « une face » sans preuve dédiée | variantes, fixture |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| — | | | |

## Validation finale / preuves

- [x] `dart format .`
- [x] `flutter analyze`
- [x] `flutter test`
- [x] Design canonique figé ou `N/A`
- [x] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-07 | GO | aucun — 9/9 ACs couverts par 24 tests sur SUT réel, matrice vérifiée (tous les fichiers cités existent), UI N/A | `8793832` |

### Preuves collées

```
$ dart format .
Formatted 13 files (0 changed) in 0.03 seconds.
$ flutter analyze
No issues found! (ran in 2.9s)
$ flutter test
00:00 +24: All tests passed!
```

Détail : 9 tests `decklist_parser_test`, 5 `card_key_test`, 8 `face_extractor_test`,
1 `domain_purity_test`, 1 smoke = 24.

## Hors scope

- Client Scryfall (lots de 75, rate limit, réalignement `not_found`) → FT-002.
- Cache disque, téléchargement → FT-003.
- Détection / lancement Upscayl → FT-004.
- Nommage des fichiers ZIP, `[n]`, suffixe verso paramétrable, sanitize Windows strict → FT-005.
- Orchestrateur de pipeline + Cubit → FT-006.
- Toute UI → après import de la maquette.

## Artefacts temporaires

- `refs/parser-faces/` : aucun.
- `plans/parser-faces/` : gitignored, jamais source de vérité.
