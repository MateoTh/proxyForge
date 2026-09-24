---
id: FT-061
title: "Planche couleur 3 × 3 : upscale (Sans · ×2 · ×4) × couleur (Neutre · Lumineux · Vif / Actuel)"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-018, FT-031, FT-057, FT-060]
evolves: "FT-060 (Planche couleur : mise en page, AC-8, AC-10)"
created: 2026-09-25
updated: 2026-09-25
started: 2026-09-25
completed: 2026-09-25
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-061 : Planche couleur 3 × 3

## Contexte

Retour utilisateur du 2026-09-25 sur la planche couleur livrée par FT-060 :
elle ne compare que la couleur. Or les deux questions se posent ensemble :
**faut-il upscaler, et de combien ?** et **quelle correction de couleur ?**
L'utilisateur demande une grille **3 × 3**, « parfaite pour de l'A4 » :

- trois **lignes** d'upscale : `Sans` (image Scryfall brute), `×2`, `×4` ;
- trois **colonnes** de couleur : `Neutre`, `Lumineux`, `Vif` ;
- chaque case **combine** sa ligne et sa colonne.

Arbitrages du même jour :

| Question | Décision |
|----------|----------|
| Personnalisé ? | la colonne `Vif` devient `Actuel` (valeurs des curseurs) ; `Neutre` reste la référence |
| Ordre des chantiers | cette planche d'abord ; le curseur « upscale de l'illustration » (maquette `refs/rendu` A2, loupe, badge) viendra ensuite (FT-062) et s'appliquera aux lignes `×2` / `×4` |

La grille 3 × 3 de cartes 63 × 88 fait 189 × 264 mm : elle tient sur A4
**portrait**. La règle FT-060 « toujours en paysage » est donc abandonnée
(journal de pivot).

Fidélité à `proxyforge.py` : le script upscale toutes les cartes au facteur
choisi et ne produit pas de planche ; aucun écart.

## Objectif

