---
id: FT-004
title: "Cache disque permanent et téléchargement des images — indexé par clé + face"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-002, FT-003]
evolves: ""
created: 2026-09-07
updated: 2026-09-07
started: 2026-09-07
completed: 2026-09-07
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-004 : Cache disque permanent et téléchargement des images

## Contexte

Étape 3 du pipeline. Le script (`download`, l. 211-240) met les PNG en cache
sous `~/.cache/proxyforge/scryfall/<clé><face>.png` et ne retélécharge jamais
une carte déjà vue — mais **dédoublonne la sortie par nom** (`base =
slug(name)+suffix`) : deux impressions homonymes se télescopent (bug n° 2,
arbitrage EN-000 : corriger). Le brief impose `path_provider` pour
l'emplacement (`Library/Caches` macOS, `%LOCALAPPDATA%` Windows) et un cache
qui survit entre sessions. FT-002 câble `UnavailableCacheInspector`
(stats « — », purge sans effet) : dette à lever.

## Objectif

Un `ImageCache` réel : `fetch(clé, face)` rend le chemin du PNG en cache ou
le télécharge (User-Agent, rate limit, timeout, reprise), indexé par
**`CardKey` + `FaceSide`** ; le même objet implémente `CacheInspector`
(chemin, taille, nombre, purge). Le pipeline provisoire enchaîne l'étape 3
avec la vraie progression « d / t images (c depuis le cache) ».

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-004-image-cache.md` | Source de vérité |
| 2 | Brief | `refs/proxyforge/PORTAGE.md` § 4 (cache), § 2 (UA, ~100 ms) | Contraintes |
| 3 | UX / maquette | FT-002 : étape 3, panneau Réglages § Cache | copy figée |
| 4 | Script | `proxyforge.py` `download` (l. 211-240), `CACHE_DIR` | référence, sauf la dédup par nom |

## Référence design canonique / Contrat UI

`N/A` — aucun écran nouveau. Le panneau Réglages affiche désormais le vrai
chemin et « T · N images » (formats FT-002).

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| Nom de fichier cache | `(CardKey, FaceSide)` | recto | `<clé>.png`, espaces → `_` (comme le script) | AC-1 |
| Nom de fichier cache | | verso | `<clé>-back.png` | AC-1 |
| Nom de fichier cache | clé | `name-<slug>` | même règle (`name-Fire_Ice.png`) ; le slug FT-001 a déjà retiré `<>:"/\|?*` | AC-1 |
| Fichier en cache | état | présent, taille > 0 | **hit** : aucun réseau, `fromCache = true` | AC-2 |
| Fichier en cache | état | absent **ou taille 0** (écriture interrompue) | **miss** : téléchargement | AC-2, AC-3 |
| Téléchargement | requête | `GET <face.imageUrl>` | en-têtes `User-Agent`, `Accept: image/png,*/*` ; 120 ms min entre requêtes (hits non comptés) ; écriture dans `<nom>.part` puis renommage | AC-2, AC-6 |
| Téléchargement | réponse | 2xx | fichier écrit, `fromCache = false` | AC-2 |
| Téléchargement | réponse | 5xx, réseau, timeout **60 s** | reprise, 3 tentatives ; épuisées → `ScryfallNetworkError(attempts: 3, timeoutSeconds: 60)` | AC-4 |
| Téléchargement | réponse | 4xx | `ScryfallRejected(status, null)`, pas de reprise | AC-4 |
| `CacheStats` | | dossier absent | `CacheStats(path, 0, 0)` — connu et vide, pas « inconnu » | AC-5 |
| `CacheStats` | | fichiers | somme des tailles et nombre des `*.png` (les `.part` ignorés) | AC-5 |
| Purge | | | supprime tous les fichiers du dossier (pas le dossier) ; stats → 0 | AC-5 |
| Dédoublonnage | | deux impressions homonymes (`2ed-162`, `msc-806`) | **deux** fichiers cache, deux téléchargements — écart consigné avec le script | AC-2 |
| Pipeline provisoire | | résolution OK | pour chaque carte résolue, chaque face : `fetch` puis `DownloadProgress(done, total, cacheHits)` ; `total` = Σ faces ; puis `Failed(PipelineUnavailable)` | AC-7 |
| Pipeline provisoire | | erreur de téléchargement | `Failed(ScryfallUnreachable(3, 60))` — même carte d'erreur (dette : copy « api.scryfall.com » alors que les images viennent de `cards.scryfall.io`) | AC-7 |
| Cubit | fin de run (`done` / `failed`) | | rafraîchit `cache` via `CacheInspector.stats()` pour que le panneau soit juste | AC-8 |
| Emplacement | macOS / Windows | | `getApplicationCacheDirectory()/scryfall` (`path_provider`) | AC-9 |

