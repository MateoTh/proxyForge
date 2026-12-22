---
id: EN-008
title: "Refonte de ForgeCubit — un fichier par domaine, même API, même état"
status: done
priority: medium
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: []
created: 2026-12-22
updated: 2026-12-22
started: 2026-12-22
completed: 2026-12-22
sdd_pipeline: proxyforge-sdd
phase: P7
---

# EN-008 : Refonte de ForgeCubit

## Contexte

`lib/features/forge/presentation/cubit/forge_cubit.dart` faisait 4 301 lignes
sur `main` (097311e) : une classe, 126 méthodes publiques, 21 dépendances au
constructeur. Elle portait l'accueil, la forge, les réglages, le rendu,
l'Aperçu, les jetons, le choix des arts, la vue grande carte, les designs et
l'export de deck. Chaque chantier la modifiait, d'où des conflits de fusion
entre branches et une lecture difficile.

Contraintes relevées avant de choisir :

- 13 fichiers de `lib/` et 125 fichiers de `test/` et `tool/` dépendent de
  `ForgeCubit` ; 70 d'entre eux le simulent par `implements ForgeCubit`
  (39 sous `test/`, 31 sous `tool/qa/`).
- D'autres agents travaillent en parallèle sur d'autres branches : aucune
  signature publique ni aucun état ne doit bouger.

## Objectif

Répartir le code de `ForgeCubit` par domaine, sans changer son API publique,
son état (`ForgeState`) ni son comportement. Chantier d'architecture pur :
pas d'écran, pas de règle métier, pas d'écart avec `proxyforge.py`.

## Décision — lot 1 (ce chantier)

`forge_cubit.dart` reste la bibliothèque ; le code part dans des fichiers
`part` sous `cubit/parts/`, un **mixin privé par domaine** appliqué à
`ForgeCubit`.

| Fichier | Mixin | Domaine |
|---------|-------|---------|
| `forge_cubit.dart` | `_ForgeCubitBase`, `ForgeCubit` | dépendances, état partagé, `emit`, `onChange`, `close`, couture |
| `parts/home_flow.dart` | `_HomeFlow` | démarrage, jeu, decklist, retours à l'accueil |
| `parts/run_flow.dart` | `_RunFlow` | forge, projection des `ForgeEvent`, temps restant, sorties |
| `parts/settings_ops.dart` | `_SettingsOps` | réglages, dos, cache, calibrage, langue affichée |
| `parts/render_ops.dart` | `_RenderOps` | carte d'exemple, planche couleur |
| `parts/preview_ops.dart` | `_PreviewOps` | ouverture de l'Aperçu, cartes, remplissage de la planche |
| `parts/token_ops.dart` | `_TokenOps` | jetons, quantités, paires |
| `parts/printing_ops.dart` | `_PrintingOps` | carte ouverte : impressions, langues, Gatherer |
| `parts/art_choice_ops.dart` | `_ArtChoiceOps` | variantes, exemplaires, filtres, quantités, annulation |
| `parts/zoom_ops.dart` | `_ZoomOps` | vue grande carte, tuiles retournées |
| `parts/design_ops.dart` | `_DesignOps` | Mes designs |
| `parts/deck_transfer_ops.dart` | `_DeckTransferOps` | deck en ZIP |

Règles du découpage :

- Les corps de méthode sont déplacés **tels quels** (par script, puis
  `dart format`).
- Les 14 méthodes `static` privées deviennent des fonctions privées de
  bibliothèque, dans le fichier de leur domaine.
- **Couture interne** : les 29 membres qu'un bloc appelle dans un autre sont
  déclarés abstraits dans `_ForgeCubitBase` ; le mixin de leur domaine les
  écrit (`@override`). Cette liste rend visibles les dépendances entre blocs.
- Les champs propres à un bloc (`_etaStart`, `_etaBlend`, `_reused`,
  `_cardsBuild`, `_scanLoads`, `_languageLoads`, `_importToken`) vivent dans son mixin.

