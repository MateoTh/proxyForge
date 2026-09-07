---
type: testing
area: testing
tags: [bdd, gherkin]
---

# BDD / Gherkin — proxyforge

## Principe

La spec porte les **scénarios de cadrage** (Given / When / Then). Les preuves
exécutables sont des tests `bloc_test` / `flutter_test` sous `test/`, alignés
**1:1** sur ces scénarios, écrits **rouges avant le code**.

Il n'y a pas de `*_bdd.feature` dans le dépôt. Pas de `bdd_widget_test`.

## Qualité minimale d'un scénario

- Given / When / Then clairs (dans la spec, section cadrage)
- Au moins un scénario d'erreur pour un flux non trivial
- Exercer un **SUT réel** (parser, extracteur, orchestrateur, Cubit, widget
  de production)
- Pas de harness qui rejoue la règle métier
- **Ni réseau, ni GPU** : réponses Scryfall en fixtures JSON
  (`test/fixtures/scryfall/`), `http.Client` et lanceur de process mockés

## Exemple (domaine)

```gherkin
Feature: ExtractFaces

  Scenario: A transform card yields two printable faces
    Given a Scryfall card with layout "transform" and two card_faces
    When faces are extracted
    Then two faces are returned, the second suffixed " (back)"

  Scenario: A split card yields a single face despite card_faces
    Given a Scryfall card with layout "split" and two card_faces
    When faces are extracted
    Then exactly one face is returned, from the root image_uris
```

Voir aussi [test/AGENTS.md](../../test/AGENTS.md).
