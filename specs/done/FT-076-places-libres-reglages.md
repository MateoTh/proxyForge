---
id: FT-076
title: "Aperçu : les places libres suivent les réglages d'impression et de sortie"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-017, FT-058]
evolves: "FT-017 AC-3 (conseil de remplissage de l'Aperçu)"
created: 2026-10-27
updated: 2026-10-27
started: 2026-10-27
completed: 2026-10-27
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-076 : Les places libres suivent les réglages

## Contexte

Retour utilisateur du 2026-10-27 : une decklist de 126 cartes (dont 5 MDFC),
en A3 recto-verso, n'affichait **aucune place libre** dans l'Aperçu ; les PDF
rendus (`decklist-recto-verso.pdf` : 1 feuille de 16 ; `decklist-recto.pdf` :
6 × 16 + 14) laissent pourtant **2 places** sur la dernière feuille.

Cause : le conseil (FT-017) est calculé à l'ouverture de l'Aperçu et à chaque
action sur les jetons, mais **pas** quand un réglage d'impression change
(`ForgeCubit._setPrint`) ni quand la sortie change (`setOutput`). Le conseil
était resté sur la grille **Massicot** (18 par A3 : 126 = 7 × 18, plein)
alors que le PDF a été mis en page en **Presse** (FT-058, 16 par A3).

Les deux fichiers (FT-054) ne sont pas en cause : `PrintPlan.fill` lit déjà la
dernière page recto du plan complet.

Fidélité à `proxyforge.py` : sans objet (le script n'a ni Aperçu ni conseil).

## Objectif

Le conseil de remplissage de l'Aperçu est toujours celui du PDF que Forger
écrirait avec les réglages à l'écran.

## Référence design canonique

`N/A` — aucun écran ni copy modifié : le conseil existant (FT-017) change
seulement de valeur.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve |
|--------|--------------|--------|---------------------|--------|
| Réglage | `cutLayout` | Massicot ↔ Presse | conseil recalculé (18 ↔ 16 par A3) | AC-1 |
| Réglage | `paper`, `bleed` | tout changement | conseil recalculé | AC-2 |
| Réglage | `duplex` | bord long / court ↔ off | recalculé (off : un dos de DFC prend une place) | AC-2 |
| Réglage | `cutMarks`, `cardMarks`, couleur | tout changement | recalculé, valeur inchangée (sans effet sur la grille) | AC-2 |
| Sortie | `output` | PDF / les deux ↔ ZIP | ZIP seul : pas de conseil ; retour au PDF : conseil revenu | AC-3 |
| Aperçu | fermé | réglage changé hors Aperçu | rien à recalculer, réglage pris en compte à l'ouverture | AC-4 |

## Critères d'acceptation

- [x] AC-1 Cas rapporté — Aperçu ouvert sur 121 cartes simples + 5 MDFC en
  A3 bord long Massicot : pas de conseil (7 feuilles de 18) ; passage en
  Presse → `SheetFill(cards: 126, perSheet: 16, sheets: 8, free: 2,
  paper: 'A3')`.
- [x] AC-2 Autres réglages — depuis l'Aperçu du AC-1 en Massicot :
  recto-verso désactivé → 131 faces, `free: 13` ; en Presse, papier A4 →
  grille A4 (`perSheet: 8, sheets: 16, free: 2`) ; un réglage sans effet sur
  la grille (traits) laisse le conseil identique.
- [x] AC-3 Sortie — Aperçu ouvert avec conseil, ZIP seul → plus de conseil
  (`sheetFill == null`) ; retour au PDF → conseil revenu.
- [x] AC-4 Hors Aperçu — changer un réglage sans Aperçu ouvert ne crée pas
  d'Aperçu ; ouvrir l'Aperçu ensuite calcule avec ce réglage (FT-017
  inchangé).

## Spécification technique

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| AC-1..4 | présentation | `forge/presentation/cubit/forge_cubit.dart` (`setOutput`, `_setPrint` → recalcul de `preview.warnings.sheetFill`) | modifier |
| AC-1..4 | tests | `test/features/forge/presentation/cubit/forge_cubit_test.dart` | ajouter |

## Précédents réutilisés

| Mécanisme | Précédent | Réutilisé |
|-----------|-----------|-----------|
| Calcul du conseil | `ForgeCubit._withFill` / `_fillFromPreview` (FT-017) | tel quel |
| Recalcul sur action | `_emitTokens` (FT-021) | même schéma |

## Scénarios BDD de cadrage

```gherkin
Feature: Conseil de remplissage de l'Aperçu

  Scenario: AC-1 - Passer en Presse recalcule les places libres
    Given un Aperçu ouvert sur 126 cartes dont 5 MDFC, A3, Massicot
    And aucun conseil de remplissage
    When je choisis la disposition Presse
    Then le conseil annonce 2 places libres sur 8 feuilles de 16

  Scenario: AC-3 - Passer au ZIP seul retire le conseil
    Given un Aperçu ouvert avec un conseil de remplissage
    When je choisis la sortie ZIP
    Then il n'y a plus de conseil
    When je reviens au PDF
    Then le conseil revient
```

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|

## Validation finale

- [x] `flutter analyze` — `No issues found!`
- [x] `flutter test` — `+933 -1` ; seul échec `AC-7 - Kill`
  (`process_upscale_runner_test.dart`), intermittent préexistant. Groupe
  FT-076 : 6/6 verts (5 rouges avant correctif, AC-4 vert d'emblée).
- [ ] Vérifié dans l'app (Aperçu ouvert, Massicot → Presse) — à faire par
  l'utilisateur.

### Verdicts QA

| Date | Verdict | Notes |
|------|---------|-------|
| 2026-10-27 | GO | 4/4 AC. Le conseil après Forger (`PdfCompleted`) était déjà juste. Réserve : essai dans l'app à faire. |

## Hors scope

- Détail du conseil par fichier (recto-verso / recto) : proposé, non retenu
  pour ce chantier.
- Conseil affiché après Forger (`PdfCompleted`, FT-017) : déjà juste, il vient
  du plan réel.
