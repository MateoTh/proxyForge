---
id: FT-087
title: "Défauts d'impression du web et du desktop — A4, sans recto-verso, bord court à l'activation"
status: done
priority: medium
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [EN-005, FT-086, FT-050, FT-055]
evolves: "FT-050"
created: 2026-12-08
updated: 2026-12-08
started: 2026-12-08
completed: 2026-12-08
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-087 : Défauts d'impression du web et du desktop

**Pipeline allégé (niveau 1)** : des valeurs par défaut, aucun écran ni texte
nouveau. Spec, tests et code dans des commits séparés ; QA dans la spec.

## Contexte

Demande de l'utilisateur (2026-12-08), après la mise en ligne du web : A3,
retournement par le bord court, pas de recto-verso. Dans le modèle, recto-verso
et sens de retournement sont **un seul réglage** (`Duplex { off, longEdge,
shortEdge }`, FT-055). Arbitrage de l'utilisateur :
- par défaut, **pas de recto-verso** (`Duplex.off`), donc un seul PDF ;
- l'interrupteur « Recto-verso » des écrans mobiles, quand on l'active sur le
  web, passe en **bord court** (`Duplex.shortEdge`) au lieu du bord long ;
- portée : **web et desktop**. Le mobile natif ne change pas (A4, recto-verso
  désactivé, activation en bord long : FT-050).

A3 est le papier par défaut du domaine (`PrintSettings.paper`). **Correction de l'utilisateur (2026-12-08, après la clôture) : le défaut est A4**, pas A3 — voir le journal de pivot.

## Objectif

Une première visite du web, ou un premier lancement du desktop, part de
**A4, sans recto-verso**. Les réglages déjà enregistrés ne changent pas.

## Variantes de domaine

| Racine | Papier | Recto-verso par défaut | Interrupteur mobile activé |
|--------|--------|------------------------|----------------------------|
| Desktop | A4 (était A3) | `off` (était `longEdge`) | — (contrôle segmenté à trois valeurs, inchangé) |
| Web | A4 (était A3) | `off` (était `longEdge`) | `shortEdge` (était `longEdge`) |
| Mobile natif | A4 | `off` (inchangé) | `longEdge` (inchangé) |

`PrintSettings()` garde `duplex: Duplex.longEdge` : le défaut du domaine ne
bouge pas (tests, planche de calibrage, codec). Les racines fixent leurs
défauts, comme `mobileInitialSettings` (EN-001).

## Critères d'acceptation

- [x] **AC-1 — Desktop.** `desktopInitialSettings(String outputDir)`
  (`lib/app/desktop_defaults.dart`) rend `ForgeSettings(outputDir: outputDir,
  print: PrintSettings(paper: PaperSize.a4, duplex: Duplex.off))`.
  `composition_root.dart` l'utilise. Le reste reste aux défauts desktop.
- [x] **AC-2 — Web.** `webInitialSettings()` rend les défauts desktop dans
  `/out`, sans upscale :
  `desktopInitialSettings(VirtualFiles.out).copyWith(skipUpscale: true)`.
  EN-005 AC-6 (« ceux du desktop ») reste vrai.
- [x] **AC-3 — Interrupteur des écrans mobiles.** `MobileSettingsScreen`
  reçoit `duplexOn` (défaut `Duplex.longEdge`), la valeur émise quand on
  active l'interrupteur. `MobileForgePage` passe `Duplex.shortEdge` si
  `isWeb`, sinon `Duplex.longEdge`.
- [x] **AC-4 — Réglages enregistrés.** Un `settings.json` existant garde ses
  valeurs (le codec ne remplit que les champs absents, avec les défauts de la
  racine).
- [x] **AC-5 — Zéro régression.** `flutter analyze`, `flutter test`,
  `dart format --set-exit-if-changed .`, `flutter build web` et
  `flutter build macos`. Mobile natif inchangé.

