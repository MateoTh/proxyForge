---
id: FT-049
title: "Mobile — retours v1 : Visualiser les cartes, écran Jetons autonome (style, recto-verso), Copier la decklist actualisée"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-044, FT-045, FT-046, FT-048, FT-022, FT-024]
evolves: "FT-044 (pied de Repos, Forger lance la forge), FT-048 (écran Jetons refondu), FT-046 (« Partager la decklist » → « Copier la decklist actualisée »)"
created: 2026-09-11
updated: 2026-09-11
started: 2026-09-11
completed: 2026-09-11
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-049 : Mobile — retours utilisateur v1

## Contexte

Retours de l'utilisateur du 2026-09-11 après essai en debug de la v1 mobile :

1. **Repos** : aucun bouton pour consulter les cartes ; il fallait passer par
   Jetons puis revenir. Demande : « Visualiser les cartes » en secondaire
   au-dessus de « Forger » (primaire).
2. **Jetons** : impossible de changer le **style** (impression) d'un jeton ni
   de les **agencer recto-verso** ; l'écran semblait superposé à celui des
   cartes (bandeau « Cartes » estompé). Demande : un écran autonome avec ces
   deux capacités.
3. **Terminé** : « Partager la decklist » → « **Copier la decklist
   actualisée** » qui met dans le presse-papiers la decklist réécrite.

Design : **pas de nouvelle maquette** (retours directs, décision utilisateur) ;
tout est composé avec les composants figés de `refs/mobile/` (feuille,
lignes 52, segmenté 36, compteur, tuiles, boutons). Le domaine et le Cubit
savent déjà tout faire (FT-022 / FT-024 : `openCard` / `selectVariant` sur
un jeton, `setTokenDuplex`, `openBackPicker`, `setTokenBack`, `backChoices`,
`primaryPairing`). Cela **lève** la dette « paires recto-verso exclues » de
FT-048.

## Objectif

Repos avec deux boutons ; « Forger » lance la forge (parité desktop),
« Visualiser les cartes » ouvre l'Aperçu. Écran Jetons autonome (retour →
Repos) : segmenté Simple face / Recto-verso, une ligne par jeton avec
vignette, nom, créateurs, compteur, case, tap sur la vignette → feuille des
impressions, lien « Dos » → feuille de choix du dos. Terminé : « Copier la
decklist actualisée » avec confirmation.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-049-…` | Source de vérité exécutable |
| 2 | Demande produit | Retours utilisateur du 2026-09-11 | Intention |
| 3 | UX / maquette | `refs/mobile/` (composants existants), desktop `refs/jetons/` pour la sémantique du choix du dos | Réutilisation, aucun visuel neuf |

## Référence design canonique (si UI)

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| Repos — pied | 402 × 874 | `repos-a` + bouton secondaire 44 de `composants-a` | Ajout d'un secondaire au-dessus du primaire |
| Jetons | 402 × 874 | `jetons-a` (lignes, compteur, pied) + segmenté de `reglages-deck-a` + feuille de `impressions-a` | Recomposition ; bandeau « Cartes » retiré |
| Feuille « Au dos de … » | — | Cadre de feuille + lignes 52 (`MobileOptionSheet`) | Composition |
| Terminé — pied | 402 × 874 | `termine-a` | Libellé du secondaire gauche |

## Contrat UI / copy / responsive (si UI)

| Flux / écran | Titres / copy figés | Blocs / ordre | Composants partagés | Variantes responsive | Notes |
|--------------|---------------------|---------------|---------------------|----------------------|-------|
| Repos — pied | « Visualiser les cartes » (secondaire 44, radius 12, icône grille) puis « Forger » (primaire 48) | `gap 10` | `MobileSecondaryButton`, `MobilePrimaryButton` | — | Visualiser → `openPreview()` ; Forger → `forge()` ; les deux désactivés si `!canForge` ; « Réessayer » de l'erreur → `retry()` |
| Jetons — en-tête | « Jetons » · `detectedCountLabel` / « Détection… » | Barre 52, chevron retour | — | — | Retour → `closePreview()` (Repos) |
| Jetons — mode | « Simple face » · « Recto-verso » (`tokenModeLabel`) | Segmenté 36 sous l'en-tête, `padding 4 16 8` | `MobileTabs<TokenMode>` | — | → `setTokenDuplex(mode == duplex)` ; sélection = `tokenDuplex` |
| Jetons — ligne | Nom 15/500 · `creatorsLabel` 12.5 `fg3` · compteur · case | `min-height 64` ; **vignette 40 × 56 radius 6** à gauche de la colonne (tap → `openCard(key)`), puis en recto-verso une sous-ligne 12.5 `prt` : `tokenBackLabel` = « Dos : Food » / « Ajouter un dos » / « Déjà recto-verso » (tap → `openBackPicker(key)`, inerte si double face ou jeton décoché) | `MobileTokenRow`, `TokenCounter`, `CheckBadge` | — | Point `pr` si `card.modified` |
| Jetons — feuille des impressions | (FT-045) | Superposée à l'écran Jetons quand `preview.open` est un jeton | `PrintingsSheet` | — | `selectVariant` réécrit la section `// Jetons` (FT-024) |
| Jetons — feuille du dos | `backPickerTitle(nom)` « Au dos de Treasure » · première ligne `noBackLabel` « Aucun — simple face » · une ligne par `BackChoice` : nom + code (mono 12 `fg4`) ; coche `pr` si `selected` ; `busyWithLabel` 12 `fg4` si déjà au dos d'un autre | Cadre de feuille, lignes 52 | `BackPickerSheet` | — | Tap → `setTokenBack(front, key ou null)` puis `closeBackPicker()` ; scrim / croix → `closeBackPicker()` |
| Jetons — pied | `forgeTokensLabel` | — | — | — | → `forge()` |
| Terminé — pied | « Copier la decklist actualisée » (secondaire gauche) ; confirmation `SnackBar` « Decklist copiée » | — | — | — | `Clipboard.setData(input.text)` ; « Partager le PDF » et « Nouvelle decklist » inchangés |

