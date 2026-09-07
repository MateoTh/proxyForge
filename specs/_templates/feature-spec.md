---
id: FT-XXX
title: "[Title]"
status: backlog
priority: medium
assigned_to: ""
assigned_agent: ""
depends_on: []
evolves: ""
created: YYYY-MM-DD
updated: YYYY-MM-DD
started:
completed:
sdd_pipeline: proxyforge-sdd
phase: P0
---

# FT-XXX : [Title]

## Contexte

Pourquoi cette feature est nécessaire.

## Objectif

Ce que la feature doit accomplir.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/...` | Source de vérité exécutable |
| 2 | Demande produit | … | Intention |
| 3 | UX / maquette | … | Uniquement si figée ci-dessous |
| 4 | Refs temporaires | `refs/<slug>/...` | Support de chantier |

## Référence design canonique (si UI)

`N/A` si pas d'UI. Sinon une seule référence par écran / breakpoint.

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| | | | |

## Contrat UI / copy / responsive (si UI)

| Flux / écran | Titres / copy figés | Blocs / ordre | Composants partagés | Variantes responsive | Notes |
|--------------|---------------------|---------------|---------------------|----------------------|-------|
| | | | | | |

### Copy interdite

| Libellé à proscrire | Pourquoi | Libellé retenu |
|---------------------|----------|----------------|
| | | |

## Invariants de cohérence (si UI)

- …

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| | | | | |

## Persistance / offline (si applicable)

`N/A` par défaut. Si stockage local (ou Firebase plus tard) : décrire lecture,
écriture, échec disque, et comportement offline.

| Flux | Stockage | Succès | Échec | Notes |
|------|----------|--------|-------|-------|
| | | | | |

## Critères d'acceptation

- [ ] AC-1 : ...
- [ ] AC-2 : ...

## Cible de convergence

### Architecture cible

- ...

### Reliquats / dépréciations

- ...

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| | | | |

## Précédents réutilisés

| Mécanisme | Précédent (fichier:lignes) | Réutilisé tel quel / étendu / aucun |
|-----------|----------------------------|--------------------------------------|
| | | |

## Scénarios BDD de cadrage

### Couche domaine

```gherkin
Feature: [UseCase]

  Scenario: AC-1 - …
    Given …
    When …
    Then …
```

### Couche présentation

```gherkin
Feature: [Screen / Bloc]

  Scenario: AC-2 - …
    Given …
    When …
    Then …
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| | | | |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests unitaires | Code | Preuves |
|----|------------|---------------|-----------------|------|---------|
| | | | | | |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| | | | |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| | | | |

## Validation finale / preuves

- [ ] `dart format .`
- [ ] `flutter analyze`
- [ ] `flutter test`
- [ ] Design canonique figé ou `N/A`
- [ ] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| | | | |

## Hors scope

…

## Artefacts temporaires

- `refs/<slug>/` : supports versionnés pendant le chantier → absorber / purger avant `done`
- `plans/<slug>/` : gitignored, jamais source de vérité
