---
id: FT-047
title: "Mobile — Réglages plein écran (Deck · Installation)"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-044, FT-032, FT-030, FT-012]
evolves: "FT-044 (`settingsOpen` sans écran → écran plein), FT-032 (Réglages v2 portés sur mobile, sans ZIP ni upscale)"
created: 2026-09-11
updated: 2026-09-11
started: 2026-09-11
completed: 2026-09-11
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-047 : Mobile — Réglages

## Contexte

Rangées 7 (Deck) et 8 (Installation) de `refs/mobile/`. Le `ForgeCubit`
porte déjà tout : `settingsOpen`, `setPaper`, `setBleed`, `setDuplex`,
`chooseBackPreset`, `chooseBackImage`, `clearBackImage`, `clearCache`,
`closeSettings`. Sur mobile, les Réglages sont une **page plein écran** qui
remplace l'écran courant tant que `settingsOpen` est vrai.

La maquette a été dessinée avant trois arbitrages du 2026-09-11 qui la
**réduisent** :

| Bloc de la maquette | Décision | Conséquence |
|---------------------|----------|-------------|
| Sortie « ZIP · PDF · Les deux » | Pas de ZIP sur mobile | Groupe **retiré** ; l'onglet Deck commence à Impression |
| Face arrière « Suffixe (back) » + aperçu du nom de fichier | Nommage ZIP | Groupe **retiré** |
| « Proposer l'impression à la fin » | Pas de `printing` | Ligne **retirée** |
| « Enregistrer les PDF dans › » | Dossier fixe (Documents) | Ligne **informative** sans chevron |

Deux sujets restent **à arbitrer avec l'utilisateur** (il l'a demandé) et
sont donc **hors de cette spec** : l'interrupteur « Repères de coupe » (le
domaine a `CutMarks` à quatre valeurs + traits aux coins FT-013) et le
**nommage des dos** (maquette « Officiel · Sombre · Uni », domaine
« Classique · Classique uni · Proxy » — cette spec affiche les libellés du
domaine, `BackPreset.label`).

## Objectif

Une page Réglages fidèle à la maquette (moins les blocs retirés) : en-tête
retour + « Réglages », onglets Deck / Installation, groupe Impression
(Papier, Fond perdu, Recto-verso) avec sa note, Image du dos (dos intégrés,
Aucune, Personnalisée), Fichiers (dossier informatif), Cache (Vider),
Upscale (indisponible). Le choix du papier et du fond perdu passe par une
feuille d'options construite avec les composants de la maquette.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-047-…` | Source de vérité exécutable |
| 2 | Demande produit | Décisions du 2026-09-11 (pas de ZIP, pas de `printing`, dossier fixe ; repères de coupe et nommage des dos à reprendre) | Intention |
| 3 | UX / maquette | `refs/mobile/proxyforge-mobile.html` rangées 7, 8, composants rangée 10 | Figée ci-dessous |
| 4 | Précédent | `SettingsPanel` desktop (FT-032), `formats.dart` (`printNote`, `backNote`, `backImageHelpNoDuplex`, `formatBytes`) | Copy et mécanique |

## Référence design canonique (si UI)

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| Réglages · Deck | 402 × 874 | `reglages-deck-a/b/c` | Tokens, dimensions, copy ; groupe Sortie et ligne Repères de coupe non rendus |
| Réglages · Installation | 402 × 874 | `reglages-installation-a/b/c` | idem ; Face arrière et « Proposer l'impression » non rendus |
| Feuille d'options (Papier, Fond perdu) | — | Cadre de la feuille des impressions (rangée 3) + lignes de réglage 52 (rangée 10) | Composition de composants existants, aucun visuel nouveau |

## Contrat UI / copy / responsive (si UI)

