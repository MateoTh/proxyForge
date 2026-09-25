---
id: FT-062
title: "Couleur d'impression v2 : courbe sur la luminosité, préréglages plus forts, vibrance jusqu'à +80 %"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-060, FT-061]
evolves: "FT-060 (ColorCorrection : calcul, préréglages, bornes)"
created: 2026-09-25
updated: 2026-09-25
started: 2026-09-25
completed: 2026-09-25
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-062 : Couleur d'impression v2

## Contexte

Retour utilisateur du 2026-09-25 après la planche couleur 3 × 3 (FT-061) :
« j'ai du mal à voir la différence ». Mesure sur l'illustration de deux
cartes réelles (moyennes de luminance L et de saturation S = (max − min) /
max, calcul FT-060) :

| Préréglage FT-060 | Kambal (OTJ 211, peu coloré) | Lightning Bolt (2ED 162, coloré) |
|-------------------|------------------------------|----------------------------------|
| Lumineux +15 · +10 % | L +8,5 %, **S −6,3 %** | L +13,3 %, **S −5,5 %** |
| Vif +15 · +25 % | L +8,5 %, S +3,5 % | L +13,3 %, S +0,5 % |
| Maximum +30 · +40 % | L +15,6 %, S +1,9 % | L +25,1 %, S −1,8 % |

**Cause** : la courbe des tons moyens est appliquée **canal par canal**. Les
valeurs basses remontent plus que les hautes, donc l'écart entre les canaux
se resserre : la couleur se délave. `Lumineux` est aujourd'hui **plus terne**
que `Neutre`, et la vibrance compense à peine.

**Correction** : appliquer la courbe à la **luminance** et multiplier les
trois canaux par le même facteur. La teinte et la saturation sont
conservées, et la vibrance agit enfin. Simulation sur les mêmes cartes :

| Réglage simulé (courbe sur la luminance) | Kambal | Bolt |
|------------------------------------------|--------|------|
| +15 · +25 % | S +16,5 % | S +9,7 % |
| +15 · +40 % | S +26,3 % | S +15,3 % |

Repère communautaire : +10 à +20 % de saturation pour compenser l'impression
et la plastification. D'où les nouveaux préréglages.

Fidélité à `proxyforge.py` : le script ne touche pas aux couleurs ; aucun
écart.

## Objectif

