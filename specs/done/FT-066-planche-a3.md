---
id: FT-066
title: "Planche couleur A3 : tons moyens × vibrance en 4 × 4, bande de contrôle"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-060, FT-061, FT-062]
evolves: "FT-061 (Planche couleur : mise en page sur A3 / Tabloid)"
created: 2026-09-27
updated: 2026-09-28
started: 2026-09-27
completed: 2026-09-28
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-066 : Planche couleur A3

## Contexte

Demande utilisateur du 2026-09-27. Il veut imprimer chez son imprimeur
une feuille **A3** qui montre le plus de combinaisons de couleur possible,
pour choisir le meilleur rendu (papier, machine). Aujourd'hui, la planche
3 × 3 (FT-061) est centrée sur l'A3 et laisse les deux tiers de la feuille
vides.

Arbitrages du même jour, sur les options proposées :

| Question | Décision |
|----------|----------|
| Que compare l'A3 ? | **tons moyens × vibrance** : lignes `0 · 10 · 20 · 30`, colonnes `0 · 20 · 40 · 60 %` (16 cartes, 4 × 4, portrait) ; chaque case porte ses valeurs, à reporter telles quelles dans `Personnalisé` |
| Upscale sur l'A3 ? | **fixé** : le meilleur disponible parmi les lignes calculées (`×4`, sinon `×2`, sinon `Sans`) |
| Bande de contrôle ? | **oui** : sous la grille, gris de 0 à 100 % d'encre par pas de 10 (DeviceGray), puis C · M · J · N purs (DeviceCMYK) et R · V · B (DeviceRGB) |
| Déclencheur | le **papier du deck** : A3 et Tabloid (papiers qui ont une moitié, `PaperSize.half`) → 4 × 4 ; A4 et Letter → 3 × 3 FT-061 inchangée. Aucun nouveau contrôle : la comparaison upscale reste possible en passant le papier en A4 |

Géométrie : 4 × 63 + 3 × 3 = 261 mm de large (A3 297 : 18 mm de marge ;
Tabloid 279,4 : 9,2 mm), 4 × 88 + 3 × 3,5 = 362,5 mm de haut. Avec l'en-tête,
les libellés, la bande et le pied, le tout fait environ 404 mm : il tient sur
A3 (420 mm) avec au moins 7 mm de marge.

Fidélité à `proxyforge.py` : le script ne produit pas de planche ; aucun écart.

## Objectif

