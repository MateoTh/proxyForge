---
id: EN-009
title: "forge_state.dart — un fichier par modèle d'état, réexportés"
status: in_progress
priority: medium
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [EN-008]
created: 2026-12-22
updated: 2026-12-22
started: 2026-12-22
completed:
sdd_pipeline: proxyforge-sdd
phase: P6
---

# EN-009 : forge_state.dart, un fichier par modèle

## Contexte

Lot 2 de la refonte de `ForgeCubit` (EN-008, « Hors scope »), lancé sur
l'accord de Matéo du 2026-12-22. `forge_state.dart` faisait 1 981 lignes :
43 classes et énumérations d'état dans un seul fichier, importé par 183
fichiers de `lib/`, `test/` et `tool/`.

## Objectif

Ranger chaque modèle d'état dans son fichier sous `cubit/state/`, sans
changer un seul import ailleurs : `forge_state.dart` garde `ForgePhase` et
`ForgeState` et **réexporte** le reste. Aucun changement de comportement.

## Décision

Des bibliothèques séparées (et non des `part`) : chaque modèle devient
importable seul, ce que le lot 3 utilisera.

| Fichier `cubit/state/` | Contenu |
|------------------------|---------|
| `decklist_input.dart` | `DecklistInput` et ses trois cas |
| `run_progress.dart` | `ForgeStep`, `StepStatus`, `RunImage`, `RunProgress`, `StepEta`, `StepProgress`, `RunSummary`, `PdfOutcome`, `ForgeOutcome`, `ForgeWarnings` |
| `preview_card.dart` | `PrintingsLoad`, `PreviewCard` |
| `crop_session.dart` | `CropSide`, `CropSession`, `DesignNotice` |
| `preview_token.dart` | `TokenMode`, `BackChoice`, `PreviewToken` |
| `copy_art.dart` | `CopyRef`, `CopyArt`, `ArtCategory` |
| `zoom_session.dart` | `ZoomMode`, `ZoomSession` |
| `preview_state.dart` | `PreviewState`, `LanguageProgress` |
| `preview_undo.dart` | `PreviewUndoKind`, `PreviewUndo` |
| `render_status.dart` | `RenderSampleState`, `ColorSheetStatus`, `CalibrationStatus` et leurs cas |

La sentinelle privée `_unset` des `copyWith` ne traverse pas les
bibliothèques : elle est redéclarée dans les quatre fichiers qui s'en servent
(`forge_state.dart`, `crop_session.dart`, `preview_state.dart`,
`run_progress.dart`). Chaque `copyWith` compare à la sentinelle de son propre
fichier, comme avant.

## Critères d'acceptation

- [x] AC-1 : `forge_state.dart` ne contient plus que `ForgePhase`,
  `ForgeState` et les réexports (207 lignes) ; le plus gros fichier de
  `cubit/state/` est `preview_state.dart` (672 lignes).
- [x] AC-2 : aucun fichier hors de `cubit/forge_state.dart` et
  `cubit/state/` n'est modifié ; aucun import ne change ailleurs.
- [x] AC-3 : `flutter test` entièrement vert sans toucher à un test.
- [x] AC-4 : `flutter analyze` sans alerte nouvelle.
- [x] AC-5 : le code déplacé est identique : hors lignes `import` /
  `export`, seuls s'ajoutent trois copies de la sentinelle et leur doc.

## Spécification technique

### Fichiers impactés

| AC | Zone | Fichier | Action |
|----|------|---------|--------|
| 1, 2 | présentation | `lib/features/forge/presentation/cubit/forge_state.dart` | réduit, réexporte |
| 1 | présentation | `lib/features/forge/presentation/cubit/state/*.dart` (10) | créés |

## Tests / preuves

| AC | Preuve | Commande / artefact |
|----|--------|---------------------|
| 1 | tailles | `wc -l lib/features/forge/presentation/cubit/forge_state.dart lib/features/forge/presentation/cubit/state/*` |
| 2 | diff | `git diff --stat b68fd90 -- lib test tool` |
| 3 | suite existante | `flutter test` → `+3517: All tests passed!` |
| 4 | analyseur | `flutter analyze` → `232 issues found`, les mêmes infos que sur `main` |
| 5 | jetons avant / après | script hors dépôt, non rejouable depuis le dépôt |

Pas de BDD rouge : aucun comportement ne change, la suite existante est la
preuve. `tool/qa/` n'est couvert que par `flutter analyze`.

## Journal de pivot

| Date | Décision | Impacts |
|------|----------|---------|
| 2026-12-22 | Spec écrite après le découpage (mécanique, par script), comme pour EN-008 | écart avec `spec-protocol.mdc`, consigné ; pipeline allégé accepté par Matéo pour EN-008 par son GO |
| 2026-12-22 | Les imports inutiles des nouveaux fichiers ont été retirés par `dart fix --apply`, limité à `cubit/` | seuls `forge_state.dart` et `cubit/state/` ont été touchés (vérifié par `git status`) |

## Validation finale

- [x] `flutter analyze`
- [x] `flutter test`
- [x] Docs synchronisées (`agents/architecture/overview.md`)

### Verdicts QA

| Date | Verdict | Notes |
|------|---------|-------|
| 2026-12-22 | en attente | Analyse et tests verts ; app non relancée sur ce lot ; GO à donner par Matéo |

## Hors scope

- Lot 3 : cubits séparés (EN-010).
