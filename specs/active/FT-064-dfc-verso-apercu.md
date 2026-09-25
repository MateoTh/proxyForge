---
id: FT-064
title: "Aperçu : voir le verso d'une carte double face (clic sur le badge ⧉)"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-008, FT-009, FT-025, FT-045, FT-049]
evolves: "FT-009 (tuile Aperçu, badge double face), FT-045 (tuile mobile)"
created: 2026-09-25
updated: 2026-09-25
started: 2026-09-25
completed: 2026-09-25
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-064 : Voir le verso d'une carte double face dans l'Aperçu

## Contexte

Remontée du 2026-09-25 (capture : *Disciple of Freyalise*, MH3 250, MDFC) :
dans la grille de l'Aperçu, une carte double face montre le badge ⧉ mais
« on ne peut pas voir le dos ».

Cause : le badge (`DfcBadge`, FT-009) est une simple étiquette, et
l'Aperçu ne connaît que la vignette du recto — `ScryfallCardMapper.thumbnailOf`
et `Printing._thumbnail` ne lisent que `image_uris` de la **première** face.
La tuile mobile (FT-045 / FT-049) n'a même pas de badge.

Arbitrages utilisateur du 2026-09-25 :

- Geste : **clic sur le badge ⧉** — il retourne la tuile (recto ⇄ verso) ;
  le reste de la tuile ouvre toujours les impressions.
- Périmètre : **grille Aperçu desktop et mobile**. Le panneau / la feuille
  des impressions n'est pas concerné (hors scope).

Identifiant : FT-062 (couleur v2, brouillon `refs/rendu/`) et FT-063
(curseur d'upscale de l'illustration) sont réservés.

