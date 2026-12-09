---
id: FT-097
title: "Recomposition Forge, lot 4 — écran Terminé desktop"
status: done
priority: high
assigned_to: "Matéo"
assigned_agent: "Claude"
depends_on: [FT-092, FT-095, FT-096]
evolves: "FT-012, FT-052, FT-054"
created: 2026-12-09
updated: 2026-12-09
started: 2026-12-09
completed: 2026-12-09
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-097 — Recomposition Forge, lot 4 : écran Terminé desktop

## Contexte

Quatrième lot de la maquette unique `refs/maquette/` (lots 1 à 3 : FT-092,
FT-095, FT-096). La page 2 (`forge-2-desktop-flux.dc.html`, section
`#termine`, plans **T1**, **T2** avertissements dépliés, **T3** decklist
copiée, sombre et clair) redessine l'écran Terminé :

> Héros : les planches produites. Une seule sortie : le PDF. Si des artworks
> ont été changés, la decklist mise à jour se copie ou s'enregistre d'ici.
> Les avertissements sont repliés par défaut.

Aujourd'hui l'écran empile le bandeau de résumé, une bannière verte (« Ouvrir
le PDF », « Nouvelle decklist », « Copier la decklist actualisée ») et le
panneau d'avertissements déplié.

## Décisions de Matéo (2026-12-09)

> « Aujourd'hui le bouton principal est « Ouvrir le PDF » (FT-012). La
> maquette met « Révéler dans le Finder » à sa place […]. Que fait-on ? » —
> **« Révéler + Ouvrir »** : « Révéler dans le Finder » en principal comme la
> maquette ; un clic sur une planche ouvre le PDF.

> « La maquette n'affiche la ligne « 1 artwork changé […] · Copier la
> decklist » que si des artworks ont été changés. Aujourd'hui (FT-052), le
> bouton de copie est toujours là. On suit la maquette ? » — **« Bouton
> toujours là »** : la phrase « N artwork(s) changé(s) … » s'ajoute seulement
> quand il y a eu des changements.

## Hiérarchie des sources

1. Cette spec.
2. `refs/maquette/forge-2-desktop-flux.dc.html`, `#termine` (T1, T2, T3).
3. Règles de lecture validées par Matéo le 2026-12-09 (FT-092).
4. FT-012 (Terminé), FT-052 (copie de la decklist), FT-054 (deux PDF),
   FT-017 (dernière feuille), FT-091 (charte), FT-092 (socle, planche).

## Périmètre

- **Desktop seulement** (`ForgePage`, `isWeb == false`, phase `done`). Le web
  large garde `RunSummaryBar` + `SuccessBanner` + `WarningsPanel` jusqu'au
  lot 8 ; le mobile son écran jusqu'au lot 7.
- Cubit : nombre d'artworks changés retenu au lancement de la forge ; action
  « Modifier la decklist ».
- Hors scope : « Enregistrer en .txt… » (fonction nouvelle, règle 3 : sa
  propre spec après la recomposition).

## Contrat UI / copy / responsive

### Mise en page (fenêtre 960 × 680, barre de marque de 38 comprise)

Colonne, espacement **16** ; marges 22 en haut, 28 à gauche, 20 en bas ; à
droite, chaque rangée garde 28 de marge.

1. **En-tête** (rangée, alignée en haut, écart 16)
   - à gauche, colonne d'écart 6 :
     - « Terminé » en 14 gras `ok`, précédé de l'icône coche cerclée 16 `ok` ;
     - le nombre de planches en Big Shoulders **44** `fg1` : `3 planches`
       (`1 planche`) ;
     - en mono 12 `fg3` : le nom du fichier en `fg1`, puis
       ` · <n> cartes · <taille>` (`22 cartes · 8 Mo`).
   - à droite : **« Révéler dans le Finder »** (« … l'Explorateur » sous
     Windows), primaire de 40, icône dossier ; puis « Nouvelle decklist »,
     secondaire de 40.
