---
id: FT-050
title: "Mobile — retours v2 : ligne Jetons grisée sans decklist, recto-verso désactivé par défaut"
status: done
priority: medium
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-044, FT-048, EN-001]
evolves: "FT-044 (ligne de navigation : état désactivé visible), EN-001 (réglages initiaux mobiles)"
created: 2026-09-11
updated: 2026-09-11
started: 2026-09-11
completed: 2026-09-11
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-050 : Mobile — retours v2

## Contexte

Deux retours de l'utilisateur du 2026-09-11, après FT-049 :

1. **Ligne « Jetons » de Repos** : sans decklist, aucun jeton ne peut être
   détecté. La ligne est déjà **inerte** (`onTap: state.canForge ? … : null`,
   FT-048 AC-7) mais rien ne le montre : elle s'affiche comme une ligne
   active. Demande : la **griser**.
2. **Recto-verso** : doit être **désactivé par défaut** sur mobile. Le défaut
   actuel vient de `PrintSettings.duplex = Duplex.longEdge` (défaut desktop
   arbitré en FT-010) que `mobileInitialSettings` laissait passer.

Le point 2 a des effets visibles en cascade, tous cohérents et déjà couverts
par le code existant : la ligne « Recto-verso » de Repos affiche
« Désactivé » (`backRowValue`), le groupe « Image du dos » des Réglages est
atténué et inerte (FT-047 AC-3), le résumé d'un run perd le suffixe
« recto-verso » (`runSummaryDetail`), et le PDF place chaque verso sur
l'emplacement suivant au lieu d'une page de dos (FT-010). Le **desktop est
inchangé**.

## Objectif

Une ligne de navigation qui **se voit** désactivée, et des réglages mobiles
qui démarrent en simple face.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-050-…` | Source de vérité exécutable |
| 2 | Demande produit | Retours utilisateur du 2026-09-11 | Intention |
| 3 | UX / maquette | `refs/mobile/` — tokens existants (`fg4` = texte atténué, déjà la couleur du chevron) | Pas de composant neuf |

## Référence design canonique (si UI)

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| Repos — lignes de réglage | 402 × 874 | `repos-a` (ligne 52) + palette `fg4` de la maquette | État désactivé : mêmes dimensions, texte et icône en `fg4` |

L'état désactivé n'existe pas dans la maquette (elle ne montre qu'un écran
avec decklist) : il est **dérivé** de la palette figée, comme le bouton
« Forger » désactivé (`hl` / `fg4`) de la rangée 10.

## Contrat UI / copy / responsive (si UI)

| Flux / écran | Titres / copy figés | Blocs / ordre | Composants partagés | Variantes responsive | Notes |
|--------------|---------------------|---------------|---------------------|------------------------|-------|
| Ligne de navigation désactivée | Copy inchangée | Dimensions inchangées (52, `padding 0 12 0 16`, `gap 12`) ; icône, libellé et valeur en **`fg4`** (au lieu de `fg3` / `fg1` / `fg3`), chevron déjà `fg4` ; pas d'effet d'appui | `MobileNavRow` | — | Déclenché par `onTap == null` : aucun appelant à changer |
| Repos — ligne Jetons | « Jetons » · `tokensRowValueFor` | — | — | — | Grisée tant que `!canForge` (pas de decklist) |
| Réglages mobile | — | — | — | — | Interrupteur « Recto-verso » **éteint** au démarrage, note « Sans recto-verso, aucun verso n’est imprimé. » |

### Copy interdite

| Libellé à proscrire | Pourquoi | Libellé retenu |
|---------------------|----------|----------------|
| « Aucune decklist » sur la ligne Jetons | La valeur décrit la source de détection, pas l'état du bouton | `tokensRowValueFor` inchangé |

## Invariants de cohérence (si UI)

- L'état désactivé d'une ligne est **dérivé** de `onTap == null` : jamais un drapeau supplémentaire, donc toujours cohérent avec ce qui est réellement cliquable.
- Les défauts d'impression du desktop (`PrintSettings`) ne bougent pas ; seule la racine mobile compose les siens.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| `MobileNavRow` | `onTap` | `null` | Icône / libellé / valeur en `fg4`, ligne non cliquable | AC-1 |
| `MobileNavRow` | `onTap` | non nul | Couleurs nominales (`fg3` / `fg1` / `fg3`) | AC-1 |
| `ForgeSettings` (mobile) | `print.duplex` | `Duplex.off` | Défaut de `mobileInitialSettings` | AC-3 |
| `PrintSettings` (desktop) | `duplex` | `Duplex.longEdge` | **Inchangé** | AC-4 |

## Persistance / offline (si applicable)

`N/A`.

## Critères d'acceptation

- [x] AC-1 : `MobileNavRow` avec `onTap == null` peint l'icône, le libellé et la valeur en `fg4` ; avec un `onTap`, elle garde `fg3` / `fg1` / `fg3`.
- [x] AC-2 : En Repos sans decklist, la ligne « Jetons » est grisée et ne déclenche rien ; avec une decklist, elle reprend ses couleurs nominales et ouvre l'écran Jetons. Les lignes « Sortie » et « Recto-verso » restent actives dans les deux cas (les Réglages s'ouvrent sans decklist).
- [x] AC-3 : `mobileInitialSettings(dir).print.duplex == Duplex.off` ; les autres champs d'impression sont inchangés (A4, fond perdu et traits de coupe aux défauts desktop).
- [x] AC-4 : `PrintSettings()` (desktop) garde `Duplex.longEdge` ; aucun test desktop modifié.
- [x] AC-5 : `flutter analyze` propre, `flutter test` vert, `dart format` sans diff.

## Cible de convergence

### Architecture cible

- `mobile/widgets/mobile_rows.dart` : couleurs dérivées de `onTap`.
- `app/mobile_defaults.dart` : `duplex: Duplex.off`.

### Reliquats / dépréciations

- Aucun.

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| AC-1/2 | Présentation mobile | `lib/features/forge/presentation/mobile/widgets/mobile_rows.dart` | État désactivé de `MobileNavRow` |
| AC-3 | App | `lib/app/mobile_defaults.dart` | `duplex: Duplex.off` |

## Précédents réutilisés

| Mécanisme | Précédent (fichier:lignes) | Réutilisé tel quel / étendu / aucun |
|-----------|------------------------------|----------------------------------------|
| Couleur atténuée d'un contrôle désactivé (`fg4`) | `mobile_buttons.dart` (`MobilePrimaryButton` désactivé), `mobile_token_row.dart` (`_CounterButton` inerte) | Réutilisé tel quel |
| Réglages mobiles composés à part | `mobile_defaults.dart` (EN-001 AC-4) | Étendu d'un champ |

## Scénarios BDD de cadrage

### Couche présentation

```gherkin
Feature: MobileNavRow — état désactivé

  Scenario: AC-1 - A row without onTap is greyed out
    Given a MobileNavRow with onTap null
    Then its icon, label and value are painted with fg4

  Scenario: AC-1 - An enabled row keeps its nominal colours
    Given a MobileNavRow with an onTap
    Then its icon is fg3, its label fg1 and its value fg3