Écart avec le script Python : aucun (pas d'Aperçu dans le script).

## Objectif

1. Porter la vignette du verso de bout en bout : `ResolvedCard`, `Printing`,
   `PreviewCard` (`backThumbnailUrl`), y compris après un changement
   d'impression.
2. Desktop : `DfcBadge` cliquable sur la tuile de la grille ; verso affiché
   à la place du recto tant qu'on ne reclique pas.
3. Mobile : badge ⧉ ajouté en haut à gauche de la tuile, même geste (tap).

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec clôturée | `specs/done/FT-064-dfc-verso-apercu.md` | Source de vérité |
| 2 | Demande produit | échange du 2026-09-25 + capture | Intention + arbitrages |
| 3 | UX / maquette | `refs/apercu/` (tuile, badge 22 × 22), `refs/mobile/proxyforge-mobile.html` | Composants existants, rien de nouveau à dessiner |
| 4 | Précédent métier | FT-025 (retournement d'un jeton en local), FT-029 (cibles de clic élargies) | Geste et état local |

## Référence design canonique (si UI)

Pas de maquette nouvelle : le badge existant (`refs/apercu/`) devient
interactif ; sur mobile, le même badge est posé sur la tuile. Exigence de
maquette levée par l'utilisateur pour ce type de retouche (2026-09-24).

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| Grille Aperçu | desktop | `refs/apercu/` — `DfcBadge` haut-gauche | Badge cliquable, état retourné |
| Grille Aperçu | mobile | `refs/mobile/proxyforge-mobile.html` rangée 2 | Même `DfcBadge`, haut-gauche (place libérée par la coche en FT-049) |

## Contrat UI / copy / responsive (si UI)

| Flux / écran | Titres / copy figés | Blocs / ordre | Composants partagés | Variantes responsive | Notes |
|--------------|---------------------|---------------|---------------------|----------------------|-------|
| Badge (desktop) | Infobulle **« Voir le verso »** / **« Voir le recto »** | haut-gauche, 6 px | `DfcBadge(flipped:, onTap:)` | — | Retourné : fond `pr`, icône blanche ; cible de clic élargie jusqu'au coin (FT-029) ; curseur main |
| Badge (mobile) | Libellé d'accessibilité identique | haut-gauche, 8 px | `DfcBadge` | — | Cible 38 × 38 depuis le coin (badge 22 + 8 de marge) ; pas d'infobulle |
| Tuile | — | image = verso quand retournée | `CardTile`, `MobileCardTile` | — | Nom, code, badges ×N / point inchangés |

### Copy interdite

| Libellé à proscrire | Pourquoi | Libellé retenu |
|---------------------|----------|----------------|
| Dos | réservé au dos de carte (FT-030) | Verso |
| Retourner | action physique du recto-verso à l'impression | Voir le verso / Voir le recto |

### Invariants de cohérence (si UI)

- Le retournement est **local à la tuile** (comme FT-025) : ni Cubit, ni
  decklist, ni impression PDF ne changent.
- Changer d'impression remet la tuile au recto.
- Sans `backThumbnailUrl` (carte non DFC, ou faces sans image propre), le
  badge reste une étiquette inerte.
- Clic sur le badge ≠ clic sur la tuile : n'ouvre pas les impressions.
- Les tuiles de jetons (FT-022 / FT-025) gardent leur geste propre ; leur
  badge reste inerte.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| Objet Scryfall | `image_uris` à la racine | présent (normal, split, flip, adventure) | `backThumbnailUrl = null` (une seule image) | AC-1 |
| Objet Scryfall | `card_faces[*].image_uris` | ≥ 2 faces avec image (transform, MDFC, DFC token, reversible) | `backThumbnailUrl = card_faces[1].image_uris.normal` | AC-1 |
| Objet Scryfall | `card_faces` | 1 seule face avec image, ou aucune | `null` | AC-1 |
| `Printing` | idem | idem | même règle, depuis la réponse des impressions | AC-1 |
| `PreviewCard` | `backThumbnailUrl` | | copié par `withQty`, remplacé par `withPrinting` | AC-2 |

## Persistance / offline

Rien de persisté ; la vignette du verso passe par le même `ThumbnailImage`
(cache HTTP) que le recto.

## Critères d'acceptation

- [x] AC-1 Domaine : `ScryfallCardMapper.backThumbnailOf` rend l'URL
      `normal` de `card_faces[1]` quand la racine n'a pas d'`image_uris` et
      que la 2ᵉ face en a (fixture `modal_dfc.json` →
      `…/normal/back/2/2/228e551e….jpg?1783929350`), `null` sinon (carte
      simple, racine avec image, face sans image). `toResolved` et
      `Printing.fromJson` le portent (`backThumbnailUrl`).
- [x] AC-2 Cubit : la `PreviewCard` d'une DFC porte `backThumbnailUrl` ;
      choisir une autre impression le remplace par celui de l'impression
      choisie ; `withQty` le conserve.
- [x] AC-3 Desktop : sur une tuile DFC avec verso, clic sur le badge →
      l'image affichée est le verso, infobulle « Voir le recto », la tuile
      n'ouvre pas les impressions ; 2ᵉ clic → recto. Sans verso connu, le
      badge est inerte. Changer d'impression remet au recto.
- [x] AC-4 Mobile : une tuile DFC avec verso montre le badge ; tap →
      verso, `onTap` de la tuile non appelé ; 2ᵉ tap → recto. Tuile non DFC :
      pas de badge.
- [x] AC-5 Pureté : `domain/` sans Flutter / `dart:io` / `http`.

## Cible de convergence

### Architecture cible

```
scryfall_card_mapper.dart   + backThumbnailOf ; toResolved(backThumbnailUrl)
resolved_card.dart          + backThumbnailUrl
printing.dart               + backThumbnailUrl (même règle)
forge_state.dart            PreviewCard.backThumbnailUrl ; withPrinting(backThumbnailUrl:)
forge_cubit.dart            construit / remplace backThumbnailUrl
card_tile.dart              DfcBadge(flipped, onTap) ; CardTile retournable
mobile_card_tile.dart       Stateful, badge + retournement
formats.dart                dfcShowBackLabel / dfcShowFrontLabel
forge_keys / mobile_keys    clés du badge
```

### Reliquats / dépréciations

- Aucun.

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| 1 | domaine | `scryfall_card_mapper.dart`, `models/resolved_card.dart`, `models/printing.dart` | URL du verso |
| 2 | présentation | `cubit/forge_state.dart`, `cubit/forge_cubit.dart` | propagation |
| 3 | présentation | `widgets/card_tile.dart`, `formats.dart`, `forge_keys.dart` | badge desktop |
| 4 | présentation | `mobile/widgets/mobile_card_tile.dart`, `mobile_keys.dart` | badge mobile |

## Précédents réutilisés

| Mécanisme | Précédent (fichier:lignes) | Réutilisé tel quel / étendu / aucun |
|-----------|----------------------------|--------------------------------------|
| Retournement local | `token_section.dart` `_flipped` (FT-025) | même principe (`setState`) |
| Cible élargie depuis le coin | `token_section.dart` `_Checkbox` (FT-029) | même principe |
| Lecture des vignettes | `ScryfallCardMapper.thumbnailOf`, `Printing._thumbnail` | étendu à la 2ᵉ face |
| Badge | `DfcBadge` (FT-009) | étendu : `flipped`, `onTap` optionnels |
| Script Python | `refs/proxyforge/proxyforge.py` | aucun |

## Scénarios BDD de cadrage

### Couche domaine

```gherkin
Feature: Back face thumbnail

  Scenario: AC-1 - A modal DFC exposes its back thumbnail
    Given the Scryfall object modal_dfc.json
    Then backThumbnailOf is the normal image of the second face

  Scenario: AC-1 - Single-image cards have no back thumbnail
    Given a card with root image_uris
    Then backThumbnailOf is null
```

### Couche présentation

```gherkin
Feature: See the back of a DFC in the preview

  Scenario: AC-3 - Desktop badge flips the tile
    Given the preview grid with a DFC that has a back thumbnail
    When I click the ⧉ badge
    Then the tile shows the back image and the printings panel stays closed
    When I click it again
    Then the tile shows the front image

  Scenario: AC-4 - Mobile badge flips the tile
    Given a mobile DFC tile with a back thumbnail
    When I tap the badge
    Then the tile shows the back image and the tile tap is not fired
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `scryfall_card_mapper.dart` | domaine | `scryfall_card_mapper_test.dart` | AC-1 |
| `printing.dart` | domaine | `printing_catalog_test.dart` | AC-1 |
| `forge_cubit.dart` / `forge_state.dart` | cubit | `forge_cubit_test.dart` | AC-2 |
| `card_tile.dart` | widget | `test/features/forge/presentation/widgets/card_tile_test.dart` | AC-3 |
| `mobile_card_tile.dart` | widget | `test/features/forge/presentation/mobile/mobile_card_tile_test.dart` | AC-4 |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests unitaires | Code | Preuves |
|----|------------|---------------|-----------------|------|---------|
| 1 | — | Back face thumbnail | mapper + printing | mapper, modèles | `flutter test` |
| 2 | — | — | cubit | state + cubit | idem |
| 3 | badge desktop | Desktop badge flips | widget | `card_tile.dart` | idem |
| 4 | badge mobile | Mobile badge flips | widget | `mobile_card_tile.dart` | idem |
| 5 | — | — | `domain_purity_test` | — | `flutter analyze` |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-09-25 | FT-049 : haut-gauche mobile vide (coche retirée) | Badge ⧉ haut-gauche sur les DFC | `mobile_card_tile.dart` |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|

## Validation finale / preuves

- [x] `dart format .` (2026-09-25)
- [x] `flutter analyze` — No issues found (4.2s)
- [x] `flutter test` — 646 verts, 1 rouge hors périmètre : `process_upscale_runner_test.dart` « AC-7 - Kill » (intermittent préexistant, cf. FT-059)
- [x] Rendu réel (*Disciple of Freyalise*, MH3 250, images Scryfall) : tuile retournée = *Garden of Freyalise*, badge `pr`
- [ ] Essai dans l'app (desktop + mobile) — à l'utilisateur

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-25 | GO | — | `aeb6d35` |

## Hors scope

- Verso dans le panneau / la feuille des impressions.
- Badge interactif sur les tuiles de jetons (FT-025 a son propre geste).
- Cartes « flip » / split / adventure (une seule image Scryfall).

## Artefacts temporaires

- Aucun.