2. **Ligne decklist** (rangée, écart 12, centrée) : la phrase en 14 `fg3`
   quand des artworks ont été changés, puis le bouton secondaire de 32
   « Copier la decklist » avec l'icône copie. Sans changement : le bouton
   seul, aligné à gauche.
3. **Planches** : prend la hauteur restante ; planches en ligne, retour à la
   ligne, écart 16 en largeur et 14 en hauteur. Une planche : la feuille
   **232** de large en portrait (**328** de haut pour A4), la plus grande qui
   tient dans 232 × 328 (portrait) ou 328 × 232 (paysage) ; sous elle, à 6,
   la légende mono 12 `fg3` `p. <n>`. Trop de planches : la zone défile.
4. **Barre d'avertissements** (s'il y en a) : 42 de haut, fond `sf`, filet
   gauche de 3 `wa`, marge intérieure 12, écart 10 : icône alerte 16 `wa`,
   « Avertissements » 14 gras `fg1`, `(<n>)` mono 12 `fg3`, `— <résumé>` 14
   `fg3` (s'ellipse), espace, chevron 16 `fg3` (bas replié, haut déplié).

### Planche

- Le dessin de la planche du lot 1 (`SheetDrawing` : papier, cadre, traits
  de coupe, mires, barre CMJN), à la géométrie du PDF écrit.
- Chaque emplacement plein montre son image dans le rectangle de la carte ;
  un emplacement vide montre un tireté `pln` de 1, à 2 à l'intérieur.
- Une planche par **feuille** : la page recto de la feuille (les pages verso
  ne sont pas montrées). La légende est le numéro de cette page dans le PDF.
- Un clic sur une planche ouvre son PDF (curseur main au survol).
- Deux PDF (FT-054) : les planches du premier puis celles du second ; la
  légende devient `<recto-verso|recto> · p. <n>`.

### Avertissements dépliés (T2)

Un clic sur la barre déplie un panneau posé **au-dessus** d'elle (gauche et
droite à 28, bas à 62), fond `sf`, filet gauche de 3 `wa`, ombre `sh`.
Une rangée par avertissement, au moins 44 de haut, filet `bd` au-dessus,
marge 12, grille `190 | reste | auto`, écart 12 :

| Avertissement | Titre (14 gras) | Milieu (mono 12 `fg1`) | Note (14 `fg3`) |
|---------------|-----------------|-------------------------|------------------|
| ligne non reconnue | `Ligne non reconnue` | la ligne telle qu'écrite | `ligne <n> · ignorée` |
| carte introuvable | `Introuvable sur Scryfall` | `<nom> (<SET>) <numéro>`, ou le nom seul | `absente du PDF` |
| dernière feuille incomplète | `Dernière feuille incomplète` | — (texte FT-017 en 14 `fg3`) | — |
| upscale ignoré | `Upscale ignoré` | — (texte FT-006 en 14 `fg3`) | — |

Pied : « Modifier la decklist », secondaire de 32, aligné à droite, filet
`bd` au-dessus. Il ramène au Repos, decklist conservée, champ actif.
Un second clic sur la barre replie le panneau. Repliée par défaut.

### Copie de la decklist (T3)

Au clic : la decklist (réécrite avec les impressions choisies, FT-052) va
dans le presse-papiers ; le bouton devient « Decklist copiée » avec l'icône
coche pendant 2 s ; un toast de 40, fond `tip`, texte `tipFg` 14, icône coche
16, centré à 82 du bas, affiche « Decklist copiée — collez-la dans Moxfield,
Archidekt… » pendant 2 s.

### Copy figée

