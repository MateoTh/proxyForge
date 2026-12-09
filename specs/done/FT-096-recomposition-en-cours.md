---
id: FT-096
title: "Recomposition Forge, lot 3 — écran En cours desktop"
status: done
priority: high
assigned_to: "Matéo"
assigned_agent: "Claude"
depends_on: [FT-092, FT-095]
evolves: "FT-002"
created: 2026-12-09
updated: 2026-12-09
started: 2026-12-09
completed: 2026-12-09
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-096 — Recomposition Forge, lot 3 : écran En cours desktop

## Contexte

Troisième lot de l'implémentation de la maquette unique `refs/maquette/`
(lots 1 et 2 : FT-092, FT-095). La page 2 (`forge-2-desktop-flux.dc.html`,
section `#encours`, plans **E3** téléchargement et **E4** upscale, sombre et
clair) redessine l'écran En cours :

> Héros : le compteur de l'étape active. Cinq étapes ; la dernière s'appelle
> « Mise en page du PDF » (il n'y a plus de ZIP). La grille montre les 19
> images du deck : la carte en cours garde son image, atténuée, avec un
> contour orange.

Aujourd'hui l'écran empile un bandeau de résumé (`RunSummaryBar`) et une
liste d'étapes encadrée (`StepList`, une barre par étape). Le pipeline ne dit
de chaque image que des compteurs (`DownloadProgress`, `UpscaleProgress`) :
la grille demande qu'il nomme les images et dise lesquelles sont prêtes.

## Objectif

Sur desktop, pendant un run : à gauche le compteur géant de l'étape active,
sa barre, les cinq étapes en lignes et « Annuler » ; à droite la grille des
images du deck, qui se remplit au téléchargement et s'éclaircit à l'upscale.

## Hiérarchie des sources

1. Cette spec.
2. `refs/maquette/forge-2-desktop-flux.dc.html`, `#encours` (E3, E4).
3. Règles de lecture validées par Matéo le 2026-12-09 (FT-092) : un état non
   dessiné garde son comportement ; une décision livrée tient contre la
   maquette ; une fonction nouvelle a sa spec.
4. FT-014 (upscale déterminé), FT-069 (mélange de l'illustration), FT-091
   (charte), FT-092 (socle : `ForgeSize`, boutons, garde-fou d'échelle).

## Décision de Matéo (2026-12-09)

> « Écran En cours : la maquette entoure en orange « la carte en cours » dans
> la grille. Pendant l'upscale, le moteur ne donne qu'un pourcentage, pas
> l'image qu'il traite. J'entoure quand même une carte pendant l'upscale ? »
> — **« Non, pas pendant l'upscale »** : la grille montre les images
> terminées (nettes) et les autres (atténuées), sans contour orange. Le
> contour reste pendant le téléchargement.

## Périmètre

- **Desktop seulement** (`ForgePage`, `isWeb == false`, phase `running`). Le
  web large garde `RunSummaryBar` + `StepList` jusqu'au lot 8, le mobile son
  écran jusqu'au lot 7.
- **Partout** : le titre de l'étape 1 devient « Lecture de la decklist » (les
  trois maquettes, desktop, mobile et web, l'écrivent ainsi).
- **Domaine** : le pipeline nomme les images et dit lesquelles sont prêtes
  (événements ci-dessous). Aucun changement du résultat forgé.

## Contrat UI / copy / responsive

### Mise en page (fenêtre 960 × 680, barre de marque de 38 comprise)

- Marges du contenu : 22 en haut, 28 sur les côtés, 20 en bas (comme Repos).
- Colonne gauche fixe de **420**, gouttière **36**, colonne droite sur le
  reste.
- Colonne droite : la grille, centrée en hauteur.
- Sous **200** de large pour la colonne droite, elle disparaît (règle de
  Repos). Colonne gauche trop basse : elle défile.

### Colonne gauche, de haut en bas (espacement 18)

1. **Fichier** : icône fichier 16 + nom en mono 12, tous deux en `fg3`
   (`inputDisplayName`, donc « Decklist collée » pour un texte collé).
2. **Compteur** : nombre en Big Shoulders **96** (`ForgeSize.hero`), unité en
   Big Shoulders **44** (`ForgeSize.screen`), alignés sur la ligne de base,
   écart 10, couleur `fg1`. Jamais coupé ni replié : faute de place, le
   groupe rétrécit (charte, règle 7).
3. **Barre** : 6 de haut, fond `sf2`, remplissage `pr`, angles droits, 12
   sous le compteur. Indéterminée quand l'étape active n'a pas de fraction.
4. **Étapes** : filet `bd` au-dessus, puis cinq lignes de **38** séparées par
   un filet `bd`. Une ligne : icône 16 (colonne de 18), numéro sur deux
   chiffres en mono 12 `fg3` (colonne de 26), titre en 14, détail en mono 12
   `fg3` à droite, écart 8. Plus de barre par étape, plus de cadre ni de
   fond.

   | État | Icône | Titre |
   |------|-------|-------|
   | faite | coche cerclée `ok` | 400, `fg1` |
   | en cours | arc qui tourne `prt` | 700, `prt` |
   | à venir | cercle `bd` | 400, `fg3` |
   | sautée (non dessinée) | tiret `fg3` | 400, `fg3` |

   Le titre s'ellipse ; le détail ne se coupe jamais.
5. Espace libre.
6. **« Annuler »** : bouton secondaire de 32, aligné à gauche.

### Compteur de l'étape active

| Étape active | Nombre | Unité | Barre |
|--------------|--------|-------|-------|
| Téléchargement | `<faites> / <total>` | `images` | faites / total |
| Upscale | `<prêtes> / <total>` : images déjà upscalées (cache compris) sur toutes les images | `images` | (prêtes + part de l'image en cours) / total |
| Upscale, mélange de l'illustration (FT-069) | `<faites> / <total>` | `images` | faites / total |
| Mise en page du PDF, avec progression | `<faites> / <total>` | `images` | faites / total |
| Mise en page du PDF, sans progression | le dernier compteur reste | | indéterminée |
| Lecture, Résolution (non dessinées) | `<cartes>` de la decklist une fois lue, rien avant | `cartes` | fraction des lots de résolution, sinon indéterminée |

### Détail des étapes (desktop)

| Étape | À venir | En cours | Faite |
|-------|---------|----------|-------|
| 01 Lecture de la decklist | — | — | `19 lignes, 23 cartes` |
| 02 Résolution Scryfall | — | `83 cartes uniques, lot 1/2` (inchangé) | `18 trouvées, 1 introuvable` ; sans introuvable : `19 trouvées` |
| 03 Téléchargement | — | `7 depuis le cache` ; rien sans image du cache | `19 / 19 images` |
| 04 Upscale | `×2` ; rien si l'upscale est désactivé | `×2` ; pendant le mélange : `×2 · illustration 50 %` | comme en cours ; sautée : rien |
| 05 Mise en page du PDF | — | — | — |

Accords : `1 trouvée`, `2 trouvées` ; `1 introuvable`, `2 introuvables`.

### Grille (colonne droite)

Une vignette par **image** du run (une face de carte), dans l'ordre du
téléchargement. Rapport 63 : 88, angles de 4, écarts de 10 en largeur et 12
en hauteur, 5 colonnes dans la maquette (19 images).

| État de l'image | Rendu |
|-----------------|-------|
| à télécharger | vide, contour tireté `bd` de 1 |
| en cours de téléchargement | fond `sf2`, nom de la carte en mono 12 `fg3` centré (masqué sous 56 de large), contour `pr` de 2 décalé de 2 |
| téléchargée | l'image, opacité 1 |
| pendant l'upscale, pas encore upscalée | l'image, opacité 0,38, sans contour |
| pendant l'upscale, upscalée (cache ou moteur) | l'image, opacité 1 |
| upscale fini ou sauté, mélange, mise en page | l'image, opacité 1 |

Avant la fin de la résolution, la liste des images n'est pas connue : la
colonne droite est vide.

**Ajustement** : la grille ne défile pas et ne déborde pas. Le nombre de
colonnes est celui, **au moins 5**, qui donne les vignettes les plus larges
tout en tenant dans la largeur et la hauteur de la colonne ; à largeur égale,
le moins de colonnes. Les 19 images de la maquette à 960 × 680 donnent 5
colonnes.

### Copy figée

| Clé | Texte |
|-----|-------|
| étape 1 (desktop, web, mobile) | `Lecture de la decklist` |
| unités du compteur | `images`, `cartes` |
| résolution faite | `<n> trouvée(s)` / `<n> trouvée(s), <m> introuvable(s)` |
| téléchargement en cours | `<n> depuis le cache` |
| téléchargement fait | `<n> / <n> images` |
| upscale | `×2` / `×2 · illustration <p> %` |
| bouton | `Annuler` |

### Copy interdite

- « Parsing » dans un texte de l'application.
- Sur l'écran En cours desktop : le bandeau de résumé (`— N lignes, M
  cartes`, `×2 · <modèle>`).

## Invariants de cohérence

1. L'orange (`pr`) de l'écran En cours : la barre, et le contour de l'image
   en cours de téléchargement. `prt` : l'icône et le titre de l'étape en
   cours. Rien d'autre.
2. Aucun contour orange pendant l'upscale (décision de Matéo).
3. Une image n'est dite upscalée que si elle vient du cache d'upscale ou si
   son fichier de sortie existe : pas d'estimation.
4. Le résultat forgé (PDF, decklist) ne change pas ; l'annulation non plus.
5. Les tailles de texte sont celles de `ForgeSize`, sans exception (voir le
   Journal de pivot pour le nom de la vignette en cours).

## Hors scope

- Web et mobile (lots 8 et 7), sauf le titre de l'étape 1.
- Écran Terminé (lot 4).
- Aperçu « Original / Rendu », impression directe : specs à part.

## Critères d'acceptation

- [x] **AC-1 — Titre de l'étape 1.** « Lecture de la decklist » sur desktop,
  web et mobile ; « Parsing » n'apparaît plus dans `lib/`.
- [x] **AC-2 — Le pipeline nomme les images.** Après la résolution, un
  événement donne le nom de chaque image, dans l'ordre du téléchargement ;
  chaque progression de téléchargement porte le chemin de l'image obtenue ;
  la résolution donne le nombre de cartes trouvées.
- [x] **AC-3 — Le pipeline dit les images upscalées.** Le début de l'upscale
  donne les images reprises du cache ; pendant le run, un événement donne
  les images dont la sortie existe. Rien d'estimé.
- [x] **AC-4 — Compteur.** Le compteur et sa barre suivent le tableau
  « Compteur de l'étape active ».
- [x] **AC-5 — Étapes.** Cinq lignes de 38 sans cadre ni barre, états et
  détails des tableaux ci-dessus.
- [x] **AC-6 — Grille.** Une vignette par image, états du tableau ; contour
  orange sur l'image en cours de téléchargement seulement ; aucune vignette
  avant la fin de la résolution.
- [x] **AC-7 — Ajustement.** La grille tient dans sa colonne sans défiler ;
  5 colonnes pour 19 images à 960 × 680 ; plus de colonnes pour un grand
  deck ; colonne droite masquée sous 200 de large.
- [x] **AC-8 — Périmètre.** Le web large et le mobile gardent leur écran En
  cours (au titre de l'étape 1 près) ; « Annuler » annule comme avant.
- [x] **AC-9 — Qualité.** `dart format`, `flutter analyze` (aucune alerte
  nouvelle), `flutter test` (hors dette « Kill »), build macOS debug et build
  web ; garde-fou d'échelle étendu au nouvel écran ; captures E3 et E4,
  sombre et clair.

## Cible de convergence

### Architecture cible

- **Domaine** (`pipeline/forge_event.dart`, `forge_orchestrator.dart`) :
  - `ResolveCompleted.found` : nombre de cartes résolues.
  - `DownloadStarted(names)` : nouvel événement, un nom par image.
  - `DownloadProgress.path` : chemin de l'image numéro `done`.
  - `UpscaleStarted.ready` : index (ordre du téléchargement) des images
    reprises du cache d'upscale.
  - `UpscaleImagesReady(indexes)` : nouvel événement, cumulatif, émis quand
    de nouvelles sorties du moteur existent (`Workspace.exists`), relevées à
    chaque image comptée par le moteur.
- **État** (`forge_state.dart`) : `RunProgress` (images `RunImage(name,
  path, ready)`, compteur, fraction, cartes trouvées, images du cache,
  pourcentage de mélange), `ForgeState.run`.
- **Présentation** : `widgets/running_view.dart` (`RunningView`, fonctions
  pures `runCounter`, `runStepDetail`, `runTiles`, `fitRunGrid`) ; textes
  dans `formats.dart`. `StepProgress.detail` reste alimenté pour le web et
  le mobile.

### Reliquats / dépréciations

- `RunSummaryBar` et `StepList` ne servent plus à l'écran En cours desktop ;
  ils restent pour le web large (lot 8), Terminé (lot 4) et l'Aperçu.

## Scénarios BDD de cadrage

```gherkin
Scénario: le pipeline nomme les images
  Étant donné une decklist de trois cartes dont une recto-verso
  Quand je forge
  Alors DownloadStarted porte quatre noms, dans l'ordre du téléchargement
  Et chaque DownloadProgress porte le chemin de l'image obtenue
  Et ResolveCompleted.found vaut 3

Scénario: images reprises du cache d'upscale
  Étant donné deux images dont la première est dans le cache d'upscale
  Quand l'upscale démarre
  Alors UpscaleStarted.ready vaut {0}

Scénario: sortie du moteur relevée
  Étant donné deux images à upscaler
  Quand le moteur compte une image et que sa sortie existe
  Alors UpscaleImagesReady porte l'index de cette image

Scénario: compteur du téléchargement
  Étant donné un run à 11 images téléchargées sur 19
  Alors le compteur affiche « 11 / 19 » et « images »
  Et la barre est à 11/19

Scénario: grille pendant le téléchargement
  Étant donné un run à 11 images téléchargées sur 19
  Alors onze vignettes montrent leur image à pleine opacité
  Et la douzième porte le contour orange et le nom de sa carte
  Et les sept suivantes sont vides, en tireté

Scénario: grille pendant l'upscale
  Étant donné un upscale où 6 images sur 19 sont prêtes
  Alors six vignettes sont à pleine opacité et treize à 0,38
  Et aucune vignette ne porte de contour orange

Scénario: ajustement de la grille
  Étant donné une colonne droite de 448 × 600
  Alors 19 images tiennent sur 5 colonnes
  Et 100 images tiennent sans dépasser, sur plus de 5 colonnes
```

## Tests requis

- `test/features/forge/domain/forge_orchestrator_test.dart` : AC-2, AC-3.
- `test/features/forge/presentation/cubit/forge_cubit_test.dart` : état
  `run` au fil des événements (AC-4, AC-6).
- `test/features/forge/presentation/widgets/running_view_test.dart` :
  fonctions pures (compteur, détails, vignettes, ajustement) et écran
  (AC-4 à AC-7).
- `test/features/forge/presentation/forge_page_test.dart` : AC-8 (desktop
  recomposé, web inchangé, Annuler).
- `test/features/forge/presentation/formats_test.dart` : AC-1 et textes.
- Garde-fou `forge_scale_guard_test.dart` : `running_view.dart` ajouté.

## Arbitrages de l'agent (validés par Matéo le 2026-12-09)

La maquette ne dessine que deux instants (téléchargement à 11 / 19, upscale à
6 / 19). Le reste est arbitré ici :

1. **Image en cours de téléchargement** : la maquette la montre avec son
   image atténuée, or l'image n'est pas encore sur le disque. La vignette
   porte le contour orange et le **nom de la carte** sur fond `sf2` (le
   rendu que la maquette prévoit quand une image manque).
2. **Grand deck** : la grille ajoute des colonnes au lieu de défiler (100
   images : vignettes d'environ 31 de large), pour garder tout le deck sous
   les yeux.
3. **Lecture et Résolution** : compteur « 23 cartes », colonne droite vide.
4. **Détails d'étape non dessinés** : résolution en cours inchangée ;
   mélange « ×2 · illustration 50 % » ; rien quand aucune image ne vient du
   cache.
5. **Barre pendant l'upscale** : elle avance aussi dans l'image en cours
   (FT-014), au lieu de sauter d'image en image.
6. **Nom du modèle** : il n'apparaît plus pendant le run (la maquette retire
   le bandeau de résumé) ; il reste dans les Réglages.
7. **Images upscalées** : relevées sur le disque, donc la grille peut
   suivre le compteur avec une image de retard pendant un instant. Le moteur
   traite les images dans l'ordre de leurs noms de fichier, pas dans celui
   de la grille : les vignettes s'éclaircissent dans le désordre.

## Preuve du rouge (P3, 2026-12-09)

Trois fichiers neufs, 48 tests : `forge_run_images_test.dart` (5),
`forge_run_progress_test.dart` (9), `running_view_test.dart` (34). Avant le
code, aucun ne compile — l'API de la spec n'existe pas encore :

```text
$ flutter test test/features/forge/domain/forge_run_images_test.dart \
    test/features/forge/presentation/cubit/forge_run_progress_test.dart \
    test/features/forge/presentation/running_view_test.dart
Error: Method not found: 'RunProgress'.
Error: No named parameter with the name 'run'.
Error: Method not found: 'RunImage'.
Error: Undefined name 'RunningView'.
Error: Undefined name 'RunTileView'.
Error: Undefined name 'RunTileLook'.
Error: Method not found: 'fitRunGrid'.
Error: Member not found: 'ForgeKeys.runStep'.
Error: Member not found: 'runBar'.
Error: Member not found: 'runLeft'.
Error: The Dart compiler exited unexpectedly.
```

## Journal de pivot

| Date | Prévu | Fait | Où |
|------|-------|------|----|
| 2026-12-09 | Maquette E4 : contour orange sur l'image en cours d'upscale | Pas de contour pendant l'upscale (décision de Matéo : le moteur ne nomme pas l'image qu'il traite) | Ce lot |
| 2026-12-09 | FT-091, gel : « grille En cours à 8 colonnes » (ancienne maquette) | 5 colonnes au moins, selon la nouvelle maquette | Ce lot |
| 2026-12-09 | Spec, invariant 5 : nom de la carte en mono **10** dans la vignette en cours (maquette) | Mono **12** (`ForgeSize.caption`) : la charte n'a que cinq tailles et le garde-fou d'échelle les impose aux écrans recomposés (décision livrée, FT-091 / FT-092). Sous 56 de large (grand deck), le nom est masqué | `running_view.dart` |
| 2026-12-09 | « Annuler » : bouton secondaire de 32 | Variante `.flat` de la charte (32, fond transparent, texte 14), celle de « Réglages… » au Repos ; l'ancien bouton (36, texte 13) ne sert plus ici | `running_view.dart` |
| 2026-12-09 | Tests existants de l'orchestrateur comparés par égalité | Resynchronisés : `DownloadStarted` dans la séquence nominale, `path` des `DownloadProgress`, `ready` de `UpscaleStarted`, `found` de `ResolveCompleted` ; le test FT-014 ne lit plus que les `UpscaleProgress` (les sorties relevées s'intercalent) | `forge_orchestrator_test.dart` |
| 2026-12-09 | Tests de page desktop sur l'ancien écran En cours (bandeau de résumé, détail « PDF · 12 / 60 images ») | Réécrits sur l'écran recomposé ; « Parsing de la decklist » → « Lecture de la decklist » dans deux tests mobiles | `forge_page_test.dart`, `mobile_*_test.dart` |
| 2026-12-09 | Garde-fou de l'orange (FT-091, liste A) | `running_view.dart` ajouté : `prt` pour l'étape en cours, `pr` pour le contour de l'image en cours de téléchargement | `forge_tokens_guard_test.dart` |

## Validation finale / preuves

Relevé le 2026-12-09 sur `ft/maquette-forge`, après `0ed6e3d` ([NEW]).

```text
$ dart format --output=none --set-exit-if-changed lib test tool
Formatted 455 files (0 changed) in 2.25 seconds.

$ flutter analyze
134 issues found.      # 134 deprecated_member_use du SDK (import de
                       # package:flutter/material.dart) : les 131 d'avant le
                       # lot, plus un par fichier neuf (running_view.dart,
                       # son test, le banc de captures) ; ni erreur ni alerte

$ flutter test
01:41 +1657 -1: Some tests failed.
Failing: test/features/forge/data/process_upscale_runner_test.dart: AC-7 - Kill

$ flutter test test/features/forge/domain/forge_run_images_test.dart \
    test/features/forge/presentation/cubit/forge_run_progress_test.dart \
    test/features/forge/presentation/running_view_test.dart \
    test/features/forge/presentation/theme
00:04 +99: All tests passed!

$ flutter build macos --debug
✓ Built build/macos/Build/Products/Debug/proxyforge.app

$ flutter build web --no-web-resources-cdn --base-href /
✓ Built build/web
```

« Kill » : dette connue (délai dépassé dans la suite complète, échoue aussi
sur `main`), sans lien avec ce lot. La suite passe de 1 609 à 1 657 tests :
les 48 de ce lot.

**Essai du vrai moteur** (`upscayl-bin`, modèle `realesrgan-x4plus`, ×2,
quatre images de `refs/maquette/agrandir-img`, dossier temporaire) : une
sortie `.png` apparaît pour chaque image terminée, au moment où le moteur la
compte ou juste avant ; quatre images, quatre sorties relevées une à une,
code de sortie 0. C'est l'hypothèse sur laquelle repose `UpscaleImagesReady`.
Le moteur a traité les images dans l'ordre de leurs noms de fichier.

| AC | Preuve |
|----|--------|
| AC-1 | `running_view_test` AC-1 (deux tests) ; `mobile_formats_test`, `mobile_forge_page_test` |
| AC-2 | `forge_run_images_test` AC-2 (trois tests) ; `forge_run_progress_test` |
| AC-3 | `forge_run_images_test` AC-3 (deux tests) ; essai du vrai moteur |
| AC-4 | `running_view_test` « compteur » (quatre tests purs, deux d'écran) ; `forge_run_progress_test` |
| AC-5 | `running_view_test` « détail des étapes » (sept tests), « Cinq lignes de 38 », « en gras et en `prt` » |
| AC-6 | `running_view_test` « vignettes » (quatre tests purs, trois d'écran) ; captures [E3](../../refs/maquette/qa/ft096/e3-telechargement-dark.png), [E4](../../refs/maquette/qa/ft096/e4-upscale-light.png) |
| AC-7 | `running_view_test` « ajustement » (quatre tests purs, quatre d'écran) ; capture [100 images](../../refs/maquette/qa/ft096/cent-images-dark.png) |
| AC-8 | `running_view_test` « Annuler annule », « Le web large garde son écran » ; `forge_run_progress_test` « legacy step details » ; `mobile_forge_page_test` |
| AC-9 | relevé ci-dessus ; `forge_scale_guard_test` et `forge_tokens_guard_test` étendus ; six captures dans `refs/maquette/qa/ft096/` |

Captures : rendu du moteur Flutter par le banc
`tool/qa/ft096_en_cours_captures_test.dart` (960 × 680, sombre et clair),
comparées à E3 et E4 de la maquette : mêmes marges, colonne de 420, compteur,
barre, cinq lignes, grille de 5 colonnes, vignette en cours en orange (E3),
vignettes atténuées sans contour (E4). La fenêtre macOS réelle n'a pas été
capturée (pas de droit d'enregistrement d'écran pour l'agent) : le build
debug se construit, un run réel reste à voir par Matéo.

| Date | Verdict | Par | Réserves |
|------|---------|-----|----------|
| 2026-12-09 | **GO** (AC-1 à AC-9) | agent | Run réel dans la fenêtre non vu |

### Clôture (P7, 2026-12-09)

Matéo a validé les sept arbitrages (« Oui, lot 4 »). Lot suivant : FT-097,
Terminé desktop. Non fusionné dans main : la branche `ft/maquette-forge`
porte les lots à la suite.
