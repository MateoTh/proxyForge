---
id: FT-032
title: "Réglages v2 — panneau 480 à deux onglets (Deck · Installation), notes regroupées, ligne Dos de carte avec dos intégrés"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-012, FT-030]
evolves: "FT-002 / FT-012 (panneau Réglages), FT-030 (UI des dos intégrés)"
created: 2026-09-09
updated: 2026-09-09
started: 2026-09-09
completed: 2026-09-09
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-032 : Réglages v2

## Contexte

L'utilisateur trouve les Réglages « bordéliques » (2026-09-09) ; prompt
`refs/proxyforge/PROMPT-CLAUDE-DESIGN-reglages-v2.md`, export figé dans
`refs/reglages-v2/`. Même contenu, réorganisé : **deux onglets**, notes
regroupées, et la ligne **Dos de carte** qui expose les dos intégrés de FT-030.
Réalisé dans un worktree séparé (`../proxyforge-reglages-v2`, branche
`ft/reglages-v2`) à la demande de l'utilisateur, **en parallèle** du chantier
FT-031 « moteur d'upscale embarqué » mené par une autre session dans le
dépôt principal (d'où la renumérotation FT-031 → FT-032 le 2026-09-09). Les
deux chantiers touchent `settings_panel.dart`, `formats.dart` et
`forge_cubit.dart` : fusion à coordonner (rebase de cette branche après FT-031).

## Référence design canonique

| Flux / écran | Breakpoint | Référence | Usage |
|--------------|------------|-----------|-------|
| Réglages, onglet Deck (A1, A2, A3, C) | 960 × 680 | `refs/reglages-v2/maquette/proxyforge-reglages-v2.dc.html` | tokens, dimensions, copy |
| Réglages, onglet Installation (B) | idem | idem | idem |
| Composants (D) | — | idem | idem |

## Contrat UI / copy

| Bloc | Copy figée | Notes |
|------|------------|-------|
| Panneau | largeur **480**, en-tête h 52 `Réglages` + `x` 32 | ombre inchangée |
| Onglets | segmenté pleine largeur h 32 sous l'en-tête (padding 12 / 24, trait `hl` dessous) : `Deck` · `Installation`, segments à parts égales, sélection `prbg`/`prt` + coche | état local, `Deck` à l'ouverture |
| Groupes | titre 11/600, **rendu en majuscules** (`text-transform` de la maquette → texte en capitales dans l'app : `SORTIE`), espacement .06em, `fg4` ; séparateur `hl` entre groupes ; padding 16 / 24, gap 12 ; sans défilement à 680 | `_GroupTitle` |
| Deck › Sortie | segmenté pleine largeur `ZIP Proxxied` · `PDF imprimable` · `Les deux` (parts égales) ; note « Le ZIP s'importe dans Proxxied ; le PDF s'imprime à 100 % sans autre outil. » | |
| Deck › Impression | `Papier` (menu 130) ; `Fond perdu` (`0` · `1` · `2` · `3 mm`) ; indication mono 13 ; `Recto-verso` (`Désactivé` · `Bord long` · `court`) ; `Traits de coupe` (`Recto` · `Verso` · `Les deux` · `Aucun`) ; **une note** : recto-verso désactivé → « Désactivé : le verso occupe l'emplacement suivant. » ; sinon « Bord long : le pli de votre imprimante · Recto : on découpe côté image. » (« Bord court : … » ; traits : « Verso : recto propre, on découpe côté dos. » / « Les deux : traits sur chaque face. » / « Aucun trait de coupe. ») | grisé 0,45 si Sortie = ZIP |
| Deck › Dos de carte | cinq cases de 78 (gap 10) : vignette 44 × 61 radius 6, anneau `bd` 1 px / `pr` 2 px sélectionnée, libellé 12 (500 `fg1` sélectionné, `fg3` sinon) : `Aucune` (fond `sf2`, icône barrée), `Classique`, `Classique uni`, `Proxy` (vraies images), `Personnalisée…` (cadre pointillé `bd`, icône image) → `Personnalisée` avec la vignette du fichier + `x` 16 en haut à droite ; ligne fichier mono 12 + `x` 18 quand personnalisée ; note : Aucune → « Aucune — les emplacements sans verso restent vides. » ; intégré → « Dos Classique sur tous les versos vides. » (libellé du dos) ; personnalisée → aucune note ; recto-verso désactivé → « Sans recto-verso, aucun verso n'est imprimé. » ; Sortie = ZIP → « Sans PDF, les réglages d'impression ne s'appliquent pas. » | grisé 0,45 si recto-verso désactivé ou Sortie = ZIP |
| Installation › Dossier de sortie | chemin mono 12,5 `fg1` (ellipse) + `Modifier…` (icône dossier) | |
| Installation › Upscayl | ligne d'état 13 `fg2` : coche cercle `ok` + `Détecté automatiquement` / alerte `er` + `Upscayl introuvable` ; chemin mono (ou `Aucun chemin` `fg4`) + `Choisir manuellement…` | |
| Installation › Cache | chemin mono `fg1` ; `1,3 Go · 412 images` mono 12,5 `fg3` + `Vider le cache` (icône corbeille) | |
| Installation › Format de la face arrière | `Suffixe` + champ w 150 ; aperçu mono 12 `fg3` (sans libellé « Aperçu » ni cadre) ; « Convention attendue par Proxxied non confirmée. » 13 `fg3` avec alerte `wa` | |

### Copy interdite

| Libellé | Pourquoi | Retenu |
|---------|----------|--------|
| « Image de dos » | maquette v2 | « Dos de carte » |
| « Choisir… » (dos) | maquette v2 | « Personnalisée… » |
| « Aperçu » (suffixe) | retiré par la maquette | aperçu mono seul |

## Critères d'acceptation

- [x] AC-1 Ouverture : panneau 480, onglet `Deck` actif ; copy Deck présente, copy Installation absente ; clic `Installation` → copy Installation présente, copy Deck absente ; le champ Suffixe y met à jour l'aperçu.
- [x] AC-2 Notes : défauts → « Bord long : le pli de votre imprimante · Recto : on découpe côté image. » ; recto-verso désactivé → « Désactivé : le verso occupe l'emplacement suivant. » et Dos grisé 0,45 avec « Sans recto-verso… » ; Sortie = ZIP → Impression et Dos à 0,45, note Dos « Sans PDF… ».
- [x] AC-3 Dos de carte : cinq cases ; `Aucune` sélectionnée par défaut ; clic `Proxy` → `chooseBackPreset(proxy)` ; état preset proxy → anneau sur Proxy, note « Dos Proxy sur tous les versos vides. » ; clic `Personnalisée…` → `chooseBackImage` ; état personnalisée → libellé `Personnalisée`, ligne `dos-magic.jpg`, `x` → `clearBackImage` ; clic `Aucune` → `clearBackImage`.
- [x] AC-4 Formats : `printNote` et `backNote` selon le tableau.

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts |
|------|---------------------|-------------------|---------|
| 2026-09-09 | panneau 400 à six sections (FT-012) | 480, deux onglets, notes regroupées | tests FT-002 / FT-012 réécrits |
| 2026-09-09 | segment Sortie sélectionné à largeur naturelle (FT-012) | segments à parts égales | `ForgeSegmented(equal: true)` |
| 2026-09-09 | vignettes des dos en pictogrammes (maquette) | vraies images des assets | conforme au prompt |

## Validation finale / preuves

- [x] `dart format .` / `flutter analyze` / `flutter test` / `flutter build` (codes de sortie vérifiés)
- [x] Captures comparées à la maquette (A1, A2, A3, B, C)
- [x] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-09 | GO (branche `ft/reglages-v2`, **non fusionnée**) | aucun — 4/4 ACs, 356 tests verts (+3), analyze clean, build macOS vert (codes 0/0/0), captures A1 clair/sombre, A2, A3 (Proxy, personnalisée), B, C conformes ; fusion à coordonner avec FT-031 (même fichiers) | `81a70e0` |

### Preuves collées

```
$ flutter analyze ; echo $?
No issues found! (ran in 3.3s)
0
$ flutter test --timeout 30s ; echo $?
00:06 +356: All tests passed!
0
$ flutter build macos --debug ; echo $?
✓ Built build/macos/Build/Products/Debug/proxyforge.app
0
```

Vérification visuelle (test widget jetable, Inter + Menlo + MaterialIcons,
vraies vignettes `assets/backs/`) : sept captures comparées aux planches.
Écarts corrigés à la capture : le libellé « Personnalisée… » se coupait au
milieu du mot dans sa case de 78 px → libellé autorisé à déborder de 9 px dans
chaque gouttière (un `OverflowBox` **borné** : non borné, il prend une hauteur
infinie dans le défilement). Écart consigné : « Classique uni » tient sur une
ligne (deux dans la maquette). Vignette d'une image personnalisée introuvable →
icône image (comme la maquette).
