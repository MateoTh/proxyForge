---
id: FT-053
title: "Sortie : PDF seul par défaut, et plus aucune mention de Proxxied dans l'application"
status: done
priority: medium
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-010, FT-012, FT-032]
evolves: "FT-010 (défaut d'OutputKind), FT-032 (copy du groupe Sortie)"
created: 2026-09-12
updated: 2026-09-12
started: 2026-09-12
completed: 2026-09-12
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-053 : Sortie PDF par défaut, sans mention d'un service tiers

## Contexte

Deux retours de l'utilisateur du 2026-09-12, sur le groupe **Sortie** des
Réglages (`ZIP Proxxied · PDF imprimable · Les deux`) :

1. **Défaut.** `ForgeSettings.output` vaut `OutputKind.both` depuis FT-010 :
   au premier lancement, l'application écrit le ZIP **et** le PDF. Le ZIP
   n'est utile que pour un import ailleurs ; le cas courant est le PDF, qui
   s'imprime seul. Demande : **PDF seul par défaut**. Le choix des trois
   sorties reste offert.
2. **Copy.** Le nom du service tiers **« Proxxied » ne doit plus apparaître
   dans l'application**. Trois textes affichés le portent aujourd'hui : le
   segment `ZIP Proxxied`, l'aide du groupe Sortie et la note de convention du
   suffixe de verso (onglet Deck).

Le mobile n'est pas concerné par le point 1 : `mobileInitialSettings` force
déjà `OutputKind.pdf` (EN-001), et son écran Réglages n'expose pas la sortie.

## Objectif

