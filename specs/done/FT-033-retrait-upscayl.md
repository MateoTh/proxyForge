---
id: FT-033
title: "Retrait de la détection d'Upscayl — le moteur intégré est la seule source, couche « Upscayl » renommée « moteur »"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-031]
evolves: "FT-005 (détection Upscayl : supprimée), FT-031 (moteur embarqué : devient l'unique)"
created: 2026-09-09
updated: 2026-09-09
started: 2026-09-09
completed: 2026-09-09
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-033 : Retrait de la détection d'Upscayl

> Renuméroté FT-032 → FT-033 le 2026-09-09 : FT-032 pris par « Réglages v2 »
> (autre session, fusionné dans `main` en premier). Réconcilié par fusion.

## Contexte

Depuis FT-031, le moteur `realesrgan-ncnn-vulkan` est **embarqué** et sait
exécuter n'importe quel modèle. Détecter une installation d'Upscayl ne sert
donc plus : mesuré au banc d'essai, le binaire intégré charge les modèles d'un
Upscayl installé sans lui. Décision utilisateur du 2026-09-09 : **tout
retirer**. On supprime le balayage des chemins d'installation et du `PATH`,
l'override (« Choisir manuellement… »), et l'état distinct « Upscayl détecté /
introuvable ». La couche de détection, nommée « Upscayl », est renommée
**« moteur »** car elle ne décrit plus qu'un composant intégré.

Ce qui **ne bouge pas** : l'action d'upscaler (`Scale`, `UpscaleJob`,
`UpscaleRunner`, `ProcessUpscaleRunner`, `UpscaleCache`, `UpscaleTick`,
événements `Upscale*`) et l'emplacement embarqué (`bundledEngine`,
`EngineLocation`, FT-031).

## Objectif

1. **Statut** : `EngineStatus` (`engine_status.dart`) — `EngineDetecting`
   (initial), `EngineUnavailable` (moteur embarqué absent : dev sans
   `tool/fetch_engine.sh`, ou build cassé), `EngineReady{binaryPath,
   modelsDir, models}` (plus de `path`, plus de `bundled`).
2. **Détection** : `EngineLocator` (port) → `EngineDetector` (pur, sur
   `FileProbe` + `EngineLocation?`) : `EngineReady` si le binaire **et** le
   dossier de modèles existent, sinon `EngineUnavailable`. Plus de candidats
   d'installation, plus de `PATH`, plus d'override.
3. **Modèle par défaut** : `realesrgan-x4plus` s'il est proposé, sinon le
   premier (la préférence `upscayl-standard-4x` disparaît : le moteur intégré
   ne livre que des modèles Real-ESRGAN).
4. **Suppression** : `ForgeSettings.upscaylOverride`,
   `ForgeCubit.chooseUpscaylManually`, `PathPicker.pickFile` (plus aucun
   appelant), le bouton « Choisir manuellement… », la section Réglages
   « Upscayl » devient « Moteur d'upscale ».
5. **Renommages** : `UpscaylStatus/…` → `EngineStatus/…`, `UpscaylLocator` →
   `EngineLocator`, `UpscaylResolver` → `EngineDetector`, `UpscaylIndicator` →
   `EngineIndicator`, champs `upscayl` → `engine` (`ForgeState`,
   `ForgeRequest`, orchestrateur), fichiers renommés.
6. **Copy** : indicateur `EngineReady` → « Moteur d'upscale intégré » (ok) ;
   `EngineUnavailable` → « Moteur d'upscale indisponible · Continuer sans
   upscale » (wa) ; `EngineDetecting` → rien. Réglages : section « Moteur
   d'upscale », « Intégré à l'application », « Détecté automatiquement », sans
   bouton. Étape Upscale ignorée : « Moteur d'upscale indisponible, le ZIP
   contient les images brutes ».

## Variantes de domaine

