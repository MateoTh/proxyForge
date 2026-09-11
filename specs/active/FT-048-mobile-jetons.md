---
id: FT-048
title: "Mobile — écran Jetons (détection, cases, quantités, Forger N cartes + M jetons)"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-045, FT-022, FT-021]
evolves: "FT-044 (ligne « Jetons » de Repos devient active), FT-045 (sous-écran de la phase preview), FT-022 (section Jetons portée sur mobile, sans paires)"
created: 2026-09-11
updated: 2026-09-11
started: 2026-09-11
completed: 2026-09-11
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-048 : Mobile — Jetons

## Contexte

Rangée 9 de `refs/mobile/`. Le domaine sait déjà tout faire : détection des
jetons créés par les cartes (FT-020), section `// Jetons` autoritaire
réécrite dans la decklist à chaque action (FT-021 / FT-022 :
`toggleToken`, `setTokenQty`, `setAllTokens`), appariement recto-verso
automatique à Forger (FT-023). Les jetons n'existent dans l'état qu'en
phase `preview` (`PreviewState.tokens`, remplis après la résolution des
cartes) : l'écran Jetons est donc un **sous-écran de l'Aperçu**, ouvert
depuis la ligne « Jetons » de Repos (qui lance l'Aperçu et bascule sur les
jetons) et refermé vers la grille.

Décision utilisateur du 2026-09-11 (point 7) : les **jetons recto-verso**
(paires FT-023 / FT-024 : choix du dos, mode simple face) sont **exclus** de
cette version mobile — l'écran ne les expose pas ; l'appariement automatique
du domaine à Forger reste tel quel (identique au desktop sans intervention).
Sujet à reprendre avec l'utilisateur.

## Objectif

Un écran Jetons fidèle à la maquette : en-tête retour + « Jetons » + « N
détectés », aperçu estompé des cartes, liste des jetons détectés avec case,
créateurs et compteur, « Tout décocher / Tout cocher », pied « Forger N
cartes + M jetons ».

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-048-…` | Source de vérité exécutable |
| 2 | Demande produit | Décisions du 2026-09-11 (paires exclues, à reprendre) | Intention |
| 3 | UX / maquette | `refs/mobile/proxyforge-mobile.html` rangée 9 (`jetons-*`), compteur rangée 10 | Figée ci-dessous |
| 4 | Précédent | `TokenSection` desktop (FT-022), `formats.dart` (`tokenCheckAllLabel`, `tokenUncheckAllLabel`, `tokenDetecting`, `tokenKindLabel`) | Copy et mécanique |

## Référence design canonique (si UI)

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| Jetons | 402 × 874 | `jetons-a` (clair), `jetons-b` (sombre), `jetons-c` (Pixel) | Tokens, dimensions, copy exacts |

## Contrat UI / copy / responsive (si UI)

| Flux / écran | Titres / copy figés | Blocs / ordre | Composants partagés | Variantes responsive | Notes |
|--------------|---------------------|---------------|---------------------|----------------------|-------|
| En-tête | « Jetons » (17/600) · `detectedCountLabel` : « 5 détectés » / « 1 détecté » / « Détection… » (13 `fg3`, `padding-right 12`) | Barre 52, `padding 0 6`, chevron retour 44 × 44 `prt` | — | — | Retour → `closeTokens()` (grille de l'Aperçu) |
| Cartes | « CARTES » (13/600 `fg3` capitales) · total `summary.cardCount` (13 `fg4`) | Grille 2 colonnes `gap 10`, **hauteur 96**, rognée, **estompée** vers le bas (`mask-image` 40 % → transparent) ; tuile 63:88 radius 8 fond `sf2` bordure `hl` `padding 10` : nom 12.5/500 `fg2` / 1.3, code mono 11 `fg4` | `_CardPeek` | — | Quatre premières cartes de `preview.cards` ; purement indicatif |
| Jetons — en-tête | « JETONS » · lien `tokenUncheckAllLabel` « Tout décocher » si au moins un jeton coché, sinon `tokenCheckAllLabel` « Tout cocher » (13/500 `prt`) | Ligne `space-between` | — | — | → `setAllTokens(false / true)` |
| Jetons — ligne | Nom du jeton (15/500 `fg1`) · sous-ligne `creatorsLabel` : créateurs joints par « · » (12.5 `fg3`, ellipse) — sinon nature (`tokenKindLabel`) — sinon code | Groupe bordure `hl` radius 12 `sf` ; ligne `min-height 64`, `padding 10 12 10 14`, `gap 12` : case 24 × 24 radius 7 (`pr` + coche blanche / bordure 1.5 `bd`), colonne, compteur 36 (`−` 36 × 36, valeur mono 14/500 `min-width 28` bordures `bd`, `+` 36 × 36 ; bordure `bd` radius 10) | `MobileTokenRow`, `TokenCounter`, `CheckBadge` | — | Case → `toggleToken(key)` ; `+` → `setTokenQty(key, qty + 1)` ; `−` → `setTokenQty(key, qty − 1)`, inerte à 1 ; zone tactile 44 autour de la case |
| Jetons — chargement | « Détection… » (`tokenDetecting`) dans l'en-tête ; groupe vide | — | — | — | `tokensLoading` |
| Pied | `forgeTokensLabel` : « Forger 71 cartes + 12 jetons » ; sans jeton coché : « Forger 71 cartes » (48, icône marteau) | `MobileFooter` | `MobilePrimaryButton` | — | → `forge()` si `canForge` ; M = `preview.tokenCount` |
| Repos — ligne Jetons | Valeur `tokensRowValueFor(text)` : « Détection auto » sans section `// Jetons`, « Depuis la decklist » avec | (FT-044) | `MobileNavRow` | — | Tap → `openPreview(tokens: true)` si `canForge` |