Feature: Repos — ligne Jetons

  Scenario: AC-2 - Without a decklist the tokens row is greyed and inert
    Given phase idle with no decklist
    When the user taps the tokens row
    Then openPreview is never called and the row label is fg4
    And the output and duplex rows stay enabled

  Scenario: AC-2 - With a decklist the tokens row is active
    Given phase idle with a pasted decklist
    Then the row label is fg1
    And tapping it calls openPreview(tokens: true)

Feature: Réglages initiaux mobiles

  Scenario: AC-3 - Duplex is off by default on mobile
    When mobileInitialSettings('/docs/proxyforge') is built
    Then print.duplex is Duplex.off and paper is A4

  Scenario: AC-4 - The desktop default is unchanged
    Then PrintSettings().duplex is Duplex.longEdge
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `mobile_rows.dart` | Widget | `test/features/forge/presentation/mobile/mobile_forge_page_test.dart` (groupe FT-050) | AC-1 ×2, AC-2 ×2 |
| `mobile_defaults.dart` | Pur | `test/app/mobile_defaults_test.dart` | AC-3, AC-4 |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests unitaires | Code | Preuves |
|----|------------|---------------|-----------------|------|---------|
| AC-1 | Ligne désactivée | MobileNavRow ×2 | `mobile_forge_page_test` | `mobile_rows.dart` | `flutter test` |
| AC-2 | Ligne Jetons | Repos ×2 | idem | `mobile_rows.dart` | idem |
| AC-3 | Réglages | Réglages mobiles | `mobile_defaults_test` | `mobile_defaults.dart` | idem |
| AC-4 | — | Desktop | idem | — | idem |
| AC-5 | — | — | tous | — | `analyze`, `format` |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-09-11 | Ligne Jetons inerte mais peinte comme active (FT-048) | État désactivé visible, dérivé de `onTap` | AC-1, AC-2 |
| 2026-09-11 | Recto-verso bord long par défaut sur mobile (EN-001) | Désactivé par défaut ; desktop inchangé | AC-3, AC-4 |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| — | — | — | — |

## Validation finale / preuves

- [x] `dart format .`
- [x] `flutter analyze`
- [x] `flutter test`
- [x] Design : état désactivé dérivé de la palette figée (`fg4`), aucun composant neuf
- [x] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-11 | **GO** | Aucun. Conséquence à connaître (voulue) : au premier lancement, la ligne « Recto-verso » de Repos affiche « Désactivé » et le groupe « Image du dos » des Réglages est atténué et inerte tant que l'utilisateur n'active pas le recto-verso (FT-047 AC-3). | `ceed8bd` |

```
$ dart format .
Formatted 216 files (1 changed)

$ flutter analyze
No issues found! (ran in 3.9s)

$ flutter test
00:11 +484: All tests passed!
```

Tests : `mobile_defaults_test.dart` (AC-4 ajusté, +2), `mobile_forge_page_test.dart` (+2 lignes grisées).
Suite : 480 → 484 tests.

## Hors scope

- Repères de coupe, nommage des dos, loupe, licences mobile (questions ouvertes inchangées).
- Persistance des réglages entre deux lancements.

## Artefacts temporaires

- `refs/mobile/` : reste.
