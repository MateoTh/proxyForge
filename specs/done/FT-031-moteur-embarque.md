---
id: FT-031
title: "Moteur d'upscale embarqué — realesrgan-ncnn-vulkan (MIT) et modèles Real-ESRGAN (BSD) livrés avec l'application, Upscayl en option"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-005, FT-007, FT-014]
evolves: "FT-005 (détection : le moteur embarqué passe devant), FT-014 (progression : comptage des images sans ligne de succès), FT-002 (copy de l'indicateur)"
created: 2026-09-09
updated: 2026-09-09
started: 2026-09-09
completed: 2026-09-09
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-031 : Moteur d'upscale embarqué

## Contexte

Décision utilisateur du 2026-09-09 (mise en production) : l'utilisateur final
ne doit plus avoir à installer Upscayl. Fait établi : le moteur d'Upscayl
(`upscayl-bin`, AGPL) est un fork de **`realesrgan-ncnn-vulkan`** (xinntao,
**MIT**) ; les modèles Real-ESRGAN sont **BSD-3**. La décision d'origine du
brief (« Upscayl détecté, jamais embarqué ») reposait sur la licence de
l'application Upscayl, pas sur celle du moteur : elle est **révisée** — on
embarque le moteur MIT, Upscayl installé reste utilisable en option (ses
modèles maison sont AGPL, on ne les embarque pas).

Mesures du 2026-09-09 sur Apple M3 Pro, carte 745 × 1040 → ×2 :