### Copy interdite

| Libellé à proscrire | Pourquoi | Libellé retenu |
|---------------------|----------|----------------|
| « Partager la decklist » | Remplacé à la demande de l'utilisateur | « Copier la decklist actualisée » |
| Bandeau « CARTES » de l'écran Jetons | Donnait l'impression d'une superposition | — (retiré) |

## Invariants de cohérence (si UI)

- L'écran Jetons reste piloté par `PreviewState` (`tokensOpen`, `open`, `backPicker`, `tokenDuplex`, `tokenPins`) ; aucune logique d'appariement en présentation.
- Le presse-papiers reçoit exactement `state.input.text` (la même decklist que Repos réaffiche).

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| `PreviewState` | `tokenDuplex` | faux | Segmenté sur Simple face, pas de sous-ligne Dos | AC-3 |
| `PreviewToken` | `card.dfc` | vrai | Sous-ligne « Déjà recto-verso », inerte | AC-4 |
| `TokenPairing` | `back` | `null` / clé | « Ajouter un dos » / « Dos : <nom> » | AC-4 |
| `BackChoice` | `busyWith` | non nul | Mention « au dos de <nom> » | AC-5 |
| `PreviewState` | `backPicker` | non nul | Feuille du dos superposée | AC-5 |

## Persistance / offline (si applicable)

`N/A`.

## Critères d'acceptation