### Copy interdite

| Libellé à proscrire | Pourquoi | Libellé retenu |
|---------------------|----------|----------------|
| « Recto-verso », « Simple face », « Changer le dos », « Ajouter un dos » (desktop FT-022/024) | Paires exclues du mobile v1 | — |
| « Forger 71 cartes + 0 jeton » | Zéro au singulier inutile | « Forger 71 cartes » |

## Invariants de cohérence (si UI)

- Toute action sur les jetons réécrit la section `// Jetons` (Cubit, FT-022) : la decklist partagée à Terminé la porte.
- `tokensOpen` vit dans `PreviewState` (comme `open` et `backPicker`) : un seul état de navigation, pas de flag local.
- L'écran Jetons n'existe qu'en `preview` ; `closePreview` et `forge` le referment de fait.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| `PreviewState` | `tokensOpen` (nouveau) | vrai / faux | Écran Jetons / grille | AC-1, AC-2 |
| `PreviewState` | `tokensLoading` | vrai | « Détection… », liste vide | AC-3 |
| `PreviewToken` | `enabled` | vrai / faux | Case cochée / vide ; compte dans `tokenCount` | AC-4 |
| `PreviewToken` | `creators` | vide | Sous-ligne = nature (`tokenKindLabel`) ou code | AC-4 |
| `PreviewCard` | `qty` | 1 | `−` inerte | AC-5 |
| `DecklistParseResult` | `hasTokenSection` | vrai | Repos : « Depuis la decklist » | AC-7 |
| `TokenPairing` / `tokenDuplex` | — | — | **Non exposés** : appariement automatique du domaine inchangé | — |

## Persistance / offline (si applicable)

`N/A`.

## Critères d'acceptation

- [x] AC-1 : `PreviewState.tokensOpen` (défaut faux) ; `ForgeCubit.openPreview({bool tokens = false})` pose `tokensOpen: tokens` dans l'état initial de l'Aperçu ; `openTokens()` / `closeTokens()` basculent le flag en `preview` (no-op sinon).
- [x] AC-2 : En `preview` avec `tokensOpen`, `MobileForgePage` rend l'écran Jetons (en-tête, chevron → `closeTokens`) à la place de la grille ; sans le flag, la grille (FT-045) est inchangée.
- [x] AC-3 : L'en-tête montre `detectedCountLabel(tokens.length)` ou « Détection… » pendant `tokensLoading` ; la section Cartes montre « CARTES », le total et les quatre premières cartes.
- [x] AC-4 : Chaque jeton a sa ligne : nom, `creatorsLabel`, case selon `enabled`, compteur `qty` ; la case appelle `toggleToken(key)` ; le lien d'en-tête vaut « Tout décocher » (→ `setAllTokens(false)`) si un jeton est coché, « Tout cocher » (→ `setAllTokens(true)`) sinon.
- [x] AC-5 : `+` appelle `setTokenQty(key, qty + 1)` ; `−` appelle `setTokenQty(key, qty − 1)` et est inerte à `qty == 1`.
- [x] AC-6 : Le pied montre `forgeTokensLabel(summary.cardCount, tokenCount)` et appelle `forge()` ; désactivé si `!canForge`.
- [x] AC-7 : Repos : la ligne « Jetons » vaut `tokensRowValueFor(input.text)` et appelle `openPreview(tokens: true)` (inerte sans decklist).
- [x] AC-8 : `detectedCountLabel`, `creatorsLabel`, `forgeTokensLabel`, `tokensRowValueFor` sont purs et testés ; `flutter analyze` propre, `flutter test` vert, `dart format` sans diff.

