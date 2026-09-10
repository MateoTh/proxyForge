---
id: FT-035
title: "Cache d'upscale : indexer par version du moteur pour périmer les images d'un binaire remplacé"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-018, FT-034]
evolves: "FT-018 (cache d'upscale persistant : clé étendue à la version du moteur)"
created: 2026-09-10
updated: 2026-09-10
started: 2026-09-10
completed: 2026-09-10
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-035 : Version du moteur dans la clé de cache d'upscale

## Contexte

Après FT-034 (remplacement du binaire MIT 2022 par `upscayl-bin`), un
utilisateur a **encore vu une image corrompue** : le cache d'upscale persistant
(FT-018) est indexé par `<modèle>-x<facteur>` — **pas** par le binaire qui a
produit l'image. Le fichier écrit par l'ancien binaire cassé, sous la clé
`realesrgan-x4plus-x2`, était donc **reservi tel quel** au lieu d'être
recalculé par le nouveau binaire. Contournement manuel : vider le dossier
`upscaled` (confirmé efficace par l'utilisateur le 2026-09-10).

La clé de cache doit refléter **le moteur qui a produit l'image**. Un
changement de binaire (correction, montée de version) doit périmer
automatiquement les images des versions précédentes, sans intervention.

Note connexe (hors code) : la demande utilisateur « un bouton Vider le cache
avec la taille » était **déjà livrée** par FT-032 (Réglages v2, onglet
Installation → groupe Cache : `taille · N images` + bouton). Aucun code à
ajouter de ce côté ; l'utilisateur la cherchait sur l'onglet Deck.

## Objectif

Étendre la clé du cache d'upscale à une **version de moteur** stable, de sorte
qu'une image produite par le moteur `A` ne soit jamais reservie quand le moteur
courant est `B`. Purger automatiquement au démarrage les images des versions de
moteur qui ne sont plus la version courante (récupération d'espace), sans
toucher aux images de la version courante ni au cache Scryfall.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-035-cache-engine-version.md` | Source de vérité exécutable |
| 2 | Demande produit | Retour utilisateur 2026-09-10 | Intention |
| 3 | Précédent | FT-018 (cache d'upscale), FT-034 (moteur) | Mécanisme réutilisé |

## Référence design canonique (si UI)

`N/A` — chantier domaine/data/wiring pur, aucun écran nouveau ni modifié.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| `EngineReady` | `version` | `String` non vide | Identité du binaire embarqué ; propagée à la clé de cache | `engine_detector_test` |
| `bundledEngineVersion` | constante | `upscayl-bin-20251207-174704` | Version du binaire livré (release upscayl-ncnn de FT-034) ; sûre en nom de dossier | `disk_upscale_cache_test` |
| Arborescence du cache | chemin | `upscaled/<version>/<modèle>-x<facteur>/<clé>[-back].png` | Segment de version en tête ; ancienne arbo (`<modèle>-x<facteur>/…`) devient une version étrangère → jamais reservie, purgée | `disk_upscale_cache_test` |

## Persistance / offline

| Flux | Stockage | Succès | Échec | Notes |
|------|----------|--------|-------|-------|
| lookup | disque, chemin versionné | rend le PNG de la version courante | absent (autre version) → recalcul | inchangé pour la version courante |
| store | disque, chemin versionné | écrit sous la version courante | échec copie → `.part` supprimé (FT-018) | inchangé |
| pruneExcept | disque | supprime les dossiers de version ≠ courante | dossier absent → no-op | appelé une fois au démarrage |

## Critères d'acceptation

- [x] AC-1 : `DiskUpscaleCache.lookup` ne rend un fichier que s'il a été stocké
      pour **le même** couple (version de moteur, modèle, facteur) ; une entrée
      d'une autre version n'est pas un hit.
- [x] AC-2 : `store` écrit sous `upscaled/<version>/<modèle>-x<facteur>/…` et
      `lookup` du même quadruplet le retrouve.
- [x] AC-3 : `pruneExcept(version)` supprime récursivement tout dossier de
      version différent (y compris l'ancienne arborescence sans segment de
      version) et **conserve** la version passée ; no-op si le cache est absent.
- [x] AC-4 : `EngineReady` porte une `version` non vide, renseignée par
      `EngineDetector` depuis `bundledEngineVersion`.
- [x] AC-5 : l'orchestrateur transmet `engine.version` à `lookup`/`store` ; le
      wiring appelle `pruneExcept(bundledEngineVersion)` au démarrage.
- [x] AC-6 : `stats()` et `clear()` continuent de couvrir tout le dossier
      `upscaled` (toutes versions confondues) — la taille affichée et le bouton
      « Vider le cache » restent exacts.

## Cible de convergence

### Architecture cible

- Le cache d'upscale est indexé par (version de moteur, modèle, facteur, clé,
  face). La version est un attribut du moteur détecté (`EngineReady.version`),
  pas une constante lue au point d'appel.
- Le binaire embarqué expose sa version via `bundledEngineVersion` (domaine),
  seule source de la valeur (moteur unique, FT-034).

### Reliquats / dépréciations

- L'ancienne arborescence `upscaled/<modèle>-x<facteur>/…` est dépréciée : plus
  jamais lue, purgée au premier démarrage post-FT-035.

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| AC-4 | domaine | `domain/bundled_engine.dart` | Ajouter `const bundledEngineVersion` |
| AC-4 | domaine | `domain/models/engine_status.dart` | `EngineReady.version` (+ props) |
| AC-4 | domaine | `domain/engine_detector.dart` | Renseigner `version: bundledEngineVersion` |
| AC-1,2 | domaine | `domain/ports/upscale_cache.dart` | Paramètre `required String engine` sur `lookup`/`store` |
| AC-1,2,3 | data | `data/disk_upscale_cache.dart` | Chemin versionné + `pruneExcept(String engine)` |
| AC-5 | domaine | `domain/forge_orchestrator.dart` | Passer `engine: engine.version` |
| AC-5 | wiring | `app/composition_root.dart` | `pruneExcept(bundledEngineVersion)` au démarrage |

## Précédents réutilisés

| Mécanisme | Précédent (fichier:lignes) | Réutilisé tel quel / étendu / aucun |
|-----------|----------------------------|--------------------------------------|
| Cache disque versionné par sous-dossier | `data/disk_upscale_cache.dart` (`_file`) | Étendu (segment de version en tête) |
| `stats()` / `clear()` récursifs | `data/disk_upscale_cache.dart:57-82` | Réutilisés tels quels |
| Constante d'identité du moteur | `domain/bundled_engine.dart` (`bundledEngineName`) | Étendu (`bundledEngineVersion`) |

## Scénarios BDD de cadrage

### Couche domaine

```gherkin
Feature: Cache d'upscale indexé par version de moteur

  Scenario: AC-1 - une image d'une autre version n'est pas reservie
    Given une image stockée pour le moteur "engine-old", modèle "m", facteur 2
    When on interroge le cache pour le moteur "engine-new", modèle "m", facteur 2
    Then le cache ne rend aucun chemin

  Scenario: AC-2 - hit sur le même quadruplet
    Given une image stockée pour le moteur "engine-new", modèle "m", facteur 2
    When on interroge le cache pour le moteur "engine-new", modèle "m", facteur 2
    Then le cache rend le chemin sous "upscaled/engine-new/m-x2"

  Scenario: AC-3 - purge des versions périmées
    Given des images sous "upscaled/engine-old/..." et "upscaled/engine-new/..."
    And une ancienne arborescence "upscaled/m-x2/..." sans segment de version
    When on appelle pruneExcept("engine-new")
    Then seuls les fichiers sous "upscaled/engine-new/..." subsistent

  Scenario: AC-4 - le moteur détecté porte sa version
    Given le binaire et les modèles embarqués existent
    When EngineDetector détecte le moteur
    Then EngineReady.version vaut bundledEngineVersion
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `disk_upscale_cache.dart` | data | `test/features/forge/data/disk_upscale_cache_test.dart` | miss inter-versions, hit même version, `pruneExcept` |
| `engine_detector.dart` | domaine | `test/features/forge/domain/engine_detector_test.dart` | `version == bundledEngineVersion` |
| `forge_orchestrator.dart` | domaine | `test/features/forge/domain/forge_orchestrator_test.dart` | `lookup`/`store` reçoivent la version |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests unitaires | Code | Preuves |
|----|------------|---------------|-----------------|------|---------|
| AC-1 | N/A | miss inter-versions | disk_upscale_cache_test | disk_upscale_cache.dart | (QA) |
| AC-2 | N/A | hit même version | disk_upscale_cache_test | disk_upscale_cache.dart | (QA) |
| AC-3 | N/A | purge | disk_upscale_cache_test | disk_upscale_cache.dart | (QA) |
| AC-4 | N/A | version détectée | engine_detector_test | engine_status/detector | (QA) |
| AC-5 | N/A | — | forge_orchestrator_test | forge_orchestrator.dart | (QA) |
| AC-6 | N/A | — | disk_upscale_cache_test (stats) | inchangé | (QA) |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| | | | |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| Purge au démarrage keepe seulement la version courante (pas d'historique multi-versions) | Moteur unique, une seule version pertinente | Revoir si plusieurs moteurs coexistent | — |

## Validation finale / preuves

- [x] `dart format .` (exit 0)
- [x] `flutter analyze` (exit 0 — « No issues found! »)
- [x] `flutter test` (exit 0 — **353 tests verts**)
- [x] Design canonique figé ou `N/A` (`N/A` — domaine/data pur, aucun écran)
- [x] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-10 | **GO** | Aucun. `dart format` exit 0 ; `flutter analyze` exit 0 (No issues found!) ; `flutter test` exit 0 (353 verts) ; `flutter build macos --debug` exit 0 (app construite). Codes de sortie vérifiés séparément (pas de pipe). Preuve d'isolation inter-versions, de `pruneExcept` (dont ancienne arbo purgée) et de propagation de `engine.version` par tests unitaires. | `059739b` (avant DOC) |

## Hors scope

- Interroger le binaire pour sa version à l'exécution (pas de `--version` fiable
  sur ncnn-vulkan) : la version est une constante du bundle.
- Migration des images existantes vers la nouvelle arborescence : elles sont
  simplement recalculées à la demande (et l'ancien dossier purgé).
- Toute modification d'UI (le bouton + la taille existent déjà, FT-032).

## Artefacts temporaires

- `plans/cache-engine-version/` : gitignored, jamais source de vérité.
