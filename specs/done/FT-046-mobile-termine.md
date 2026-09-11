---
id: FT-046
title: "Mobile — Terminé : PDF produit, vignettes des pages, avertissements, partage du PDF et de la decklist"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-045, EN-001, FT-011, FT-015]
evolves: "FT-044 (placeholder `done` remplacé), EN-001 (`sharePdf` / `shareDecklist` câblés à l'UI), FT-011 (`PdfCompleted` porte le plan)"
created: 2026-09-11
updated: 2026-09-11
started: 2026-09-11
completed: 2026-09-11
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-046 : Mobile — Terminé

## Contexte

Dernier écran du flux mobile (rangée 5 de `refs/mobile/`). Arbitrages
utilisateur du 2026-09-11 qui le façonnent : **pas de package `printing`**
(la feuille de partage iOS / Android propose déjà l'impression), donc
« Imprimer » disparaît et **« Partager le PDF »** devient l'action
principale ; la **decklist réécrite** (impressions choisies à l'Aperçu) doit
être récupérable en texte → « Partager la decklist » ; les **vignettes des
pages** sont rendues **maison** depuis le `PrintPlan` avec `image` (pas de
rasteriseur PDF tiers), cohérent avec l'écrivain PDF maison (FT-011).

Le plan d'impression n'est aujourd'hui connu que de l'orchestrateur : il faut
qu'il voyage jusqu'à l'UI. `PdfCompleted` gagne un champ `plan` **hors
égalité** (`props` inchangés) : les tests existants qui comparent des
`PdfCompleted` restent valides, et le Cubit le range dans `PdfOutcome.plan`.

## Objectif

Un écran Terminé fidèle à la maquette : carte de succès (nom du PDF,
résumé), section « APERÇU » avec les vignettes de chaque page rendues depuis
le plan (Recto n / Verso n), ligne « Avertissements (n) » repliée qui se
déplie, et trois actions : Partager le PDF, Partager la decklist, Nouvelle
decklist.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-046-…` | Source de vérité exécutable |
| 2 | Demande produit | Décisions du 2026-09-11 (share_plus seul, decklist texte, vignettes maison) | Intention |
| 3 | UX / maquette | `refs/mobile/proxyforge-mobile.html` rangée 5 (`termine-*`) | Figée ci-dessous, **moins « Imprimer »** (pivot) |
| 4 | Précédent | `SuccessBanner`, `WarningsPanel`, `NativePdfWriter` (composition d'une page), `formats.dart` | Copy et mécanique |

## Référence design canonique (si UI)

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| Terminé | 402 × 874 | `termine-a` (clair), `termine-b` (sombre), `termine-c` (Pixel) | Tokens, dimensions, copy exacts ; le pied est **réarrangé** (voir contrat) |

## Contrat UI / copy / responsive (si UI)

| Flux / écran | Titres / copy figés | Blocs / ordre | Composants partagés | Variantes responsive | Notes |
|--------------|---------------------|---------------|---------------------|----------------------|-------|
| Barre | « proxyforge » + engrenage | `MobileTopBar` | — | — | Engrenage → `openSettings()` |
| Carte de succès | Nom du fichier (`PdfOutcome.name`, mono 15/500 `fg1`) · `pdfSummary` : « 8 pages A4 recto-verso · 71 cartes · 24 Mo » (13 `fg3`) | `margin 0 16`, `padding 14 16`, bordure `ok`, fond `okbg`, radius 12, `gap 14`, icône coche-cercle 20 `ok` | — | — | `recto-verso` si `duplexPages == pageCount` ; « recto-verso p. 1–N » si partiel (FT-015) ; rien si 0 ; `formatBytes` |
| Section Aperçu | « APERÇU » (13/600 `fg3`, capitales, `letter-spacing .05em`) · `pageCountLabel` : « 8 pages » (13 `fg4`) | En-tête `padding 0 16`, `space-between` ; liste horizontale `padding 0 16`, `gap 12` | — | — | — |
| Vignette de page | Légende `pageLabel` : « Recto 1 », « Verso 1 », « Recto 2 »… (11 `fg4`) | Feuille **104 × 147** (portrait ; 147 × 104 si la grille est paysage), radius 4, fond blanc, bordure 1 `bd`, ombre `0 2 6 rgba(25,30,37,.10)` ; image rendue par `PageRenderer` (fond blanc, tuiles de fond perdu à leur couleur, images des cartes à leur place) ; squelette `SkeletonBox` pendant le rendu | `PageThumbnail`, `SkeletonBox` | — | Numéro de feuille : `n = i ~/ 2 + 1` dans la section recto-verso, puis continue de 1 en 1 en simple face |
| Avertissements | « Avertissements » (15/500 `fg1`) · « (n) » (mono 12 `fg4`) · chevron bas / haut 20 `fg4` | Ligne 48, `padding 0 16`, `gap 10`, icône alerte 20 `wa` ; carte `margin 0 16`, bordure `hl`, radius 12, `sf` ; dépliée : sections « Lignes non reconnues » (chips `raw`), « Introuvables sur Scryfall » (chip `notFoundChip` + « <nom> — carte ignorée »), « Dernière feuille incomplète » (`sheetFillText`) | `MobileWarningsCard` | — | **L'avertissement « Upscale ignoré » n'est pas compté ni affiché** sur mobile : c'est l'état normal (note de Repos). Ligne absente si `mobileWarnings.isEmpty` |
| Pied | « Partager le PDF » (48, `pr`, icône partage) · « Partager la decklist » (44, secondaire, radius 12) · « Nouvelle decklist » (44, secondaire, radius 12) | `padding 12 16`, `gap 10` : bouton primaire puis rangée `gap 10` à parts égales | `MobileFooter`, `MobilePrimaryButton`, `MobileSecondaryButton(radius 12)` | — | Partager le PDF → `sharePdf()` (désactivé si `pageCount == 0`) ; Partager la decklist → `shareDecklist()` ; Nouvelle decklist → `newDecklist()` |

### Copy interdite

| Libellé à proscrire | Pourquoi | Libellé retenu |
|---------------------|----------|----------------|
| « Imprimer » (maquette) | Pas de `printing` (décision 2026-09-11) : la feuille de partage imprime | « Partager le PDF » |
| « Partager » seul (maquette) | Deux objets partageables (PDF, decklist) | « Partager le PDF » / « Partager la decklist » |
| « carte ignorée dans le ZIP » (desktop) | Pas de ZIP sur mobile | « carte ignorée » |
| « Révéler dans le Finder », « Ouvrir le PDF » | Pas de Finder ; le PDF s'ouvre par la feuille de partage | — |

## Invariants de cohérence (si UI)

- Les vignettes sont rendues **depuis le même `PrintPlan`** que le PDF écrit (même run) : ce que l'utilisateur voit est ce qui sera imprimé.
- Le rendu des vignettes ne bloque pas l'UI : isolate, un rendu par page, mémorisé par (chemin du PDF, index) tant que l'écran vit.
- La decklist partagée est `state.input.text` (réécrite par l'Aperçu), la même que celle que Repos réaffiche.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| `PdfCompleted` | `plan` | `PrintPlan?` hors `props` | Transporté vers `PdfOutcome.plan` ; `null` (tests existants, ancien flux) → section Aperçu absente | AC-1, AC-2 |
| `PdfOutcome` | `pageCount` | 0 | Carte « 0 page », section Aperçu absente, « Partager le PDF » désactivé | AC-2, AC-5 |
| `PdfOutcome` | `duplexPages` | 0 / partiel / total | Suffixe du résumé (FT-015) et légendes Recto / Verso | AC-2, AC-3 |
| `PageGrid` | `orientation` | portrait / paysage | Vignette 104 × 147 / 147 × 104 | AC-3 |
| `PrintSlot` | `imagePath` | `null` | Emplacement vide : rien n'est dessiné (comme le PDF) | AC-4 |
| `PageGrid` | `bleed` | > 0 | Tuile peinte à `bleedColor.rgb` sous la carte | AC-4 |
| `ForgeWarnings` | `upscaleSkipped` | non nul | Ignoré sur mobile (`mobileWarnings`) | AC-6 |

## Persistance / offline (si applicable)

`N/A`.

## Critères d'acceptation

- [x] AC-1 : `PdfCompleted.plan` existe (hors égalité) ; l'orchestrateur le renseigne dans ses deux émissions ; `ForgeCubit` le copie dans `PdfOutcome.plan` ; la suite existante reste verte sans modification des tests d'égalité.
- [x] AC-2 : En `done`, l'écran montre la barre, la carte de succès (`PdfOutcome.name`, `pdfSummary`), et la section « APERÇU » avec `pageCountLabel` seulement si `plan != null && pageCount > 0`.
- [x] AC-3 : Une vignette par page, dans l'ordre, légendée `pageLabel` (« Recto 1 », « Verso 1 », « Recto 2 »… ; section recto-verso puis simple face), dimensionnée selon l'orientation ; le rendu passe par le port `PageRenderer` injecté (squelette en attendant).
- [x] AC-4 : `ImagePageRenderer.render(plan, index, widthPx)` (data, `image`, isolate) rend un PNG `widthPx × (widthPx · hauteur / largeur)` : fond blanc, tuile de fond perdu à `bleedColor` quand `bleed > 0`, image de la carte redimensionnée dans `card`, emplacement vide non dessiné. Le cœur `renderPageBytes` est pur et testé sur des images de test.
- [x] AC-5 : « Partager le PDF » → `sharePdf()` (désactivé si `pageCount == 0`) ; « Partager la decklist » → `shareDecklist()` ; « Nouvelle decklist » → `newDecklist()`.
- [x] AC-6 : La ligne « Avertissements (n) » compte `mobileWarnings` (sans `upscaleSkipped`), est absente à 0, se déplie au toucher (sections et copy ci-dessus) et se replie.
- [x] AC-7 : `pdfSummary`, `pageCountLabel`, `pageLabel`, `mobileWarnings` sont purs et testés ; `flutter analyze` propre, `flutter test` vert, `dart format` sans diff.

## Cible de convergence

### Architecture cible

- Domaine : `PdfCompleted.plan`, port `PageRenderer` (`domain/ports/page_renderer.dart`).
- Data : `ImagePageRenderer` (`data/image_page_renderer.dart`), cœur pur `renderPageBytes`.
- Présentation : `PdfOutcome.plan` ; `mobile/screens/mobile_done_screen.dart`, `mobile/widgets/page_thumbnail.dart`, `mobile/widgets/mobile_warnings_card.dart` ; `MobileForgePage(pageRenderer)` injecté depuis `main.dart` (mobile) — `const ImagePageRenderer()`.

### Reliquats / dépréciations

- Le desktop ne rend pas de vignettes (le plan est disponible si un jour il le veut).

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| AC-1 | Domaine | `lib/features/forge/domain/pipeline/forge_event.dart` | `PdfCompleted.plan` (hors props) |
| AC-1 | Domaine | `lib/features/forge/domain/forge_orchestrator.dart` | Passer `plan` |
| AC-1 | Présentation (Cubit) | `forge_state.dart` (`PdfOutcome.plan`), `forge_cubit.dart` | Copier le plan |
| AC-3/4 | Domaine (port) | `lib/features/forge/domain/ports/page_renderer.dart` | Nouveau |
| AC-4 | Data | `lib/features/forge/data/image_page_renderer.dart` | Nouveau |
| AC-2/3/5/6 | Présentation mobile | `mobile/screens/mobile_done_screen.dart`, `mobile/widgets/page_thumbnail.dart`, `mobile/widgets/mobile_warnings_card.dart` | Nouveaux |
| AC-7 | Présentation mobile | `mobile/mobile_formats.dart`, `mobile/mobile_keys.dart` | + copy, + clés |
| AC-2 | Présentation mobile / app | `mobile/mobile_forge_page.dart`, `lib/main.dart` | `pageRenderer` injecté, cas `done` |

## Précédents réutilisés

| Mécanisme | Précédent (fichier:lignes) | Réutilisé tel quel / étendu / aucun |
|-----------|----------------------------|--------------------------------------|
| Composition d'une page (tuile de fond perdu puis image dans `card`) | `native_pdf_writer.dart:161-187` (`_content`) | Transposée en pixels |
| Aplatissement des PNG sur la couleur de fond perdu | `jpeg_flattener.dart:44-92` | Réutilisé : `flattenBytes` puis redimensionnement |
| Résumé du PDF (feuilles, recto-verso partiel) | `formats.dart:581-590` (`pdfOutcomeDetail`) | Pattern repris en `pdfSummary` (pages, pas feuilles — maquette) |
| Sections d'avertissements | `warnings_panel.dart:30-90` | Pattern repris, copy mobile |
| Partage | `ForgeCubit.sharePdf / shareDecklist` (EN-001) | Tel quel |

## Scénarios BDD de cadrage

### Couche domaine

```gherkin
Feature: PdfCompleted carries the plan

  Scenario: AC-1 - The orchestrator forwards the plan with the PDF result
    Given a run producing a one-page PDF
    When the pipeline completes
    Then the PdfCompleted event has a non-null plan with one page
    And it still equals a PdfCompleted with the same path/pageCount/bytes/duplexPages/fill

Feature: ImagePageRenderer

  Scenario: AC-4 - A page renders white with bleed tiles and card images
    Given a plan with an A4 portrait grid, bleed 3 mm, one slot with a 10×14 red PNG and a black bleed color, one empty slot
    When the page is rendered at 210 px wide
    Then the PNG is 210 × 297, a margin pixel is white, a pixel in the bleed gutter is black, a pixel at the card centre is red, and a pixel in the empty slot is white
```

### Couche présentation

```gherkin
Feature: MobileForgePage — Terminé

  Scenario: AC-2 - Done shows the success card and the page preview
    Given phase done, PdfOutcome deck-test.pdf 2 pages A4 duplexPages 2, 24 Mo, plan with 2 pages, summary 71 cards
    Then "deck-test.pdf", "2 pages A4 recto-verso · 71 cartes · 24 Mo", "APERÇU", "2 pages" are visible

  Scenario: AC-3 - Thumbnails are rendered through the injected renderer
    Given the fake renderer returns a transparent PNG
    Then two PageThumbnail are visible with captions "Recto 1" and "Verso 1" and the renderer was asked for pages 0 and 1

  Scenario: AC-5 - Actions
    When the user taps "Partager le PDF" / "Partager la decklist" / "Nouvelle decklist"
    Then sharePdf / shareDecklist / newDecklist are called

  Scenario: AC-5 - An empty PDF disables sharing
    Given pageCount 0
    Then "Partager le PDF" is disabled and "APERÇU" is absent

  Scenario: AC-6 - Warnings collapse and expand, upscale skipped is ignored
    Given warnings: 2 unrecognized lines, 1 not found, upscaleSkipped skippedByUser
    Then "Avertissements" and "(3)" are visible and "Lignes non reconnues" is not
    When the user taps the row
    Then "Lignes non reconnues", "Introuvables sur Scryfall" and "Slaughter Specialist — carte ignorée" are visible
    Given no warnings but upscaleSkipped
    Then the row is absent
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `forge_event.dart`, `forge_orchestrator.dart` | Domaine | `test/features/forge/domain/forge_orchestrator_test.dart` (+1) | plan non nul, égalité conservée |
| `forge_cubit.dart` | Cubit | `test/features/forge/presentation/cubit/forge_cubit_test.dart` (+1) | `outcome.pdf.plan` renseigné |
| `image_page_renderer.dart` | Data | `test/features/forge/data/image_page_renderer_test.dart` | AC-4 (dimensions, 4 pixels) |
| `mobile_formats.dart` | Pur | `mobile_formats_test.dart` (+ groupe FT-046) | `pdfSummary` ×3, `pageCountLabel`, `pageLabel` ×4, `mobileWarnings` |
| écran + widgets | Widget | `test/features/forge/presentation/mobile/mobile_done_test.dart` | AC-2, AC-3, AC-5 ×2, AC-6 ×2 |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests unitaires | Code | Preuves |
|----|------------|---------------|-----------------|------|---------|
| AC-1 | — | plan forwarded | orchestrator, cubit | `forge_event`, `forge_orchestrator`, `forge_state`, `forge_cubit` | `flutter test` |
| AC-2 | Carte, section | Done | `pdfSummary`, `pageCountLabel` | `mobile_done_screen` | idem |
| AC-3 | Vignette | Thumbnails | `pageLabel` | `page_thumbnail` | idem |
| AC-4 | Vignette | Renderer | `image_page_renderer_test` | `image_page_renderer` | idem |
| AC-5 | Pied | Actions, empty | — | `mobile_done_screen` | idem |
| AC-6 | Avertissements | Warnings | `mobileWarnings` | `mobile_warnings_card` | idem |
| AC-7 | — | — | tous | — | `analyze`, `format` |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-09-11 | « Imprimer » (AirPrint / Android Print via `printing`) | « Partager le PDF » ; la feuille système imprime | Contrat Pied, copy interdite |
| 2026-09-11 | « Partager » seul | Deux partages : PDF et decklist réécrite | Contrat Pied, AC-5 |
| 2026-09-11 | Vignettes en aplats de couleur (maquette) | Vignettes rendues depuis le plan (`ImagePageRenderer`) | AC-3, AC-4 |
| 2026-09-11 | Événement séparé pour le plan | `PdfCompleted.plan` hors égalité | AC-1 |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| Impression directe | Feuille de partage | Si l'utilisateur le demande (`printing`) | |

## Validation finale / preuves

- [x] `dart format .`
- [x] `flutter analyze`
- [x] `flutter test`
- [x] Design canonique figé (`refs/mobile/` rangée 5, pied réarrangé)
- [x] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-11 | **GO** | Aucun. Corrections en P5 : le planificateur choisit le **paysage** pour A4 + 3 mm (le test du rendu calcule la hauteur depuis la grille au lieu de supposer 297) ; `formatBytes` pose une espace insécable (tests alignés) ; titre de section d'avertissement `Flexible` (débordement avec les polices de repli). `PdfCompleted.plan` et `PdfOutcome.plan` sont hors égalité : aucun test existant modifié. | `63363c0` |

```
$ dart format .
Formatted 205 files (0 changed)

$ flutter analyze
No issues found! (ran in 4.1s)

$ flutter test
00:08 +444: All tests passed!
```

Nouveaux tests : `forge_orchestrator_test.dart` (+assertions plan), `forge_cubit_plan_test.dart` (2), `image_page_renderer_test.dart` (3), `mobile_formats_test.dart` (+5), `mobile_done_test.dart` (6) ; placeholder FT-044 AC-6 retiré (levé).
Suite : 429 → 444 tests.

## Hors scope

- Réglages (FT-047), Jetons (FT-048), impression directe, ouverture du PDF dans une visionneuse intégrée.

## Artefacts temporaires

- `refs/mobile/` : reste (référence canonique).
