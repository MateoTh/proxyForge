---
id: FT-045
title: "Mobile — Aperçu des cartes (grille) et feuille des impressions"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-044, FT-009, FT-008]
evolves: "FT-044 (placeholder `preview` remplacé), FT-009 (Aperçu porté sur mobile)"
created: 2026-09-11
updated: 2026-09-11
started: 2026-09-11
completed: 2026-09-11
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-045 : Mobile — Aperçu des cartes et impressions

## Contexte

Sur mobile, « Forger » depuis Repos ouvre l'Aperçu (FT-044). Cette spec
rend la phase `preview` : la grille des cartes uniques (rangée 2 de
`refs/mobile/`) et la **feuille** des impressions d'une carte (rangée 3),
sur le `ForgeCubit` existant (`openPreview`, `openCard`, `selectVariant`,
`closeCard`, `closePreview`, `retryPrintings`, `forge`). Aucune règle métier
nouvelle : choisir une impression **réécrit la ligne de decklist**
immédiatement, comme sur desktop (FT-009) — c'est cette decklist réécrite que
Terminé partagera (EN-001, FT-046).

## Objectif

Une grille 2 colonnes fidèle à la maquette (badges ×N, pastille et coche
« modifiée », squelettes pendant la résolution), un pied « Forger N cartes »
avec l'aide contextuelle, et une feuille d'impressions ancrée en bas (scrim,
poignée, en-tête nom + méta, carrousel de vignettes, bouton « Conserver /
Utiliser <code> ») avec ses états chargement / prêt / indisponible.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-045-…` | Source de vérité exécutable |
| 2 | Demande produit | Discussion du 2026-09-11 | Sélection des artworks = cœur de l'app mobile |
| 3 | UX / maquette | `refs/mobile/proxyforge-mobile.html` rangées 2 (`apercu-*`) et 3 (`impressions-*`) | Figée ci-dessous |
| 4 | Précédent | FT-009 (`PreviewGrid`, `CardTile`, `PrintingsPanel`, `PrintingTile`), `formats.dart` | Copy et mécanique reprises |

## Référence design canonique (si UI)

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| Aperçu — grille | 402 × 874 | `apercu-a` (clair, 1 impression changée), `apercu-b` (sombre, état initial), `apercu-c` (Pixel) | Tokens, dimensions, copy exacts |
| Aperçu — impressions | 402 × 874 | `impressions-a` (état initial, CMR 136), `impressions-b` (après choix de CMM 641), `impressions-c` | idem |

## Contrat UI / copy / responsive (si UI)

| Flux / écran | Titres / copy figés | Blocs / ordre | Composants partagés | Variantes responsive | Notes |
|--------------|---------------------|---------------|---------------------|----------------------|-------|
| En-tête | « Aperçu des cartes » (17/600, `letter-spacing −0.02em`, `line-height 1.2`) · sous-titre `previewSubtitle` : « 64 cartes uniques · 71 au total » (12 `fg3`) | Barre 52, `padding 0 6`, `gap 4` : bouton retour 44 × 44 radius 12 chevron gauche 22 `prt`, colonne titre, spacer | `MobilePreviewHeader` | — | Retour → `closePreview()`. **La loupe de la maquette n'est pas rendue** (aucune recherche dans le domaine — hors scope, voir dettes) |
| Grille | — | `padding 8 16 0`, **2 colonnes**, `gap 16 (lignes) × 12 (colonnes)`, défilante ; tuile : image 63:88 radius 10, anneau 1 `hl` ; ouverte : anneau 2 `bg` + 4 `pr` ; badge quantité `×N` (mono 12/500 `fg1`, fond `sf`, bordure `hl`, radius 6, `padding 2 7`, haut-droite 8) ; badge « modifiée » (24 × 24 radius 7 `pr`, coche blanche 14, haut-gauche 8) ; nom 13/500 `fg1` ellipse ; code mono 12 `fg3` + point `pr` 6 si modifiée (`margin-top −3`, `gap 6`) | `MobileCardTile` | Toujours 2 colonnes (390–430) | Squelettes `SkeletonTile.grid` pendant `preview.loading` (× `skeletonCount`) ; tuile sans `oracleId` non tappable |
| Pied | `forgeCountLabel` : « Forger 71 cartes » (48, icône marteau) · aide 12.5 `fg3` centrée : `previewHint` = « 1 carte modifiée · toucher une carte pour changer son illustration » ou « Toucher une carte pour changer son illustration » | `padding 12 16`, `gap 8` | `MobileFooter`, `MobilePrimaryButton` | — | Forger → `forge()` si `canForge` |
| Feuille — cadre | — | Scrim `scrim` plein écran (tap → `closeCard`) ; feuille `sf`, radius 20 en haut, ombre `0 −8 24 rgba(25,30,37,.18)` ; poignée 36 × 5 radius 9999 `bd` (`padding 8 0 0`) | `PrintingsSheet` | Hauteur au contenu | Visible quand `preview.open != null` |
| Feuille — en-tête | Nom de la carte (17/600 `fg1`, `letter-spacing −0.01em`, ellipse) · méta `sheetMeta` 12.5 `fg3` : « 6 impressions · ligne de la decklist » (carte non modifiée) / « 6 impressions · CMM 641 choisie » (modifiée) / « Chargement des impressions… » / « Impressions indisponibles » | `min-height 56`, `padding 6 8 6 20`, `gap 12`, bouton fermer 44 × 44 croix 22 `fg3` | — | — | Fermer → `closeCard()` |
| Feuille — carrousel | — | Liste horizontale `padding 6 20 16`, `gap 12` ; tuile **124** : image **173** radius 10, anneau 1 `hl` ; courante : anneau 2 `sf` + 4 `pr` + badge coche 24 haut-gauche 8 ; code mono 12.5 `fg1` + année mono 12 `fg4` (baseline, `space-between`) ; artiste 12.5 `fg3` ellipse ; étiquette de cadre `frameLabel` (11/500 `prt`, `prbg`, radius 4, `padding 1 6`) sous l'artiste | `MobileVariantTile`, `frameLabel`, `cardCode` | — | Tap → `selectVariant(v)` (immédiat, réécrit la decklist ; l'anneau suit `isCurrent`) ; chargement → 3 squelettes 124 × 173 ; échec → « Impressions indisponibles » + lien « Réessayer » (→ `retryPrintings`) |
| Feuille — pied | `sheetButtonLabel` : « Conserver CMR 136 » (non modifiée) / « Utiliser CMM 641 » (modifiée) — 48, `pr` | `padding 0 16 12` puis `SafeArea` | `MobilePrimaryButton` | — | Le bouton **ferme** la feuille (`closeCard`) : le choix est déjà appliqué |

### Copy interdite

| Libellé à proscrire | Pourquoi | Libellé retenu |
|---------------------|----------|----------------|
| « Sélectionnée » (badge desktop) | La maquette mobile marque la courante par une coche | Coche 24 × 24 `pr` |
| « Forger » seul en Aperçu | La maquette compte les cartes | « Forger N cartes » |
| « Retour » (bouton texte desktop) | Chevron de navigation mobile | Chevron 44 × 44 |

## Invariants de cohérence (si UI)

- La grille reflète `preview.cards` (cartes seulement ; jetons → FT-048) ; le sous-titre et le libellé Forger comptent `summary.cardCount`.
- Choisir une impression est **immédiat** et identique au desktop (`selectVariant`) ; la feuille ne garde aucun état local de sélection.
- `modified` d'une tuile = `PreviewCard.modified` (clé ≠ clé d'ouverture) ; c'est aussi ce qui bascule « Conserver » / « Utiliser » et la méta.
- Un seul `ForgeCubit` : aucune donnée dupliquée côté mobile.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| `PreviewState` | `loading` | vrai | Squelettes × `skeletonCount`, sous-titre sur `skeletonCount` | AC-1 |
| `PreviewCard` | `oracleId` | `null` | Tuile non tappable (pas d'`openCard`) | AC-2 |
| `PreviewCard` | `qty` | > 1 | Badge `×N` ; = 1 : aucun badge | AC-1 |
| `PreviewCard` | `modified` | vrai | Coche + point `pr` ; compte dans `previewHint` | AC-1 |
| `PreviewState` | `open` | non nul | Feuille visible, tuile ouverte annelée | AC-3 |
| `PrintingsLoad` | — | `loading` / `ready` / `failed` | Squelettes / tuiles / message + Réessayer ; `idle` traité comme `loading` | AC-3, AC-4 |
| `ArtworkVariant` | `isCurrent` | vrai | Anneau `pr` + coche | AC-3 |
| `ForgeState` | `canForge` | faux | « Forger N cartes » désactivé | AC-5 |

## Persistance / offline (si applicable)

`N/A`.

## Critères d'acceptation

- [x] AC-1 : En `preview`, la page rend l'en-tête (titre, `previewSubtitle`, chevron retour), la grille 2 colonnes de `preview.cards` avec badges `×N`, coche + point pour les cartes modifiées, et des squelettes pendant `loading`.
- [x] AC-2 : Toucher une tuile appelle `openCard(key)` ; une tuile sans `oracleId` n'appelle rien ; le chevron appelle `closePreview()`.
- [x] AC-3 : Quand `open` est non nul et `printings == ready`, la feuille montre le nom, `sheetMeta`, les variantes (code, année, artiste, étiquette de cadre, coche sur la courante), le bouton `sheetButtonLabel` ; toucher une variante appelle `selectVariant(v)` ; le bouton, la croix et le scrim appellent `closeCard()`.
- [x] AC-4 : `printings == loading` → squelettes et « Chargement des impressions… » ; `failed` → « Impressions indisponibles » et « Réessayer » → `retryPrintings()`.
- [x] AC-5 : Le pied montre `forgeCountLabel` et `previewHint` ; Forger appelle `forge()` et est désactivé si `!canForge`.
- [x] AC-6 : `previewSubtitle`, `forgeCountLabel`, `previewHint`, `sheetMeta`, `sheetButtonLabel` sont des fonctions pures testées ; `flutter analyze` propre, `flutter test` vert, `dart format` sans diff.

## Cible de convergence

### Architecture cible

- `mobile/screens/mobile_preview_screen.dart`, `mobile/widgets/mobile_card_tile.dart`, `mobile/widgets/printings_sheet.dart` ; `MobileForgePage` gagne `thumbnailImage` injectable (comme `ForgePage`).
- Réutilisés : `SkeletonTile`, `SkeletonBox`, `ThumbnailImage`, `frameLabel`, `cardCode`, `printingsMeta`, `modifiedLabel`, `PrintingCatalog` via `openVariants`.

### Reliquats / dépréciations

- Loupe (recherche dans la grille) : absente du domaine, non rendue — à arbitrer avec l'utilisateur si souhaitée.
- Jetons à l'Aperçu (FT-022 / FT-024) : non rendus sur mobile jusqu'à FT-048.
- Avertissements de l'Aperçu (lignes non reconnues, introuvables, remplissage) : non rendus ici ; Terminé (FT-046) les porte.

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| AC-1..5 | Présentation mobile | `lib/features/forge/presentation/mobile/screens/mobile_preview_screen.dart` | Nouveau |
| AC-1/2 | Présentation mobile | `lib/features/forge/presentation/mobile/widgets/mobile_card_tile.dart` | Nouveau |
| AC-3/4 | Présentation mobile | `lib/features/forge/presentation/mobile/widgets/printings_sheet.dart` | Nouveau (feuille + `MobileVariantTile`) |
| AC-6 | Présentation mobile | `lib/features/forge/presentation/mobile/mobile_formats.dart` | + copy Aperçu |
| AC-1..5 | Présentation mobile | `lib/features/forge/presentation/mobile/mobile_keys.dart` | + clés |
| AC-1 | Présentation mobile | `lib/features/forge/presentation/mobile/mobile_forge_page.dart` | `thumbnailImage`, cas `preview` |
| — | Tests | `test/support/images.dart` | `kTransparentImage` partagé |

## Précédents réutilisés

| Mécanisme | Précédent (fichier:lignes) | Réutilisé tel quel / étendu / aucun |
|-----------|----------------------------|--------------------------------------|
| Tuile de carte (image, badges, squelette d'image) | `card_tile.dart:117-184` | Pattern repris, dimensions mobiles |
| Panneau d'impressions (états, liste horizontale) | `printings_panel.dart:376-437` | Pattern repris en feuille |
| Tuile d'impression (code, année, artiste, étiquette) | `printing_tile.dart:483-602` | Pattern repris, 124 × 173 |
| Squelettes | `skeleton.dart` | Tel quel |
| `thumbnailImage` injectable | `forge_page.dart:35-41` | Tel quel |

## Scénarios BDD de cadrage

### Couche présentation

```gherkin
Feature: MobileForgePage — Aperçu

  Scenario: AC-1 - Grid shows the unique cards with badges
    Given phase preview, summary 71 cards, cards [Kambal ×1, Lightning Bolt ×4 modified (STA 42, original 2ED 162), Sol Ring ×1 without oracleId]
    Then "Aperçu des cartes" and "3 cartes uniques · 71 au total" are visible
    And "×4" is visible once and the modified badge is visible once
    And "Forger 71 cartes" and "1 carte modifiée · toucher une carte pour changer son illustration" are visible

  Scenario: AC-1 - Loading shows skeletons
    Given preview loading with skeletonCount 4
    Then four SkeletonTile are rendered and no card name

  Scenario: AC-2 - Tapping a card opens its printings, the back chevron closes the preview
    When the user taps Kambal / Sol Ring / the back chevron
    Then openCard(kambal) is called once / nothing is called / closePreview is called

  Scenario: AC-3 - Ready sheet lists the variants and applies a choice
    Given open = Lightning Bolt, printings ready with variants [STA 42 current, 2ED 162]
    Then "Lightning Bolt", "2 impressions · STA 42 choisie", "STA 42", "2ED 162", "Utiliser STA 42" are visible
    When the user taps the 2ED 162 tile
    Then selectVariant(2ED 162) is called
    When the user taps the button / the close cross / the scrim
    Then closeCard is called each time

  Scenario: AC-3 - Unmodified card reads « Conserver »
    Given open = Kambal (unmodified), printings ready with 1 variant
    Then "1 impression · ligne de la decklist" and "Conserver OTJ 211" are visible

  Scenario: AC-4 - Loading and failed states
    Given printings loading → "Chargement des impressions…" and skeletons
    Given printings failed → "Impressions indisponibles" and tapping "Réessayer" calls retryPrintings

  Scenario: AC-5 - Forger runs the pipeline
    When the user taps "Forger 71 cartes"
    Then forge is called
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `mobile_formats.dart` | Pur | `test/features/forge/presentation/mobile/mobile_formats_test.dart` (+ groupe FT-045) | 5 fonctions, singuliers / pluriels |
| écran + widgets | Widget | `test/features/forge/presentation/mobile/mobile_preview_test.dart` | Scénarios AC-1 → AC-5 |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests unitaires | Code | Preuves |
|----|------------|---------------|-----------------|------|---------|
| AC-1 | En-tête, grille | Grid, Loading | `previewSubtitle`, `previewHint` | `mobile_preview_screen`, `mobile_card_tile` | `flutter test` |
| AC-2 | Grille | Tapping | — | idem | idem |
| AC-3 | Feuille | Ready, Conserver | `sheetMeta`, `sheetButtonLabel` | `printings_sheet` | idem |
| AC-4 | Feuille | Loading/failed | — | idem | idem |
| AC-5 | Pied | Forger | `forgeCountLabel` | `mobile_preview_screen` | idem |
| AC-6 | — | — | tous | — | `analyze`, `format` |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-09-11 | Sélection locale dans la feuille validée par le bouton | Choix **immédiat** (parité desktop, `selectVariant`), le bouton ferme ; la maquette 3b montre d'ailleurs la grille déjà à jour | Contrat Feuille, AC-3 |
| 2026-09-11 | Loupe de l'en-tête | Non rendue (pas de recherche dans le domaine) | Contrat En-tête, dettes |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| Recherche dans la grille (loupe) | — | Chantier dédié si demandé | |
| Jetons et avertissements à l'Aperçu mobile | Terminé (FT-046) porte les avertissements | FT-048 | |