Écartés pour ce lot : des cubits séparés par domaine (touche les 13 fichiers
d'interface et les 125 fichiers de test, à arbitrer) ; des `extension`
(`emit` y est signalé comme usage protégé, et les méthodes ne seraient plus
simulables dans les tests).

## Critères d'acceptation

- [x] AC-1 : `forge_cubit.dart` ne contient plus que les dépendances, l'état
  partagé (dont le jeu courant : `game`, `games`, `parsers`, `_switchTo`),
  `emit` / `onChange` / `close`, la couture et la déclaration de `ForgeCubit`
  (410 lignes) ; aucun fichier de `cubit/parts/` ne dépasse
  800 lignes.
- [x] AC-2 : l'API publique de `ForgeCubit` et `ForgeState` sont inchangés :
  sous `lib/`, seul `cubit/` est modifié. Hors `lib/`, la branche porte
  aussi la doc d'architecture et le correctif du test `AC-7 - Kill`
  (30a8634), sans lien avec la refonte.
- [x] AC-3 : `flutter test` entièrement vert ; la refonte ne touche à aucun
  test (le seul test modifié sur la branche est celui de 30a8634).
- [x] AC-4 : `flutter analyze` ne remonte aucune alerte nouvelle.
- [x] AC-5 : le code déplacé est identique (comparaison des jetons avant /
  après : seuls s'ajoutent la couture, les mixins et les `part`).

## Spécification technique

### Fichiers impactés

| AC | Zone | Fichier | Action |
|----|------|---------|--------|
| 1, 2 | présentation | `lib/features/forge/presentation/cubit/forge_cubit.dart` | réduit à la base et à la classe |
| 1 | présentation | `lib/features/forge/presentation/cubit/parts/*.dart` (11) | créés |

## Tests / preuves

| AC | Preuve | Commande / artefact |
|----|--------|---------------------|
| 1 | tailles | `wc -l lib/features/forge/presentation/cubit/forge_cubit.dart lib/features/forge/presentation/cubit/parts/*` |
| 2 | sous `lib/`, diff limité à `cubit/` | `git diff --stat main -- lib` |
| 3 | suite existante | `flutter test` |
| 4 | analyseur | `flutter analyze` |
| 5 | jetons avant / après, puis membre par membre | deux comparaisons par scripts hors dépôt (P5, puis revue adversaire : 252 membres et 67 blocs de bibliothèque retrouvés une fois chacun) ; non rejouables depuis le dépôt |

Pas de BDD rouge : chantier sans changement de comportement, la suite
existante (3 517 tests) est la preuve. Pipeline allégé annoncé ; le RUNBOOK
le réserve aux niveaux 0/1 : à confirmer par Matéo pour ce chantier.

`flutter test` n'exécute pas `tool/qa/` : ses 31 simulations du cubit ne
sont couvertes que par `flutter analyze`.

## Journal de pivot

| Date | Décision | Impacts |
|------|----------|---------|
| 2026-12-22 | Mixins en fichiers `part` plutôt que cubits séparés | API et tests intacts ; le découplage réel de l'état reste à faire (lots suivants) |
| 2026-12-22 | Dette de processus : la spec a été écrite après l'exploration du découpage ; son commit `[SPEC]` (70f662e) porte déjà les AC cochés et les preuves | écart avec `spec-protocol.mdc` (spec figée avant le code), consigné ici |
| 2026-12-22 | Quatrième spec dans `specs/active/` (FT-130, FT-131, FT-132 y sont encore sur `main`) | écart antérieur avec « une seule spec active », aggravé |
| 2026-12-22 | Revue adversaire indépendante : aucun défaut de comportement ; spec corrigée (nombre de simulations, AC-2, AC-3, preuve d'AC-5), marqueur `// SEAM` retiré | ce commit |
| 2026-12-22 | Paramètre `undo` retiré de deux déclarations de couture (`_replaceToken`, `_writeTokenGroups`) | aucun autre bloc ne le passe ; les implémentations le gardent |

## Validation finale

- [x] `flutter analyze` — 232 infos, les mêmes que sur `main` (228
  dépréciations du SDK, 4 `prefer_initializing_formals` Lorcana)
- [x] `flutter test` — 3 517 tests, tous verts (avec le correctif 30a8634 du
  test `AC-7 - Kill`, sur cette branche)
- [x] Docs synchronisées (`agents/architecture/overview.md`)

### Verdicts QA

| Date | Verdict | Notes |
|------|---------|-------|
| 2026-12-22 | en attente | Analyse et tests verts ; pas d'essai de l'app lancée ; GO à donner par Matéo |
| 2026-12-22 | **GO** | Matéo, après un parcours de l'app macOS release (construite sur 5e8851d, moteur embarqué) : « je valide ». Fusionné dans `main` et poussé (7fd1c09). Lots 2 et 3 lancés sur son accord, dans des specs à part |

## Hors scope

- Lot 2 (à arbitrer) : `forge_state.dart` (1 981 lignes) en un fichier par
  modèle, réexportés.
- Lot 3 (à arbitrer) : cubits indépendants là où l'état l'est déjà (deck en
  ZIP, calibrage, planche couleur) ; change les écrans et les tests.
- Les gros fichiers d'interface (`settings_groups.dart`, `design_dialogs.dart`).