1. Courbe des tons moyens sur la luminance, sans délaver.
2. Préréglages : `Lumineux` = +15 · +15 %, `Vif` = +15 · +40 %.
3. Curseur `Vibrance` de 0 à +80 % (pas de 5).
4. `Neutre` reste l'identité : le PDF par défaut ne change pas d'un octet.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/done/FT-062-couleur-v2.md` | Source de vérité |
| 2 | Demande produit | Échange du 2026-09-25 (« du mal à voir la différence ») + mesures ci-dessus | Intention |
| 3 | UX / maquette | `refs/rendu/maquette/proxyforge-rendu.dc.html` | Inchangée : seules les valeurs affichées changent |
| 4 | Spec précédente | `specs/done/FT-060-couleur-impression.md` § Le calcul | Remplacé ici |

## Référence design canonique (si UI)

Aucun écran nouveau. Mêmes composants et même copy que FT-060 ; les valeurs
affichées suivent les nouveaux préréglages (`+15 · +15 %`, `+15 · +40 %`) et
la borne du curseur Vibrance (`+80 %`).

## Contrat UI / copy / responsive (si UI)

| Flux / écran | Titres / copy figés | Blocs / ordre | Composants partagés | Variantes responsive | Notes |
|--------------|---------------------|---------------|---------------------|----------------------|-------|
| Rendu · groupe Couleur | valeurs du titre : `+15 · +15 %` (Lumineux), `+15 · +40 %` (Vif) | inchangé | `ForgeSlider` (borne 80) | — | Aucune autre copy ne change |
| Planche couleur | en-têtes de colonnes : `Lumineux  +15 · +15 %`, `Vif  +15 · +40 %` | inchangé | — | — | — |

### Copy interdite

Inchangée (FT-060).

## Invariants de cohérence (si UI)

- Une seule définition du calcul (`ColorCorrection`) pour le PDF, le fond
  perdu, la planche et les vignettes.
- `Neutre` = identité exacte ; l'empreinte FT-060 AC-4 ne bouge pas.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| `ColorPreset` | `bright` | Lumineux | `(15, 15)` | AC-2 |
| `ColorPreset` | `vivid` | Vif | `(15, 40)` | AC-2 |
| `ColorPreset` | `neutral`, `custom` | — | inchangés | AC-2 |
| `ColorCorrection` | `vibrance` | 0 → **80**, pas 5 | `maxVibrance = 80` | AC-3 |
| `ColorCorrection` | `midtones` | 0 → 30, pas 5 | inchangé | — |
| Pixel | noir `L = 0` | — | inchangé | AC-1 |
| Pixel | gris `r = g = b` | — | reste gris ; la table des gris est celle de FT-060 (0, 77, 140, 199, 255 à +15) | AC-1 |
| Pixel | clair et saturé (un canal proche de 255) | — | facteur plafonné à `255 / max` : la teinte est conservée, l'éclaircissement est limité | AC-1 |
| Pixel | couleur pure (s = 1) | — | vibrance sans effet (inchangé) | AC-1 |
| Réglages en mémoire | Personnalisé avec vibrance ≤ 40 | — | valeurs gardées telles quelles (session seulement, FT-002) | — |

### Le calcul v2 (référence)

Pour un pixel `(r, g, b)` (0–255), t = tons moyens, v = vibrance / 100 :

1. **Courbe sur la luminance** : `L = 0,2126 r + 0,7152 g + 0,0722 b`. Si
   `L = 0`, inchangé. Sinon `L′ = 255 × (L / 255)^γ`, γ = 100 / (100 + t),
   facteur `f = min(L′ / L, 255 / max(r, g, b))`, et `cᵢ = c × f` (réels).
2. **Vibrance** sur `(c₁)` : `s = (max − min) / max`, `k = 1 + v × (1 − s)`,
   `L₁` = luminance de `(c₁)`, `c₂ = clamp(round(L₁ + (c₁ − L₁) × k), 0, 255)`.
   Sans vibrance : `c₂ = clamp(round(c₁), 0, 255)`.

Valeurs de contrôle (tests AC-1) :

| t · v | Entrée | Sortie |
|-------|--------|--------|
| 15 · 0 | gris 0, 64, 128, 192, 255 | 0, 77, 140, 199, 255 |
| 30 · 0 | gris 0, 64, 128, 192, 255 | 0, 88, 150, 205, 255 |
| 15 · 0 | (160, 100, 80) | (178, 111, 89) |
| 15 · 15 | (160, 100, 80) | (182, 110, 87) |
| 15 · 40 | (160, 100, 80) | (189, 109, 82) |
| 15 · 40 | (90, 140, 200) | (89, 154, 231) |
| 0 · 40 | (160, 100, 80) | (170, 98, 74) |
| 15 · 15 | (250, 220, 40) | (255, 225, 37) |
| 30 · 80 | (160, 100, 80) | (217, 116, 82) |
| 15 · 40 | (255, 0, 0) / (0, 0, 0) / (255, 255, 255) | inchangés |
| 0 · 0 | tout pixel | inchangé |
| 15 · 15 | `0xD4AF37` (fond perdu or) | `0xE0B835` |
| 15 · 40 | `0xA06450` | `0xBD6D52` |

## Persistance / offline (si applicable)

`N/A` (réglages en mémoire pour la session, comme FT-060).

## Critères d'acceptation

- [x] AC-1 Calcul (domaine) — `ColorCorrection.applyRgb` / `applyRgbInt`
  suivent § Le calcul v2 ; toutes les valeurs de contrôle sont exactes ;
  `neutral` reste l'identité. La saturation moyenne d'une illustration
  colorée **augmente** avec `Lumineux` (test : une image dégradée de
  couleurs ternes, S après > S avant).
- [x] AC-2 Préréglages (domaine) — `bright.fixed == (15, 15)`,
  `vivid.fixed == (15, 40)` ; résumés `+15 · +15 %` et `+15 · +40 %`.
- [x] AC-3 Bornes (domaine + desktop) — `maxVibrance == 80` ;
  `ColorCorrection.clamped(vibrance: 95)` rend 80 ; le curseur `Vibrance`
  de l'onglet Rendu va jusqu'à `+80 %`.
- [x] AC-4 Neutre (data) — l'empreinte FT-060 AC-4 (`color_pdf_test.dart`)
  passe **sans modification**.
- [x] AC-5 Répercussions — les tests FT-060 / FT-061 qui figent les anciennes
  valeurs (calcul, fond perdu or, pixels du PDF corrigé, en-têtes de la
  planche, vignettes corrigées) sont mis à jour vers les valeurs v2, et
  seulement ceux-là.

## Cible de convergence

### Architecture cible

- `ColorCorrection` : `lut` reste la courbe de la luminance (table
  0–255, utilisée pour `L′`) ; `_pixel` travaille en réels jusqu'à l'arrondi
  final.

### Reliquats / dépréciations

- Calcul canal par canal de FT-060 : supprimé (§ Le calcul de FT-060
  remplacé, journal de pivot).

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| AC-1, AC-3 | domaine | `lib/features/forge/domain/color_correction.dart` | calcul v2, `maxVibrance = 80` |
| AC-2 | domaine | `lib/features/forge/domain/color_correction.dart` | `ColorPreset.fixed` |
| AC-5 | tests | `test/features/forge/domain/color_correction_test.dart`, `test/features/forge/data/pdf/color_pdf_test.dart`, `test/features/forge/domain/color_sheet_plan_test.dart`, `test/features/forge/presentation/widgets/corrected_image_test.dart`, `test/features/forge/presentation/forge_page_render_test.dart` | valeurs v2 |

Aucun autre fichier de `lib/` : la courbe, les préréglages et la borne sont
lus partout via `ColorCorrection` / `ColorPreset`.

## Précédents réutilisés

| Mécanisme | Précédent (fichier:lignes) | Réutilisé tel quel / étendu / aucun |
|-----------|----------------------------|--------------------------------------|
| Correction pure partagée | `color_correction.dart` (FT-060) | étendu (calcul v2) |
| Empreinte du PDF Neutre | `color_pdf_test.dart` (FT-060 AC-4) | tel quel |

## Scénarios BDD de cadrage

```gherkin
Feature: ColorCorrection v2

  Scenario: AC-1 - Lumineux ne délave plus
    Given une illustration aux couleurs ternes
    When je lui applique Lumineux
    Then sa saturation moyenne augmente
    And sa luminance moyenne augmente

  Scenario: AC-1 - Les gris et le noir sont inchangés en teinte
    Given un gris moyen 128
    When je lui applique Vif
    Then il devient le gris 140

  Scenario: AC-1 - Un jaune clair garde sa teinte
    Given le pixel (250, 220, 40)
    When je lui applique Lumineux
    Then j'obtiens (255, 225, 37)

  Scenario: AC-2 - Préréglages plus forts
    Then Lumineux vaut +15 · +15 % et Vif +15 · +40 %

  Scenario: AC-4 - Neutre écrit toujours le même PDF
    Given le plan de référence de FT-060 en Neutre
    When j'écris le PDF
    Then son empreinte est inchangée
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `color_correction.dart` | domaine | `color_correction_test.dart` | table v2, saturation qui monte, plafond `255 / max`, bornes 80 |
| — | data | `color_pdf_test.dart` | empreinte Neutre inchangée ; pixels et fond perdu v2 |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests unitaires | Code | Preuves |
|----|------------|---------------|-----------------|------|---------|
| AC-1 | — | AC-1 × 3 | `color_correction_test` | `color_correction.dart` | planche réimprimée |
| AC-2 | valeurs | AC-2 | `color_correction_test`, `color_sheet_plan_test` | idem | — |
| AC-3 | curseur | — | `color_correction_test`, `forge_page_render_test` | idem | — |
| AC-4 | — | AC-4 | `color_pdf_test` | — | empreinte |
| AC-5 | — | — | tests listés | — | suite verte |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-09-25 | Courbe des tons moyens canal par canal (FT-060) | Courbe sur la luminance, facteur commun plafonné | FT-060 § Le calcul |
| 2026-09-25 | Lumineux (15, 10), Vif (15, 25), vibrance ≤ 40 | Lumineux (15, 15), Vif (15, 40), vibrance ≤ 80 | FT-060 § Variantes |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| Test d'impression réel (FT-060, FT-061) | mesures de saturation ci-dessus | réimprimer la planche 3 × 3 avec une carte très colorée en tête du deck | |