## Scénarios BDD de cadrage

```gherkin
Feature: Default print settings

  Scenario: AC-1 - Desktop starts in A4 without duplex
    Given desktopInitialSettings("/docs/proxyforge")
    Then the output dir is "/docs/proxyforge"
    And the paper is A4 and duplex is off
    And upscale is not skipped and the output is the PDF

  Scenario: AC-2 - Web defaults are the desktop ones, in /out, without upscale
    Then webInitialSettings() equals desktopInitialSettings("/out") with skipUpscale

  Scenario: AC-3 - On the web, turning duplex on picks the short edge
    Given the mobile Réglages on the web with duplex off
    When the Recto-verso switch is turned on
    Then setDuplex(shortEdge) is called

  Scenario: AC-3 - Native mobile still turns duplex on to the long edge
    Given the mobile Réglages on a phone with duplex off
    When the Recto-verso switch is turned on
    Then setDuplex(longEdge) is called

  Scenario: AC-4 - Saved settings keep their duplex
    Given a saved settings.json with duplex longEdge and paper A4
    When the web root starts
    Then the settings are A4 and long edge
```

## Tests / preuves

| AC | Test |
|----|------|
| AC-1 | `test/app/desktop_defaults_test.dart` |
| AC-2 | `test/app/web_defaults_test.dart` (attente mise à jour : défauts desktop) |
| AC-3 | `test/features/forge/presentation/mobile/mobile_web_test.dart` (+2) ; `mobile_settings_test.dart` (bord long natif) inchangé |
| AC-4 | `test/app/web_composition_root_test.dart` (+1) |
| AC-5 | Sorties collées |

## Journal de pivot

| Date | Décision | Impacts |
|------|----------|---------|
| 2026-12-08 | Correction de l'utilisateur après la clôture : papier par défaut **A4** au lieu d'A3 (web et desktop) | `desktopInitialSettings` et donc `webInitialSettings` ; tests d'AC-1, AC-2 et de la première visite web mis à jour ; `PrintSettings()` reste en A3 (domaine, calibrage) ; le mobile natif était déjà en A4 |
| 2026-12-08 | Défauts portés par les racines, pas par `PrintSettings` | Domaine, codec et calibrage inchangés ; un test d'EN-005 AC-6 change d'attente (web = défauts desktop) |

## Validation finale

- [x] `dart format --set-exit-if-changed .` : 429 fichiers, 0 changé
- [x] `flutter analyze` : 111 infos, toutes `deprecated_member_use` du SDK
- [x] `flutter test` : +1404, 1 échec : `process_upscale_runner_test` « AC-7 - Kill » (délai de 30 s dépassé), test instable connu ; fichier et SUT intouchés par la branche, vert seul avec et sans les changements
- [x] `flutter build web --release --no-web-resources-cdn` et `flutter build macos` (65,5 Mo) : OK
- [x] Essai web, préréglage mobile, `settings.json` supprimé (première visite) : Repos « PDF · A3 », « Recto-verso : Désactivé » ; Réglages : interrupteur coupé, activé → « Sens de retournement : Bord court » ; recoupé ensuite
- [x] QA

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-12-08 | **GO** — 5/5 AC après correction A4 (`8cd735a`) : format 0 changé (429), analyze 111 infos SDK, `flutter test` +1404 (seul échec : « AC-7 - Kill », instable connu, hors branche), builds web et macOS OK ; essai web en première visite : « PDF · A4 », « Recto-verso : Désactivé » | Aucun | `8cd735a` |
| 2026-12-08 | **GO** — 5/5 AC (pipeline allégé) | Aucun. Desktop vérifié par le test de `desktopInitialSettings` et la lecture de `composition_root.dart` (pas de premier lancement réel : les réglages du poste existent déjà) | voir le commit [QA] |

## Hors scope

- Changer les défauts du mobile natif.
- Republier le site (workflow manuel, après accord).