| Clé | Texte |
|-----|-------|
| statut | `Terminé` |
| héros | `<n> planche` / `<n> planches` |
| fichier | `<nom>.pdf · <n> cartes · <taille>` (`1 carte`) |
| primaire | `Révéler dans le Finder` / `Révéler dans l’Explorateur` |
| secondaire | `Nouvelle decklist` |
| phrase | `1 artwork changé : la decklist a été mise à jour.` / `<n> artworks changés : la decklist a été mise à jour.` |
| bouton | `Copier la decklist`, puis `Decklist copiée` |
| toast | `Decklist copiée — collez-la dans Moxfield, Archidekt…` |
| barre | `Avertissements`, `(<n>)`, `— <résumé>` |
| résumé | `1 ligne non reconnue`, `<n> lignes non reconnues`, `1 carte introuvable`, `<n> cartes introuvables`, `1 place libre`, `<n> places libres` (joints par `, `) |
| T2 | `Ligne non reconnue`, `ligne <n> · ignorée`, `Introuvable sur Scryfall`, `absente du PDF`, `Modifier la decklist` |
| légende | `p. <n>`, `recto-verso · p. <n>`, `recto · p. <n>` |

### Copy interdite (desktop, Terminé)

- « Ouvrir le PDF », « Copier la decklist actualisée », « Enregistrer en
  .txt… », le bandeau de résumé (`— N lignes, M cartes`, `×2 · <modèle>`).

## Invariants de cohérence

1. L'orange de Terminé : le bouton primaire. Rien d'autre (pas de cellule ni
   de planche orange).
2. Le PDF écrit, la decklist copiée et `<base>.decklist.txt` ne changent pas.
3. Les tailles de texte sont celles de `ForgeSize`.
4. Le web large et le mobile ne changent pas.

## Critères d'acceptation

- [x] **AC-1 — En-tête.** Statut, nombre de planches, ligne fichier, primaire
  « Révéler … » (40) qui révèle le PDF, « Nouvelle decklist » (40).
- [x] **AC-2 — Ligne decklist.** Bouton « Copier la decklist » toujours
  présent ; phrase seulement si des artworks ont été changés à l'Aperçu d'où
  la forge est partie ; le nombre est celui de l'Aperçu.
- [x] **AC-3 — Copie.** Presse-papiers, bouton « Decklist copiée » et toast
  pendant 2 s, puis retour à « Copier la decklist ».
- [x] **AC-4 — Planches.** Une par feuille (recto), 232 × 328 en A4
  portrait, images des emplacements, tireté des vides, légende `p. <n>` ;
  deux PDF : légendes préfixées ; clic : ouvre le bon PDF.
- [x] **AC-5 — Barre d'avertissements.** Absente sans avertissement ; 42 de
  haut, compte et résumé ; repliée par défaut.
- [x] **AC-6 — Avertissements dépliés.** Une rangée par avertissement selon
  le tableau ; « Modifier la decklist » ramène au Repos avec la decklist ;
  second clic : repli.
- [x] **AC-7 — Rien ne déborde** à 960 × 680, ni à 800 × 600 ; zone des
  planches qui défile quand elles ne tiennent pas.
- [x] **AC-8 — Périmètre.** Web large inchangé (`SuccessBanner`), mobile
  inchangé ; copy interdite absente du desktop.
- [x] **AC-9 — Qualité.** `dart format`, `flutter analyze` (aucune alerte
  nouvelle), `flutter test` (hors dette « Kill »), build macOS debug et build
  web ; garde-fous d'échelle et d'orange étendus ; captures T1, T2, T3,
  sombre et clair.

## Cible de convergence

- `ForgeState.changedArtworks` (int) : `preview.modifiedCount` au moment de
  « Forger », 0 depuis le Repos ; remis à 0 par une nouvelle decklist.
- `ForgeCubit.editDecklist()` : phase `idle`, decklist conservée, sortie et
  avertissements effacés.
- `widgets/done_view.dart` (`DoneView`, `DoneSheet`, `DoneWarnings`) ; textes
  dans `formats.dart` (`sheetsLabel`, `doneFileDetail`,
  `changedArtworksLabel`, `doneSheetCaption`, `warningsSummary` mis à jour).