Papier A3 ou Tabloid : le bouton `Planche couleur` écrit une page portrait
avec la carte d'exemple 16 fois, en taille réelle et à l'upscale le plus fort
disponible. Chaque case croise des tons moyens (ligne) et une vibrance
(colonne). Une bande de gris et de couleurs pures est placée sous la grille.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-066-planche-a3.md` | Source de vérité exécutable |
| 2 | Demande produit | Échange du 2026-09-27 (arbitrages ci-dessus) | Intention |
| 3 | UX / maquette | `refs/rendu/maquette/proxyforge-rendu.dc.html` — bouton `Planche couleur` et légende (inchangés) | La page imprimée n'est pas un écran : sa mise en page est fixée ici (précédent FT-057, FT-061) |
| 4 | Spec précédente | `specs/done/FT-061-planche-3x3.md` | Planche 3 × 3, upscales, légende |

## Référence design canonique (si UI)

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| Réglages · onglet Rendu · bouton Planche couleur | desktop | `refs/rendu/maquette/proxyforge-rendu.dc.html` | Inchangé |
| Page Planche couleur A3 / Tabloid | PDF | cette spec § Contrat UI | Nouvelle page |

## Contrat UI / copy / responsive (si UI)

| Flux / écran | Titres / copy figés | Blocs / ordre | Composants partagés | Variantes responsive | Notes |
|--------------|---------------------|---------------|---------------------|----------------------|-------|
| Page A3 | En-tête : `proxyforge — Planche couleur · <Nom> · <SET> <numéro> · lignes : tons moyens · colonnes : vibrance` ; colonnes : `Vibrance 0 %`, `Vibrance +20 %`, `Vibrance +40 %`, `Vibrance +60 %` ; lignes (marge gauche) : `0`, `+10`, `+20`, `+30` ; sous chaque case : `<t> · <v> %` (`ColorCorrection.summary`) ; titre de bande : `Gris (% d’encre) · CMJN purs · RVB` ; pastilles : `0` … `100`, `C`, `M`, `J`, `N`, `R`, `V`, `B` ; pied : `<Papier> · imprimer à 100 %, sans mise à l’échelle · upscale <×4> <modèle> · plastifiez avant de comparer : la plastification assombrit les tons moyens.` (`sans upscale` à la place de `upscale <×n> <modèle>` si seule l'image brute existe) | en-tête · en-têtes de colonnes · grille 4 × 4 (libellés de ligne à gauche, libellé sous chaque case) · titre de bande · bande de 18 pastilles · pied | — | papier du deck, **portrait** | Légende du bouton : phrases FT-061 inchangées |

## Invariants de cohérence (si UI)

- Même `ColorCorrection` que le PDF du tirage : la case `+t · +v %` imprime
  exactement ce que donnera `Personnalisé` à `t` / `v`.
- Les pastilles de la bande ne reçoivent **aucune** correction.
- Upscales : même cache et même séquence que FT-061 (Cubit inchangé).

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| `PaperSize` | a3, tabloid (`half != null`) | — | grille 4 × 4 tons × vibrance + bande | AC-1, AC-2 |
| `PaperSize` | a4, letter | — | grille 3 × 3 FT-061, inchangée, sans bande | AC-4 |
| Image | lignes `rows` | dernière ligne avec image | imprimée dans les 16 cases ; son libellé va au pied | AC-3 |
| Image | seule `Sans` | — | pied `sans upscale` | AC-3 |
| Image | aucune | — | 16 cases vides ; la bande est quand même imprimée | AC-3 |
| `ColorPreset` | tous, dont custom | — | sans effet sur l'A3 : la grille couvre les valeurs des curseurs au pas de 10 / 20 | AC-1 |
| Pastille | gris | encre 0…100 % | `DeviceGray` 1 − encre | AC-5 |
| Pastille | C, M, J, N | — | `DeviceCMYK` pur (un seul canal à 1) | AC-5 |
| Pastille | R, V, B | — | `DeviceRGB` pur | AC-5 |

## Critères d'acceptation

- [x] AC-1 Grille (domaine) — `colorSheetPlan` sur A3 : une page portrait
  297 × 420, 16 cases 63 × 88 en 4 × 4, bloc centré en largeur, 3 mm entre
  colonnes et 3,5 mm entre lignes ; case (colonne *c*, ligne *r*) =
  `ColorCorrection(midtones: 10 r, vibrance: 20 c)`, quel que soit le
  préréglage ; ni fond perdu, ni trait, ni `Verso` ; textes du contrat UI.
- [x] AC-2 Marges (domaine) — A3 et Tabloid : tous les textes, cases et
  pastilles restent à ≥ 7 mm des bords haut et bas et dans la page ; les
  cases sont à ≥ 7 mm des bords latéraux.
- [x] AC-3 Image (domaine) — la dernière ligne qui a une image est imprimée
  dans les 16 cases, et son libellé figure au pied (`upscale ×4
  realesrgan-x4plus`) ; `Sans` seule → `sans upscale` ; aucune image →
  16 cases vides.
- [x] AC-4 A4 / Letter (domaine) — la planche 3 × 3 FT-061 ne change pas :
  9 cases, aucune pastille.
- [x] AC-5 Bande (domaine + PDF) — 18 pastilles de même taille alignées sous
  la grille, dans l'ordre gris 0 → 100, C, M, J, N, R, V, B, chacune avec son
  libellé ; le PDF écrit `g`, `k` ou `rg` puis `re f` pour chacune.

## Cible de convergence

### Architecture cible

- `PageSwatch` (nouveau, `print_plan.dart`) : rectangle plein dans un espace
  de couleur (`SwatchSpace.gray` / `cmyk` / `rgb`, composantes 0–1) ;
  `PrintPage.swatches`.
- `PrintPlanner.colorSheetPlan` : aiguille vers `_largeColorSheet` si
  `paper.half != null`.
- `NativePdfWriter._content` : pastilles peintes après les images, avant les
  textes.

### Reliquats / dépréciations

- Test FT-061 « Block centred … » sur **tous** les papiers : restreint à A4 et
  Letter (journal de pivot).

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| AC-1…AC-5 | domaine | `lib/features/forge/domain/print_planner.dart` | `_largeColorSheet` |
| AC-5 | domaine | `lib/features/forge/domain/models/print_plan.dart` | `PageSwatch`, `SwatchSpace`, `PrintPage.swatches` |
| AC-5 | data | `lib/features/forge/data/pdf/native_pdf_writer.dart` | peinture des pastilles |

## Précédents réutilisés

| Mécanisme | Précédent (fichier:lignes) | Réutilisé tel quel / étendu / aucun |
|-----------|----------------------------|--------------------------------------|
| Planche couleur, lignes d'upscale | FT-061 `colorSheetPlan`, `ColorSheetRow` | étendu |
| Textes positionnés WinAnsi | FT-060 `PrintPage.texts` | tel quel |
| Rectangle plein | `native_pdf_writer.dart` fond perdu (`rg` · `re` · `f`) | étendu (gris, CMJN) |

## Scénarios BDD de cadrage

```gherkin
Feature: PrintPlanner — planche couleur A3

  Scenario: AC-1 - Seize cartes, tons en lignes, vibrance en colonnes
    Given le papier A3, le préréglage Vif et les images Sans, ×2 et ×4
    When je demande la planche couleur
    Then la page est en portrait, 297 × 420 mm
    And elle porte 16 cases 63 × 88 en 4 × 4
    And la case colonne 2, ligne 3 porte la correction +30 · +40 %
    And la case colonne 0, ligne 0 est Neutre

  Scenario: AC-3 - Upscale le plus fort disponible
    Given les lignes Sans, ×2 et "×4 : upscale impossible"
    When je demande la planche couleur A3
    Then les 16 cases portent l'image ×2
    And le pied dit "upscale ×2 realesrgan-x4plus"

  Scenario: AC-4 - A4 inchangé
    Given le papier A4
    When je demande la planche couleur
    Then elle porte 9 cases et aucune pastille

  Scenario: AC-5 - Bande de contrôle
    Given le papier Tabloid
    When je demande la planche couleur
    Then 18 pastilles suivent la grille : 11 gris, C, M, J, N, R, V, B
    And le PDF peint "0.500 g" pour la pastille 50 et "0 0 0 1 k" pour N
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `print_planner.dart` | domaine | `test/features/forge/domain/color_sheet_a3_test.dart` | grille, marges A3 / Tabloid, image, A4, bande |
| `native_pdf_writer.dart` | data | `test/features/forge/data/pdf/color_pdf_test.dart` | opérateurs des pastilles |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests unitaires | Code | Preuves |
|----|------------|---------------|-----------------|------|---------|
| AC-1 | page | AC-1 | `color_sheet_a3_test` | planner | planche rendue |
| AC-2 | page | — | `color_sheet_a3_test` | planner | planche rendue |
| AC-3 | pied | AC-3 | `color_sheet_a3_test` | planner | — |
| AC-4 | — | AC-4 | `color_sheet_a3_test`, `color_sheet_plan_test` | planner | — |
| AC-5 | bande | AC-5 | `color_sheet_a3_test`, `color_pdf_test` | plan, writer | planche rendue |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-09-27 | Planche 3 × 3 sur tous les papiers (FT-061 AC-1) | 3 × 3 sur A4 / Letter ; 4 × 4 tons × vibrance + bande sur A3 / Tabloid | test FT-061 « Block centred » restreint à A4 / Letter |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| Test d'impression réel | planche A3 rendue en PNG | l'utilisateur imprime la planche chez son imprimeur le 2026-09-28 | |

## Validation finale / preuves

- [x] `dart format .` — 0 fichier modifié
- [x] `flutter analyze` — No issues found!
- [x] `flutter test` — `+685 -1` : seul échec `process_upscale_runner_test.dart: AC-7 - Kill`, instable et préexistant, hors périmètre
- [x] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-28 | **GO** — 5/5 AC | aucun (AC-7 Kill instable, hors périmètre) | `67a89c3` |

Preuve complémentaire : planche A3 réelle (Abrade · DBL 406, ×4
`realesrgan-x4plus` en cache), PDF de 41 Mo rendu en PNG. On y voit les
16 cartes en taille réelle, les libellés lisibles et la bande de
18 pastilles. Le premier rendu avait montré que les textes prenaient le bleu
de la dernière pastille : corrigé par `q … Q`, avec un test.

Écart découvert : trois tests Cubit FT-061 s'appuyaient sur le papier par
défaut (A3) pour la grille 3 × 3 ; ils règlent désormais l'A4.

## Hors scope

- Choisir le contenu de la planche (bouton, menu) : c'est le papier qui décide.
- Surligner la case la plus proche de `Personnalisé`.
- Plusieurs cartes du deck sur la planche.
- Mobile (pas d'onglet Rendu).