- [x] AC-1 : Repos montre « Visualiser les cartes » (→ `openPreview()`) au-dessus de « Forger » (→ `forge()`), tous deux désactivés sans decklist ; « Réessayer » de la carte d'erreur appelle `retry()`.
- [x] AC-2 : L'écran Jetons n'a plus de bandeau Cartes ; son chevron appelle `closePreview()`.
- [x] AC-3 : Le segmenté Simple face / Recto-verso reflète `tokenDuplex` et appelle `setTokenDuplex(true/false)`.
- [x] AC-4 : Chaque ligne porte une vignette (tap → `openCard(key)`) ; en recto-verso, la sous-ligne `tokenBackLabel` appelle `openBackPicker(key)` (inerte si `dfc` ou décoché) ; en simple face elle est absente.
- [x] AC-5 : Avec `backPicker` non nul, la feuille « Au dos de … » liste « Aucun — simple face » et les `backChoices` (coche sur la sélection, mention « au dos de … ») ; choisir appelle `setTokenBack(front, …)` puis `closeBackPicker()` ; le scrim appelle `closeBackPicker()`.
- [x] AC-6 : Avec `open` désignant un jeton, la feuille des impressions s'affiche sur l'écran Jetons ; choisir une variante appelle `selectVariant`.
- [x] AC-7 : Terminé : « Copier la decklist actualisée » écrit `input.text` dans le presse-papiers (`Clipboard.setData`) et affiche « Decklist copiée » ; « Partager la decklist » n'existe plus.
- [x] AC-8 : `tokenBackLabel` pur et testé ; `flutter analyze` propre, `flutter test` vert, `dart format` sans diff.
- [x] AC-9 : Dans la grille de l'Aperçu, une carte modifiée n'affiche **plus la coche** sur la tuile ; seul le point `pr` à côté du code la signale. La coche reste sur la variante courante de la feuille des impressions (retour utilisateur : « l'icône de validation qui reste sur la carte est bizarre »).

## Cible de convergence

### Architecture cible

- `mobile/widgets/back_picker_sheet.dart` (nouveau), `mobile_token_row.dart` (vignette + sous-ligne Dos), `mobile_tokens_screen.dart` (refonte), `mobile_home_screen.dart` (pied), `mobile_done_screen.dart` (copie), `mobile_forge_page.dart` (câblage).

### Reliquats / dépréciations

- `ForgeCubit.shareDecklist` reste disponible (EN-001) mais n'est plus câblé à l'UI mobile.

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| AC-1 | Présentation mobile | `mobile/screens/mobile_home_screen.dart`, `mobile_forge_page.dart` | Pied à deux boutons, `onPreview` |
| AC-2..6 | Présentation mobile | `mobile/screens/mobile_tokens_screen.dart`, `mobile/widgets/mobile_token_row.dart`, `mobile/widgets/back_picker_sheet.dart` | Refonte / nouveau |
| AC-7 | Présentation mobile | `mobile/screens/mobile_done_screen.dart` | Copie presse-papiers |
| AC-8 | Présentation mobile | `mobile_formats.dart`, `mobile_keys.dart` | + copy, + clés |

## Précédents réutilisés

| Mécanisme | Précédent (fichier:lignes) | Réutilisé tel quel / étendu / aucun |
|-----------|----------------------------|--------------------------------------|
| Choix du dos | `back_picker_panel.dart` (desktop), `PreviewState.backChoices`, `ForgeCubit.setTokenBack` | Sémantique reprise, feuille mobile |
| Impressions d'un jeton | `ForgeCubit.openCard` / `selectVariant` (FT-024) | Tel quel |
| Mode recto-verso | `ForgeCubit.setTokenDuplex`, `tokenModeLabel` | Tel quel |
| Presse-papiers | `mobile_home_screen.dart` (`Clipboard.getData`) | Symétrique (`setData`) |

## Scénarios BDD de cadrage

```gherkin
Feature: Repos — deux boutons
  Scenario: AC-1
    Given idle with a pasted decklist
    Then "Visualiser les cartes" and "Forger" are visible and enabled
    When the user taps Visualiser / Forger
    Then openPreview / forge are called
    Given failed (Scryfall)
    When the user taps "Réessayer"
    Then retry is called

Feature: Jetons autonome
  Scenario: AC-2/3/4
    Given preview tokensOpen, tokenDuplex true, tokens [Treasure ×4 enabled (creators Kambal), Food ×1 disabled, Coin dfc enabled]
    Then "CARTES" is absent, "Simple face" and "Recto-verso" are visible
    And Treasure shows "Ajouter un dos", Coin shows "Déjà recto-verso", Food shows no back line
    When the user taps the Treasure thumbnail / "Ajouter un dos" / "Simple face" / the back chevron
    Then openCard(treasure) / openBackPicker(treasure) / setTokenDuplex(false) / closePreview are called
    Given tokenPins {treasure: food} and Food enabled
    Then Treasure shows "Dos : Food"
    Given tokenDuplex false
    Then no back line and "Simple face" is selected

  Scenario: AC-5 - Back picker sheet
    Given backPicker = Treasure, Food and Clue enabled, tokenPins {treasure: food}
    Then "Au dos de Treasure", "Aucun — simple face", "Food" (checked), "Clue" are visible
    When the user taps "Clue" / "Aucun — simple face" / the scrim
    Then setTokenBack(treasure, clue) + closeBackPicker / setTokenBack(treasure, null) + closeBackPicker / closeBackPicker

  Scenario: AC-6 - Printings sheet over tokens
    Given open = Treasure with a ready catalog
    Then the printings sheet shows "Treasure" and tapping a variant calls selectVariant

Feature: Terminé — copie
  Scenario: AC-7
    When the user taps "Copier la decklist actualisée"
    Then the platform clipboard receives input.text and "Decklist copiée" is shown
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `mobile_home_screen.dart` | Widget | `mobile_forge_page_test.dart` (AC-3/AC-5 ajustés, +1) | AC-1 |
| écran Jetons + feuilles | Widget | `mobile_tokens_test.dart` (refonte) | AC-2 → AC-6 |
| `mobile_done_screen.dart` | Widget | `mobile_done_test.dart` (AC-5 ajusté) | AC-7 |
| `mobile_formats.dart` | Pur | `mobile_formats_test.dart` (+1) | `tokenBackLabel` ×3 |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests unitaires | Code | Preuves |
|----|------------|---------------|-----------------|------|---------|
| AC-1 | Repos | Repos | — | `mobile_home_screen` | `flutter test` |
| AC-2..4 | Jetons | Jetons autonome | `tokenBackLabel` | `mobile_tokens_screen`, `mobile_token_row` | idem |
| AC-5 | Feuille du dos | Back picker | — | `back_picker_sheet` | idem |
| AC-6 | Feuille impressions | Printings | — | `mobile_tokens_screen` | idem |
| AC-7 | Terminé | Copie | — | `mobile_done_screen` | idem |
| AC-8 | — | — | tous | — | `analyze`, `format` |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-09-11 | Forger de Repos ouvre l'Aperçu (FT-044) | Forger lance la forge ; « Visualiser les cartes » ouvre l'Aperçu | AC-1 |
| 2026-09-11 | Jetons = sous-écran de l'Aperçu, paires exclues (FT-048) | Écran autonome (retour → Repos), style et recto-verso exposés | AC-2..6, dette FT-048 levée |
| 2026-09-11 | « Partager la decklist » (FT-046) | « Copier la decklist actualisée » | AC-7 |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| Paires recto-verso sur mobile (FT-048) | — | — | 2026-09-11 (cette spec) |

## Validation finale / preuves

- [x] `dart format .`
- [x] `flutter analyze`
- [x] `flutter test`
- [x] Design : composition des composants figés de `refs/mobile/` (retours utilisateur, pas de nouvelle maquette)
- [x] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-11 | **GO** | Aucun. Ajustements de test : `CardKey` redéfinit `==` (pas de `Map` / `Set` constants). | `a77994e` |

```
$ dart format .
Formatted 216 files (0 changed)

$ flutter analyze
No issues found!

$ flutter test
00:10 +480: All tests passed!
```

Tests : `mobile_forge_page_test.dart` (Forger → `forge`, +2), `mobile_tokens_test.dart` (refonte, 9), `mobile_done_test.dart` (+1 copie), `mobile_formats_test.dart` (+3 `tokenBackLabel`), `mobile_preview_test.dart` (coche absente).
Suite : 472 → 480 tests.

## Hors scope

- Repères de coupe, nommage des dos, loupe, licences mobile (questions ouvertes inchangées).

## Artefacts temporaires

- `refs/mobile/` : reste.
