---
id: FT-044
title: "Mobile — Repos, En cours, Erreur bloquante et composants de base"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [EN-001, FT-002, FT-043]
evolves: "EN-001 (shell MobileForgePage remplacé), FT-002 (états Repos / En cours / Erreur portés sur mobile)"
created: 2026-09-11
updated: 2026-09-11
started: 2026-09-11
completed: 2026-09-11
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-044 : Mobile — Repos, En cours, Erreur bloquante

## Contexte

EN-001 a posé le socle (plateformes, racine mobile, `Sharer`) avec un shell
sans écran. Cette spec porte les trois premiers états de `ForgePhase` sur la
maquette mobile (`refs/mobile/proxyforge-mobile.html`, rangées 1, 4, 6 et
composants de la rangée 10). Le `ForgeCubit` est **partagé** avec le desktop :
aucune nouvelle règle métier, seulement une projection mobile de l'état.

Différence de flux avec le desktop (arbitrée ici) : la maquette Repos n'a
**qu'un** bouton « Forger » et l'Aperçu porte « Forger N cartes ». Sur mobile,
**Forger** depuis Repos ouvre l'**Aperçu** (`openPreview`) — c'est là que
l'utilisateur choisit les illustrations puis lance la forge (FT-045). Les
échecs de résolution (Scryfall injoignable, aucune carte reconnue) sortent
donc de `openPreview` et reviennent sur l'écran Repos avec la carte d'erreur
(rangée 6), exactement comme le desktop.

## Objectif

