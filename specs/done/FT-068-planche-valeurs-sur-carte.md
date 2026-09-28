---
id: FT-068
title: "Planche couleur : les valeurs imprimées sur chaque carte"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-061, FT-066, FT-067]
evolves: "FT-066 (libellé de case) et FT-061 (cases de la planche 3 × 3)"
created: 2026-09-28
updated: 2026-09-28
started: 2026-09-28
completed: 2026-09-28
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-068 : Planche couleur, les valeurs imprimées sur chaque carte

## Contexte

Retour utilisateur du 2026-09-28 : il imprime la planche, la plastifie et
**coupe** les cartes pour les comparer. Or les valeurs d'une case sont écrites
**sous** la carte (A3, FT-066) ou seulement en tête de ligne et de colonne
(A4, FT-061) : la coupe les fait disparaître. Il veut qu'elles soient
écrites **sur la carte**.

Décision : chaque case qui a une image porte une **étiquette** (fond blanc,
texte noir, 5 pt) centrée dans la bordure basse de la carte, à 1,5 mm du bord
coupé (le fond blanc reste entier après la coupe). L'illustration et la boîte de texte restent visibles ; l'étiquette peut
couvrir le centre de la ligne d'infos (numéro, artiste), sans importance pour
une comparaison de couleur. Elle n'est **pas** corrigée : elle reste un repère
blanc et noir.

Fidélité à `proxyforge.py` : sans objet (pas de planche dans le script).

## Objectif

Une carte coupée de la planche dit à elle seule son upscale et sa correction
de couleur.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-068-planche-valeurs-sur-carte.md` | Source de vérité exécutable |
| 2 | Demande produit | Échange du 2026-09-28 | Intention |
| 3 | Specs précédentes | `specs/done/FT-061-planche-3x3.md`, `specs/done/FT-066-planche-a3.md` | Mises en page (inchangées, sauf ce qui suit) |

## Référence design canonique (si UI)

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| Pages Planche couleur | PDF | cette spec § Contrat UI | Étiquette ajoutée ; libellé sous la case A3 retiré |

## Contrat UI / copy / responsive (si UI)

| Flux / écran | Titres / copy figés | Blocs / ordre | Composants partagés | Variantes responsive | Notes |
|--------------|---------------------|---------------|---------------------|----------------------|-------|
| Étiquette, A3 / Tabloid | `<upscale> · Tons <t> · Vibrance <v> %` ; `<upscale>` = `×2` / `×3` / `×4`, ou `Sans upscale` | centrée sur la case, ligne de base à 1,5 mm du bas de la carte | `PageText(boxed: true)` | — | remplace le libellé `<t> · <v> %` sous la case (FT-066) |
| Étiquette, A4 / Letter | `<ligne> · <colonne> · Tons <t> · Vibrance <v> %` ; `<ligne>` = `Sans upscale`, `×2`, `×4` ; `<colonne>` = `Neutre`, `Lumineux`, `Vif`, `Actuel` | idem | idem | — | ajoutée ; en-têtes de lignes et de colonnes inchangés |
| — | `<t>`, `<v>` : `0` ou `+n` | — | — | — | case sans image : aucune étiquette |

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| Case | avec image | — | une étiquette | AC-1, AC-2 |
| Case | sans image | — | aucune étiquette | AC-2 |
| `PageText.boxed` | vrai | — | rectangle blanc (DeviceGray 1) derrière le texte, 0,6 mm de marge ; texte noir | AC-3 |
| `PageText.boxed` | faux (défaut) | — | inchangé | AC-3 |

## Critères d'acceptation

- [x] AC-1 A3 (domaine) — chacune des 16 cases porte, dans ses bornes
  (horizontalement centrée, ligne de base à `card.bottom − 1,5`), le texte
  encadré `×2 · Tons +10 · Vibrance +40 %` (valeurs de la case, upscale de
  l'image) ; `Sans upscale · …` avec la seule image brute. Plus de libellé
  `<t> · <v> %` sous les cases.
- [x] AC-2 A4 (domaine) — chacune des 9 cases avec image porte
  `<ligne> · <colonne> · Tons <t> · Vibrance <v> %`, dans ses bornes ; les
  cases d'une ligne sans image n'en portent pas.
- [x] AC-3 PDF — un texte encadré est précédé d'un `1 g … re f` isolé dans
  `q … Q`, puis écrit en noir.

## Spécification technique

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| AC-1, AC-2 | domaine | `print_planner.dart` | étiquettes |
| AC-3 | domaine / data | `print_plan.dart`, `native_pdf_writer.dart` | `PageText.boxed` |

## Précédents réutilisés

| Mécanisme | Précédent | Réutilisé tel quel / étendu / aucun |
|-----------|-----------|--------------------------------------|
| Textes positionnés, largeur approchée `0,52 × corps × longueur` | FT-060 `PageText`, `native_pdf_writer` | étendu (fond) |

## Scénarios BDD de cadrage

```gherkin
Feature: Planche couleur — valeurs sur la carte

  Scenario: AC-1 - A3 en ×2
    Given le papier A3 et l'image ×2
    When je demande la planche couleur
    Then la case colonne 2, ligne 1 porte "×2 · Tons +10 · Vibrance +40 %" sur la carte

  Scenario: AC-2 - A4
    Given le papier A4 et les images Sans, ×2, ×4
    When je demande la planche couleur
    Then la case colonne 1, ligne 0 porte "Sans upscale · Lumineux · Tons +15 · Vibrance +15 %"
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `print_planner.dart` | domaine | `test/features/forge/domain/color_sheet_labels_test.dart` | A3, A3 brut, A4, ligne vide |
| `native_pdf_writer.dart` | data | `test/features/forge/data/pdf/color_pdf_test.dart` | fond blanc |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests unitaires | Code | Preuves |
|----|------------|---------------|-----------------|------|---------|
| AC-1 | étiquette A3 | AC-1 | `color_sheet_labels_test` | planner | planche rendue |
| AC-2 | étiquette A4 | AC-2 | `color_sheet_labels_test` | planner | — |
| AC-3 | — | — | `color_pdf_test` | plan, writer | planche rendue |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-09-28 | Libellé `<t> · <v> %` sous chaque case A3 (FT-066) | étiquette sur la carte | test FT-066 AC-1 |

## Validation finale / preuves

- [x] `dart format .` — 0 fichier modifié
- [x] `flutter analyze` — No issues found!
- [x] `flutter test` — `+693`, tous verts
- [x] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-28 | **GO** — 3/3 AC | aucun | `d05ddd9` |

Preuve complémentaire : planche A3 réelle en ×2 (Abrade · DBL 406) rendue en
PNG. L'étiquette `×2 · Tons +10 · Vibrance +20 %` est lisible dans la
bordure basse. Relevée de 1 à 1,5 mm après le premier rendu : à 1 mm, le fond
blanc touchait le bord de coupe.

## Hors scope

- Choisir la position de l'étiquette.
