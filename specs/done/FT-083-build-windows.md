---
id: FT-083
title: "Build Windows depuis le Mac : pipeline GitHub Actions qui produit un .zip portable et un installeur (non signés), moteur embarqué"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-031, FT-034, FT-037]
evolves: ""
created: 2026-12-01
updated: 2026-12-14
started: 2026-12-01
completed: 2026-12-14
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-083 : Build Windows depuis le Mac (GitHub Actions)

## Contexte

Phases 2.2 (installeur Windows) et préalable de 2.3 (validation Windows réelle)
de `refs/desktop-release/PLAN.md`. Besoin de l'utilisateur (2026-12-01) :
envoyer facilement l'exécutable Windows à des amis **sans posséder de PC
Windows** avec Visual Studio et Flutter.

Pistes écartées (discussion du 2026-12-01) :

- **Docker sur le Mac** : Flutter ne compile pas Windows depuis un autre OS
  (MSVC + SDK Windows obligatoires), et Docker Desktop macOS ne lance que des
  conteneurs Linux (les conteneurs Windows exigent un noyau Windows).
- **VM Windows sur le Mac** (Apple Silicon → Windows 11 ARM) : il faut quand
  même y installer VS + Flutter, des dizaines de Go, hôte ARM pour une cible
  x64. Plus lourd et plus fragile.

Retenu : un **runner Windows hébergé par GitHub Actions** (VS déjà installé).
Le Mac ne fait que pousser un tag ; l'artefact se télécharge depuis GitHub.

Chantier **outillage (niveau 1)** : scripts + workflow + doc, aucune logique
produit dans `lib/` → pas de tests unitaires ; QA = exécution du workflow et
inspection de l'artefact (comme FT-037).

Constat fait pendant le cadrage : `upscayl-bin.exe` importe `VCOMP140.DLL`
(runtime OpenMP de MSVC) en plus de `vulkan-1.dll` (fourni par le pilote
graphique) ; `proxyforge.exe` (Flutter) dépend de `msvcp140.dll`,
`vcruntime140.dll`, `vcruntime140_1.dll`. Sur un PC sans « Visual C++
Redistributable », l'app ou l'upscale ne démarreraient pas → ces DLL sont
déposées à côté des exécutables (déploiement local, copies redistribuables de
`VC\Redist` de Visual Studio).

## Objectif

`tool/package_windows.ps1` construit l'app en release sur une machine Windows
et produit, sous `build/dist/` :

- `proxyforge-<version>-windows.zip` — dossier portable à extraire ;
- `proxyforge-<version>-windows-setup.exe` — installeur Inno Setup, par
  utilisateur (sans droits admin), raccourci menu Démarrer, désinstalleur.

`.github/workflows/windows-release.yml` l'exécute sur `windows-latest` :
lancement manuel → artefacts téléchargeables ; tag `v*` → Release GitHub avec
les deux fichiers.

## Hiérarchie des sources

| Rang | Source | Référence |
|------|--------|-----------|
| 1 | Spec active | `specs/active/FT-083-build-windows.md` |
| 2 | Plan release | `refs/desktop-release/PLAN.md` (Phases 2.2, 2.3, 3.2) |
| 3 | Précédent | `specs/done/FT-037-package-macos.md`, `tool/package_macos.sh` |

## Référence design canonique

`N/A` — outillage, aucune UI.

## Critères d'acceptation

- [x] AC-1 : `tool/package_windows.ps1` (Windows, VS + Flutter installés)
      lit la version dans `pubspec.yaml`, lance `flutter build windows
      --release` et produit `build/dist/proxyforge-<version>-windows.zip`,
      dont la racine est un dossier `proxyforge-<version>/` contenant
      `proxyforge.exe`, ses DLL, `data/` et `engine/` (`upscayl-bin.exe`,
      `models/`, `licenses/`, `VERSION`).
- [x] AC-2 : runtime MSVC embarqué : `msvcp140.dll`, `vcruntime140.dll`,
      `vcruntime140_1.dll` à côté de `proxyforge.exe`, `vcomp140.dll` à côté
      de `engine/upscayl-bin.exe`.
- [ ] AC-3 : si Inno Setup 6 est présent, le script produit aussi
      `proxyforge-<version>-windows-setup.exe` (installation par utilisateur
      sans admin, raccourci menu Démarrer, icône bureau optionnelle,
      désinstalleur, assistant en français) ; avec `-RequireInstaller`,
      l'absence d'Inno Setup est une erreur.
      *État (2026-12-14), non coché* : l'installeur est produit (run 2,
      Releases v0.1.0 à v0.1.6) et Matéo **déclare le 2026-12-11** l'avoir
      exécuté sous Windows en 0.1.3 et 0.1.4. Rien ne prouve en revanche
      l'installation sans admin, le raccourci, l'icône, le désinstalleur,
      l'assistant en français ni l'erreur de `-RequireInstaller`.