| Flux / écran | Titres / copy figés | Blocs / ordre | Composants partagés | Variantes responsive | Notes |
|--------------|---------------------|---------------|---------------------|----------------------|-------|
| En-tête | « Réglages » (17/600, `letter-spacing −0.02em`) | Barre 52, `padding 0 6`, `gap 4`, chevron retour 44 × 44 `prt` | — | — | Retour → `closeSettings()` |
| Onglets | « Deck » · « Installation » (`settingsTabLabel`) | `padding 4 16 12` ; segmenté **36**, `padding 3`, radius 10, fond `hl`, 14/500 ; actif : fond `sf`, `fg1`, ombre `0 1 2 rgba(25,30,37,.12)` ; inactif `fg3` | `MobileTabs` | — | État local de la page ; Deck par défaut |
| Contenu | — | `padding 0 16 16`, `gap 20`, défilant ; titre de groupe 13/600 `fg3` capitales `letter-spacing .05em` `padding 0 2`, `gap 8` sous le titre | `_Group` | — | — |
| Deck · Impression | « IMPRESSION » · « Papier » → `paper.label` · « Fond perdu » → `bleedValueLabel` (« 3 mm », « 0 mm ») · « Recto-verso » (interrupteur) · note `duplexNote` : « Les versos sont imprimés sur la page suivante, en miroir horizontal pour l’alignement. » (recto-verso) / `backImageHelpNoDuplex` (désactivé), 12.5 `fg4` / 1.5 `padding 0 2` | Groupe de lignes 52 (`MobileRowGroup`) : deux `MobileNavRow`, une `MobileSwitchRow` (`padding 0 16`, interrupteur 51 × 31 `pr` / `bd`) | `MobileRowGroup`, `MobileNavRow`, `MobileSwitchRow` | — | Papier / Fond perdu → feuille d'options ; interrupteur → `setDuplex(longEdge)` / `setDuplex(off)` ; **« Repères de coupe » non rendu** (à arbitrer) |
| Deck · Image du dos | « IMAGE DU DOS » · légendes `BackPreset.label` (« Classique », « Classique uni », « Proxy »), « Aucune », « Personnalisée » (11 `fg3`, `nowrap`) | Liste horizontale `gap 10` ; tuile **74 × 103** radius 6 ; dos intégré : `Image.asset(preset.assetPath)` ; Aucune : fond `bd` + icône barrée ; Personnalisée : fond `fg3` + icône image ; sélectionnée : anneau 2 `bg` + 4 `pr`, sinon bordure 1 `bd` ; groupe à **opacité .5 et inerte** quand recto-verso désactivé | `BackTile` | — | Tap → `chooseBackPreset(p)` / `clearBackImage()` / `chooseBackImage()` ; sélection = `backPreset`, sinon `backImagePath != null` → Personnalisée, sinon Aucune |
| Installation · Fichiers | « FICHIERS » · « Enregistrer les PDF dans » + chemin mono 12.5 `fg3` (`outputDirLabel` : deux derniers segments, « Documents/proxyforge ») | Ligne `min-height 60`, `padding 10 12 10 16`, **sans chevron** | `_InfoRow` | — | Informative (dossier fixe, décision 4) |
| Installation · Cache | « CACHE » · « Images Scryfall » · `cacheSummary` : « 312 Mo · 412 images » (12.5 `fg3`) / « Inconnu » · bouton « Vider » (36, `padding 0 12`, bordure `bd`, radius 10, 13/500, icône corbeille 16 `fg3`) | Ligne `min-height 60`, `padding 10 12 10 16` | `MobileSecondaryButton(height 36)` | — | Vider → `clearCache()` |
| Installation · Upscale | « UPSCALE » · « Indisponible sur mobile. Les images sont imprimées en `745×1040` ; l’upscale ×2 à ×4 reste réservé à proxyforge Desktop. » (13.5 `fg3` / 1.5, taille en mono 12.5, icône info 18 `fg4`) | Carte `padding 12 16`, bordure `hl`, radius 12, `sf`, `gap 12` | — | — | — |
| Feuille d'options | Titre = libellé de la ligne (« Papier », « Fond perdu ») 17/600 ; options : `paper.label` (A4, A3, Letter, Tabloid) / `bleedValueLabel` (0 mm … 3 mm) | Cadre de feuille (`sf`, radius 20, poignée 36 × 5, ombre) ; `MobileRowGroup` d'options 52 avec coche 20 `pr` sur la courante ; `padding 6 16 16` puis `SafeArea` | `MobileOptionSheet` | — | Tap → `setPaper` / `setBleed` puis fermeture |