## Validation finale / preuves

- [x] `dart format .` — 0 fichier modifié
- [x] `flutter analyze` — No issues found!
- [x] `flutter test` — `+647 -1` : seul échec `process_upscale_runner_test.dart: AC-7 - Kill`, instable et préexistant, hors périmètre ; l'empreinte FT-060 AC-4 passe sans modification
- [x] Design canonique : inchangé (`refs/rendu`)
- [x] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-25 | **GO** — 5/5 AC | aucun (AC-7 Kill instable, hors périmètre) | `e29798d` |

Mesure après livraison (illustration, même méthode que § Contexte) : Kambal
Lumineux S +10,2 % (avant −6,3 %), Vif S +26,3 % (avant +3,5 %) ; Bolt
Lumineux S +5,9 % (avant −5,5 %), Vif S +15,3 % (avant +0,5 %). Planche
3 × 3 réelle sur Lightning Bolt (2ED 162) avec le moteur embarqué : colonnes
nettement distinctes, gris et texte inchangés en teinte.

## Hors scope

- Curseur « upscale de l'illustration », loupe, badge (devient **FT-063**).
- Réglage de saturation séparé de la vibrance.
- Choix de la carte d'exemple (aujourd'hui la première carte non extra du
  deck ; l'utilisateur met une carte colorée en tête pour tester).
- Mobile.

## Artefacts temporaires

- `refs/rendu/` : maquette canonique, reste (FT-063).