- [x] AC-4 : le script **échoue proprement** si le moteur est absent (message
      renvoyant vers `tool/fetch_engine.sh`) ou si le build échoue ;
      idempotent (réécrit `build/dist/`).
- [x] AC-5 : workflow `.github/workflows/windows-release.yml` : moteur
      récupéré par `tool/fetch_engine.sh` (empreintes SHA-256 figées) sur un
      job Linux puis transmis au job Windows ; déclenchement manuel → artefact
      `proxyforge-windows` ; tag `v<version>` → Release GitHub (pré-version)
      avec le `.zip` et l'installeur, et échec si le tag ne correspond pas à
      la version de `pubspec.yaml`.
      *Preuve (2026-12-08)* : tag `v0.1.0` poussé sur `main` (`9c680d6`),
      run 48042623820 vert, pré-version publique
      https://github.com/MateoTh/proxyForge/releases/tag/v0.1.0 avec
      `proxyforge-0.1.0-windows-setup.exe` (55,5 Mo) et
      `proxyforge-0.1.0-windows.zip` (63,1 Mo). Non exercés : la garde
      « tag ≠ version » (le tag correspondait ; lue dans le workflow) et le
      lancement manuel (même job que le run 2 sur `main`).
- [x] AC-6 : `README.md` documente le build Windows (script local, workflow,
      tag) et l'alerte SmartScreen.

## Spécification technique

### Fichiers impactés

| AC | Fichier | Action |
|----|---------|--------|
| AC-1..4 | `tool/package_windows.ps1` | Créer (UTF-8 avec BOM : lisible par Windows PowerShell 5.1) |
| AC-3 | `windows/installer/proxyforge.iss` | Créer (Inno Setup 6) |
| AC-5 | `.github/workflows/windows-release.yml` | Créer |
| AC-6 | `README.md` | Section « Construire pour Windows » |

### Variantes arbitrées