- `SuccessBanner` et `WarningsPanel` restent pour le web large et l'Aperçu.

## Arbitrages de l'agent (validés par Matéo le 2026-12-09)

1. **Planches recto seulement** : une planche par feuille, les versos ne sont
   pas montrés.
2. **Deux PDF** : un seul en-tête (planches et cartes additionnées) ; la
   ligne fichier liste les deux noms ; les légendes portent le type de
   fichier ; « Révéler » montre le premier PDF dans son dossier.
3. **Introuvables sans numéro de ligne** : le pipeline ne connaît pas la
   ligne d'une carte introuvable ; la note dit `absente du PDF` seul, et le
   milieu donne la carte sans quantité.
4. **Dernière feuille incomplète, upscale ignoré** : rangées de même forme,
   le texte d'aujourd'hui au milieu.
5. **Résumé de la barre** : « carte(s) introuvable(s) » (maquette) au lieu de
   « introuvable(s) », aussi à l'Aperçu qui partage ce texte.
6. **Nombre d'artworks changés** : celui de l'Aperçu d'où « Forger » est
   parti ; forgé depuis le Repos, pas de phrase (le bouton reste).
7. **Beaucoup de planches** : la zone défile au lieu de couper (maquette :
   `overflow: hidden`).
8. **Aucun PDF écrit** (0 page) : « Révéler » inactif, aucune planche.

## Preuve du rouge (P3, 2026-12-09)