| Binaire | Modèle | Temps |
|---------|--------|-------|
| realesrgan-ncnn-vulkan 20220424 (universel x86_64 + arm64, 26,8 Mo) | realesrgan-x4plus (33 Mo) | 13,3 s |
| idem | realesrgan-x4plus-anime (8,9 Mo) | 4,3 s |
| idem | upscayl-standard-4x (modèles d'Upscayl installé) | 12,4 s |
| upscayl-bin 20251207 | upscayl-standard-4x | 13,2 s |

Même interface en ligne de commande (`-i -o -s -n -m -f png`) ; la
progression sur stderr est la même (`NN.NN%` par image) **sans** la ligne
`Upscayled Successfully!` : le pourcentage repart à `0.00%` à chaque image.

Source : build officiel `realesrgan-ncnn-vulkan-20220424-{macos,windows}.zip`
(Real-ESRGAN v0.2.5.0), empreintes SHA-256 figées dans
`tool/fetch_engine.sh`, déposé sous `third_party/engine/` (gitignored :
76 Mo). Le Windows exige `vcomp140.dll` à côté de l'exécutable.

## Objectif

1. **Emplacement embarqué** (pur) : `bundledEngine(os, executablePath)` →
   `EngineLocation(binaryPath, modelsDir)` : macOS
   `<App>.app/Contents/Helpers/realesrgan-ncnn-vulkan` +
   `<App>.app/Contents/Resources/engine/models` ; Windows `<dossier de
   l'exe>\engine\realesrgan-ncnn-vulkan.exe` + `…\engine\models` ; Linux
   `null` (hors périmètre).
2. **Détection** : ordre `override` > **embarqué** > Upscayl installé >
   `PATH`. `UpscaylDetected.bundled` (booléen) pour la copy.
3. **Modèle par défaut** : `realesrgan-x4plus` s'il est proposé, sinon
   `upscayl-standard-4x`, sinon le premier.
4. **Progression** : une image est comptée quand le pourcentage **redescend**
   (nouvelle image) ou sur la ligne de succès, sans double compte.
5. **Copy** : indicateur « Moteur d'upscale intégré » (sans chemin) ; section
   Réglages › Upscayl : chemin remplacé par « Intégré à l'application ».
6. **Packaging** : phase de build Xcode (script, tolérante si
   `third_party/engine` est absent) copiant le binaire dans
   `Contents/Helpers/` (signé avec l'app) et modèles + licences dans
   `Contents/Resources/engine/` ; CMake Windows `install(...)` équivalent
   sous `engine/`. `flutter build macos` produit une app qui contient le
   moteur et l'exécute.

## Variantes de domaine

| Entité | Cas | Comportement | Preuve |
|--------|-----|--------------|--------|
| `bundledEngine` | macOS, exe `/A/proxyforge.app/Contents/MacOS/proxyforge` | `Helpers/realesrgan-ncnn-vulkan`, `Resources/engine/models` | AC-1 |
| `bundledEngine` | Windows, exe `C:\P\proxyforge.exe` | `C:\P\engine\realesrgan-ncnn-vulkan.exe`, `C:\P\engine\models` | AC-1 |
| `bundledEngine` | Linux, ou chemin macOS hors `.app` (`flutter run` depuis un dossier inattendu) | `null` ; la détection continue comme avant | AC-1 |
| Détection | embarqué présent (binaire **et** modèles) | `UpscaylDetected(bundled: true, path: binaire, models: [.param triés])` | AC-2 |
| Détection | embarqué : binaire présent, modèles absents | ignoré, on passe à Upscayl installé | AC-2 |
| Détection | override donné | l'override l'emporte sur l'embarqué (choix explicite) | AC-2 |
| Détection | rien | `UpscaylMissing` inchangé | AC-2 |
| Modèle par défaut | `[realesr-animevideov3-x2, realesrgan-x4plus, realesrgan-x4plus-anime]` | `realesrgan-x4plus` | AC-3 |
| Modèle par défaut | modèles Upscayl seuls | `upscayl-standard-4x` (inchangé) | AC-3 |
| Progression | `0% … 95.83%, 0% … 95.83%` (fin) | ticks `done` 0 puis 1 ; fin de processus = tout fait | AC-4 |
| Progression | `… 95.83%, Upscayled Successfully!, 0.00% …` | une seule incrémentation | AC-4 |
| Indicateur | `bundled: true` | « Moteur d'upscale intégré », icône ok, sans chemin | AC-5 |
| Réglages | `bundled: true` | chemin « Intégré à l'application », puce « Détecté automatiquement » | AC-5 |
| Build macOS | `third_party/engine` présent | `Contents/Helpers/realesrgan-ncnn-vulkan` exécutable signé, `Contents/Resources/engine/models/*.param|bin`, `…/licenses/` | AC-6 |
| Build macOS | `third_party/engine` absent | avertissement, app sans moteur (détection Upscayl comme avant) | AC-6 |

## Critères d'acceptation

- [x] AC-1 `bundledEngine` : cas du tableau.
- [x] AC-2 `UpscaylResolver` avec `bundled:` : embarqué détecté d'abord (`bundled == true`, modèles listés) ; modèles absents → Upscayl installé (`bundled == false`) ; override → override ; rien → `UpscaylMissing`.
- [x] AC-3 `ForgeCubit.start` : modèle par défaut `realesrgan-x4plus` quand présent, `upscayl-standard-4x` sinon.
- [x] AC-4 `ProcessUpscaleRunner` : stderr sans ligne de succès → `done` passe à 1 quand le pourcentage redescend ; avec ligne de succès → pas de double compte.
- [x] AC-5 `UpscaylIndicator` et Réglages : copy du tableau.
- [x] AC-6 `flutter build macos --debug` : le moteur est dans le `.app` aux emplacements du tableau, `codesign -v` passe, et le binaire embarqué upscale une image de test lancé depuis le bundle.

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts |
|------|---------------------|-------------------|---------|
| 2026-09-09 | brief : « Upscayl détecté, jamais embarqué » (AGPL) | moteur MIT + modèles BSD embarqués ; Upscayl en option | `PORTAGE.md` § décisions (note), README, AGENTS |

## Registre des dettes

| Dette | Substitution | Retour |
|-------|--------------|--------|
| Signature Developer ID + notarisation, installeur Windows | build debug signé ad hoc | FT-032 packaging |
| Attribution des licences dans l'UI (« À propos ») | fichiers `licenses/` dans le bundle + README | FT-032 |
| Repli CPU très lent sans GPU Vulkan (Windows sans pilote) | message d'échec existant | à voir |

## Validation finale / preuves

- [x] `dart format .` / `flutter analyze` / `flutter test` (codes de sortie vérifiés)
- [x] `flutter build macos --debug` + inspection du bundle + exécution du moteur embarqué
- [x] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-09 | GO | aucun — 6/6 ACs, 364 tests verts (+11), analyze clean, build macOS vert, moteur présent et signé dans le bundle, exécuté depuis le bundle (codes de sortie 0/0/0) ; **reste à vérifier par l'utilisateur** : le run depuis l'app sandboxée | `5c485d2` |

### Preuves collées

```
$ flutter analyze ; echo $?
No issues found! (ran in 3.3s)
0
$ flutter test --timeout 30s ; echo $?
00:07 +364: All tests passed!
0
$ flutter build macos --debug ; echo $?
✓ Built build/macos/Build/Products/Debug/proxyforge.app
0
$ ls -la proxyforge.app/Contents/Helpers/
-rwxr-xr-x  26863040  realesrgan-ncnn-vulkan
$ ls proxyforge.app/Contents/Resources/engine/ …/models
VERSION licenses models
realesr-animevideov3-x2/x3/x4.{bin,param} realesrgan-x4plus-anime.{bin,param} realesrgan-x4plus.{bin,param}
$ codesign -v --deep --strict proxyforge.app
codesign OK
$ codesign -dv proxyforge.app/Contents/Helpers/realesrgan-ncnn-vulkan
CodeDirectory v=20500 … flags=0x10002(adhoc,runtime)
$ time proxyforge.app/Contents/Helpers/realesrgan-ncnn-vulkan -i in -o out -n realesrgan-x4plus-anime -s 2 -m …/engine/models -f png
helper exit=0 ; real 5.93 ; bolt.png 1490 × 2080
```

Non couvert ici : le lancement du moteur **depuis l'application sandboxée**
(à faire par l'utilisateur : l'indicateur doit afficher « Moteur d’upscale
intégré » et Forger doit upscaler) ; Windows non construit sur cette machine.

## Hors scope

Notarisation, installeurs, mise à jour automatique (FT-032) ; téléchargement
du moteur à la demande ; Linux.