### Copy interdite

| Libellé à proscrire | Pourquoi | Libellé retenu |
|---------------------|----------|----------------|
| « ZIP », « Les deux », « Suffixe », « (back) » | Pas de ZIP sur mobile | — (blocs retirés) |
| « Proposer l'impression à la fin » | Pas de `printing` | — |
| « via Upscayl » (maquette) | La détection d'Upscayl est supprimée (FT-032/033), le moteur est intégré côté desktop | « l’upscale ×2 à ×4 reste réservé à proxyforge Desktop » |
| « Sur mon iPhone / proxyforge » | Libellé propre à l'app Fichiers iOS, non dérivable | Deux derniers segments du chemin réel |

## Invariants de cohérence (si UI)

- Toute valeur affichée vient de `state.settings` ; toute action passe par le Cubit (aucun réglage local hormis l'onglet courant).
- Repos (« Sortie », « Recto-verso ») et Terminé (engrenage) rouvrent cette page ; `forge()` la ferme (Cubit).
- Le groupe Image du dos suit exactement `PrintSettings` : `backPreset` → tuile du preset ; sinon `backImagePath` → Personnalisée ; sinon Aucune.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| `Duplex` | — | `off` | Interrupteur éteint, note « Sans recto-verso… », groupe dos atténué et inerte | AC-2, AC-3 |
| `Duplex` | — | `longEdge` / `shortEdge` | Interrupteur allumé ; l'interrupteur ré-allumé pose **`longEdge`** (bord long, seul mode de la maquette) | AC-2 |
| `Bleed` | — | `none` … `mm3` | « 0 mm » … « 3 mm » | AC-2, AC-7 |
| `PaperSize` | — | 4 valeurs | Toutes proposées dans la feuille | AC-2 |
| `BackPreset` | — | 3 valeurs | Tuiles dans l'ordre de l'enum, puis Aucune, Personnalisée | AC-3 |
| `CacheStats` | — | `null` | « Inconnu », Vider actif | AC-4, AC-7 |
| `SettingsTab` | — | `deck` / `installation` | Contenu de l'onglet | AC-1 |

## Persistance / offline (si applicable)

`N/A`.

## Critères d'acceptation

- [x] AC-1 : Quand `settingsOpen` est vrai, `MobileForgePage` rend la page Réglages à la place de l'écran de phase : en-tête « Réglages » + chevron (→ `closeSettings`), onglets Deck (défaut) / Installation qui basculent le contenu.
- [x] AC-2 : Deck · Impression : « Papier » montre `paper.label` et ouvre la feuille d'options (choisir « Letter » → `setPaper(letter)`) ; « Fond perdu » montre `bleedValueLabel` et ouvre sa feuille (choisir « 2 mm » → `setBleed(mm2)`) ; l'interrupteur « Recto-verso » reflète `duplex != off` et appelle `setDuplex(off)` / `setDuplex(longEdge)` ; la note suit `duplexNote`.
- [x] AC-3 : Deck · Image du dos : cinq tuiles, sélection selon `PrintSettings` ; taps → `chooseBackPreset`, `clearBackImage`, `chooseBackImage` ; groupe atténué (opacité .5) et inerte quand `duplex == off`.
- [x] AC-4 : Installation : « Enregistrer les PDF dans » + `outputDirLabel`, sans chevron ; « Images Scryfall » + `cacheSummary` ; « Vider » → `clearCache()` ; carte Upscale avec la copy figée.
- [x] AC-5 : Aucun bloc retiré n'est rendu : pas de « ZIP », « Suffixe », « Proposer l'impression », « Repères de coupe ».
- [x] AC-6 : Repos → « Sortie » / « Recto-verso » / engrenage appellent `openSettings()` (déjà FT-044) et la page Réglages apparaît quand l'état passe `settingsOpen`.
- [x] AC-7 : `bleedValueLabel`, `duplexNote`, `outputDirLabel`, `cacheSummary` sont purs et testés ; `flutter analyze` propre, `flutter test` vert, `dart format` sans diff.

## Cible de convergence

### Architecture cible

- `mobile/screens/mobile_settings_screen.dart`, `mobile/widgets/mobile_tabs.dart`, `mobile/widgets/mobile_switch_row.dart`, `mobile/widgets/back_tile.dart`, `mobile/widgets/mobile_option_sheet.dart` ; `MobileForgePage` : aiguillage `settingsOpen`.

### Reliquats / dépréciations

- « Repères de coupe » : **question ouverte** (interrupteur vs `CutMarks` à quatre valeurs + coins FT-013).
- Nommage des dos : **question ouverte** (Officiel / Sombre / Uni vs Classique / Classique uni / Proxy).
- Page de licences / À-propos : non rendue sur mobile (pas de moteur AGPL embarqué) — à décider.

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| AC-1..5 | Présentation mobile | `mobile/screens/mobile_settings_screen.dart` | Nouveau |
| AC-1 | Présentation mobile | `mobile/widgets/mobile_tabs.dart` | Nouveau |
| AC-2 | Présentation mobile | `mobile/widgets/mobile_switch_row.dart` | Nouveau |
| AC-3 | Présentation mobile | `mobile/widgets/back_tile.dart` | Nouveau |
| AC-2 | Présentation mobile | `mobile/widgets/mobile_option_sheet.dart` | Nouveau |
| AC-7 | Présentation mobile | `mobile/mobile_formats.dart`, `mobile/mobile_keys.dart` | + copy, + clés |
| AC-1/6 | Présentation mobile | `mobile/mobile_forge_page.dart` | Aiguillage `settingsOpen` |

## Précédents réutilisés

| Mécanisme | Précédent (fichier:lignes) | Réutilisé tel quel / étendu / aucun |
|-----------|----------------------------|--------------------------------------|
| Groupes de réglage, notes | `settings_panel.dart` (`_Group`, `_Note`) | Pattern repris |
| Dos intégrés (assets, `materialize`) | FT-030, `ForgeCubit.chooseBackPreset` | Tel quel |
| Copy | `formats.dart` (`settingsTabLabel`, `backImageHelpNoDuplex`, `formatBytes`) | Tel quel |
| Cadre de feuille | `printings_sheet.dart` | Pattern repris |
| Lignes 52 | `mobile_rows.dart` | Tel quel + `MobileSwitchRow` |

## Scénarios BDD de cadrage

### Couche présentation

```gherkin
Feature: MobileForgePage — Réglages

  Scenario: AC-1 - Settings replace the phase screen and switch tabs
    Given phase idle with settingsOpen true
    Then "Réglages", "Deck", "Installation", "IMPRESSION", "IMAGE DU DOS" are visible and "DECKLIST" is not
    When the user taps "Installation"
    Then "FICHIERS", "CACHE", "UPSCALE" are visible and "IMPRESSION" is not
    When the user taps the back chevron
    Then closeSettings is called

  Scenario: AC-2 - Paper and bleed open option sheets, duplex toggles
    Given settings paper A4, bleed 1 mm, duplex longEdge
    Then "A4", "1 mm" are visible and the switch is on
    When the user taps "Papier" then "Letter"
    Then setPaper(letter) is called
    When the user taps "Fond perdu" then "2 mm"
    Then setBleed(mm2) is called
    When the user taps the switch
    Then setDuplex(off) is called
    Given duplex off
    Then the switch is off, the note reads « Sans recto-verso, aucun verso n’est imprimé. » and tapping the switch calls setDuplex(longEdge)

  Scenario: AC-3 - Back tiles
    Given backPreset classic
    Then tiles "Classique", "Classique uni", "Proxy", "Aucune", "Personnalisée" are visible and the classic tile is selected
    When the user taps "Proxy" / "Aucune" / "Personnalisée"
    Then chooseBackPreset(proxy) / clearBackImage / chooseBackImage are called
    Given duplex off
    Then tapping "Proxy" calls nothing

  Scenario: AC-4 - Installation
    Given outputDir "/data/user/0/dev.thiebaultmateo.proxyforge/app_flutter/Documents/proxyforge" and cache 1,3 Go · 412 images
    Then "Documents/proxyforge", "Images Scryfall", "1,3 Go · 412 images", "Indisponible sur mobile" are visible
    When the user taps "Vider"
    Then clearCache is called

  Scenario: AC-5 - Removed blocks are absent
    Then "ZIP", "Suffixe", "Proposer l'impression à la fin", "Repères de coupe" are not found on either tab
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `mobile_formats.dart` | Pur | `mobile_formats_test.dart` (+ groupe FT-047) | `bleedValueLabel` ×4, `duplexNote` ×2, `outputDirLabel` ×2, `cacheSummary` ×2 |
| écran + widgets | Widget | `test/features/forge/presentation/mobile/mobile_settings_test.dart` | AC-1 → AC-5 |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests unitaires | Code | Preuves |
|----|------------|---------------|-----------------|------|---------|
| AC-1 | En-tête, onglets | Settings replace | — | `mobile_settings_screen`, `mobile_tabs`, `mobile_forge_page` | `flutter test` |
| AC-2 | Impression | Paper/bleed/duplex | `bleedValueLabel`, `duplexNote` | `mobile_option_sheet`, `mobile_switch_row` | idem |
| AC-3 | Image du dos | Back tiles | — | `back_tile` | idem |
| AC-4 | Installation | Installation | `outputDirLabel`, `cacheSummary` | `mobile_settings_screen` | idem |
| AC-5 | Copy interdite | Removed blocks | — | — | idem |
| AC-6 | — | (FT-044) | — | `mobile_forge_page` | idem |
| AC-7 | — | — | tous | — | `analyze`, `format` |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-09-11 | Groupe Sortie, Suffixe, « Proposer l'impression » (maquette) | Retirés (pas de ZIP, pas de `printing`) | Contrat, AC-5 |
| 2026-09-11 | « Enregistrer les PDF dans › » (sélecteur) | Ligne informative, chemin réel | Contrat Fichiers |
| 2026-09-11 | Interrupteur « Repères de coupe » | Non rendu, question à l'utilisateur | Dettes |
| 2026-09-11 | Interrupteur Recto-verso à trois états | On = bord long, off = désactivé (bord court non exposé sur mobile) | Variantes, AC-2 |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| Repères de coupe | Défaut du domaine (`CutMarks.front` + coins) appliqué | Question utilisateur, puis spec | |
| Nommage des dos (Officiel / Sombre / Uni) | `BackPreset.label` | Question utilisateur | |
| Bord court | — | Si demandé | |

## Validation finale / preuves

- [x] `dart format .`
- [x] `flutter analyze`
- [x] `flutter test`
- [x] Design canonique figé (`refs/mobile/` rangées 7, 8 ; blocs retirés consignés)
- [x] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-11 | **GO** | Aucun. Ajustements de test en P5 : les tuiles de dos portent un squelette animé en boucle tant que l'asset n'est pas décodé (`pumpAndSettle` remplacé par deux `pump`) ; la tuile « Personnalisée » dépasse l'écran (défilement avant le tap). Deux questions restent ouvertes pour l'utilisateur : interrupteur « Repères de coupe », nommage des dos. | `ae7feae` |

```
$ dart format .
Formatted 211 files (0 changed)

$ flutter analyze
No issues found! (ran in 3.7s)

$ flutter test
00:08 +457: All tests passed!
```

Nouveaux tests : `mobile_formats_test.dart` (+4), `mobile_settings_test.dart` (9).
Suite : 444 → 457 tests.

## Hors scope

- Jetons (FT-048), repères de coupe, nommage des dos, licences / À-propos mobile, persistance des réglages.

## Artefacts temporaires

- `refs/mobile/` : reste.