| Entité | Cas | Comportement | Preuve |
|--------|-----|--------------|--------|
| `EngineDetector` | binaire + modèles présents | `EngineReady(binaryPath, modelsDir, [.param triés])` | AC-1 |
| `EngineDetector` | binaire présent, modèles absents | `EngineUnavailable` | AC-1 |
| `EngineDetector` | `EngineLocation` null (Linux / hors bundle) | `EngineUnavailable` | AC-1 |
| Modèle par défaut | `[realesr-animevideov3-x2, realesrgan-x4plus]` | `realesrgan-x4plus` | AC-2 |
| Modèle par défaut | `[foo, bar]` | `foo` (premier) | AC-2 |
| `canForge` | `EngineReady` | vrai (decklist non vide) | AC-2 |
| `canForge` | `EngineUnavailable`, `skipUpscale` faux | faux | AC-2 |
| `canForge` | `EngineUnavailable`, `skipUpscale` vrai | vrai | AC-2 |
| Orchestrateur | `request.engine` `EngineReady` | upscale via son binaire / modèles | AC-3 |
| Orchestrateur | `request.engine` `EngineUnavailable` | `UpscaleSkipped(notInstalled)`, images brutes | AC-3 |
| Indicateur | `EngineReady` | « Moteur d'upscale intégré » | AC-4 |
| Indicateur | `EngineUnavailable` | « Moteur d'upscale indisponible » · « Continuer sans upscale » | AC-4 |
| Réglages | — | section « Moteur d'upscale », « Intégré à l'application », pas de « Choisir manuellement… » | AC-4 |
| Domaine | grep `Upscayl` (hors chaînes `upscayl-*`, `Upscayled`, commentaires refs) | plus aucun **type** ni **champ** `Upscayl*` | AC-5 |

## Critères d'acceptation

- [x] AC-1 `EngineDetector` : cas du tableau ; les modèles listés sont les `.param` triés, sans extension.
- [x] AC-2 `ForgeCubit.start` : modèle par défaut `realesrgan-x4plus` sinon premier ; `canForge` selon le tableau ; plus d'appel d'override.
- [x] AC-3 Orchestrateur : `EngineReady` → job lancé avec `binaryPath`/`modelsDir` ; `EngineUnavailable` → `UpscaleSkipped(notInstalled)`, ZIP/PDF avec images brutes.
- [x] AC-4 `EngineIndicator` + Réglages : copy du tableau ; aucun bouton « Choisir manuellement… » ; aucun texte « Upscayl » à l'écran.
- [x] AC-5 `dart run` d'une recherche : aucun symbole `Upscayl*` (type, champ, méthode, fichier) ne subsiste dans `lib/` ; le domaine reste pur (`domain_purity_test`).

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts |
|------|---------------------|-------------------|---------|
| 2026-09-09 | FT-005 : détection d'une installation Upscayl (install paths, PATH, override) | moteur intégré seul ; `EngineDetector` minimal | FT-005 marqué évolué, README/AGENTS/CLAUDE/PORTAGE |

## Registre des dettes

| Dette | Substitution | Retour |
|-------|--------------|--------|
| Modèles maison d'Upscayl (remacri, ultrasharp…) plus accessibles | modèles Real-ESRGAN intégrés | embarquer nos propres modèles permissifs plus tard |
| Upscale toujours actif quand le moteur est là (pas de bascule volontaire) | inchangé depuis FT-005 | « upscale optionnel » = chantier distinct |

## Validation finale / preuves

- [x] `dart format .` / `flutter analyze` / `flutter test` (codes de sortie vérifiés)
- [x] `flutter build macos --debug`
- [x] grep `Upscayl` sur `lib/` (AC-5)
- [x] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-09 | GO | aucun — 5/5 ACs, 346 tests verts, analyze clean, build macOS vert, grep `Upscayl` sur `lib/` = 0 symbole (codes de sortie 0/0/0) | `c34f6ca` |
| 2026-09-09 | GO (après réconciliation) | aucun — fusion de `main` (Réglages v2 FT-032) : onglet Installation adapté « MOTEUR D’UPSCALE » sans choix manuel ; 349 tests verts, analyze clean, build macOS vert (codes 0/0/0) | `127f3b9` |

### Preuves collées

```
$ flutter analyze ; echo $?
No issues found!
0
$ flutter test --timeout 30s ; echo $?
00:07 +346: All tests passed!
0
$ flutter build macos --debug ; echo $?
✓ Built build/macos/Build/Products/Debug/proxyforge.app
0
$ grep -rn 'Upscayl' lib | grep -vE '//|///' | grep -v "'"   # symboles seulement
(aucune sortie)
```

Le moteur intégré (FT-031) reste présent et signé dans le bundle ; la
détection se réduit à sa présence. `UpscaleSkipReason.notInstalled` est
conservé (nom générique) avec une copy « Moteur d'upscale indisponible ».

## Hors scope

Rendre l'upscale volontairement optionnel (bascule on/off) ; embarquer des
modèles supplémentaires ; CLAUDE.md (décision figée à mettre à jour en [DOC]).