## Cible de convergence

### Architecture cible

- Cubit : `PreviewState.tokensOpen`, `openPreview({tokens})`, `openTokens`, `closeTokens`.
- Mobile : `mobile/screens/mobile_tokens_screen.dart`, `mobile/widgets/mobile_token_row.dart` (ligne + `TokenCounter`).

### Reliquats / dépréciations

- Paires recto-verso de jetons sur mobile : **à reprendre avec l'utilisateur**.
- Accès à Jetons depuis la grille de l'Aperçu (la maquette n'en prévoit pas) : à décider.

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| AC-1 | Présentation (Cubit) | `forge_state.dart`, `forge_cubit.dart` | `tokensOpen`, `openPreview({tokens})`, `openTokens`, `closeTokens` |
| AC-2..6 | Présentation mobile | `mobile/screens/mobile_tokens_screen.dart`, `mobile/widgets/mobile_token_row.dart` | Nouveaux |
| AC-2 | Présentation mobile | `mobile/mobile_forge_page.dart` | Aiguillage `tokensOpen` |
| AC-7 | Présentation mobile | `mobile/screens/mobile_home_screen.dart` | Ligne Jetons active |
| AC-8 | Présentation mobile | `mobile/mobile_formats.dart`, `mobile/mobile_keys.dart` | + copy, + clés |

## Précédents réutilisés

| Mécanisme | Précédent (fichier:lignes) | Réutilisé tel quel / étendu / aucun |
|-----------|----------------------------|--------------------------------------|
| Actions jetons | `forge_cubit.dart` (`toggleToken`, `setTokenQty`, `setAllTokens`) | Tel quel |
| Flags de navigation dans `PreviewState` | `open`, `backPicker` | Pattern repris (`tokensOpen`) |
| Coche 24 × 24 | `mobile_card_tile.dart` (`CheckBadge`) | Tel quel |
| Copy | `formats.dart` (`tokenCheckAllLabel`, `tokenUncheckAllLabel`, `tokenDetecting`, `tokenKindLabel`, `cardCode`) | Tel quel |
| Section `// Jetons` du parser | `DecklistParser.parse().hasTokenSection` (FT-021) | Tel quel (pour la ligne de Repos) |

## Scénarios BDD de cadrage

### Couche présentation (Cubit)

```gherkin
Feature: ForgeCubit — tokensOpen

  Scenario: AC-1 - openPreview(tokens: true) opens the tokens screen
    Given a pasted decklist
    When openPreview(tokens: true) completes
    Then phase is preview and preview.tokensOpen is true

  Scenario: AC-1 - openTokens / closeTokens toggle the flag in preview only
    Given phase preview with tokensOpen false
    When openTokens then closeTokens
    Then tokensOpen is true then false
    Given phase idle
    When openTokens
    Then nothing changes
```

### Couche présentation (widget)

