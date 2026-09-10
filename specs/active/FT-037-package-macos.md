---
id: FT-037
title: "Packaging macOS : produire un .dmg distribuable (non signé) depuis un build release avec moteur embarqué"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-031, FT-036]
evolves: ""
created: 2026-09-10
updated: 2026-09-10
started: 2026-09-10
completed: 2026-09-10
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-037 : Packaging macOS (.dmg)

## Contexte

Phase 2.1 de la mise en prod (`refs/desktop-release/PLAN.md`). Pour faire tester
le produit, il faut un **artefact distribuable** : un `.dmg` contenant l'app
release avec le moteur `upscayl-bin` embarqué. La **signature/notarisation est
reportée** (Phase 3, décision 2026-09-10) : ce `.dmg` est **non signé** (bêta),
Gatekeeper demandera un clic droit → Ouvrir au premier lancement.

Chantier **outillage (niveau 1)** : un script shell + doc. Pas de logique
produit → pas de tests unitaires ; la **QA est l'exécution du script et
l'inspection de l'artefact**.

## Objectif

Un script `tool/package_macos.sh` **sans nouvelle dépendance** (via `hdiutil`
natif) qui : construit `flutter build macos --release`, vérifie la présence du
moteur, et produit `build/dist/proxyforge-<version>.dmg` avec l'app + un raccourci
vers `/Applications`.

## Hiérarchie des sources

| Rang | Source | Référence |
|------|--------|-----------|
| 1 | Spec active | `specs/active/FT-037-package-macos.md` |
| 2 | Plan release | `refs/desktop-release/PLAN.md` (Phase 2.1) |

## Référence design canonique

`N/A` — outillage, aucune UI.

## Critères d'acceptation

- [x] AC-1 : `tool/package_macos.sh` construit en release et produit
      `build/dist/proxyforge-<version>.dmg` (version lue depuis `pubspec.yaml`).
- [x] AC-2 : le `.dmg` monté contient `proxyforge.app` **et** un lien vers
      `/Applications`.
- [x] AC-3 : l'app dans le `.dmg` embarque le moteur
      (`Contents/Helpers/upscayl-bin`, `Resources/engine/models`) et les assets
      de licence (`flutter_assets/assets/licenses/`).
- [x] AC-4 : le script **échoue proprement** si le moteur est absent (message
      renvoyant vers `tool/fetch_engine.sh`), idempotent (réécrit le `.dmg`).
- [x] AC-5 : `build/dist/` est ignoré par git.

## Spécification technique

### Fichiers impactés

| AC | Fichier | Action |
|----|---------|--------|
| AC-1..4 | `tool/package_macos.sh` | Créer (exécutable) |
| AC-5 | `.gitignore` | Ignorer `build/dist/` si nécessaire |
| doc | `README.md` | Section « Construire un .dmg » |

## Précédents réutilisés

| Mécanisme | Précédent | Réutilisé |
|-----------|-----------|-----------|
| Script d'outillage idempotent | `tool/fetch_engine.sh` | style repris |
| Embarquement moteur | build phase Xcode (FT-031) | déclenchée par le build release |

## Tests requis

`N/A` (outillage). QA = exécution réelle + inspection (voir verdicts).

## Registre des dettes

| Dette | Substitution | Retour | Levée |
|-------|--------------|--------|-------|
| `.dmg` non signé (alerte Gatekeeper) | Décision bêta 2026-09-10 | Phase 3.1 notarisation | — |
| Fond/agencement du `.dmg` basique (pas d'image de fond) | Suffisant pour bêta | Cosmétique plus tard | — |

## Validation finale / preuves

- [x] `bash tool/package_macos.sh` (exit 0)
- [x] `.dmg` monté et inspecté (app + Applications + moteur + licences)
- [x] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-10 | **GO** | Aucun. `bash tool/package_macos.sh` exit 0 → `build/dist/proxyforge-0.1.0.dmg` (76 Mo). Monté : contient `proxyforge.app` + lien `/Applications`. App : `Helpers/upscayl-bin`, `Resources/engine/{models,licenses,VERSION}`, 3 assets de licence. `codesign -dv` = adhoc, TeamIdentifier not set (non signé, attendu bêta). Garde-fou moteur absent testé (exit 1, message fetch_engine, moteur restauré). | `HEAD avant DOC` |

## Hors scope

- Signature / notarisation (Phase 3.1).
- Installeur Windows (Phase 2.2) et validation Windows (Phase 2.3).
- Image de fond / mise en scène du `.dmg`.