## Persistance / offline

| Flux | Stockage | Succès | Échec | Notes |
|------|----------|--------|-------|-------|
| `fetch` miss | `<cache>/scryfall/<nom>.part` → rename `<nom>.png` | fichier complet | exception réseau après reprise ; `.part` supprimé | jamais de `.png` tronqué |
| `fetch` hit | lecture d'existence + taille | aucun I/O réseau | taille 0 → traité en miss | |
| `stats` / `clear` | listing du dossier | | dossier absent → 0 / no-op | |

## Critères d'acceptation

- [x] AC-1 Nommage : `cacheFileName(CardKey('c21-336'), front)` = `c21-336.png` ; `back` → `c21-336-back.png` ; `name-Fire Ice` → `name-Fire_Ice.png`.
- [x] AC-2 Miss puis hit : premier `fetch` → GET avec `User-Agent`, fichier écrit, `fromCache = false` ; second `fetch` de la même (clé, face) → aucune requête, `fromCache = true`, même chemin ; deux clés différentes de même nom → deux fichiers.
- [x] AC-3 Fichier vide : un `.png` de 0 octet est retéléchargé et remplacé.
- [x] AC-4 Reprise : 2 échecs réseau puis succès → fichier écrit ; 3 échecs → `ScryfallNetworkError(3, 60)`, aucun `.png` ni `.part` laissé ; 4xx → `ScryfallRejected` sans reprise.
- [x] AC-5 Inspecteur : `stats` = chemin, Σ tailles, nombre de `.png` ; dossier absent → 0 ; `clear` vide le dossier et `stats` retombe à 0.
- [x] AC-6 Rate limit : deux miss consécutifs → attente du reliquat de 120 ms ; un hit n'attend pas.
- [x] AC-7 Pipeline provisoire : après `ResolveCompleted`, un `DownloadProgress` par face (`total` = Σ faces, `cacheHits` cumulés) puis `Failed(PipelineUnavailable)` ; erreur de téléchargement → `Failed(ScryfallUnreachable(3, 60))`.
- [x] AC-8 Cubit : à la fin d'un run (`done` ou `failed`), `cache` est rafraîchi depuis `CacheInspector.stats()`.
- [x] AC-9 Câblage : `DiskImageCache` sous `getApplicationCacheDirectory()/scryfall` remplace `UnavailableCacheInspector` (supprimé, dette FT-002 levée) ; garde de pureté verte.

## Cible de convergence

### Architecture cible

```
lib/features/forge/
├── domain/
│   ├── models/cached_image.dart        # CachedImage { path, fromCache }
│   ├── ports/image_cache.dart          # ImageCache.fetch(key, face)
│   └── image_cache_naming.dart         # cacheFileName(key, side) — pur
├── data/
│   ├── scryfall_throttle.dart          # 120 ms min entre requêtes (extrait du gateway)
│   ├── disk_image_cache.dart           # DiskImageCache implements ImageCache, CacheInspector
│   ├── http_scryfall_gateway.dart      # utilise ScryfallThrottle
│   └── provisional/unavailable_pipeline.dart   # + étape 3 ; unavailable_cache_inspector.dart SUPPRIMÉ
├── presentation/cubit/forge_cubit.dart  # rafraîchit le cache en fin de run
lib/app/composition_root.dart
```

### Reliquats / dépréciations

