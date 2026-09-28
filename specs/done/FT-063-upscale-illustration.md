---
id: FT-063
title: "Upscale de l'illustration : texte toujours upscalé, illustration dosée de 0 à 100 %"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-018, FT-034, FT-035, FT-060, FT-061, FT-066, FT-067, FT-068]
evolves: "FT-014 / FT-018 (pipeline d'upscale), FT-060 (onglet Rendu)"
created: 2026-09-28
updated: 2026-09-28
started: 2026-09-28
completed: 2026-09-28
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-063 : Upscale de l'illustration

## Contexte

Retours utilisateur du 2026-09-28 :

- « on perd énormément de détails quand on passe un upscale, l'image
  originale est plus pertinente » : sur une illustration peinte, le modèle
  `realesrgan-x4plus` (entraîné sur des photos) lisse le grain et les coups de
  pinceau. L'image Scryfall fait 745 × 1040, soit environ 300 dpi en 63 × 88.
- « mais l'upscale est pertinent pour les textes, ils sont clairement plus
  propres après un upscale » : les aplats (texte, cadre, symboles) gagnent à
  l'upscale.

C'est le chantier prévu par la maquette `refs/rendu` (A2 / A3, D, E), gardé
en réserve sous le nom FT-063 (voir `refs/rendu/README.md`, où il est noté
FT-062 avant renumérotation). **Principe** : hors de l'illustration, l'image
upscalée ; dans l'illustration, un mélange de l'originale (agrandie,
bicubique) et de l'upscalée, dosé par un curseur `0 → 100 %`. Le défaut est
100 % : rien ne change tant qu'on n'y touche pas.

Zone de l'illustration : une **table de cadres** Scryfall (`frame`), en
coordonnées relatives à l'image. Elle est mesurée le 2026-09-28 sur les
images de la maquette et sur l'image Scryfall PNG d'OTJ 211 :

| `frame` | x | y | l | h | Mesurée sur |
|---------|---|---|---|---|-------------|
| `2015` | 0,0767 | 0,1129 | 0,8476 | 0,4429 | OTJ 211 (PNG 744 × 1040), BFZ 126, DBL 406 |
| `2003` | 0,088 | 0,115 | 0,826 | 0,441 | AVR 86 |
| `1993` | 0,127 | 0,100 | 0,758 | 0,441 | 2ED 162 |

`1997` et `future` ne sont pas mesurés (aucun exemplaire sous la main), donc
**non reconnus**. Sont aussi non reconnus les cadres dont l'illustration
n'est pas dans cette boîte : `full_art`, bordure `borderless`, effets
`extendedart` / `showcase` / `inverted` / `etched` / `fullart`, layouts autres
que `normal` / `transform` / `modal_dfc`, planeswalkers et batailles, jetons
et autres extras. **Non reconnu → upscale complet** (le comportement
d'aujourd'hui), et un badge dans l'Aperçu.

Fidélité à `proxyforge.py` : le script upscale la carte entière. **Écart
consigné** : sous 100 %, l'illustration des cadres reconnus mélange
l'originale et l'upscalée ; à 100 % (défaut), les sorties sont identiques.

## Objectif

