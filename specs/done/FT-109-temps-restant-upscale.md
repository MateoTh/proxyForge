---
id: FT-109
title: "Temps restant pendant l'upscale (desktop)"
status: done
priority: medium
assigned_to: "Matéo"
assigned_agent: "Claude"
depends_on: [FT-107]
evolves: "FT-014, FT-069, FT-096"
created: 2026-12-10
updated: 2026-12-10
started: 2026-12-10
completed: 2026-12-10
sdd_pipeline: proxyforge-sdd
---

# FT-109 — Temps restant pendant l'upscale (desktop)

## Contexte

L'upscale sur desktop est long : plusieurs secondes par image, souvent
plusieurs dizaines de minutes pour un deck. Matéo trouve ça normal, mais
voudrait savoir combien de temps il reste.

Aujourd'hui, pendant l'étape 04, l'écran En cours affiche :
- le grand compteur « 30 / 102 images » et sa barre ;
- sur la ligne de l'étape 04, le détail
  « realesrgan-x4plus, ×3 · 17 / 98 » (la carte en cours, FT-014), ou
  « … · illustration 60 % · 33 / 75 » pendant le mélange de l'illustration
  (FT-069).

Le pipeline émet `UpscaleProgress(done, total, fraction)` : les images
terminées et la fraction de l'image en cours. Les images reprises du cache
d'upscale (`UpscaleStarted.reused`) ne passent pas par le moteur. Pendant
le mélange de l'illustration, il émet `BlendProgress(done, total, percent)`.

## Décisions de Matéo (2026-12-10)

1. Le temps restant s'affiche **sur la ligne Upscale** (étape 04), après le
   compteur : « realesrgan-x4plus, ×3 · 17 / 98 · environ 12 min ».
2. Il couvre **l'upscale seul** :
   - calculé sur les images réellement upscalées, sans celles du cache ;
   - affiché pendant toute l'étape 04, mélange de l'illustration compris.
3. Au début, la ligne dit « **Estimation…** » jusqu'à ce que l'estimation
   soit fiable. Ensuite elle donne une durée arrondie, puis « moins d'une
   minute » à la fin.

## Hiérarchie des sources

1. Les décisions ci-dessus.
2. Les comportements livrés (règle 2) :
   - la ligne de l'étape 04 (FT-014, FT-069) ;
   - le grand compteur (FT-096) ;
   - l'écran En cours desktop (FT-096, FT-107).

## Périmètre

- **Dedans** :
  - le cubit (`ForgeCubit`) calcule le temps restant à partir des
    événements d'upscale et d'une horloge injectable ;
  - `formats.dart` met la durée en mots ;
  - `RunningView` affiche le temps restant sur la ligne de l'étape 04.
- **Dehors** :
  - mobile et web, qui n'ont pas d'upscale ;
  - les autres étapes (téléchargement, PDF) ;
  - le grand compteur ;
  - le pipeline et le moteur, qui ne changent pas.

## Contrat

### Calcul

Pendant l'upscale, on note l'instant `t0` du premier `UpscaleProgress`
reçu. À chaque `UpscaleProgress` (`done`, `total`, `fraction`), au temps
`t` :

- travail fait : `w = done + fraction` (en images) ;
- vitesse moyenne : `v = w / (t − t0)` ;
- temps restant : `(total − w) / v`.

C'est une moyenne cumulée depuis le début de l'étape, donc stable.

L'estimation reste « Estimation… » tant que :
- moins de **2 images** sont terminées (`done < 2`),
- **et** il s'est écoulé moins de **20 s** depuis `t0`.

Au moins un événement doit être reçu (la vitesse doit être connue). Images
du cache : elles ne comptent ni dans `w` ni dans `total`, car
`UpscaleProgress` ne compte déjà que les images envoyées au moteur.

**Mélange de l'illustration** (`BlendProgress`) : on repart de zéro avec
le même calcul (`t0` au premier `BlendProgress`, `w = done`). On repasse
par « Estimation… » selon les mêmes seuils.

La valeur est recalculée à chaque événement : aucune minuterie, la ligne
bouge quand le moteur avance.

### Mise en mots (`remainingLabel(Duration)`)

| Reste | Texte |
|---|---|
| inconnu | `Estimation…` |
| < 60 s | `moins d'une minute` |
| < 60 min | `environ N min`, N arrondi à la minute la plus proche, au moins 1 |
| ≥ 60 min | `environ H h MM` (`environ 1 h 05`), arrondi à la minute |

### Affichage

- Ligne de l'étape 04, quand elle est **active**, sur desktop : le détail
  actuel, puis « · », puis le temps restant.
  - Exemple : « realesrgan-x4plus, ×3 · 17 / 98 · environ 12 min ».
  - Même style que le détail : mono `caption` `fg3`.
- Étape terminée, sautée, ou annulée : pas de temps restant (le détail
  actuel ne change pas).
- Si la place manque, le détail est coupé par « … » et le temps restant
  reste entier.

## Invariants