Une application qui, sans rien régler, produit **le PDF** ; et une copy qui
décrit ce que contient le ZIP au lieu de nommer un service tiers.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-053-…` | Source de vérité exécutable |
| 2 | Demande produit | Retours utilisateur du 2026-09-12 | Intention |
| 3 | UX / maquette | `refs/reglages-v2/maquette/proxyforge-reglages-v2.dc.html` | Dimensions et composants figés ; **copy dépassée** (voir ci-dessous) |

## Référence design canonique (si UI)

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| Réglages — groupe Sortie | 960 × 680 | `refs/reglages-v2/maquette/…dc.html` (segmenté `ForgeSegmented` à trois valeurs, `expand` + `equal`, note `_Note` dessous) | Dimensions, composants et disposition **inchangés** ; seuls les **libellés** changent |

La maquette FT-032 écrit « ZIP Proxxied » et « Le ZIP s'importe dans
Proxxied… ». Le contrat UI ci-dessous **prévaut** sur ce point : la demande
utilisateur du 2026-09-12 interdit ce terme dans l'application. Aucun dessin,
aucune dimension et aucun composant ne bouge ; la nouvelle copy tient dans la
même largeur de segment (12 caractères contre 13).

L'aide garde aussi la **longueur** de l'ancienne : le panneau n'a pas de marge
verticale (une ligne de plus fait passer le groupe « Dos de carte » sous le
pli à 960 × 680). D'où « Le ZIP réunit une image par exemplaire ; … » plutôt
qu'une formulation qui décrirait aussi la destination.

## Contrat UI / copy / responsive (si UI)

| Flux / écran | Titres / copy figés | Blocs / ordre | Composants partagés | Variantes responsive | Notes |
|--------------|---------------------|---------------|---------------------|------------------------|-------|
| Réglages — Sortie | « ZIP d'images » · « PDF imprimable » · « Les deux » | Ordre des segments inchangé (`OutputKind.values`) | `ForgeSegmented<OutputKind>` | — | `outputLabel` (résumé de la rangée) reste « ZIP » / « PDF » / « ZIP + PDF » |
| Réglages — Sortie, aide | « Le ZIP réunit une image par exemplaire ; le PDF s'imprime à 100 % sans autre outil. » | Sous le segmenté | `_Note` | — | Décrit le contenu, pas une destination nommée |
| Réglages — Deck, suffixe de verso | « Convention de nommage du verso non confirmée. » | Inchangé (icône `alert` + note) | `_Note` | — | Le suffixe reste réglable pour la même raison |
| Terminé | — | — | — | — | Au premier lancement, la bannière est **C3 (PDF seul)**, plus C1 |

### Copy interdite

| Libellé à proscrire | Pourquoi | Libellé retenu |
|---------------------|----------|----------------|
| « ZIP Proxxied » (maquette FT-032) | Nomme un service tiers dans l'application — interdit par la demande du 2026-09-12 | « ZIP d'images » |
| « Le ZIP s'importe dans Proxxied ; … » | idem | « Le ZIP réunit une image par exemplaire ; … » |
| « Convention attendue par Proxxied non confirmée. » | idem | « Convention de nommage du verso non confirmée. » |
| « Images upscalées » pour le segment | Faux quand l'upscale est sauté (FT-043) : le ZIP contient alors les images brutes | « ZIP d'images » |

## Invariants de cohérence (si UI)

- Le terme « Proxxied » ne figure dans **aucune** copy affichée. Il reste dans
  les commentaires du code, les specs et `refs/print-layout/` : c'est la
  provenance documentée du format (anatomie du PDF de référence, convention de
  nommage du ZIP), pas une mention produit.
- Le défaut vit dans **`ForgeSettings`** : les deux racines de composition en
  héritent, la racine mobile continue de le surcharger explicitement.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| `ForgeSettings` | `output` | défaut | `OutputKind.pdf` (au lieu de `both`) | AC-1 |
| `ForgeSettings` | `output` | `zip` / `both` | Toujours offerts, comportement inchangé | AC-1 |
| Racine desktop | `initialSettings` | | N'impose rien : hérite du défaut | AC-1 |
| Racine mobile | `mobileInitialSettings` | | Impose `OutputKind.pdf` — inchangé, et désormais aligné sur le défaut | AC-1 |
| `PrintSettings` | tous les champs | | **Inchangés** (papier, fond perdu, recto-verso, traits) | AC-1 |

## Persistance / offline (si applicable)

`N/A` — les réglages ne sont pas persistés d'un lancement à l'autre (dette
connue, hors scope).

## Critères d'acceptation

- [x] AC-1 `ForgeSettings().output == OutputKind.pdf` ; les autres défauts (`scale`, `backSuffix`, `skipUpscale`, `print`) sont inchangés ; `mobileInitialSettings(dir).output == OutputKind.pdf` ; `OutputKind.zip` et `OutputKind.both` restent sélectionnables et gardent `wantsZip` / `wantsPdf`.
- [x] AC-2 Réglages : le segmenté Sortie affiche « ZIP d'images · PDF imprimable · Les deux », et le segment sélectionné au premier lancement est « PDF imprimable » ; la rangée de réglages résume « PDF ».
- [x] AC-3 Aucune copy affichée ne contient « Proxxied » : `outputSegmentLabel` (trois valeurs), `outputHelp`, `suffixConventionNote` et les libellés voisins du groupe Sortie.
- [x] AC-4 `dart format` sans diff, `flutter analyze` propre, `flutter test` vert.

## Cible de convergence

### Architecture cible

- Un seul défaut de sortie, dans `ForgeSettings` ; aucune racine ne le répète.
- La copy du groupe Sortie décrit le **contenu** produit, jamais une
  destination nommée.

### Reliquats / dépréciations

- La maquette `refs/reglages-v2/` garde son ancienne copy : elle reste
  canonique pour les dimensions, pas pour ces trois textes (consigné ici).

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| AC-1 | Domaine | `lib/features/forge/domain/models/forge_settings.dart` | `output = OutputKind.pdf` |
| AC-2/3 | Présentation | `lib/features/forge/presentation/formats.dart` | `outputSegmentLabel`, `outputHelp`, `suffixConventionNote` |

## Précédents réutilisés

| Mécanisme | Précédent (fichier:lignes) | Réutilisé tel quel / étendu / aucun |
|-----------|------------------------------|----------------------------------------|
| Défaut d'impression changé sans toucher le desktop | FT-050 (`mobileInitialSettings` pose `Duplex.off`) | Symétrique : ici c'est le défaut partagé qui change |
| Copy de la spec prévalant sur la maquette | `.cursor/rules/design-freeze.mdc` (la copy vient du contrat UI) | Réutilisé tel quel |

## Scénarios BDD de cadrage

```gherkin
Feature: Sortie PDF par défaut

  Scenario: AC-1 - A fresh ForgeSettings writes the PDF only
    When ForgeSettings('/out') is built
    Then output is OutputKind.pdf
    And scale, backSuffix, skipUpscale and print keep their defaults

  Scenario: AC-1 - The mobile root still forces the PDF
    Then mobileInitialSettings('/docs/proxyforge').output is OutputKind.pdf

  Scenario: AC-2 - Settings open on "PDF imprimable"
    Given phase idle at first launch
    When the user opens Réglages
    Then the Sortie segments read "ZIP d'images", "PDF imprimable", "Les deux"
    And "PDF imprimable" is the selected one
    And the settings row summary ends with "PDF"

  Scenario: AC-3 - No displayed copy names a third-party service
    Then no output copy contains "Proxxied"
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `forge_settings.dart` | Pur | `test/features/forge/domain/models/print_settings_test.dart` | AC-1 ×1 |
| `mobile_defaults.dart` | Pur | `test/app/mobile_defaults_test.dart` | AC-1 ×1 |
| `formats.dart` | Pur | `test/features/forge/presentation/formats_test.dart` | AC-3 ×1 |
| `settings_panel.dart` | Widget | `test/features/forge/presentation/forge_page_test.dart` | AC-2 ×1 |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests unitaires | Code | Preuves |
|----|------------|---------------|-----------------|------|---------|
| AC-1 | — | Sortie ×2 | `print_settings_test`, `mobile_defaults_test` | `forge_settings.dart` | `flutter test` |
| AC-2 | Groupe Sortie | Réglages ×1 | `forge_page_test` | `formats.dart` | idem |
| AC-3 | Copy interdite | Copy ×1 | `formats_test` | `formats.dart` | idem |
| AC-4 | — | — | tous | — | `analyze`, `format` |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-09-12 | FT-010 : `OutputKind.both` par défaut (ZIP + PDF) | `OutputKind.pdf` — le cas courant est l'impression | AC-1, bannière Terminé C3 au premier lancement |
| 2026-09-12 | FT-032 / maquette : « ZIP Proxxied », aide et note nommant le service | Copy décrivant le contenu, sans service tiers | AC-2, AC-3 |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| La maquette `refs/reglages-v2/` porte encore l'ancienne copy | Écart consigné ici (§ Référence design canonique) | À la prochaine régénération de la maquette | — |

