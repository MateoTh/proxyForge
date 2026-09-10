---
id: FT-030
title: "Dos de carte intégrés — trois dos livrés avec l'app, en plus de l'image personnalisée (logique, assets, câblage)"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-012]
evolves: "FT-012 (Image de dos : réglage `backImagePath`)"
created: 2026-09-09
updated: 2026-09-09
started: 2026-09-09
completed: 2026-09-09
sdd_pipeline: proxyforge-sdd
phase: P7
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

- [x] AC-1 Modèle : défauts, `copyWith`, labels et chemins d'assets ; les trois fichiers existent, 1490 × 2080.
- [x] AC-2 `AssetBackImageStore` : deux appels → un seul `load` du bundle, même chemin, fichier non vide.
- [x] AC-3 Cubit : `chooseBackPreset(proxy)` → `backImagePath == '/cache/backs/proxy.jpg'`, `backPreset == proxy` ; puis `chooseBackImage` avec `/x/dos.jpg` → `backPreset == null` ; `clearBackImage` → les deux `null`.

## Registre des dettes

| Dette | Substitution | Retour |
|-------|--------------|--------|
| UI des dos intégrés (vignettes) | réglage accessible par le Cubit seulement | chantier Réglages v2 sur maquette |

## Validation finale / preuves

- [x] `dart format .` / `flutter analyze` / `flutter test` / `flutter build` (codes de sortie vérifiés)
- [x] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-09 | GO (logique) | aucun — 3/3 ACs, 353 tests verts (+3), analyze clean, build macOS vert (codes 0/0/0) ; UI en dette jusqu'à la maquette Réglages v2 | `1a10aba` |

### Preuves collées

```
$ flutter analyze ; echo $?
No issues found! (ran in 3.3s)
0
$ flutter test --timeout 30s ; echo $?
00:06 +353: All tests passed!
0
$ flutter build macos --debug ; echo $?
✓ Built build/macos/Build/Products/Debug/proxyforge.app
0
```

Assets produits (outil jetable `image`) : rognage de la marge noire par
seuil, recadrage centré au ratio 745:1040, 1490 × 2080, JPEG q82 —
`classic.jpg` 1,44 Mo, `classic-plain.jpg` 1,44 Mo, `proxy.jpg` 0,53 Mo.

## Correction du 2026-09-10

Retour utilisateur sur une planche imprimée : les dos paraissaient « trop
croppés, quasiment sans bord ». Cause : le rognage prenait le **bord noir de
la carte** pour la marge noire du scan et le supprimait — le cadre doré
touchait le bord de la tuile, alors que les faces Scryfall ont leur bord noir.
Correction : détection du cadre imprimé (seuil 40), puis **bord noir de 3 mm
restitué** de chaque côté (3/57 de la largeur du cadre, 3/82 de sa hauteur),
recadrage centré au ratio 745:1040, 1490 × 2080 (le crop source fait
exactement 2980 × 4160 = 4 × Scryfall). Images inspectées avant commit.
L'espace entre cartes n'est pas modifié : l'utilisateur veut que recto et
verso se superposent exactement, sans gouttière.

### Seconde correction du 2026-09-10 — copie en cache périmée

Après la régénération des assets, la planche montrait toujours l'ancien dos :
`AssetBackImageStore` réutilisait à vie la copie `<cache>/backs/<id>.jpg`
faite au premier usage. Désormais la copie n'est réutilisée que si sa taille
est celle de l'asset courant, sinon elle est remplacée (tests : copie
identique conservée, copie périmée remplacée). Les réglages n'étant pas
persistés, choisir le dos au lancement suffit à rafraîchir la copie.