## Validation finale / preuves

- [x] `dart format .`
- [x] `flutter analyze`
- [x] `flutter test`
- [x] Design canonique figé (`refs/mobile/` rangées 2 et 3)
- [x] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-11 | **GO** | Aucun. Corrections en P5 : hauteur de légende des tuiles 48 (polices de repli), carrousel 266 (tuile 124 × 173 + textes + padding), message d'échec en `Wrap` (pas de débordement), `registerFallbackValue` mocktail pour `CardKey` / `ArtworkVariant` (une `StateError` dans un `when` polluait les tests suivants), `SkeletonTile.printing` paramétré 124 × 173 (desktop inchangé : 136 × 190). | `47bc1f8` |

```
$ dart format .
Formatted 197 files (0 changed)

$ flutter analyze
No issues found! (ran in 3.9s)

$ flutter test
00:08 +429: All tests passed!
```

Nouveaux tests : `mobile_formats_test.dart` (+5), `mobile_preview_test.dart` (10) ; `mobile_forge_page_test.dart` : le placeholder `preview` (FT-044 AC-6) est retiré, `done` reste.
Suite : 415 → 429 tests.

## Hors scope

- Terminé et partage (FT-046), Réglages (FT-047), Jetons (FT-048), recherche.
- Impressions multilingues (désactivées aussi sur desktop, FT-009).

## Artefacts temporaires

- `refs/mobile/` : reste (référence canonique).