## Validation finale / preuves

- [x] `dart format .`
- [x] `flutter analyze`
- [x] `flutter test`
- [x] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-12 | **GO** | Aucun — 4/4 ACs, 498 tests verts (+1), analyze propre. Conséquences à connaître (voulues) : au premier lancement la bannière Terminé est C3 (PDF seul) et non plus C1 ; l'étape « Fichiers de sortie » n'affiche plus la note ZIP tant que l'utilisateur n'a pas choisi le ZIP. | `b73c907` |

```
$ dart format .
Formatted 217 files (0 changed) in 0.57 seconds.

$ flutter analyze
No issues found! (ran in 4.0s)

$ flutter test
00:09 +498: All tests passed!
```

Audit de la copy : `grep -rn "Proxxied" lib/` ne rend plus que des
commentaires documentant la provenance du format (taille de carte, fond perdu
de référence, appariement recto-verso du ZIP) — aucune chaîne affichée.

Les fixtures qui exerçaient la chaîne ZIP + PDF en s'appuyant sur l'ancien
défaut (`forge_orchestrator_test`, `forge_page_test`, `formats_test`)
demandent désormais `OutputKind.both` explicitement : la couverture FT-002 /
FT-012 est intacte.

Suite : 497 → 498 tests.

## Hors scope

- Retirer « Proxxied » des commentaires du code, des specs et de `refs/` :
  c'est la provenance documentée du format, pas une mention produit.
- Persistance des réglages entre deux lancements.
- Exposer la sortie dans les Réglages mobiles (PDF seul, par construction).