- `UnavailableCacheInspector` supprimé ; dette FT-002 « Levée le » renseignée.
- `HttpScryfallGateway` garde son API (`clock`, `delay`) ; le throttling est
  extrait dans `ScryfallThrottle`, partagé avec le cache.

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| 1 | domaine | `image_cache_naming.dart`, `models/cached_image.dart`, `ports/image_cache.dart` | créer |
| 2–6 | données | `disk_image_cache.dart`, `scryfall_throttle.dart` | créer ; `http_scryfall_gateway.dart` refactor interne |
| 7 | données | `provisional/unavailable_pipeline.dart` | étendre ; `provisional/unavailable_cache_inspector.dart` supprimer |
| 8 | présentation | `cubit/forge_cubit.dart` | étendre |
| 9 | app | `composition_root.dart` | câbler |

### Constantes

| Script | Dart |
|--------|------|
| `CACHE_DIR / "scryfall"` | `getApplicationCacheDirectory()/scryfall` |
| `timeout=60` (GET) | `DiskImageCache.timeout = 60 s` |
| `RATE_LIMIT_S` | `ScryfallThrottle.minInterval = 120 ms` |
| `f"{e.key}{suffix.strip()}.png".replace(" ", "_")` | `cacheFileName` : `<clé>[-back].png`, espaces → `_` |

## Précédents réutilisés

| Mécanisme | Précédent (fichier:lignes) | Réutilisé tel quel / étendu / aucun |
|-----------|----------------------------|--------------------------------------|
| Cache indexé par clé + face, hits comptés | `proxyforge.py:211-240` | étendu : dédup par clé (pas par nom), `.part` + rename, taille 0 = miss |
| Reprise / timeout / 4xx, horloge et attente injectées | `HttpScryfallGateway` (FT-003) | même politique ; throttle extrait et partagé |
| `CacheInspector` port + panneau Réglages | FT-002 | tel quel |
| `MockClient` + `Ticker` de test | `http_scryfall_gateway_test.dart` | tel quel (support partagé) |

## Scénarios BDD de cadrage

### Couche domaine — cacheFileName

```gherkin
Feature: cacheFileName
  Scenario: AC-1 - Front, back, and name keys
    Then cacheFileName(CardKey("c21-336"), front) is "c21-336.png"
    And cacheFileName(CardKey("c21-336"), back) is "c21-336-back.png"
    And cacheFileName(CardKey("name-Fire Ice"), front) is "name-Fire_Ice.png"
```

### Couche données — DiskImageCache (dossier temporaire + MockClient)

```gherkin
Feature: DiskImageCache

  Scenario: AC-2 - Miss then hit, distinct keys with the same name
    Given an empty cache dir and a client serving PNG bytes
    When fetch(2ed-162, front) runs
    Then one GET went to the face url with a proxyforge User-Agent, the file "2ed-162.png" holds the bytes, fromCache is false
    When fetch(2ed-162, front) runs again
    Then no request was made and fromCache is true with the same path
    When fetch(msc-806, front) runs (same card name, other printing)
    Then a second file "msc-806.png" exists

  Scenario: AC-3 - An empty cached file is a miss
    Given "2ed-162.png" exists with 0 bytes
    When fetch runs
    Then a request was made and the file now holds the bytes

  Scenario: AC-4 - Retries, give-up, rejection
    Given a client failing twice then serving bytes
    Then fetch succeeds and the file exists
    Given a client failing three times
    Then fetch throws ScryfallNetworkError(3, 60) and neither .png nor .part remains
    Given a client answering 404
    Then fetch throws ScryfallRejected(404) after one request

  Scenario: AC-5 - Stats and clear
    Given two cached PNG of 10 and 20 bytes and a stray .part
    Then stats is CacheStats(dir, 30, 2)
    When clear runs
    Then the dir is empty and stats is CacheStats(dir, 0, 0)
    Given a missing dir
    Then stats is CacheStats(dir, 0, 0)

  Scenario: AC-6 - Throttle applies to misses only
    Given a ticker at t0
    When two misses run back to back (20 ms apart)
    Then delay was asked for 100 ms once
    When a hit runs
    Then no further delay
```

### Couche données — UnavailablePipeline

```gherkin
Feature: UnavailablePipeline with downloads
  Scenario: AC-7 - Download progress per face then honest failure
    Given a resolver returning Bolt (1 face) and Delver (2 faces) and a fake cache whose second fetch is a hit
    Then after ResolveCompleted come DownloadProgress(1,3,0), (2,3,1), (3,3,1) then Failed(PipelineUnavailable)
  Scenario: AC-7 - Download error
    Given a cache throwing ScryfallNetworkError(3, 60)
    Then the events end with Failed(ScryfallUnreachable(3, 60))
```