```gherkin
Feature: MobileForgePage — Jetons

  Scenario: AC-2/3/4 - The tokens screen lists detected tokens
    Given preview tokensOpen with 71 cards, cards [Kambal, Bolt], tokens [Treasure ×4 enabled (creators Kambal, Bolt), Food ×2 disabled (no creators, kind token)]
    Then "Jetons", "2 détectés", "CARTES", "71", "Kambal, Profiteering Mayor", "JETONS", "Tout décocher", "Treasure", "Kambal, Profiteering Mayor · Lightning Bolt", "Food", "4", "2" are visible
    And the Treasure row is checked and the Food row is not
    When the user taps the Food checkbox / "Tout décocher" / the back chevron
    Then toggleToken(food) / setAllTokens(false) / closeTokens are called

  Scenario: AC-4 - With no token checked the link reads « Tout cocher »
    Given all tokens disabled
    Then "Tout cocher" is visible and tapping it calls setAllTokens(true)

  Scenario: AC-5 - Counter
    When the user taps + on Treasure / − on Treasure / − on a ×1 token
    Then setTokenQty(treasure, 5) / setTokenQty(treasure, 3) / nothing

  Scenario: AC-3 - Loading
    Given tokensLoading true and no tokens
    Then "Détection…" is visible and no row

  Scenario: AC-6 - Footer
    Then "Forger 71 cartes + 4 jetons" is visible and tapping it calls forge

  Scenario: AC-7 - Repos row
    Given idle with a decklist containing a « // Jetons » section
    Then the row reads "Depuis la decklist" and tapping it calls openPreview(tokens: true)
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `forge_cubit.dart`, `forge_state.dart` | Cubit | `test/features/forge/presentation/cubit/forge_cubit_tokens_open_test.dart` | AC-1 ×2 |
| `mobile_formats.dart` | Pur | `mobile_formats_test.dart` (+ groupe FT-048) | 4 fonctions |
| écran + widgets + Repos | Widget | `test/features/forge/presentation/mobile/mobile_tokens_test.dart` | AC-2 → AC-7 |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests unitaires | Code | Preuves |
|----|------------|---------------|-----------------|------|---------|
| AC-1 | — | Cubit ×2 | `forge_cubit_tokens_open_test` | `forge_state`, `forge_cubit` | `flutter test` |
| AC-2 | En-tête | Lists | — | `mobile_forge_page`, `mobile_tokens_screen` | idem |
| AC-3 | En-tête, Cartes | Lists, Loading | `detectedCountLabel` | `mobile_tokens_screen` | idem |
| AC-4 | Lignes | Lists, Tout cocher | `creatorsLabel` | `mobile_token_row` | idem |
| AC-5 | Compteur | Counter | — | `mobile_token_row` | idem |
| AC-6 | Pied | Footer | `forgeTokensLabel` | `mobile_tokens_screen` | idem |
| AC-7 | Repos | Repos row | `tokensRowValueFor` | `mobile_home_screen` | idem |
| AC-8 | — | — | tous | — | `analyze`, `format` |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-09-11 | Écran Jetons indépendant de l'Aperçu | Sous-écran de `preview` (`tokensOpen`), ouvert depuis Repos par `openPreview(tokens: true)` | AC-1, AC-2, AC-7 |
| 2026-09-11 | Paires recto-verso (FT-023/024) sur mobile | Exclues ; appariement automatique du domaine conservé et invisible | Copy interdite, dettes |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| Paires recto-verso de jetons | Appariement automatique (FT-023) | Question utilisateur | |
| Entrée Jetons depuis la grille | Repos → ligne Jetons | À décider | |

## Validation finale / preuves

- [x] `dart format .`
- [x] `flutter analyze`
- [x] `flutter test`
- [x] Design canonique figé (`refs/mobile/` rangée 9)
- [x] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-11 | **GO** | Aucun. Ajustement de test : `CardKey` redéfinit `==`, pas de `Set` constant. Paires recto-verso et entrée Jetons depuis la grille restent à arbitrer avec l'utilisateur. | `88e9252` |

```
$ dart format .
Formatted 215 files (0 changed)

$ flutter analyze
No issues found! (ran in 3.9s)

$ flutter test
00:09 +472: All tests passed!
```

Nouveaux tests : `forge_cubit_tokens_open_test.dart` (4), `mobile_formats_test.dart` (+4), `mobile_tokens_test.dart` (7).
Suite : 457 → 472 tests.

## Hors scope

- Paires recto-verso, choix du dos d'un jeton, changement d'impression d'un jeton (possible via la grille desktop ; non exposé ici), repères de coupe, nommage des dos.

## Artefacts temporaires

- `refs/mobile/` : reste.