Un fichier neuf, `done_view_test.dart` (6 tests purs, 13 d'écran), et trois
tests du cubit dans `forge_cubit_test.dart`. Avant le code, rien ne
compile :

```text
$ flutter test test/features/forge/presentation/done_view_test.dart \
    test/features/forge/presentation/cubit/forge_cubit_test.dart
Error: Member not found: 'doneWarningsBar'.
Error: Member not found: 'ForgeKeys.doneSheet'.
Error: The getter 'changedArtworks' isn't defined for the type 'ForgeState'.
Error: Method not found: 'doneSheetCaption'.
Error: Method not found: 'changedArtworksLabel'.
Error: Undefined name 'DoneView'.
Error: Method not found: 'doneSheets'.
Error: The method 'editDecklist' isn't defined for the type 'ForgeCubit'.
Error: Error when reading 'lib/features/forge/presentation/widgets/done_view.dart': No such file or directory
Error: The Dart compiler exited unexpectedly.
```

## Journal de pivot

| Date | Prévu | Fait | Où |
|------|-------|------|----|
| 2026-12-09 | FT-012 : « Ouvrir le PDF » en primaire | « Révéler dans le Finder » en primaire, clic sur une planche pour ouvrir (décision de Matéo) | Ce lot |
| 2026-12-09 | Maquette : ligne de copie seulement si des artworks ont changé | Bouton toujours là, phrase conditionnelle (décision de Matéo) | Ce lot |
| 2026-12-09 | Maquette : « Enregistrer en .txt… » | Non livré (fonction nouvelle, règle 3) | — |
| 2026-12-09 | Garde-fou des couleurs (FT-091, liste B) | `done_view.dart` ajouté : le fond perdu d'une planche est la couleur de bordure imprimée (support physique) | `forge_tokens_guard_test.dart` |
| 2026-12-09 | Tests desktop de la bannière Terminé (C3, C4, FT-052, FT-095) | Rendus en web large (`_pumpState(isWeb: true)`), seul écran qui garde la bannière ; tests d'avertissements de Terminé réécrits sur les rangées dépliées ; résumé « carte(s) introuvable(s) » dans `formats_test` et l'Aperçu ; `web_seams_test` : le primaire « tout télécharger » est testé avec `isWeb: true`, la barre desktop remplace le panneau | `forge_page_test.dart`, `formats_test.dart`, `web_seams_test.dart` |
| 2026-12-09 | Libellé « Modifier la decklist » | Constante `doneEditDecklistLabel` (le mobile a déjà `editDecklistLabel`, mêmes mots) | `formats.dart` |

## Validation finale / preuves

Relevé le 2026-12-09 sur `ft/maquette-forge`, après `2ee1dd5` ([NEW]).

```text
$ dart format --output=none --set-exit-if-changed lib test tool
Formatted 458 files (0 changed) in 1.12 seconds.

$ flutter analyze
137 issues found.      # 137 deprecated_member_use du SDK (import de
                       # package:flutter/material.dart) : les 134 d'avant le
                       # lot, plus un par fichier neuf (done_view.dart, son
                       # test, le banc de captures) ; ni erreur ni alerte

$ flutter test
00:39 +1679 -1: Some tests failed.
Failing: test/features/forge/data/process_upscale_runner_test.dart: AC-7 - Kill

$ flutter build macos --debug
✓ Built build/macos/Build/Products/Debug/proxyforge.app

$ flutter build web --no-web-resources-cdn --base-href /
✓ Built build/web
```

« Kill » : dette connue (délai dépassé dans la suite complète, échoue aussi
sur `main`), sans lien avec ce lot. La suite passe de 1 657 à 1 679 tests :
les 22 de ce lot.

| AC | Preuve |
|----|--------|
| AC-1 | `done_view_test` « En-tête », « Windows », « Planches et ligne fichier » |
| AC-2 | `done_view_test` « Phrase et bouton », « Phrase des artworks changés » ; `forge_cubit_test` FT-097 AC-2 (deux tests) |
| AC-3 | `done_view_test` « Copier : presse-papiers, bouton et toast pendant 2 s » ; capture [T3](../../refs/maquette/qa/ft097/t3-copiee-dark.png) |
| AC-4 | `done_view_test` « Trois planches », « Un clic sur une planche ouvre son PDF », « Légendes », « Une planche par feuille », « Deux PDF » ; capture [T1](../../refs/maquette/qa/ft097/t1-dark.png) |
| AC-5 | `done_view_test` « Barre de 42, repliée » ; « Résumé » ; `forge_page_test` (Aperçu, résumé) |
| AC-6 | `done_view_test` « Dépliés », « Modifier la decklist » ; `forge_cubit_test` FT-097 AC-6 ; `forge_page_test` (rangées dépliées) ; capture [T2](../../refs/maquette/qa/ft097/t2-avertissements-light.png) |
| AC-7 | `done_view_test` « 800 × 600, et douze planches » |
| AC-8 | `done_view_test` « Copy interdite absente », « Le web large garde son écran Terminé », « Aucun PDF écrit » ; `web_seams_test` |
| AC-9 | relevé ci-dessus ; `forge_scale_guard_test`, `forge_tokens_guard_test` étendus ; six captures dans `refs/maquette/qa/ft097/` |

Captures : rendu du moteur Flutter par le banc
`tool/qa/ft097_termine_captures_test.dart` (960 × 680, sombre et clair),
comparées à T1, T2, T3 : mêmes marges, en-tête, ligne decklist, trois
planches A4 légendées (la troisième avec cinq places en tireté), barre de 42
à filet `wa`, panneau déplié au-dessus d'elle, toast centré. La fenêtre
macOS réelle n'a pas été capturée (pas de droit d'enregistrement d'écran
pour l'agent) : le build debug se construit, un run réel reste à voir par
Matéo.

| Date | Verdict | Par | Réserves |
|------|---------|-----|----------|
| 2026-12-09 | **GO** (AC-1 à AC-9) | agent | Run réel dans la fenêtre non vu |

### Clôture (P7, 2026-12-09)

Matéo a validé les huit arbitrages (« Oui, lot 5 »). Lot suivant : FT-098,
artworks et jetons desktop. Non fusionné dans main : la branche
`ft/maquette-forge` porte les lots à la suite.
