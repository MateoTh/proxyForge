---
id: FT-018
title: "Cache persistant des images upscalées — relancer Forger n'upscale que ce qui manque"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-004, FT-007]
evolves: "FT-007 (étape upscale), FT-002 (Cache des Réglages)"
created: 2026-09-09
updated: 2026-09-09
started: 2026-09-09
completed: 2026-09-09
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-018 : Cache persistant des images upscalées

## Contexte

Demande utilisateur du 2026-09-09 : pouvoir **rééditer un PDF** (ajouter ou
retirer un dos, quelques cartes) sans refaire le téléchargement ni
l'upscale. Le téléchargement est déjà en cache (FT-004) ; l'upscale, lui,
travaille dans un dossier temporaire détruit à chaque run (FT-007). On rend
ses sorties **persistantes**, indexées par carte, face, **modèle** et
**facteur** : relancer Forger après un changement de réglage ou de decklist
ne passe par `upscayl-bin` que pour les images manquantes.

## Objectif

Port `UpscaleCache` (recherche / dépôt) ; `DiskUpscaleCache` sous
`<cache>/upscaled/<modèle>-x<facteur>/<clé>[-back].png` (écriture `.part`
puis renommage, fichier vide = absent) ; l'orchestrateur envoie à
`upscayl-bin` les seules images manquantes puis dépose ses sorties dans le
cache ; « Vider le cache » (Réglages) vide aussi ce cache et son état l'inclut.

## Variantes de domaine

| Entité | Champ | Valeur | Comportement décidé | Preuve |
|--------|-------|--------|---------------------|--------|
| Cache | clé | `(CardKey, FaceSide, model, scale)` | un modèle ou un facteur différent = une autre image | AC-1, AC-3 |
| Orchestrateur | toutes les images en cache | | `UpscaleStarted(reused: n)` puis `UpscaleCompleted`, **sans** dossier de travail ni processus | AC-1 |
| Orchestrateur | cache partiel | | seules les manquantes sont copiées dans `raw/` et upscalées ; `UpscaleProgress.total` = manquantes ; après succès, chaque sortie est **déposée** dans le cache et c'est le chemin du cache qui alimente ZIP et PDF | AC-2 |
| Orchestrateur | échec d'upscayl ou sortie manquante | | `UpscaleSkipped(failed)`, images **brutes pour toutes** (pas de mélange de résolutions) ; rien n'est déposé | AC-2 |
| Orchestrateur | upscale inutilisable / ignoré | | inchangé : brutes, cache non consulté | FT-007 |
| `UpscaleStarted` | `reused` | images reprises du cache (défaut 0) | information pour l'UI (non affichée en V1) | AC-1 |
| `DiskUpscaleCache` | `lookup` | fichier absent ou vide → `null` | | AC-3 |
| `DiskUpscaleCache` | `store` | copie `.part` + renommage, crée le dossier ; rend le chemin | | AC-3 |
| Réglages › Cache | état et purge | `CompositeCacheInspector` : Scryfall + upscalées (octets et images sommés, chemin = racine du cache) | | AC-4 |

## Critères d'acceptation

- [x] AC-1 Tout en cache : Bolt ×4 avec l'image `upscayl-standard-4x` ×2 déjà en cache → `UpscaleStarted(reused: 1)`, `UpscaleCompleted`, aucun job, aucun dossier de travail ; le ZIP lit le chemin du cache.
- [x] AC-2 Partiel : DFC dont le recto est en cache → seule la face verso est copiée dans `raw/` et upscalée ; la sortie est déposée (`store` appelé une fois) ; le ZIP lit le recto depuis le cache et le verso depuis le dépôt ; échec → brutes, aucun dépôt ; nominal (rien en cache) → dépôt de chaque image, chemins de cache dans le ZIP et le PDF.
- [x] AC-3 `DiskUpscaleCache` : `lookup` absent / vide → `null` ; `store` copie sous `<dir>/upscayl-standard-4x-x2/2ed-162.png`, `lookup` le retrouve ; un autre modèle ou facteur ne le retrouve pas ; `stats` compte récursivement ; `clear` vide.
- [x] AC-4 `CompositeCacheInspector` : somme des `stats`, `clear` sur tous.

## Tests requis

| Fichier lib | Test | Cas |
|-------------|------|-----|
| `forge_orchestrator.dart`, `forge_event.dart`, `ports/upscale_cache.dart` | `forge_orchestrator_test.dart` (+ `FakeUpscaleCache`) | AC-1 ×1, AC-2 ×3 |
| `data/disk_upscale_cache.dart`, `data/composite_cache_inspector.dart` | `disk_upscale_cache_test.dart` | AC-3 ×2, AC-4 ×1 |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts |
|------|---------------------|------------------|---------|
| 2026-09-09 | FT-007 : sorties d'upscale dans un dossier temporaire détruit | dépôt dans un cache persistant, dossier temporaire réservé au lot manquant | orchestrateur, câblage, Cache des Réglages |

## Registre des dettes

| Dette | Substitution | Retour |
|-------|--------------|--------|
| `reused` non affiché | compteur `d / t` sur les seules manquantes | détail « 185 en cache » en FT-012 bis si utile |
| Pas de politique d'expiration du cache d'upscale | « Vider le cache » | taille affichée dans les Réglages |

## Validation finale / preuves

- [x] format / analyze / test
- [ ] run réel : deux Forger successifs, le second sans upscale — **à faire par l'utilisateur** dans l'app

### Verdicts QA

| Date | Verdict | Points bloquants | HEAD |
|------|---------|------------------|------|
| 2026-09-09 | GO | aucun — 4/4 ACs, 250 tests verts (+7 : 4 orchestrateur, 3 données), build macOS vert ; le double run réel dans l'app reste à l'utilisateur | `dae3c7c` |

### Preuves collées

```
$ flutter analyze
No issues found!
$ flutter test --timeout 30s
+250: All tests passed!
$ flutter build macos --debug
✓ Built build/macos/Build/Products/Debug/proxyforge.app
```

`DiskUpscaleCache` éprouvé sur disque réel (dossier temporaire) : dépôt,
relecture, isolation par modèle et facteur, fichier vide ignoré, `stats`
récursif, `clear`. **Non vérifié** : le second Forger dans l'app (attendu :
étape 4 immédiate, `reused` = nombre d'images, aucun `upscayl-bin`).

## Hors scope

Réédition sans relancer le pipeline (Forger relancé suffit : téléchargement et upscale en cache, ZIP + PDF réécrits) ; export de la decklist imprimée (FT-019).
