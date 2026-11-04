---
id: EN-004
title: "Réglages persistés d'un lancement à l'autre"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-012, FT-030, FT-060, EN-001]
created: 2026-11-04
updated: 2026-11-04
started: 2026-11-04
completed: 2026-11-04
sdd_pipeline: proxyforge-sdd
phase: P7
---

# EN-004 : Réglages persistés d'un lancement à l'autre

## Contexte

Cadrage de la langue des cartes (2026-11-04) : la langue préférée doit être
retenue, or **aucun réglage ne l'est** aujourd'hui — `ForgeSettings` vit en
mémoire (`initialSettings` des racines de composition, `_setSettings` ne fait
qu'émettre). Arbitrage utilisateur du 2026-11-04 : **persister tous les
réglages** (desktop et mobile), avant le chantier langue (FT-079), qui
ajoutera son champ à ce même fichier.

Pas d'écran nouveau, pas de copy : niveau enabler, sans maquette.

Écart avec le script Python : sans objet (le script lit ses arguments).

## Objectif

Les réglages choisis (sortie, papier, fond perdu, recto-verso, traits, dos,
couleur, illustration, upscale, modèle, suffixe, dossier de sortie) sont
retrouvés au lancement suivant, sur desktop comme sur mobile ; un fichier
absent, illisible ou d'une version inconnue ne casse rien.

## Variantes de domaine

| Entité | Champ / cas | Comportement décidé | Preuve |
|--------|-------------|---------------------|--------|
| Fichier | absent (1er lancement) | réglages initiaux de la plateforme (desktop : défauts ; mobile : `mobileInitialSettings`) | AC-1 |
| Fichier | JSON illisible / pas un objet / `version` inconnue | idem 1er lancement ; le fichier sera réécrit au prochain changement | AC-1 |
| Champ | absent ou valeur inconnue (enum renommé, type faux) | ce champ seul reprend sa valeur initiale ; les autres sont gardés | AC-1 |
| Champ | entier hors bornes (`illustrationUpscale`, curseurs de couleur) | borné comme dans les setters existants | AC-1 |
| `model` | absent du moteur détecté au lancement | règle `_defaultModel` actuelle (modèle préféré, sinon le premier) | AC-2 |
| Dos intégré (`backPreset`) | enregistré | le dos est **re-matérialisé** au lancement (`BackImageStore.materialize`) : le cache a pu être vidé | AC-2 |
| Dos personnalisé (`backImagePath` sans preset) | fichier encore présent | gardé | AC-2 |
| | fichier disparu | dos retiré (aucun), à la lecture du magasin | AC-4 |
| `outputDir` | enregistré | gardé tel quel (créé à l'écriture comme aujourd'hui) | AC-1 |
| Mobile | `skipUpscale`, `output` | enregistrés comme les autres, mais la racine mobile **impose** `skipUpscale: true` et `output: pdf` après lecture (EN-001 : pas d'upscale ni de ZIP sur téléphone) | AC-1 |
| Écriture | à chaque changement de `ForgeSettings` | écriture `.part` puis renommage ; un échec d'écriture est ignoré (réglages gardés en mémoire) | AC-3 |

## Persistance

| Flux | Stockage | Succès | Échec |
|------|----------|--------|-------|
| Lecture | `<support>/settings.json` (`getApplicationSupportDirectory`, précédent FT-070) | réglages fusionnés champ par champ sur les réglages initiaux | réglages initiaux |
| Écriture | même fichier, `.part` puis renommage, `{"version": 1, …}` | fichier à jour | ignoré, rien à l'écran |

## Critères d'acceptation

- [x] AC-1 Codec (domaine, pur) : `SettingsCodec.encode` / `decode` font un
      aller-retour exact de **tous** les champs de `ForgeSettings` et
      `PrintSettings` ; `decode` sur un JSON partiel / avec valeurs inconnues
      garde les champs valides et prend les autres dans les réglages
      initiaux passés en paramètre ; `version` inconnue ou pas un objet →
      `null`.
- [x] AC-2 Cubit : `start()` lit le magasin **avant** la détection du moteur ;
      les réglages lus remplacent les initiaux ; un `backPreset` est
      re-matérialisé ; le modèle suit `_defaultModel`.
- [x] AC-3 Cubit : tout changement de `ForgeSettings` (via n'importe quel
      setter) appelle `save` avec les nouveaux réglages, une fois par
      changement ; rien n'est écrit quand les réglages ne changent pas ; une
      erreur d'écriture ne remonte pas.
- [x] AC-4 Données : `JsonSettingsStore` lit / écrit le fichier (`.part`
      absent après écriture) ; fichier absent ou illisible → `null` ; un dos
      personnalisé (sans preset) dont le fichier a disparu est retiré à la
      lecture.
- [x] AC-5 Câblage desktop et mobile ; la racine mobile impose
      `skipUpscale` / PDF après lecture.
- [x] AC-6 Pureté : `domain/` sans `dart:io`.

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| 1 | domaine | `domain/settings_codec.dart` (nouveau) | JSON ↔ `ForgeSettings` |
| 2, 3 | domaine / présentation | `domain/ports/settings_store.dart` (nouveau), `presentation/cubit/forge_cubit.dart` | lecture au `start`, écriture sur changement (`onChange`) |
| 4 | données | `data/json_settings_store.dart` (nouveau) | fichier |
| 5 | app | `composition_root.dart`, `mobile_composition_root.dart` | câblage |

### Précédents réutilisés

| Mécanisme | Précédent | Réutilisé |
|-----------|-----------|-----------|
| JSON `.part` dans le dossier de support | `token_print/data/json_token_print_prefs_store.dart` (FT-070) | même schéma |
| Matérialisation des dos | `BackImageStore.materialize` (FT-030) | tel quel |
| Modèle par défaut | `ForgeCubit._defaultModel` | tel quel |

## Scénarios BDD de cadrage

```gherkin
Feature: Settings survive a restart

  Scenario: AC-1 - Every field round-trips through JSON
    Given settings with A4, 3 mm bleed, short edge duplex, rounded marks, the Proxy back, the Vivid preset and 60 % illustration
    When I encode then decode them
    Then I get the same settings

  Scenario: AC-1 - An unknown value only resets its own field
    Given a saved file whose paper is "a7" and whose bleed is "mm3"
    When I decode it over the initial settings
    Then the paper is the initial one and the bleed is 3 mm

  Scenario: AC-2 - Saved settings are restored at start
    Given the store holds PDF only on Letter with the Classic back
    When the app starts
    Then the settings show PDF only on Letter and the Classic back is materialized again

  Scenario: AC-3 - A change is saved
    Given the app started
    When I choose the A4 paper
    Then the store saved settings with the A4 paper
```

## Tests / preuves

| Fichier lib | Test | Cas |
|-------------|------|-----|
| `settings_codec.dart` | `test/features/forge/domain/settings_codec_test.dart` | AC-1 |
| `json_settings_store.dart` | `test/features/forge/data/json_settings_store_test.dart` | AC-4 |
| `forge_cubit.dart` | `test/features/forge/presentation/cubit/forge_cubit_settings_store_test.dart` | AC-2, AC-3 |
| `domain/` | test de pureté existant | AC-6 |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts |
|------|---------------------|-------------------|---------|
| 2026-11-04 | Vibrance -5 dans le test d'aller-retour | 20 : les curseurs sont bornés à 0 → 80 (FT-062), -5 n'est pas un réglage possible | AC-1 |
| 2026-11-04 | Persister la seule langue préférée (dans FT-079) | tous les réglages, chantier préalable (arbitrage utilisateur) | FT-079 dépend d'EN-004 |

## Validation finale

- [x] `dart format .`
- [x] `flutter analyze` — No issues found!
- [x] `flutter test` — `+1034 -1` : seul échec `process_upscale_runner_test.dart: AC-7 - Kill`, intermittent préexistant
- [x] QA exécutée — `flutter build macos --debug` ✓

### Verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-11-04 | **GO** — 6/6 AC | aucun ; essai réel (changer un réglage, relancer l'app) à faire | `dfa8376` |

## Hors scope

Langue préférée (FT-079, qui ajoutera son champ au codec), réinitialisation
des réglages depuis l'interface, synchronisation entre appareils, Mes
designs (déjà persistés, FT-077), préférences d'impression thermique (déjà
persistées, FT-070).