- Rien ne change sur le web ni sur le mobile, ni dans le grand compteur.
- Le texte du détail (FT-014, FT-069) est inchangé avant le « · ».
- Pas de minuterie ; l'horloge du cubit est injectable (`DateTime
  Function() now`, `DateTime.now` par défaut).

## Critères d'acceptation

- [x] AC-1 `remainingLabel` :
      - `null` → « Estimation… » ;
      - 0 s et 59 s → « moins d'une minute » ;
      - 60 s → « environ 1 min » ;
      - 12 min 29 s → « environ 12 min » ;
      - 12 min 31 s → « environ 13 min » ;
      - 59 min 40 s → « environ 1 h 00 » ;
      - 65 min → « environ 1 h 05 ».
- [x] AC-2 Cubit, horloge simulée :
      - premier `UpscaleProgress` → estimation inconnue ;
      - `done: 1` après 10 s → toujours inconnue ;
      - `done: 2, fraction: 0, total: 10` après 20 s → 80 s restantes ;
      - `done: 1` après 25 s, `total: 10` → 225 s restantes.
- [x] AC-3 Mélange de l'illustration : l'estimation repart de zéro au
      premier `BlendProgress`, puis suit `done / total`.
- [x] AC-4 `RunningView` (desktop) :
      - étape 04 active : détail + « · environ 12 min » ;
      - « Estimation… » au début ;
      - rien quand l'étape est terminée ou sautée ;
      - rien sur le web.
- [x] AC-5 960 × 680 : le temps restant reste entier, le détail est coupé
      par « … » si besoin ; aucun débordement.
- [x] AC-6 Non-régressions :
      - FT-014, FT-069, FT-096 ;
      - l'annulation ;
      - le grand compteur.
- [x] AC-7 Captures : En cours desktop pendant l'upscale, avec
      « Estimation… » puis « environ 12 min », en 1280 × 800 et 960 × 680,
      sombre et clair, dans `refs/maquette/qa/ft109/`.
- [x] AC-8 Qualité :
      - format ;
      - analyse au niveau de base sans nouvel avertissement ;
      - suite verte (hors « Kill ») ;
      - build macOS debug ;
      - un essai réel d'upscale dans l'app.

## Arbitrages de l'agent (validés par Matéo le 2026-12-10, « Oui, clôture »)

1. **Seuils de fiabilité** : 2 images terminées **ou** 20 s. La première
   image est souvent plus lente (le modèle se charge).
2. **Moyenne cumulée** depuis le début de l'étape, plutôt qu'une moyenne
   glissante : moins de sauts.
3. **Le temps restant passe avant le détail** quand la place manque : à
   960, le détail est déjà coupé (« 18 trouvées, 1 introuv… »).
4. **Le mélange de l'illustration a sa propre estimation**, parce qu'il va
   bien plus vite que l'upscale. Le temps restant ne s'additionne donc pas
   d'une phase à l'autre.

## Preuve du rouge (P3)

`test/features/forge/presentation/upscale_eta_test.dart` (12 tests).
`ForgeHarness.build` reçoit `now`. Le fichier ne compile pas avant le
code. Manquent :
- `StepEta` et `StepProgress.eta` ;
- `remainingLabel` et `estimatingLabel` ;
- `ForgeKeys.stepEta` ;
- le paramètre `now` de `ForgeCubit`.

Couverture :
- AC-1 : la mise en mots ;
- AC-2 : les seuils et le calcul (80 s, 225 s, cache exclu) ;
- AC-3 : le mélange de l'illustration ;
- AC-4 : l'affichage, desktop seul et étape active seule ;
- AC-5 : 960 × 680, le temps restant entier ;
- AC-6 : les autres étapes sans estimation.

## Journal de pivot

| Date | Écart | Raison |
|---|---|---|
| 2026-12-10 | Sur desktop, la ligne de l'étape 04 affiche l'échelle (« ×2 », ou « ×2 · illustration 60 % ») et non « modèle, ×3 · 17 / 98 ». Le temps restant suit donc l'échelle : « ×2 · environ 12 min ». Le détail du cubit (modèle, compteur) ne change pas. | Règle 2 : l'écran En cours desktop de FT-096 remplace le détail par `upscaleRunDetail` ; la spec citait le détail du cubit. |
| 2026-12-10 | Test FT-014 AC-3 resynchronisé : l'étape Upscale porte `eta: StepEta()` au premier `UpscaleProgress`. | `StepProgress` a un champ de plus. |

## Validation finale / preuves (QA, 2026-12-10)

- `upscale_eta_test.dart` : 12 tests verts (AC-1 à AC-6). Le test FT-014
  AC-3 est resynchronisé.
- Suite : 1751 tests verts, 1 échec, la dette connue « AC-7 - Kill ».
- Format sans changement. Analyse : 148, tous `deprecated_member_use` ; +1
  pour le nouveau test, +1 pour le banc, à cause de leur import
  `material.dart`.
- Build macOS debug : OK.
- Captures (`tool/qa/ft109_upscale_eta_captures_test.dart`) : 8 dans
  `refs/maquette/qa/ft109/`, en 1280 × 800 et 960 × 680, sombre et clair :
  - « ×3 · Estimation… » ;
  - « ×3 · environ 12 min ».

  Le temps restant est entier en 960.
- AC-8 : l'essai réel d'un upscale a été fait par Matéo, qui a validé la
  clôture le 2026-12-10.