Le bouton `Planche couleur` produit une page portrait au format du papier :
la carte d'exemple 9 fois, en taille réelle, `Sans` / `×2` / `×4` sur les
lignes et les trois corrections sur les colonnes. Les deux upscales de la
carte sont calculés à la demande par le moteur embarqué, puis déposés dans le
cache (FT-018) : la forge suivante les reprend.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/done/FT-061-planche-3x3.md` | Source de vérité exécutable |
| 2 | Demande produit | Échange du 2026-09-25 (grille 3 × 3, arbitrages ci-dessus) | Intention |
| 3 | UX / maquette | `refs/rendu/maquette/proxyforge-rendu.dc.html` — bouton `Planche couleur` et légende (inchangés) | La page imprimée n'est pas un écran : sa mise en page est fixée ici, comme la planche de calibrage (FT-057) |
| 4 | Spec précédente | `specs/done/FT-060-couleur-impression.md` | Couleur, bouton, carte d'exemple |

## Référence design canonique (si UI)

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| Réglages · onglet Rendu · bouton Planche couleur | desktop | `refs/rendu/maquette/proxyforge-rendu.dc.html` (A1–A3, E) | Inchangé ; une phrase d'état en plus (ci-dessous) |
| Page de la Planche couleur | PDF | cette spec § Contrat UI | Remplace la page C de la maquette (bande unique) |

## Contrat UI / copy / responsive (si UI)

| Flux / écran | Titres / copy figés | Blocs / ordre | Composants partagés | Variantes responsive | Notes |
|--------------|---------------------|---------------|---------------------|----------------------|-------|
| Légende du bouton | en plus de FT-060 : `Upscale de la carte d’exemple (×2, ×4)…` pendant le calcul, puis `Écriture de la planche…` | — | `colorSheetNote` | — | Repos, écrite et échec : phrases FT-060 inchangées |
| Page Planche couleur | En-tête : `proxyforge — Planche couleur · <Nom> · <SET> <numéro>` ; colonnes : `Neutre 0 · 0 %`, `Lumineux +15 · +10 %`, `Vif +15 · +25 %` ou `Actuel +t · +v %` ; lignes : `Sans`, `×2`, `×4` ; pied : `<Papier> · imprimer à 100 %, sans mise à l’échelle · upscale <modèle> · plastifiez avant de comparer : la plastification assombrit les tons moyens.` | en-tête · en-têtes de colonnes · grille 3 × 3 avec libellés de ligne dans la marge gauche · pied | — | papier du deck, **portrait** | Ligne sans upscale possible : cases vides et texte `<×2> : upscale désactivé` / `indisponible` / `impossible` dans la ligne |

### Copy interdite

| Libellé à proscrire | Pourquoi | Libellé retenu |
|---------------------|----------|----------------|
| `Original`, `Brute` | l'app dit « upscale » partout ; la ligne est l'absence d'upscale | `Sans` |

## Invariants de cohérence (si UI)

- Même calcul de couleur que le PDF du tirage (`ColorCorrection`, FT-060).
- Les upscales de la planche passent par le **même** cache que la forge
  (clé carte · face · moteur · modèle · facteur, FT-018 / FT-035) : aucun
  upscale calculé deux fois.
- Le modèle est celui du réglage `Modèle` de l'écran principal.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| Ligne | `Sans` | — | image brute Scryfall (`ImageCache.fetch`) | AC-1, AC-4 |
| Ligne | `×2`, `×4` | `Scale.x2`, `Scale.x4` | image upscalée au facteur de la ligne, **quel que soit** le réglage `Échelle` | AC-1, AC-3 |
| `Scale` | `x3` | — | absent de la planche (demande : Sans · ×2 · ×4) | AC-1 |
| Colonne | 3ᵉ | `colorPreset != custom` | `Vif` | AC-1 |
| Colonne | 3ᵉ | `colorPreset == custom` | `Actuel` (valeurs des curseurs) | AC-1 |
| Upscale | moteur prêt, `skipUpscale` faux, modèle choisi | — | cache consulté ; sinon une exécution par facteur manquant, sortie déposée dans le cache | AC-3 |
| Upscale | `skipUpscale` vrai | — | aucune exécution ; lignes `×2` / `×4` vides, texte `upscale désactivé` | AC-2, AC-4 |
| Upscale | moteur absent / pas de modèle | — | idem, texte `upscale indisponible` | AC-2, AC-4 |
| Upscale | échec du moteur ou sortie absente | — | la ligne concernée est vide, texte `upscale impossible` ; la planche est quand même écrite | AC-3, AC-4 |
| `PaperSize` | a4, letter, a3, tabloid | — | page **portrait** ; bloc 3 × 3 centré, espace 3 mm entre colonnes, 1,5 mm entre lignes | AC-1 |
| `PaperSize` | letter | — | marge haute ≈ 8 mm : l'en-tête peut tomber dans la zone non imprimable de certaines imprimantes ; les cartes et les libellés restent imprimés | AC-1 |
| Plateforme | mobile | — | pas d'onglet Rendu (FT-060) ; l'upscaleur y est câblé sur les ports « non pris en charge » et n'est jamais atteint | — |

## Persistance / offline (si applicable)

| Flux | Stockage | Succès | Échec | Notes |
|------|----------|--------|-------|-------|
| Upscales de la carte d'exemple | cache d'upscale disque (FT-018), par facteur | réutilisés par la forge | ligne vide + texte | un espace de travail temporaire par exécution, toujours libéré |

## Critères d'acceptation

- [x] AC-1 Plan (domaine) — `PrintPlanner.colorSheetPlan(settings, rows:,
  border:, title:, model:)` rend **une** page portrait au format du papier :
  9 cases 63 × 88 en 3 × 3, bloc centré, espace 3 mm (colonnes) et 1,5 mm
  (lignes) ; ligne *r* = `rows[r]` (`Sans`, `×2`, `×4`), colonne *c* =
  correction `Neutre` · `Lumineux` · `Vif` (ou `Actuel` en Personnalisé) ;
  ni fond perdu, ni trait, ni étiquette `Verso` ; les textes du contrat UI.
  A4 : page 210 × 297, cases dans la page avec au moins 7 mm de marge
  latérale.
- [x] AC-2 Ligne vide (domaine) — une ligne dont l'image est absente a ses
  trois cases vides (`imagePath == null`) et un texte `<×2> : upscale
  <raison>`.
- [x] AC-3 Upscale d'une carte (domaine) — `SampleUpscaler.upscale(key, face,
  rawPath, engine, model, scale)` rend le chemin en cache s'il existe, sans
  lancer le moteur ; sinon copie l'image dans un espace de travail, lance le
  moteur au facteur demandé, dépose la sortie dans le cache et rend son
  chemin ; `null` si le moteur échoue ou ne produit rien ; l'espace de
  travail est toujours libéré.
- [x] AC-4 Cubit — `buildColorSheet()` : image brute, puis, si le moteur est
  utilisable, `ColorSheetRunning(upscaling: true)` et les deux upscales (×2
  puis ×4), puis l'écriture ; les lignes manquantes portent leur raison
  (`désactivé`, `indisponible`, `impossible`). Le plan écrit a 9 cases.
- [x] AC-5 Légende (desktop) — pendant les upscales, la légende affiche
  `Upscale de la carte d’exemple (×2, ×4)…`.

## Cible de convergence

### Architecture cible

- `domain/sample_upscaler.dart` (nouveau) : `SampleUpscaler` sur les ports
  `UpscaleCache`, `UpscaleRunner`, `WorkspaceFactory` — la séquence de
  `ForgeOrchestrator._upscale` pour **une** image.
- `PrintPlanner.colorSheetPlan` : nouvelle signature à lignes
  (`ColorSheetRow(label, imagePath, missing)`), mise en page portrait 3 × 3.
- `ColorSheetRunning.upscaling` ; le Cubit reçoit `SampleUpscaler`.

### Reliquats / dépréciations

- Mise en page paysage à bande unique de FT-060 (AC-8) : remplacée ; ses
  tests sont réécrits.

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| AC-1, AC-2 | domaine | `lib/features/forge/domain/print_planner.dart` | `colorSheetPlan` 3 × 3, `ColorSheetRow` |
| AC-3 | domaine | `lib/features/forge/domain/sample_upscaler.dart` | **nouveau** |
| AC-4 | présentation | `lib/features/forge/presentation/cubit/forge_cubit.dart`, `forge_state.dart` | upscales, `ColorSheetRunning.upscaling` |
| AC-5 | présentation | `lib/features/forge/presentation/formats.dart` | phrase d'état |
| AC-4 | app | `lib/app/composition_root.dart`, `lib/app/mobile_composition_root.dart` | `SampleUpscaler` câblé |

## Précédents réutilisés

| Mécanisme | Précédent (fichier:lignes) | Réutilisé tel quel / étendu / aucun |
|-----------|----------------------------|--------------------------------------|
| Cache → espace de travail → moteur → cache | `forge_orchestrator.dart:399-500` `_upscale` (FT-014, FT-018, FT-035) | même séquence, une image (le pipeline n'est pas modifié) |
| Planche couleur, carte d'exemple, légende | FT-060 `buildColorSheet`, `colorSheetNote` | étendu |
| Textes positionnés WinAnsi | FT-060 `PrintPage.texts` | tel quel |
| Doublures moteur / cache / espace de travail | `test/support/orchestrator_fakes.dart` | tel quel |

## Scénarios BDD de cadrage

```gherkin
Feature: PrintPlanner — planche couleur 3 × 3

  Scenario: AC-1 - Neuf cartes, upscale en lignes, couleur en colonnes
    Given le papier A4, le préréglage Vif et les trois images de la carte
    When je demande la planche couleur
    Then la page est en portrait, 210 × 297 mm
    And elle porte 9 cases 63 × 88 en 3 × 3
    And la ligne "×4" porte l'image ×4 dans les trois colonnes
    And la colonne "Lumineux" porte la correction Lumineux sur les trois lignes

  Scenario: AC-1 - Personnalisé remplace Vif par Actuel
    Given Personnalisé à +20 · +15 %
    When je demande la planche couleur
    Then la troisième colonne est "Actuel +20 · +15 %"

  Scenario: AC-2 - Upscale désactivé
    Given "Ne pas upscaler" coché
    When je demande la planche couleur
    Then les lignes ×2 et ×4 sont vides
    And elles portent "×2 : upscale désactivé" et "×4 : upscale désactivé"