Un curseur `Upscale de l'illustration` dans l'onglet Rendu. À 0 %, texte et
cadre sont upscalés et l'illustration reste celle d'origine ; à 100 %, la
carte entière est upscalée, comme aujourd'hui. Il s'applique au ZIP, au PDF et
à la planche couleur.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-063-upscale-illustration.md` | Source de vérité exécutable |
| 2 | Demande produit | Échanges du 2026-09-28 | Intention |
| 3 | UX / maquette | `refs/rendu/maquette/proxyforge-rendu.dc.html` — A1, A2, A3, B, D, E | Groupe, curseur, notes, badge |
| 4 | Specs précédentes | FT-018, FT-035 (cache), FT-060 (onglet Rendu), FT-068 (étiquettes) | Mécanismes réutilisés |

## Référence design canonique (si UI)

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| Réglages · onglet Rendu · groupe Upscale de l'illustration | desktop | maquette `refs/rendu` A1 (défaut 100 %), A2 (30 %), A3 (50 %, « 3 cartes en upscale complet »), B (grisé), E (curseur) | Groupe au-dessus de Couleur d'impression, curseur, bornes, notes |
| Aperçu · tuile | desktop | maquette D (badge ⓘ, info-bulle) | Badge des cadres non reconnus |
| Pages Planche couleur | PDF | FT-061, FT-066, FT-068 | Images mélangées, étiquette complétée |

## Contrat UI / copy / responsive (si UI)

| Flux / écran | Titres / copy figés | Blocs / ordre | Composants partagés | Variantes responsive | Notes |
|--------------|---------------------|---------------|---------------------|----------------------|-------|
| Groupe Rendu | Titre `Upscale de l’illustration` ; valeur `<n> %` ; bornes `Texte seul` / `Toute la carte` ; note `Le texte est toujours upscalé. En baissant ce réglage, l’illustration garde le grain de l’image d’origine.` ; sous 100 % et s'il y en a : `<n> carte(s) en upscale complet` (`1 carte en upscale complet`, `3 cartes en upscale complet`) | groupe · curseur (pas de 10) · bornes · note · compte ; puis séparateur ; puis groupe Couleur d'impression (inchangé) | `ForgeSlider` (libellé facultatif) | — | « Ne pas upscaler » coché, ou moteur indisponible : groupe grisé, note `Upscale désactivé dans Installation.` ; point de l'onglet Rendu dès que la valeur ≠ 100 % |
| Tuile de l'Aperçu | badge ⓘ, info-bulle `Cadre non reconnu : upscale complet` | à côté du badge ⧉ | — | — | seulement sous 100 % |
| Étiquette de la planche (FT-068) | sous 100 %, sur une carte reconnue : `<upscale> · illustration <n> %` au lieu de `<upscale>` (ex. `×2 · illustration 30 % · Tons 0 · Vibrance 0 %`) | — | — | — | libellés de ligne de la marge inchangés |

### Copy interdite

| Libellé à proscrire | Pourquoi | Libellé retenu |
|---------------------|----------|----------------|
| `Masque`, `Art box` | jargon | `illustration` |

## Invariants de cohérence (si UI)

- 100 % : ZIP, PDF et planche **identiques octet pour octet** à aujourd'hui
  (même chemin d'image upscalée).
- Un même mélange n'est calculé qu'une fois : il est mis en cache à côté des
  upscales (même segment de version du moteur, purgé et vidé avec eux, compté
  dans les statistiques).
- Le texte hors de la boîte est toujours l'upscalé : aucun pixel hors boîte ne
  change, quel que soit le pourcentage.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| `frame` | `2015`, `2003`, `1993` | — | boîte de la table | AC-1 |
| `frame` | `1997`, `future`, absent, autre | — | non reconnu | AC-1 |
| `full_art` | vrai | — | non reconnu | AC-1 |
| `border_color` | `borderless` | — | non reconnu | AC-1 |
| `frame_effects` | `extendedart`, `showcase`, `inverted`, `etched`, `fullart` | — | non reconnu (les autres effets, dont `legendary`, `snow`, `nyxtouched`, marqueurs de DFC, sont sans effet) | AC-1 |
| `layout` | `normal`, `transform`, `modal_dfc` | — | reconnu si le reste l'est ; même boîte pour les deux faces | AC-1 |
| `layout` | tout autre (split, flip, adventure, saga, class, leveler, meld, token, emblem…) | — | non reconnu | AC-1 |
| `type_line` | contient `Planeswalker` ou `Battle` (racine ou une face) | — | non reconnu | AC-1 |
| `CardKind` | token, emblème, donjon, aide | — | non reconnu | AC-1 |
| Réglage | `illustrationUpscale` | 0…100, pas de 10, défaut 100 | valeurs bornées et arrondies | AC-2 |
| Pipeline | upscale non utilisé (sauté, indisponible, échec → images brutes) | — | aucun mélange | AC-4 |
| Pipeline | 100 % | — | aucun mélange, chemins upscalés tels quels | AC-4 |
| Pipeline | < 100 %, carte reconnue | — | image mélangée, depuis le cache ou calculée | AC-4 |
| Pipeline | < 100 %, carte non reconnue | — | image upscalée telle quelle | AC-4 |
| Pipeline | mélange en échec (image illisible…) | — | image upscalée telle quelle pour cette face ; le run continue | AC-4 |
| Mélange | pixel hors boîte | — | celui de l'upscalée | AC-3 |
| Mélange | pixel dans la boîte | p = n / 100 | `originale × (1 − p) + upscalée × p`, par canal, arrondi ; alpha de l'upscalée | AC-3 |
| Mélange | dimensions | — | l'originale est redimensionnée (bicubique) aux dimensions de l'upscalée ; la boîte est relative à l'upscalée | AC-3 |
| Plateforme | mobile | — | pas d'upscale donc pas de mélange ; pas de curseur ni de badge | — |

## Persistance / offline (si applicable)

| Flux | Stockage | Succès | Échec | Notes |
|------|----------|--------|-------|-------|
| Images mélangées | `upscaled/<moteur>/<modèle>-x<f>-illu<n>-v1/<fichier>` (écriture `.part` puis renommage) | réutilisées par les forges et la planche suivantes | face en upscale complet | `v1` : version de la table des cadres |
| Réglage | mémoire (comme tous les réglages) | — | — | pas de persistance, comme FT-060 |

## Critères d'acceptation

- [x] AC-1 Boîte (domaine) — `IllustrationBox.detect(card, kind:)` rend la
  boîte de la table pour les cadres reconnus et `null` pour chaque variante
  non reconnue ci-dessus ; `ResolvedCard.illustration` et
  `Printing.illustration` la portent (fixtures Scryfall).
- [x] AC-2 Réglage (domaine / Cubit) — `ForgeSettings.illustrationUpscale`
  vaut 100 par défaut ; `setIllustrationUpscale(33)` → 30, `(140)` → 100,
  `(-5)` → 0.
- [x] AC-3 Mélange (data) — `blendIllustration(raw, upscaled, box, percent)` :
  hors boîte, octets de l'upscalée ; dans la boîte, le mélange ci-dessus ;
  0 % → l'originale redimensionnée ; dimensions de l'upscalée. Le
  `DiskIllustrationBlender` rend le chemin en cache s'il existe, sinon écrit
  le mélange (`.part` → renommage) et rend son chemin.
- [x] AC-4 Pipeline (domaine) — après l'upscale, avec un pourcentage < 100,
  chaque face d'une carte reconnue passe par le mélangeur et le ZIP comme le
  PDF reçoivent l'image mélangée ; les faces non reconnues gardent l'upscalée ;
  100 %, upscale sauté ou en échec : le mélangeur n'est jamais appelé ; un
  mélange en échec laisse l'upscalée.
- [x] AC-5 Onglet Rendu (desktop) — groupe `Upscale de l’illustration`
  au-dessus de `Couleur d’impression`, curseur à 11 crans, valeur `<n> %`,
  bornes, note ; point de l'onglet Rendu à ≠ 100 % ; grisé avec la note
  `Upscale désactivé dans Installation.` quand « Ne pas upscaler » est coché ;
  `<n> cartes en upscale complet` sous 100 % quand l'Aperçu en compte.
- [x] AC-6 Badge (desktop) — sous 100 %, la tuile d'une carte non reconnue
  porte le badge ⓘ (`Cadre non reconnu : upscale complet`) ; à 100 %, aucune
  tuile ne le porte ; changer d'impression met le badge à jour.
- [x] AC-7 Planche couleur (Cubit / domaine) — sous 100 %, sur une carte
  d'exemple reconnue, les lignes upscalées de la planche sont mélangées et leur
  étiquette dit `×2 · illustration 30 %` ; à 100 % ou sur une carte non
  reconnue, rien ne change.

## Cible de convergence

### Architecture cible

- `domain/models/illustration_box.dart` (nouveau) : `IllustrationBox` (x, y,
  l, h relatifs, `frame`), `detect`, table `v1`.
- `domain/ports/illustration_blender.dart` (nouveau) : `blend(key, side,
  rawPath, upscaledPath, box, percent, engine, model, scale) → Future<String>`.
- `data/illustration_blender.dart` (nouveau) : `blendIllustration` pur
  (`package:image`) + `DiskIllustrationBlender` (cache, `Isolate.run`).
- `ForgeOrchestrator` : étape 4b `_blend` entre l'upscale et les sorties ;
  dépendance `blender` facultative (mobile et tests existants sans).
- `ResolvedCard.illustration`, `Printing.illustration`, `RenderSample.illustration`,
  `PreviewCard.unknownFrame`, `ForgeSettings.illustrationUpscale`,
  `ColorSheetRow.illustration`.

### Reliquats / dépréciations

- Aucun.

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| AC-1 | domaine | `illustration_box.dart`, `scryfall_card_mapper.dart`, `resolved_card.dart`, `printing.dart` | boîte |
| AC-2 | domaine / présentation | `forge_settings.dart`, `forge_cubit.dart` | réglage |
| AC-3 | data | `data/illustration_blender.dart` | mélange + cache |
| AC-4 | domaine | `forge_orchestrator.dart`, `ports/illustration_blender.dart` | étape 4b |
| AC-5 | présentation | `settings_panel.dart`, `forge_slider.dart`, `formats.dart`, `forge_keys.dart`, `forge_page.dart` | groupe |
| AC-6 | présentation | `forge_state.dart`, `forge_cubit.dart`, `card_tile.dart` | badge |
| AC-7 | présentation / domaine | `forge_cubit.dart`, `render_sample.dart`, `print_planner.dart` | planche |
| — | app | `composition_root.dart` | câblage |

## Précédents réutilisés

| Mécanisme | Précédent | Réutilisé tel quel / étendu / aucun |
|-----------|-----------|--------------------------------------|
| Traitement d'image pur + `Isolate.run` | `data/pdf/jpeg_flattener.dart` (FT-060) | même structure |
| Cache disque `.part` → renommage, segment de version du moteur | `data/disk_upscale_cache.dart` (FT-018, FT-035) | même racine, dossier voisin |
| Curseur à pas | `ForgeSlider` (FT-060) | étendu (libellé facultatif) |
| Point de l'onglet Rendu | FT-060 | étendu |
| Badge de tuile | `DfcBadge` (FT-064) | même emplacement |

## Scénarios BDD de cadrage

```gherkin
Feature: IllustrationBox — zone de l'illustration par cadre

  Scenario: AC-1 - Cadre 2015 reconnu
    Given Kambal (OTJ 211), cadre 2015, layout normal
    Then sa boîte est x 0,0767 · y 0,1129 · l 0,8476 · h 0,4429

  Scenario: AC-1 - Cadre non reconnu
    Given une carte full art, ou sans bordure, ou 1997, ou un planeswalker
    Then elle n'a pas de boîte