### Couche présentation — ForgeCubit

```gherkin
Feature: ForgeCubit cache refresh
  Scenario: AC-8 - Cache stats are refreshed when a run ends
    Given a started cubit whose inspector now reports 2 images
    When a run fails
    Then state.cache has 2 images and stats() was called twice
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `image_cache_naming.dart` | domaine | `test/features/forge/domain/image_cache_naming_test.dart` | AC-1 |
| `disk_image_cache.dart`, `scryfall_throttle.dart` | données | `test/features/forge/data/disk_image_cache_test.dart` | 8 cas AC-2..6 |
| `unavailable_pipeline.dart` | données | `unavailable_pipeline_test.dart` | +2 cas AC-7 |
| `forge_cubit.dart` | bloc_test | `forge_cubit_test.dart` | +1 cas AC-8 |
| `http_scryfall_gateway.dart` | données | `http_scryfall_gateway_test.dart` | inchangé, doit rester vert |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests | Code | Preuves |
|----|------------|---------------|-------|------|---------|
| 1 | — | naming | `image_cache_naming_test` | `image_cache_naming.dart` | QA GO |
| 2–6 | FT-002 § Cache | DiskImageCache ×5 | `disk_image_cache_test` | `disk_image_cache.dart`, `scryfall_throttle.dart` | QA GO |
| 7 | FT-002 étape 3 | Pipeline ×2 | `unavailable_pipeline_test` | `unavailable_pipeline.dart` | QA GO |
| 8 | FT-002 § Cache | Cubit ×1 | `forge_cubit_test` | `forge_cubit.dart` | QA GO |
| 9 | — | garde | `domain_purity_test` | `composition_root.dart` | QA GO |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|------------------|------------------------|
| 2026-09-07 | Script : sortie dédoublonnée par `slug(name)` | par `(CardKey, FaceSide)` | AC-2 |
| 2026-09-07 | Script : `write_bytes` direct | `.part` + rename ; taille 0 = miss | AC-3, persistance |
| 2026-09-07 | Script : pas de reprise sur le GET | même politique que le gateway (3×, 60 s) | AC-4 |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| Erreur de téléchargement affichée « api.scryfall.com n'a pas répondu… » (images sur `cards.scryfall.io`) | AC-7 | copy dédiée si un cas réel le justifie | |
| Taille du cache calculée par listing complet à chaque `stats()` | AC-5 | index si le cache dépasse quelques milliers d'images | |

## Validation finale / preuves

- [x] `dart format .`
- [x] `flutter analyze`
- [x] `flutter test`
- [x] Design canonique figé ou `N/A`
- [x] QA exécutée (dont un téléchargement **réel** miss puis hit, hors suite)

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-07 | GO | aucun — 9/9 ACs, 109 tests verts (1 nommage, 9 `DiskImageCache`, +2 pipeline, +1 Cubit ; gateway inchangé et vert après extraction du throttle), téléchargement réel miss → hit concluant, build macOS vert | `3cde0a5` |

### Preuves collées

```
$ dart format .
Formatted 79 files (0 changed) in 0.20 seconds.
$ flutter analyze
No issues found! (ran in 2.9s)
$ flutter test
00:02 +109: All tests passed!
$ flutter build macos --debug
✓ Built build/macos/Build/Products/Debug/proxyforge.app
```

Téléchargement réel (test jetable, `DiskImageCache` + `http.Client`, dossier temporaire, non versionné) :

```
MISS fromCache=false 2169911 octets en 408 ms     (PNG 745×1040 de Lightning Bolt 2ED)
HIT  fromCache=true  en 0 ms
STATS CacheStats(<tmp>, 2169911, 1)
CLEARED CacheStats(<tmp>, 0, 0)
```

## Hors scope

- Dossier de travail `raw/` pour l'upscale, ZIP, orchestrateur → FT-006 / FT-007.
- Expiration / taille maximale du cache (le brief veut un cache permanent).

## Artefacts temporaires

- `plans/image-cache/` : gitignored.
