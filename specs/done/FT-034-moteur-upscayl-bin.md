---
id: FT-034
title: "Moteur d'upscale : embarquer upscayl-bin (AGPL, à jour) à la place du binaire Real-ESRGAN 2022 qui corrompt les images"
status: done
priority: critical
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-031, FT-033]
evolves: "FT-031 (moteur embarqué : binaire remplacé)"
created: 2026-09-09
updated: 2026-09-09
started: 2026-09-09
completed: 2026-09-09
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-034 : Embarquer upscayl-bin (moteur à jour)

## Contexte

Bug utilisateur du 2026-09-09 : sur macOS Apple Silicon (M3 Pro), le moteur
embarqué par FT-031 — le **binaire officiel Real-ESRGAN ncnn-vulkan 20220424
(MIT)** — produit des images **corrompues** : découpées en tuiles décalées et
dupliquées (titre, texte et illustration en patchwork). Reproduit et confirmé
au banc d'essai sur `Kambal (OTJ 211)`, modèle `realesrgan-x4plus`, `-s 2` :

| Binaire | Modèle | Résultat |
|---------|--------|----------|
| Real-ESRGAN 20220424 (MIT, embarqué FT-031) | realesrgan-x4plus | **corrompu** (tuiles décalées) |
| `upscayl-bin` 20251207 (AGPL, ncnn récent) | realesrgan-x4plus (mêmes modèles BSD) | **propre** |

Cause : la version de ncnn-vulkan du binaire de 2022 gère mal le découpage en
tuiles sur MoltenVK / Apple Silicon (indépendant de `-t`). Le fork Upscayl
utilise un ncnn récent qui corrige le défaut. FT-031 n'avait pas **regardé**
l'image produite (dette de vérification visuelle). FT-033 ayant retiré le
repli vers Upscayl, l'app n'a aujourd'hui que ce moteur cassé.

Décision utilisateur (2026-09-09) : **embarquer `upscayl-bin`**. C'est un
exécutable **AGPL-3.0**, distribué comme **helper séparé appelé en
sous-processus** (agrégation simple : n'impose pas l'AGPL à proxyforge) ; on
fournit sa **source** (URL + `tool/fetch_engine.sh`) et son **attribution**
(licence embarquée). Le brief écartait l'AGPL ; révision assumée. Les modèles
restent **Real-ESRGAN (BSD-3)**, qui fonctionnent avec `upscayl-bin`.

Faits : `upscayl-bin` macOS est **universel** (x86_64 + arm64) ; le
`upscayl-bin.exe` Windows est **autonome** (plus besoin de `vcomp140.dll`).
`upscayl-bin` émet `NN.NN%` **et** `Upscayled Successfully!` — le comptage
existant (FT-014 + FT-031) gère les deux sans double compte.

## Objectif

Remplacer le binaire embarqué par `upscayl-bin`, sans changer le reste de
l'architecture moteur (FT-031/FT-033) :

1. `tool/fetch_engine.sh` : télécharge `upscayl-bin` (macOS + Windows, AGPL,
   SHA-256 figées) et les modèles Real-ESRGAN (BSD) ; dépose licences AGPL +
   BSD et un `NOTICE` d'offre de source.
2. `bundledEngineName = 'upscayl-bin'` : le helper macOS devient
   `Contents/Helpers/upscayl-bin`, l'exe Windows `engine\upscayl-bin.exe`.
3. Phase Xcode « Embed upscale engine » et install CMake : copient
   `upscayl-bin` ; plus de `vcomp140.dll`.
4. Vérification visuelle : le binaire embarqué, lancé depuis le bundle,
   upscale `Kambal` **proprement** (contrôle par capture, cette fois **on
   regarde**).

## Variantes de domaine

| Entité | Cas | Comportement | Preuve |
|--------|-----|--------------|--------|
| `bundledEngine` | macOS | `Contents/Helpers/upscayl-bin` + `Contents/Resources/engine/models` | AC-1 |
| `bundledEngine` | Windows | `…\engine\upscayl-bin.exe` + `…\engine\models` | AC-1 |
| `bundledEngine` | Linux / hors bundle | `null` | AC-1 |
| Détection / défaut / comptage | inchangés (FT-031/FT-033) | `realesrgan-x4plus` par défaut, comptage `%` + succès | AC-2 |

## Critères d'acceptation

- [x] AC-1 `bundledEngine` : les chemins portent `upscayl-bin` (macOS Helpers, Windows engine) ; Linux/hors bundle → `null`.
- [x] AC-2 Suite verte : `EngineDetector`, cubit, orchestrateur (chemins de job `upscayl-bin`), page inchangés en comportement.
- [x] AC-3 Build + visuel : `flutter build macos` embarque `Contents/Helpers/upscayl-bin` (universel, signé) ; lancé depuis le bundle sur `Kambal`, la sortie est **visuellement correcte** (capture attestée dans la QA).
- [x] AC-4 Licences : `third_party/engine/licenses/` contient la licence AGPL d'`upscayl-bin`, la BSD des modèles, et un `NOTICE` d'offre de source ; README/AGENTS le mentionnent.

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts |
|------|---------------------|-------------------|---------|
| 2026-09-09 | FT-031 : binaire Real-ESRGAN MIT 20220424 embarqué | `upscayl-bin` AGPL embarqué (helper, agrégation) — le MIT 2022 corrompt les images | fetch_engine, bundled_engine, build scripts, README/AGENTS/PORTAGE |

## Registre des dettes

| Dette | Substitution | Retour |
|-------|--------------|--------|
| Vérification visuelle omise à FT-031 | AC-3 impose une capture attestée | — |
| Binaire MIT pur abandonné (AGPL helper) | agrégation + offre de source | recompiler un MIT à jour si l'AGPL pose problème à la vente |

## Validation finale / preuves

- [x] `dart format .` / `flutter analyze` / `flutter test` (codes de sortie vérifiés)
- [x] `flutter build macos --debug` + moteur embarqué exécuté **et image inspectée**
- [x] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-09 | GO | aucun — 4/4 ACs, 349 tests verts, analyze clean, build macOS vert, `upscayl-bin` universel signé dans le bundle, **image de Kambal inspectée depuis le bundle = correcte** (codes 0/0/0) | `4c5fa35` |

### Preuves collées

```
$ flutter analyze ; echo $?
No issues found!
0
$ flutter test --timeout 30s ; echo $?
00:06 +349: All tests passed!
0
$ flutter build macos --debug ; echo $?
✓ Built build/macos/Build/Products/Debug/proxyforge.app
0
$ file proxyforge.app/Contents/Helpers/upscayl-bin
Mach-O universal binary [x86_64] [arm64]
$ codesign -v --deep --strict proxyforge.app  → OK
$ ls proxyforge.app/Contents/Resources/engine/licenses
LICENSE-Real-ESRGAN-models-BSD-3.txt  LICENSE-upscayl-bin-AGPL-3.0.txt  NOTICE.txt
$ proxyforge.app/Contents/Helpers/upscayl-bin -i kambal.png -o out -n realesrgan-x4plus -s 2 -m .../engine/models -f png
🙌 Upscayled Successfully!   → 1488×2080, image visuellement CORRECTE (inspectée)
```

Comparaison au banc : même image, même modèle — binaire MIT 2022 = tuiles
décalées ; `upscayl-bin` = propre. La dette de vérification visuelle de FT-031
est levée : on a regardé l'image.

## Hors scope

Recompiler un binaire MIT à jour ; modèles maison d'Upscayl (AGPL) ;
notarisation.