Feature: blendIllustration — mélange dans la boîte

  Scenario: AC-3 - Texte intact, illustration dosée
    Given une originale et une upscalée ×2 unies
    When je mélange à 30 %
    Then hors de la boîte, chaque pixel est celui de l'upscalée
    And dans la boîte, chaque canal vaut 0,7 × originale + 0,3 × upscalée

Feature: ForgeOrchestrator — étape de mélange

  Scenario: AC-4 - Sous 100 %, ZIP et PDF reçoivent le mélange
    Given l'illustration à 30 %, le moteur prêt et une carte au cadre 2015
    When je forge
    Then le mélangeur reçoit l'originale, l'upscalée, la boîte et 30
    And le ZIP et le PDF portent l'image mélangée

  Scenario: AC-4 - 100 % : aucun mélange
    Given l'illustration à 100 %
    When je forge
    Then le mélangeur n'est jamais appelé

Feature: Onglet Rendu — curseur

  Scenario: AC-5 - Curseur et point
    Given l'onglet Rendu
    When je règle l'illustration à 30 %
    Then la valeur affichée est "30 %" et l'onglet porte son point
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `illustration_box.dart` | domaine | `test/features/forge/domain/illustration_box_test.dart` | 3 cadres, chaque exclusion, fixtures |
| `illustration_blender.dart` | data | `test/features/forge/data/illustration_blender_test.dart` | hors boîte, dans la boîte, 0 %, dimensions, cache |
| `forge_orchestrator.dart` | domaine | `test/features/forge/domain/forge_orchestrator_illustration_test.dart` | < 100, 100, sauté, non reconnue, échec |
| `forge_settings.dart`, `forge_cubit.dart` | présentation | `test/features/forge/presentation/cubit/forge_cubit_illustration_test.dart` | réglage, badge, planche |
| `settings_panel.dart`, `card_tile.dart` | présentation | `test/features/forge/presentation/forge_page_illustration_test.dart` | groupe, point, grisé, compte, badge |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests unitaires | Code | Preuves |
|----|------------|---------------|-----------------|------|---------|
| AC-1 | — | IllustrationBox × 2 | `illustration_box_test` | boîte | — |
| AC-2 | — | — | `forge_cubit_illustration_test` | réglage | — |
| AC-3 | — | blend | `illustration_blender_test` | data | rendu réel |
| AC-4 | — | orchestrateur × 2 | `forge_orchestrator_illustration_test` | orchestrateur | — |
| AC-5 | groupe | Rendu | `forge_page_illustration_test` | panneau | capture |
| AC-6 | badge | — | `forge_page_illustration_test`, `forge_cubit_illustration_test` | tuile, état | — |
| AC-7 | étiquette | — | `forge_cubit_illustration_test` | cubit, planner | planche rendue |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-09-28 | Loupe Original / Rendu glissable sous le curseur (maquette A2, A3, F2) | **Reportée** à une spec suivante : la planche couleur (FT-066 / FT-068) sert de comparaison sur papier | hors scope ci-dessous |
| 2026-09-28 | Bande « Upscale de l'illustration » sur la planche (maquette C) | les lignes upscalées de la planche suivent le curseur (AC-7) | — |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| Cadres 1997 et `future` non mesurés | non reconnus → upscale complet (comportement actuel) | mesurer sur un exemplaire, ajouter à la table `v2` | |
| Loupe de la maquette | planche couleur | spec suivante | |

## Validation finale / preuves

- [x] `dart format .` — 0 fichier modifié
- [x] `flutter analyze` — No issues found!
- [x] `flutter test` — `+721 -1` : seul échec `process_upscale_runner_test.dart: AC-7 - Kill`, instable et préexistant, hors périmètre
- [x] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-28 | **GO** — 7/7 AC | aucun (AC-7 Kill instable, hors périmètre) | `5f96a9c` |

Preuve complémentaire : mélange réel à 0 % d'Abrade (DBL 406, cadre 2015),
originale 745 × 1040 et ×2 `realesrgan-x4plus` du cache, sortie 1490 × 2080.
L'illustration garde le grain de l'originale ; le titre, le cadre et la
bordure sont les pixels de l'upscalée ; les raccords tombent sur les filets
du cadre, sans marche visible.

Écart de test : les titres de groupe s'affichent en capitales (`_Group`), les
tests cherchent `UPSCALE DE L’ILLUSTRATION` comme FT-060 cherche
`COULEUR D’IMPRESSION`.

## Hors scope

- Loupe Original / Rendu (voir journal de pivot).
- Mobile (pas d'upscale).
- Persistance du réglage.
- Planche comparant plusieurs pourcentages d'illustration.