Un `MobileForgePage` qui rend Repos (decklist éditable + Coller, lignes de
réglage, note upscale, Forger 48 px), En cours (résumé, étapes sans
l'upscale, bandeau de progression persistant + Annuler) et Erreur bloquante
(Repos + carte d'erreur), pixel-fidèle à la maquette, thèmes clair et sombre,
tous les tests widget verts. Les phases `preview` et `done` restent des
placeholders techniques jusqu'à FT-045 / FT-046.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-044-…` | Source de vérité exécutable |
| 2 | Demande produit | Discussion du 2026-09-11 (version mobile, pas d'upscale) | Intention |
| 3 | UX / maquette | `refs/mobile/proxyforge-mobile.html` rangées 1, 4, 6, 10 | Figée ci-dessous |
| 4 | Précédent | `ForgePage` desktop (FT-002 / FT-012), `formats.dart` | Copy partagée quand identique |

## Référence design canonique (si UI)

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| Repos | 402 × 874 (iPhone), 390+ (Pixel) | artboards `repos-a` (clair), `repos-b` (sombre), `repos-c` (Pixel) | Tokens, dimensions, copy exacts |
| En cours | idem | `encours-a` (étape 3, déterminée), `encours-b` (étape 4, indéterminée), `encours-c` | idem |
| Erreur bloquante | idem | `erreur-a` (Scryfall injoignable), `erreur-b` (Aucune carte reconnue), `erreur-c` | idem |
| Composants | — | `composants-a` / `composants-b` : boutons 48 / 44 / 32, lignes de réglage 52, bandeau, étape | Gabarits partagés |

Structure commune d'un écran (source HTML) : barre d'état système (54, gérée
par `SafeArea`), **barre de titre 52** (`padding 0 6 0 16`, `gap 9`, marque
24, wordmark 17/600 `letter-spacing −0.02em`, spacer, bouton engrenage
44 × 44 radius 12 icône 22 `fg3`), **contenu** (`padding 8 16 16`, `gap 16`),
**pied** (`bg sf`, `border-top hl`, `padding 12 16`, `gap 10`, puis zone
d'indicateur home 22 = `SafeArea` bas).

## Contrat UI / copy / responsive (si UI)

| Flux / écran | Titres / copy figés | Blocs / ordre | Composants partagés | Variantes responsive | Notes |
|--------------|---------------------|---------------|---------------------|----------------------|-------|
| Repos — en-tête decklist | « DECKLIST » (13/600 `fg3`, capitales, `letter-spacing .05em`) · bouton « Coller » (chip 32, `padding 0 12`, radius 8, `prbg`/`prt`, 13/500, icône presse-papiers 14) | Ligne `space-between` | `MobileChipButton` | Pleine largeur | Coller lit le presse-papiers texte et remplace la decklist |
| Repos — champ decklist | Placeholder = `DecklistField.placeholder` (3 lignes) | Hauteur **210**, bordure 1 `bd`, radius 12, fond `sf`, `padding 12 14`, mono 13 / 1.6, texte `fg2`, placeholder `fg4` | `MobileDecklistField` | Pleine largeur | Éditable ; focus → bordure `pr` |
| Repos — lignes de réglage | « Sortie » → `outputRowValue` (« PDF · A4 ») · « Recto-verso » → `backRowValue` · « Jetons » → « Détection auto » | Groupe : bordure 1 `hl`, radius 12, fond `sf` ; ligne **52**, `padding 0 12 0 16`, `gap 12`, icône 20 `fg3`, libellé 15 `fg1` (flex), valeur 14 `fg3`, chevron 20 `fg4`, séparateur `hl` entre lignes | `MobileRowGroup`, `MobileNavRow` | Pleine largeur | Sortie et Recto-verso → `openSettings()` (écran FT-047) ; Jetons → **inactif** jusqu'à FT-048 (reliquat) |
| Repos — note | « Impression en `745×1040` — l'upscale ×2 à ×4 se fait sur proxyforge Desktop. » (13 `fg3`, `745×1040` en mono 12.5, icône info 16 `fg4`) | Sous le groupe | — | — | Copy figée `mobileUpscaleNote` |
| Repos — pied | « Forger » (48, radius 12, `pr`/blanc 16/600, icône marteau 18 ; désactivé `hl`/`fg4`) | Pied | `MobilePrimaryButton` | — | `onPressed` = `openPreview` si `canForge`, sinon désactivé |
| En cours — résumé | `inputDisplayName(input)` (mono 14/500 `fg1`) · `runSummaryDetail` : « 68 lignes, 71 cartes · PDF A4 recto-verso » (13 `fg3`) | Carte `padding 12 14`, bordure `hl`, radius 12, `sf`, icône fichier 20 `fg3`, chevron bas 20 `fg4` (décoratif) | `RunSummaryCard` | — | Le chevron n'ouvre rien (maquette : formulaire replié) |
| En cours — étapes | Titres `mobileStepTitle` : « Parsing de la decklist », « Résolution Scryfall », « Téléchargement », « Construction du PDF » ; détail = `StepProgress.detail` | Groupe bordure `hl`, radius 12, `sf` ; ligne `grid 22px 1fr`, `gap 14`, `padding 16`, séparateur `hl` ; icône 20 : fait `ok` coche-cercle, en cours loader `prt`, à faire cercle `bd` ; titre 15/500 (`fg4` si à faire) ; détail mono 12 `fg3` **sous** le titre ; barre 4 px radius 9999 `hl`/`pr` si en cours | `MobileStepList` | — | **L'étape Upscale n'est pas affichée** (toujours ignorée sur mobile) ; détail vide pour une étape à faire (le Cubit ne l'anticipe pas — écart maquette assumé) |
| En cours — aide | « Vous pouvez quitter cet écran, la forge continue en arrière-plan. » (13 `fg4` / 1.5) | Sous les étapes | — | — | Lue comme « dans l'app » (décision 2026-09-11) |
| En cours — bandeau | Titre de l'étape active (14/600 `fg1`) · `bandDetail(detail)` mono 12 `fg3` (parenthèse retirée : « 41 / 64 images ») · barre 4 px (indéterminée si `fraction == null`) · « Annuler » (40, `padding 0 14`, bordure `bd`, radius 10, `sf`, 14/500 `fg1`) | Pied `padding 14 16 12`, `gap 14` | `ProgressBand`, `MobileSecondaryButton(height: 40)` | — | Persistant tant que `phase == running` |
| Erreur — carte | Titre `failureTitle`, corps `failureBody` (copy desktop, source unique) ; « Réessayer » (44, `pr`, radius 10, 14/500) si `retryable` ; « Modifier la decklist » (44, bordure `bd`, `sf`, radius 10) | Repos + carte (`padding 16`, `gap 14`, bordure `er`, fond `erbg`, radius 12, icône cercle-x 20 `er`, titre 15/600 `fg1`, corps 13.5 `fg3` / 1.5, rangée de boutons `gap 10` à parts égales) placée **sous le champ**, lignes de réglage masquées | `MobileErrorCard` | — | Réessayer → `openPreview()` ; Modifier → focus du champ |
| Erreur — pied | « Forger » actif (`pr`) | Pied | `MobilePrimaryButton` | — | Même action qu'en Repos |

### Copy interdite

| Libellé à proscrire | Pourquoi | Libellé retenu |
|---------------------|----------|----------------|
| « Fichiers de sortie » (titre d'étape desktop) | Il n'y a qu'un PDF sur mobile | « Construction du PDF » |
| « Upscale » comme étape affichée | L'upscale n'existe pas sur mobile ; une étape « ignorée » alarmerait | Étape masquée + note « Impression en 745×1040 … » |
| « Aperçu des cartes » comme bouton de Repos | La maquette n'en a pas : Forger mène à l'Aperçu | « Forger » |
| « Vérifiez la connexion, puis relancez. » (corps maquette) | Copy déjà figée côté desktop (`failureBody`) : une seule source | « Vérifiez la connexion réseau, puis relancez. » |

## Invariants de cohérence (si UI)

- Un seul `ForgeCubit`, un seul `ForgeState` : le mobile ne stocke rien de son côté hormis l'état éphémère des widgets (contrôleur de texte, focus).
- « Forger » est activable exactement quand `state.canForge` (mobile : `skipUpscale` vrai donc dès qu'une decklist est saisie).
- Le champ decklist reflète toujours `state.input.text` (une decklist réécrite par l'Aperçu réapparaît au retour).
- Les couleurs viennent de `ForgeColors` (clair / sombre) ; aucune couleur en dur hors le blanc du texte des boutons primaires (maquette).

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| `ForgePhase` | — | `idle` | `MobileHomeScreen` sans carte d'erreur | AC-1 |
| `ForgePhase` | — | `failed` | `MobileHomeScreen` avec `MobileErrorCard`, lignes de réglage masquées | AC-5 |
| `ForgePhase` | — | `running` | `MobileRunningScreen` | AC-4 |
| `ForgePhase` | — | `preview`, `done` | Placeholder technique (barre de titre seule) jusqu'à FT-045 / FT-046 | AC-6 |
| `ForgeStep` | — | `upscale` | Jamais rendu sur mobile | AC-4 |
| `ForgeFailure` | `retryable` | vrai / faux | « Réessayer » présent / absent | AC-5 |
| `StepProgress` | `fraction` | `null` | Barre indéterminée dans l'étape et le bandeau | AC-4 |
| `PrintSettings` | `duplex` / `backPreset` / `backImagePath` | off · preset · custom · none | `backRowValue` : « Désactivé » · « Dos <label> » · « Dos personnalisé » · « Sans image de dos » | AC-2 |

## Persistance / offline (si applicable)

`N/A` — état en mémoire (FT-002).

## Critères d'acceptation

- [x] AC-1 : En `idle`, `MobileForgePage` affiche la barre de titre (marque + « proxyforge » + engrenage), « DECKLIST » + « Coller », le champ decklist (210) avec le texte de `state.input`, le groupe Sortie / Recto-verso / Jetons, la note upscale et « Forger » désactivé sans decklist, activé avec.
- [x] AC-2 : les valeurs des lignes sont calculées : `outputRowValue` = « PDF · A4 » pour `OutputKind.pdf` + `PaperSize.a4` ; `backRowValue` selon la variante ci-dessus ; « Jetons » vaut « Détection auto ».
- [x] AC-3 : « Coller » lit le presse-papiers (`Clipboard.getData(text/plain)`) et appelle `pasteText(texte)` ; presse-papiers vide → rien. Saisir dans le champ appelle `pasteText` à chaque changement. « Forger » appelle `openPreview()`. L'engrenage, « Sortie » et « Recto-verso » appellent `openSettings()`.
- [x] AC-4 : En `running`, l'écran montre le résumé (`inputDisplayName` + `runSummaryDetail`), les quatre étapes visibles (jamais `upscale`) avec icône / titre / détail / barre selon `StepProgress`, l'aide, et le bandeau persistant (titre de l'étape active, `bandDetail`, barre déterminée ou indéterminée, « Annuler » → `cancel()`).
- [x] AC-5 : En `failed`, l'écran Repos porte la carte d'erreur sous le champ : titre / corps de `failureTitle` / `failureBody`, « Réessayer » seulement si `retryable` (→ `openPreview()`), « Modifier la decklist » (→ focus du champ), lignes de réglage masquées, « Forger » actif.
- [x] AC-6 : En `preview` et `done`, la page rend la barre de titre sans contenu produit ; le shell EN-001 est supprimé (la page est `MobileForgePage`, montée par `main`).
- [x] AC-7 : `mobileStepTitle`, `runSummaryDetail`, `bandDetail`, `outputRowValue`, `backRowValue` sont des fonctions pures testées ; `flutter analyze` propre, `flutter test` vert, `dart format` sans diff.

## Cible de convergence

### Architecture cible

- `lib/features/forge/presentation/mobile/` : `mobile_forge_page.dart` (aiguillage par phase), `mobile_keys.dart`, `mobile_formats.dart`, `screens/` (`mobile_home_screen.dart`, `mobile_running_screen.dart`), `widgets/` (composants de la rangée 10).
- Thème, icônes, `ForgeText`, `ProxyforgeMark`, `SpinningLoader`, `formats.dart` desktop : **réutilisés** tels quels.

### Reliquats / dépréciations

- Ligne « Jetons » inactive (FT-048) ; `settingsOpen` sans écran (FT-047) ; `preview` / `done` en placeholder (FT-045 / FT-046).
- Copy du bouton Recto-verso : la maquette dit « Dos officiel », le domaine n'a pas de preset « officiel » — les libellés de `BackPreset` s'appliquent en attendant FT-047 (à arbitrer avec l'utilisateur : « Officiel · Sombre · Uni » vs « Classique · Classique uni · Proxy »).

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| AC-1/5/6 | Présentation mobile | `lib/features/forge/presentation/mobile/mobile_forge_page.dart` | Réécrit : `BlocBuilder`, aiguillage par phase, `thumbnailImage` injectable (préparé pour FT-045) |
| AC-1..5 | Présentation mobile | `lib/features/forge/presentation/mobile/mobile_keys.dart` | Nouveau : clés de test |
| AC-2/4/7 | Présentation mobile | `lib/features/forge/presentation/mobile/mobile_formats.dart` | Nouveau : copy et formats mobiles |
| AC-1/3/5 | Présentation mobile | `lib/features/forge/presentation/mobile/screens/mobile_home_screen.dart` | Nouveau : Repos + Erreur |
| AC-4 | Présentation mobile | `lib/features/forge/presentation/mobile/screens/mobile_running_screen.dart` | Nouveau |
| AC-1 | Présentation mobile | `lib/features/forge/presentation/mobile/widgets/mobile_top_bar.dart` | Nouveau |
| AC-1/4/5 | Présentation mobile | `lib/features/forge/presentation/mobile/widgets/mobile_buttons.dart` | Nouveau : `MobilePrimaryButton`, `MobileSecondaryButton`, `MobileChipButton` |
| AC-1/3 | Présentation mobile | `lib/features/forge/presentation/mobile/widgets/mobile_decklist_field.dart` | Nouveau |
| AC-1/2 | Présentation mobile | `lib/features/forge/presentation/mobile/widgets/mobile_rows.dart` | Nouveau : `MobileRowGroup`, `MobileNavRow` |
| AC-4 | Présentation mobile | `lib/features/forge/presentation/mobile/widgets/run_summary_card.dart`, `mobile_step_list.dart`, `progress_band.dart` | Nouveaux |
| AC-5 | Présentation mobile | `lib/features/forge/presentation/mobile/widgets/mobile_error_card.dart` | Nouveau |
| AC-1 | Présentation mobile | `lib/features/forge/presentation/mobile/widgets/mobile_footer.dart` | Nouveau : pied `sf` + bordure + `SafeArea` |

## Précédents réutilisés

| Mécanisme | Précédent (fichier:lignes) | Réutilisé tel quel / étendu / aucun |
|-----------|----------------------------|--------------------------------------|
| Aiguillage par `ForgePhase` | `forge_page.dart:186-338` (`_content`) | Pattern repris, widgets mobiles |
| Champ decklist contrôlé (`didUpdateWidget`) | `drop_zone.dart:161-175` (`DecklistField`) | Pattern repris, style mobile |
| Icônes d'état d'étape, barre 4 px | `step_list.dart:47-52, 108-115` | Repris (icônes, `SpinningLoader`) |
| Copy des étapes, erreurs, résumé | `formats.dart` (`parseDetail`, `stepTitle`, `failureTitle`, `failureBody`, `inputDisplayName`, `outputLabel`) | Tel quel ; `mobileStepTitle` ne remplace que `zip` |
| Marque | `brand.dart` (`ProxyforgeMark`) | Tel quel (taille 24) |
| Tests widget avec `MockForgeCubit` + `kTransparentImage` | `forge_page_test.dart:1-120` | Pattern repris à 402 × 874 |

## Scénarios BDD de cadrage

### Couche présentation

```gherkin
Feature: MobileForgePage — Repos

  Scenario: AC-1 - Idle without decklist shows the form and a disabled Forger
    Given a ForgeState in phase idle with NoDecklist and mobile settings
    When MobileForgePage is pumped at 402x874
    Then the title bar shows "proxyforge" and the gear button
    And "DECKLIST", "Coller", the empty field, the rows "Sortie" "Recto-verso" "Jetons" and the upscale note are visible
    And the Forger button is disabled

  Scenario: AC-1 - Idle with a pasted decklist enables Forger and fills the field
    Given a ForgeState in phase idle with PastedDecklist("1 Sol Ring (C21) 263")
    When the page is pumped
    Then the field contains the text and Forger is enabled

  Scenario: AC-2 - Row values are derived from settings
    Given settings output pdf, paper a4, duplex longEdge, backPreset classic
    Then "Sortie" shows "PDF · A4" and "Recto-verso" shows "Dos Classique" and "Jetons" shows "Détection auto"

  Scenario: AC-3 - Coller reads the clipboard into the decklist
    Given the platform clipboard holds "4 Lightning Bolt (2ED) 162"
    When the user taps "Coller"
    Then pasteText is called with that text

  Scenario: AC-3 - Forger opens the preview, gear and rows open settings
    When the user taps Forger / the gear / "Sortie" / "Recto-verso"
    Then openPreview / openSettings / openSettings / openSettings are called

Feature: MobileForgePage — En cours

  Scenario: AC-4 - Running shows four steps, the summary and the band
    Given phase running, summary 68 lines / 71 cards, steps parse done, resolve done, download active 41/64 (fraction .64), upscale skipped, zip todo
    When the page is pumped
    Then "Decklist collée" and "68 lignes, 71 cartes · PDF A4 recto-verso" are visible
    And the titles "Parsing de la decklist", "Résolution Scryfall", "Téléchargement", "Construction du PDF" are visible and "Upscale" is not
    And the band shows "Téléchargement", "41 / 64 images" and a determinate bar
    And tapping "Annuler" calls cancel

  Scenario: AC-4 - Indeterminate step renders an indeterminate bar
    Given the active step has fraction null
    Then both bars have a null value

Feature: MobileForgePage — Erreur bloquante

  Scenario: AC-5 - Retryable failure shows both actions
    Given phase failed with ScryfallUnreachable(3, 30) and a pasted decklist
    Then "Scryfall injoignable", its body, "Réessayer" and "Modifier la decklist" are visible, the rows are hidden and Forger is enabled
    And tapping "Réessayer" calls openPreview

  Scenario: AC-5 - Non-retryable failure hides Réessayer
    Given phase failed with NoCardRecognized(6)
    Then "Aucune carte reconnue" is visible and "Réessayer" is absent

Feature: MobileForgePage — placeholders

  Scenario: AC-6 - Preview and done phases render only the title bar
    Given phase preview (or done)
    Then "proxyforge" is visible and no "Forger" button exists
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `mobile_formats.dart` | Présentation (pur) | `test/features/forge/presentation/mobile/mobile_formats_test.dart` | `mobileStepTitle` ×5, `runSummaryDetail` (duplex on/off), `bandDetail`, `outputRowValue`, `backRowValue` ×4 |
| `mobile_forge_page.dart` + écrans + widgets | Widget | `test/features/forge/presentation/mobile/mobile_forge_page_test.dart` | Scénarios AC-1 → AC-6 ci-dessus |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests unitaires | Code | Preuves |
|----|------------|---------------|-----------------|------|---------|
| AC-1 | Repos | Idle ×2 | — | `mobile_home_screen.dart`, widgets | `flutter test` |
| AC-2 | Lignes | Row values | `mobile_formats_test` | `mobile_formats.dart` | idem |
| AC-3 | Coller / Forger / engrenage | Clipboard, taps | — | `mobile_home_screen.dart` | idem |
| AC-4 | En cours | Running ×2 | `mobileStepTitle`, `bandDetail`, `runSummaryDetail` | `mobile_running_screen.dart` | idem |
| AC-5 | Erreur | Failed ×2 | — | `mobile_error_card.dart` | idem |
| AC-6 | Placeholders | Preview/done | — | `mobile_forge_page.dart` | idem |
| AC-7 | — | — | tous | — | `analyze`, `format` |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-09-11 | Bouton « Aperçu des cartes » distinct (desktop) | Sur mobile, « Forger » de Repos ouvre l'Aperçu ; « Réessayer » relance `openPreview` | Contrat UI Repos / Erreur, AC-3, AC-5 |
| 2026-09-11 | Détail anticipé « 8 pages A4 » sur l'étape à faire (maquette) | Détail vide tant que l'étape n'a pas commencé | Contrat En cours |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| Ligne « Jetons » inactive | AC-2 (valeur) | FT-048 | |
| `settingsOpen` sans écran mobile | AC-3 (appel) | FT-047 | |
| `preview` / `done` en placeholder | AC-6 | FT-045 / FT-046 | |

## Validation finale / preuves

- [x] `dart format .`
- [x] `flutter analyze`
- [x] `flutter test`
- [x] Design canonique figé (`refs/mobile/`)
- [x] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-11 | **GO** | Aucun. Corrections en cours de P5 : clé du champ posée sur `MobileDecklistField` (test ajusté : `TextField` descendant) ; bandeau : titre `Expanded` + détail fixe pour ne jamais déborder (la maquette dit `nowrap` sur le titre, on ellipse au besoin). | `46c7629` |

```
$ dart format .
Formatted 192 files (0 changed)

$ flutter analyze
No issues found! (ran in 3.9s)

$ flutter test
00:10 +415: All tests passed!
```

Nouveaux tests : `mobile_formats_test.dart` (9), `mobile_forge_page_test.dart` (15).
Suite : 391 → 415 tests.

## Hors scope

- Aperçu, impressions (FT-045), Terminé / partage (FT-046), Réglages (FT-047), Jetons (FT-048).
- Import d'un fichier `.txt` sur mobile (la maquette ne le prévoit pas : collage seul).
- Icônes Lucide exactes : `ForgeIcons` (Material outlined) reste le substitut, comme sur desktop.

## Artefacts temporaires

- `refs/mobile/` : maquette canonique, **reste** (citée par toutes les specs mobile).
- `plans/mobile/` : gitignored.
