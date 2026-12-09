---
id: FT-094
title: "Web — retirer « Comment ça marche » de la barre"
status: done
priority: medium
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-089]
evolves: "FT-089"
created: 2026-12-09
updated: 2026-12-09
started: 2026-12-09
completed: 2026-12-09
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-094 : Web — retirer « Comment ça marche » de la barre

**Pipeline allégé (niveau 1)** : on retire un lien de la barre web, sans rien
ajouter ni déplacer.

## Contexte

Retour de Matéo (2026-12-09) : « le bouton "comment ça marche" ne fonctionne
pas, retire le ».

Le lien de `WebAppBar` (FT-089 AC-1) fait défiler l'accueil vide jusqu'au
bloc des étapes. En 1280 × 800, ce bloc est déjà à l'écran : le clic ne
produit rien de visible, le bouton paraît cassé.

Hors périmètre : la ligne « Comment ça marche › 3 étapes » de l'accueil
téléphone (web étroit, `MobileHomeScreen(isWeb)`), qui ouvre la feuille A2b
et fonctionne (FT-089 AC-7). Elle reste, avec le libellé
`webHowItWorksLabel`.

## Critères d'acceptation

- [x] **AC-1 — Barre sans lien.** `WebAppBar` n'a plus de lien « Comment ça
  marche », dans aucune phase ni largeur : il ne reste que la marque et
  « Réglages ». Le paramètre `onHowItWorks`, `ForgeKeys.webHowItWorks`, le
  défilement `_scrollToSteps` de `ForgePage` et `WebHomeView.stepsKey`
  disparaissent. `ForgeKeys.webSteps` et le bloc des étapes restent.
- [x] **AC-2 — Accueil téléphone inchangé.** La ligne « Comment ça marche ›
  3 étapes » ouvre toujours la feuille A2b (test FT-089 AC-7 vert, inchangé).
- [x] **AC-3 — Zéro régression.** `dart format`, `flutter analyze` (pas de
  nouvelle alerte), `flutter test`, `flutter build web` ; capture de
  l'accueil web 1280 clair.

## Scénarios BDD de cadrage

```gherkin
Feature: No "Comment ça marche" link in the web bar

  Scenario: AC-1 - The empty web home bar has no "Comment ça marche"
    Given the web home is empty, at 1280 × 800 and at 720 × 800
    Then the web bar shows the brand and "Réglages"
    And it shows no "Comment ça marche"
```

## Tests requis

- `web_home_test` : FT-094 AC-1 en 1280 et 720 ; les deux tests FT-089 AC-1
  du lien (présence, défilement) sont retirés.
- `mobile_web_home_test` AC-7 : inchangé.

## Preuve du rouge (P3)

```text
$ flutter test test/features/forge/presentation/web/web_home_test.dart --plain-name FT-094
Expected: no matching candidates
  Actual: _DescendantWidgetFinder:<Found 1 widget with text "Comment ça marche" descending from …
   Which: means one was found but none were expected
00:00 +0 -1: FT-094 AC-1 — … (1280) [E]
00:01 +0 -2: FT-094 AC-1 — … (720) [E]
```

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-12-09 | FT-089 AC-1 : lien « Comment ça marche » dans la barre web, qui fait défiler jusqu'aux étapes | Retiré (retour de Matéo : sans effet visible en grand écran) | `web_home_test`, `web_app_bar.dart`, `forge_page.dart`, `web_home_view.dart` |

## Validation finale / preuves

Relevé le 2026-12-09 sur `ft/web-sans-comment` (commit [NEW] suivant 83ca3dc).

```text
$ dart format --output=none --set-exit-if-changed lib test tool
Formatted 452 files (0 changed) in 1.27 seconds.

$ flutter analyze
127 issues found.        # toutes deprecated_member_use du SDK, comme main (838009c)

$ flutter test
00:42 +1590 -1: Some tests failed.
Failing tests: test/features/forge/data/process_upscale_runner_test.dart: AC-7 - Kill
```

« Kill » : délai de 30 s dépassé dans la suite complète, échec identique sur
`main` (dette FT-091), sans lien avec FT-094. FT-094 AC-1 (1280, 720) et
FT-089 AC-7 (feuille de l'accueil téléphone) sont verts.

```text
$ flutter build web --no-web-resources-cdn --base-href /
✓ Built build/web
```

Capture du vrai build, accueil 1280 clair : la barre ne porte plus que la
marque et « Réglages » ([capture](../../refs/web-accueil/qa/ft094-accueil-1280-light.jpg)).

**Verdict : GO.**