Feature: SampleUpscaler — une carte au facteur demandé

  Scenario: AC-3 - Déjà en cache
    Given l'image ×2 de la carte en cache
    When je demande son upscale ×2
    Then j'obtiens le chemin en cache et le moteur n'est pas lancé

  Scenario: AC-3 - Calcul puis cache
    Given aucune image ×4 en cache
    When je demande son upscale ×4
    Then le moteur tourne au facteur 4 sur un espace de travail
    And la sortie est déposée dans le cache
    And l'espace de travail est libéré

  Scenario: AC-3 - Échec du moteur
    Given un moteur qui échoue
    When je demande un upscale
    Then j'obtiens null et l'espace de travail est libéré

Feature: ForgeCubit — planche 3 × 3

  Scenario: AC-4 - Deux upscales puis l'écriture
    Given le moteur prêt et une carte d'exemple
    When je demande la planche couleur
    Then l'état passe par "upscale en cours" puis "écrite"
    And le plan écrit porte 9 cases avec les images Sans, ×2 et ×4
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `print_planner.dart` | domaine | `test/features/forge/domain/color_sheet_plan_test.dart` | 3 × 3 × 4 papiers, Personnalisé, ligne vide |
| `sample_upscaler.dart` | domaine | `test/features/forge/domain/sample_upscaler_test.dart` | cache, calcul, échec, sortie absente |
| `forge_cubit.dart` | présentation | `test/features/forge/presentation/cubit/forge_cubit_color_test.dart` | upscales, raisons des lignes vides, état `upscaling` |
| `formats.dart` | présentation | `test/features/forge/presentation/forge_page_render_test.dart` | légende pendant l'upscale |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests unitaires | Code | Preuves |
|----|------------|---------------|-----------------|------|---------|
| AC-1 | page | PrintPlanner AC-1 × 2 | `color_sheet_plan_test` | planner | planche rendue |
| AC-2 | page | PrintPlanner AC-2 | `color_sheet_plan_test` | planner | — |
| AC-3 | — | SampleUpscaler × 3 | `sample_upscaler_test` | `sample_upscaler.dart` | — |
| AC-4 | légende | Cubit AC-4 | `forge_cubit_color_test` | cubit | — |
| AC-5 | légende | — | `forge_page_render_test` | formats, panel | — |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-09-25 | Planche couleur en bande unique, toujours en paysage (FT-060) | Grille 3 × 3 upscale × couleur, en portrait | FT-060 AC-8 remplacé par AC-1 ici ; tests réécrits |
| 2026-09-25 | FT-061 = curseur « upscale de l'illustration » | FT-061 = planche 3 × 3 ; le curseur devient FT-062 | `refs/rendu/README.md` |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| Test d'impression réel (FT-060) | planche rendue en PNG | l'utilisateur imprime la planche 3 × 3 | |

## Validation finale / preuves

- [x] `dart format .` — 0 fichier modifié
- [x] `flutter analyze` — No issues found!
- [x] `flutter test` — `+637 -1` : seul échec `process_upscale_runner_test.dart: AC-7 - Kill`, instable et préexistant (FT-059, FT-060), hors périmètre
- [x] Design canonique : bouton inchangé (`refs/rendu`), page fixée ici
- [x] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-25 | **GO** — 5/5 AC | aucun (AC-7 Kill instable, hors périmètre) | `b7e1fe1` |

Preuve complémentaire : planche réelle A4 Vif avec le moteur embarqué
(`upscayl-bin` 20251207, `realesrgan-x4plus`) sur Kambal (OTJ 211) — ×2 en
15,2 s, ×4 en 13,5 s au premier calcul, sorties déposées dans le cache ; PDF
de 8,7 Mo, 9 cartes en taille réelle, libellés de lignes et de colonnes et
pied lisibles.

## Hors scope

- Curseur « upscale de l'illustration », loupe, badge « cadre non reconnu »
  (FT-062).
- `×3` dans la planche.
- Mobile.

## Artefacts temporaires

- `refs/rendu/` : maquette canonique, reste (FT-062).