| Variante | Décision |
|----------|----------|
| Format livré | **Les deux** : `.zip` portable (sans installation) + installeur Inno Setup (évite l'erreur classique : lancer l'exe depuis le zip sans l'extraire → DLL introuvables) |
| Installeur | **Inno Setup** (reco du plan, décision 2026-09-10) plutôt que MSIX (signature obligatoire) |
| Portée d'installation | **Par utilisateur** (`PrivilegesRequired=lowest`, `{autopf}` → `%LOCALAPPDATA%\Programs`) : pas d'invite UAC |
| Architecture | **x64** seule (cible Flutter Windows par défaut ; ARM64 Windows l'exécute en émulation) |
| Récupération du moteur en CI | Job **Linux** (`curl`, `unzip`, `shasum` garantis) puis artefact → évite de dépendre des outils de Git Bash sur le runner Windows |
| Version Flutter en CI | **3.50.0** (celle du poste de dev) |

## Précédents réutilisés

| Mécanisme | Précédent | Réutilisé |
|-----------|-----------|-----------|
| Script d'outillage idempotent, version depuis `pubspec` | `tool/package_macos.sh` (FT-037) | structure et messages repris |
| Embarquement du moteur Windows | `windows/CMakeLists.txt` `install()` (FT-031) | déclenché par `flutter build windows` |
| Moteur à empreintes figées | `tool/fetch_engine.sh` (FT-034) | appelé tel quel en CI |

## Tests requis

`N/A` (outillage). QA = exécution réelle du workflow + inspection des
artefacts, puis lancement sur un PC Windows (Phase 2.3).

## Registre des dettes

| Dette | Substitution | Retour | Levée |
|-------|--------------|--------|-------|
| `.exe` et installeur non signés (alerte SmartScreen) | Décision bêta 2026-09-10 | Phase 3.2 (Azure Trusted Signing) | — |
| Workflow jamais exécuté : le dépôt n'a pas de remote GitHub | Validation locale (syntaxe YAML, analyse PowerShell, garde-fou moteur) | Premier run après création du dépôt et push (autorisation utilisateur) | 2026-12-01 (run 2, 46705138417) |
| App Windows jamais lancée en vrai (PLAN, point dur 3) | — | Phase 2.3 : un ami lance l'app et forge un deck, image inspectée | 2026-12-11, déclaré par Matéo (lancement en 0.1.3 et 0.1.4 ; deck forgé et image inspectée : inconnu) |

## Journal de pivot

| Date | Décision | Impacts |
|------|----------|---------|
| 2026-12-01 | Docker et VM écartés au profit d'un runner GitHub Actions (voir Contexte) | Dépôt GitHub nécessaire (privé possible) |
| 2026-12-01 | Dépôt `MateoTh/proxyForge` **public** (choix utilisateur : Releases téléchargeables sans compte, minutes illimitées) | `main` poussé avec FT-083 (avance rapide) |
| 2026-12-01 | Run 1 en échec : `windows-latest` est passé à Visual Studio 2026 (MSVC 14.52), qui refuse `<experimental/coroutine>` (STL1011) dans `permission_handler_windows` 0.2.2 (option `/await`). Correctif amont 0.2.3 (« Fixes the build with Visual Studio 2026 ») → lock monté en **0.2.4** ; le `pub upgrade` aligne aussi les paquets épinglés par le SDK 3.50 (`meta`, `test*`, `vector_math`, `listen`). | `pubspec.lock` |
| 2026-12-01 | Logs d'un dépôt public illisibles sans connexion → en CI, le script émet les erreurs (compilateur, CMake, Inno Setup) en **annotations** `::error::` ; le workflow se lance aussi à chaque push sur `main` touchant le packaging Windows | `tool/package_windows.ps1`, workflow |

## Validation finale / preuves

- [x] Workflow exécuté (run 2, push sur `main`) : artefact `proxyforge-windows` téléchargé et inspecté
- [x] Release sur tag `v<version>` créée avec les deux fichiers (`v0.1.0`, 2026-12-08, run 48042623820)
- [x] App lancée sur un PC Windows (Phase 2.3) — **déclaré par Matéo le
      2026-12-11** : installeur exécuté et app lancée sous Windows, en 0.1.3 et
      en 0.1.4 ; pas de compte rendu détaillé ni de capture dans le dépôt

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-12-01 | **En attente** (pas de GO : installeur jamais exécuté, tag jamais poussé, app jamais lancée sous Windows) | Run 1 (`b989c35`) en échec : STL1011 sur VS 2026 → corrigé. Run 2 [46705138417] **success** (moteur 18 s, build 6 min 52 s), artefact 118 Mo : `proxyforge-0.1.0-windows.zip` (63 Mo, 43 fichiers, racine `proxyforge-0.1.0/`) + `proxyforge-0.1.0-windows-setup.exe` (55 Mo, PE32 Inno Setup). Zip : `proxyforge.exe`, plugins, `data/app.so`, `engine/{upscayl-bin.exe,vcomp140.dll,VERSION,models (10 fichiers),licenses (3)}`, `msvcp140.dll`, `vcruntime140.dll`, `vcruntime140_1.dll`, licences dans `flutter_assets/assets/licenses/`. Imports de chaque binaire inspectés : seules restent des DLL système, `vulkan-1.dll` (pilote GPU) et `jvm.dll` pour `dartjni.dll` (asset natif de `jni`, chargé à la demande, chemin Android seulement — à surveiller au lancement). AC-1, 2, 4, 6 OK ; AC-3 (installeur produit, non exécuté) et AC-5 (volet tag → Release) restent à prouver. Suite sur arbre propre avec le lock mis à jour : seul `AC-7 - Kill` (process_upscale_runner_test) échoue, préexistant (FT-082). | `1f90969` |
| 2026-12-08 | **En attente** (pas de GO : installeur jamais exécuté, app jamais lancée sous Windows) | AC-5 prouvé : tag `v0.1.0` sur `main` (`9c680d6`, avec FT-084) → run 48042623820 vert → pré-version publique avec l'installeur et le `.zip`, envoyée pour l'essai sous Windows (AC-3 et Phase 2.3) | `9c680d6` |
| 2026-12-14 | **Clos sur décision de Matéo** (2026-12-11 : l'essai sous Windows « permet de clore FT-083 ») | Essai sous Windows **déclaré par Matéo le 2026-12-11** (installeur exécuté, app lancée, en 0.1.3 et 0.1.4), sans preuve dans le dépôt. AC-3 reste non coché (détails de l'installeur non prouvés). Constat : depuis v0.1.1, les Releases sur tag sont des versions normales et non des pré-versions comme l'écrit AC-5 (lu dans l'API GitHub le 2026-12-14). | `7a063b3` (v0.1.6) |

## Hors scope

- Signature Windows (Phase 3.2) et notarisation macOS (Phase 3.1).
- Build macOS en CI (le `.dmg` reste produit en local par `package_macos.sh`).
- Auto-update (Phase 4).
- Build Windows ARM64 natif.
