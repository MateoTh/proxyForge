---
id: FT-030
title: "Dos de carte intégrés — trois dos livrés avec l'app, en plus de l'image personnalisée (logique, assets, câblage)"
status: approved
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-012]
evolves: "FT-012 (Image de dos : réglage `backImagePath`)"
created: 2026-09-09
updated: 2026-09-09
started: 2026-09-09
completed:
sdd_pipeline: proxyforge-sdd
phase: P2
---

# FT-030 : Dos de carte intégrés

## Contexte

Demande utilisateur du 2026-09-09 : proposer des dos **intégrés** à l'app en
plus de l'import d'une image. Trois images fournies (`card_images_2026-09-09.zip`) :
dos classique aux cinq pierres, dos classique uni, dos « Proxy — Playtest
Copy — Not for sale ». Décisions : **défaut « Aucune »** (inchangé), rognage
**au bord de la carte** (les sources ont une marge noire ≈ 8 %) et recadrage au
ratio Scryfall 745:1040, UI en **vignettes cliquables** dans Réglages — mais
l'utilisateur veut une **refonte des Réglages** (prompt
`refs/proxyforge/PROMPT-CLAUDE-DESIGN-reglages-v2.md`) : l'UI des dos attend
cette maquette (chantier suivant). Ce chantier livre le **reste** : assets,
modèle, matérialisation en fichier, actions du Cubit, câblage.

Note : les deux dos « classiques » dérivent de l'illustration officielle du dos
Magic (Wizards of the Coast). Usage personnel, aucune distribution de l'app ;
choix explicite de l'utilisateur, consigné ici (l'app ne télécharge toujours
rien de protégé).

## Objectif

- `assets/backs/{classic,classic-plain,proxy}.jpg` : 1490 × 2080 (×2 Scryfall),
  JPEG q82, rognés au bord de la carte, ratio 745:1040 (déclarés dans
  `pubspec.yaml`).
- `BackPreset {classic, classicPlain, proxy}` (`label`, `assetPath`) ;
  `PrintSettings.backPreset` (nullable) à côté de `backImagePath`, qui reste
  **la** valeur lue par le pipeline (aucun changement PDF).
- Port `BackImageStore.materialize(preset) → chemin` ; `AssetBackImageStore`
  copie l'asset une fois dans `<cache>/backs/<id>.jpg`.
- `ForgeCubit.chooseBackPreset(preset)` → matérialise puis règle `backImagePath`
  **et** `backPreset` ; `chooseBackImage` (perso) efface `backPreset` ;
  `clearBackImage` efface les deux.

## Variantes

| Entité | Cas | Comportement | Preuve |
|--------|-----|--------------|--------|
| `PrintSettings` | défaut | `backPreset == null`, `backImagePath == null` | AC-1 |
| `copyWith` | `backPreset: null` | efface (sentinelle) | AC-1 |
| `BackPreset` | labels / assets | Classique · Classique uni · Proxy ; `assets/backs/<id>.jpg` | AC-1 |
| Store | premier appel | lit l'asset, écrit `<dir>/<id>.jpg` (`.part` puis renommage), rend le chemin | AC-2 |
| Store | appels suivants | ne relit pas l'asset (fichier non vide présent) | AC-2 |
| Cubit | `chooseBackPreset` | `backImagePath = chemin matérialisé`, `backPreset = preset` | AC-3 |
| Cubit | `chooseBackImage` puis image choisie | `backPreset = null` | AC-3 |
| Cubit | `clearBackImage` | les deux `null` | AC-3 |
| Cubit | fermé pendant la matérialisation | aucun `emit` | AC-3 |

## Critères d'acceptation

- [ ] AC-1 Modèle : défauts, `copyWith`, labels et chemins d'assets ; les trois fichiers existent, 1490 × 2080.
- [ ] AC-2 `AssetBackImageStore` : deux appels → un seul `load` du bundle, même chemin, fichier non vide.
- [ ] AC-3 Cubit : `chooseBackPreset(proxy)` → `backImagePath == '/cache/backs/proxy.jpg'`, `backPreset == proxy` ; puis `chooseBackImage` avec `/x/dos.jpg` → `backPreset == null` ; `clearBackImage` → les deux `null`.

## Registre des dettes

| Dette | Substitution | Retour |
|-------|--------------|--------|
| UI des dos intégrés (vignettes) | réglage accessible par le Cubit seulement | chantier Réglages v2 sur maquette |

## Validation finale / preuves

- [ ] `dart format .` / `flutter analyze` / `flutter test` / `flutter build` (codes de sortie vérifiés)
- [ ] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| | | | |
