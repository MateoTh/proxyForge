---
id: FT-012
title: "UI d'impression — Réglages Sortie + Impression, étape « Fichiers de sortie », Terminé à deux fichiers, Ouvrir le PDF, image de dos"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-010, FT-011]
evolves: "FT-002 (Réglages, étape 5, bannière Terminé)"
created: 2026-09-08
updated: 2026-09-08
started: 2026-09-08
completed: 2026-09-08
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-012 : UI d'impression

## Contexte

FT-010 et FT-011 produisent le PDF ; rien n'est encore réglable ni visible
dans l'app (bannière : ZIP seul). Ce chantier livre l'interface, sur la
maquette Claude Design du 2026-09-08 (`refs/impression/`), 13 artboards : A1/A2
Réglages, B En cours, C1/C2/C3 Terminé, D composants.

## Objectif

Régler la sortie (ZIP / PDF / les deux) et l'impression (papier, fond perdu,
recto-verso, traits, image de dos) dans le panneau Réglages, avec l'indication
calculée « N × M → K cartes par feuille · orientation » ; suivre la sortie PDF
dans l'étape 5 renommée ; montrer les deux fichiers à Terminé, ouvrir le PDF.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec | `specs/done/FT-012-print-ui.md` | Source de vérité |
| 2 | Décisions produit | 2026-09-08 (7 arbitrages FT-010, sortie réglable) | Intention |
| 3 | Maquette | `refs/impression/maquette/proxyforge-impression.dc.html` | **figée** ; le source HTML fait foi |
| 4 | Prompt | `refs/proxyforge/PROMPT-CLAUDE-DESIGN-impression.md` | intention design ; la maquette prime en cas d'écart |

## Référence design canonique

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| Réglages — défauts | 960 × 680 | artboards `a1-light` / `a1-dark` | copy, ordre, dimensions, états |
| Réglages — variante (PDF seul, A4 3 mm, recto-verso désactivé) | 960 × 680 | `a2-light` / `a2-dark` | états grisés |
| En cours — étape 5 | 960 × 680 | `b-light` / `b-dark` | titre, détail, sous-ligne ZIP |
| Terminé — ZIP + PDF / ZIP seul / PDF seul | 960 × 680 | `c1-*` / `c2-*` / `c3-*` | bannière |
| Composants | — | `d-composants` | segmenté, indication, image de dos, ligne de fichier |

## Contrat UI / copy / responsive

| Flux / écran | Titres / copy figés | Blocs / ordre | Composants partagés | Notes |
|--------------|---------------------|---------------|---------------------|-------|
| Réglages | sections dans l'ordre : **Sortie**, **Impression**, puis les sections existantes « Format de la face arrière », « Cache », « Upscayl », « Dossier de sortie » ; la note « Fond perdu (bleed) » **disparaît** | panneau 400 px existant, sections séparées par un trait `hl`, gap 10 dans une section | titres 13/600 `fg1`, libellés 13 `fg3`, aides 13 `fg3` line-height 1.45 | la maquette place Sortie / Impression en **tête** (le prompt les mettait à la place de la note) — maquette retenue |
| Sortie | segmenté pleine largeur `ZIP Proxxied` · `PDF imprimable` · `Les deux` ; aide « Le ZIP s’importe dans Proxxied ; le PDF s’imprime à 100 % sans autre outil. » | | `ForgeSegmented` (nouveau, cf. D) | défaut Les deux |
| Impression | libellé de section « Impression » ; **grisée** (opacité .4, inerte) si Sortie = ZIP Proxxied | rangées : Papier · Fond perdu · indication · Recto-verso · aide · Traits de coupe · aide · Image de dos · aide | | |
| Papier | menu h 32 largeur 130, `A4` / `A3` / `Letter` / `Tabloid`, chevron | | même gabarit que le menu Modèle | défaut A3 |
| Fond perdu | segmenté `0` · `1` · `2` · `3 mm` | | `ForgeSegmented` | défaut 1 |
| Indication | mono 13 `fg3` : `6 × 3 → 18 cartes par feuille · paysage` ; recalculée à chaque changement de papier / fond perdu ; `portrait` / `paysage` | sous Fond perdu | `PrintPlanner.grid` | |
| Recto-verso | segmenté `Désactivé` · `Bord long` · `court` ; aide « Désactivé : le verso occupe l’emplacement suivant. Bord long / court : le pli de votre imprimante en recto-verso. » | | | défaut Bord long ; « court » = bord court (libellé de la maquette, l'aide l'explicite) |
| Traits de coupe | segmenté `Au verso` · `Deux faces` · `Aucun` ; aide « Au verso : recto propre, on découpe côté dos. » | | | défaut Au verso |
| Image de dos | libellé « Image de dos » ; sans image : bouton secondaire h 32 icône image « Choisir… » + aide « Aucune — les emplacements sans verso restent vides. » ; avec image : vignette 28 × 39 (radius 4, fond `sf2`, bord `bd`, image du fichier) + nom de fichier mono 12 `fg3` + croix 12 dans 24 × 24 `fg4` ; **grisée** (opacité .4, inerte) si Recto-verso = Désactivé, aide alors « Sans recto-verso, aucun verso n’est imprimé. » | | | |
| Résumé de run | méta droite `×2 · upscayl-standard-4x · ZIP + PDF` / `· ZIP` / `· PDF` | | `RunSummaryBar` | nouveau suffixe |
| En cours — étape 5 | titre **« Fichiers de sortie »** ; détail mono `PDF · 12 / 60 images` + barre ; **sous-ligne** mono 12 `fg3` avec coche 14 `ok` : `ZIP · 71 fichiers` quand le ZIP est écrit et le PDF en cours | sous la barre, gap 10 | `StepList` | pendant le ZIP : détail vide |
| Terminé — deux fichiers (C1) | ligne ZIP : icône `package` 20 `ok`, `deck-test.zip` mono 15/500, `— 71 fichiers, 412 Mo`, bouton secondaire h 32 « Révéler » ; trait `hl` ; ligne PDF : icône `printer` 20, `deck-test.pdf`, `— 4 feuilles · A3 · recto-verso, 9,5 Mo`, « Révéler » ; ligne basse : **dossier de sortie** mono 12 `fg3` ellipse + primaire h 36 icône printer **« Ouvrir le PDF »** + secondaire « Nouvelle decklist » | bannière `ok`/`okbg` radius 12, padding 16/20, gap 12 | `SuccessBanner` | |
| Terminé — ZIP seul (C2) | inchangé FT-002 : icône package 24, nom, détail, **chemin du ZIP**, primaire « Révéler dans le Finder / l’Explorateur », « Nouvelle decklist » | | | |
| Terminé — PDF seul (C3) | icône printer 24, `deck-test.pdf`, détail PDF, **chemin du PDF**, primaire « Ouvrir le PDF », « Nouvelle decklist » | | | |
| Détail PDF | `— N feuilles · <Papier> · recto-verso, <poids>` ; sans recto-verso : `— N feuilles · <Papier>, <poids>` ; `1 feuille` au singulier ; feuilles = pages / 2 en recto-verso (arrondi sup.), pages sinon ; poids via `formatBytes` (arrondi au Mo : la maquette écrit 9,5 Mo, l'app écrira 10 Mo — convention FT-002) | | | |

### Copy interdite

| Libellé à proscrire | Pourquoi | Libellé retenu |
|---------------------|----------|----------------|
| « Construction du ZIP » | l'étape produit désormais un ou deux fichiers | « Fichiers de sortie » |
| « Les images Scryfall sont sans bleed ; utiliser le réglage de bleed côté Proxxied. » | faux depuis FT-010 | section Impression |
| « Bord court » | la maquette écrit « court » | « court » |

## Invariants de cohérence

- Un seul composant segmenté (`ForgeSegmented`) pour Sortie, Fond perdu, Recto-verso, Traits : sélection `prbg`/`prt` + coche 14, séparateurs `bd`, h 32, radius 8 ; grisé = `Opacity(.4)` + `IgnorePointer`.
- L'indication est **toujours** calculée par `PrintPlanner.grid`, jamais une table.
- Les réglages d'impression ne changent pas le pipeline en cours : le panneau est fermé en `running` (FT-002).
- Terminé montre exactement les fichiers produits ; « Ouvrir le PDF » n'existe que s'il y a un PDF.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve |
|--------|--------------|--------|---------------------|--------|
| `OutputKind` | `zip` | | Impression grisée ; résumé `· ZIP` ; Terminé C2 | AC-1, AC-3 |
| `OutputKind` | `pdf` | | résumé `· PDF` ; Terminé C3 | AC-1, AC-3 |
| `OutputKind` | `both` | défaut | résumé `· ZIP + PDF` ; Terminé C1 | AC-1, AC-3 |
| `Duplex` | `off` | | Image de dos grisée, aide « Sans recto-verso… » ; détail PDF sans « recto-verso », feuilles = pages | AC-1, AC-3 |
| `Duplex` | `longEdge` / `shortEdge` | | segments « Bord long » / « court » ; détail PDF « · recto-verso », feuilles = ⌈pages / 2⌉ | AC-1, AC-3 |
| `PrintSettings.backImagePath` | `null` | | bouton « Choisir… » + aide « Aucune — … » | AC-1 |
| `PrintSettings.backImagePath` | chemin | | vignette + nom de fichier + croix (efface) | AC-1 |
| `PathPicker` | `pickImage()` | `null` | annulé : réglage inchangé | AC-4 |
| `FileRevealer` | `open(path)` | macOS | `open <path>` ; Windows `explorer <path>` ; autre = macOS | AC-5 |
| `StepProgress` | `note` | `''` / `ZIP · 71 fichiers` | sous-ligne de l'étape 5 ; posée à `ZipCompleted` quand un PDF est attendu, effacée à la fin | AC-2 |
| `PdfOutcome` | `paper`, `duplex` | libellé du papier et recto-verso du réglage **au lancement** | pour le détail PDF | AC-3 |
| Bannière | `zip != null && pdf != null` | | C1 : deux lignes, dossier, « Ouvrir le PDF » | AC-3 |
| Bannière | `zip != null && pdf == null` | | C2 | AC-3 |
| Bannière | `zip == null && pdf != null` | | C3 | AC-3 |
| Bannière | `pdf.pageCount == 0` | | ligne PDF `— 0 feuille …` : aucune carte imprimable ; « Ouvrir le PDF » désactivé (pas de fichier) | AC-3 |

## Persistance / offline

`N/A` — réglages en mémoire pour la session (FT-002).

## Critères d'acceptation

- [x] AC-1 Réglages : panneau ouvert → sections dans l'ordre Sortie, Impression, Format de la face arrière, Cache, Upscayl, Dossier de sortie ; « Fond perdu (bleed) » absent ; copy de A1 présente (segments, aides, indication `6 × 3 → 18 cartes par feuille · paysage`) ; « 3 mm » → `4 × 4 → 16 cartes par feuille · portrait` ; « Désactivé » → aide « Sans recto-verso, aucun verso n’est imprimé. » et Image de dos grisée ; « ZIP Proxxied » → Impression grisée et inerte ; image de dos choisie → nom de fichier + croix, la croix efface.
- [x] AC-2 En cours : étape 5 « Fichiers de sortie », détail `PDF · 12 / 60 images`, barre, sous-ligne `ZIP · 71 fichiers` ; résumé `×2 · upscayl-standard-4x · ZIP + PDF`.
- [x] AC-3 Terminé : C1 (deux lignes, `— 4 feuilles · A3 · recto-verso, 52 Mo`, dossier `/out`, deux « Révéler », « Ouvrir le PDF », « Nouvelle decklist », pas de « Révéler dans le Finder ») ; C2 identique à FT-002 ; C3 (« Ouvrir le PDF », chemin du PDF) ; « Révéler » ZIP / PDF et « Ouvrir le PDF » appellent le Cubit.
- [x] AC-4 Cubit : `setPaper/setBleed/setDuplex/setCutMarks` ; `chooseBackImage` via `PathPicker.pickImage` (annulé → inchangé) ; `clearBackImage` ; `ZipCompleted` avec PDF attendu → `steps[4].note == 'ZIP · 71 fichiers'`, phase `running` ; `PdfCompleted` → `PdfOutcome(paper 'A3', duplex true)` ; `revealZip` / `revealPdf` → `reveal(path)` ; `openPdf` → `open(path)`.
- [x] AC-5 Données : `ProcessFileRevealer.open` → `open <path>` (macOS), `explorer <path>` (Windows) ; `FilePickerPathPicker.pickImage` filtre les images.
- [x] AC-6 Formats : `outputLabel`, `settingsSummary` suffixé, `gridIndication`, `pdfOutcomeDetail` (pluriel, recto-verso, singulier), `zipNote`, `stepTitle(zip)`.
- [x] AC-7 Captures A1, A2, B, C1, C3 clair + sombre comparées à la maquette (QA).

## Cible de convergence

### Architecture cible

```
lib/features/forge/
├── domain/ports/pickers.dart          # PathPicker.pickImage()
├── domain/ports/file_revealer.dart    # FileRevealer.open(path)
├── data/file_picker_pickers.dart      # pickImage (FileType.image)
├── data/process_file_revealer.dart    # open
├── presentation/
│   ├── cubit/forge_state.dart         # StepProgress.note ; PdfOutcome{paper, duplex, sheets}
│   ├── cubit/forge_cubit.dart         # setPaper/Bleed/Duplex/CutMarks, chooseBackImage, clearBackImage, revealZip/Pdf, openPdf, note
│   ├── formats.dart                   # outputLabel, gridIndication, pdfOutcomeDetail, zipNote, aides
│   ├── forge_keys.dart                # segment(value), paperMenu, backImageButton, backImageClear, revealZip, revealPdf, openPdf
│   ├── theme/forge_icons.dart         # printer, image
│   └── widgets/
│       ├── forge_segmented.dart       # ForgeSegmented<T> (D)
│       ├── settings_panel.dart        # sections Sortie + Impression, note supprimée
│       ├── step_list.dart             # sous-ligne note
│       ├── run_summary.dart           # suffixe sortie
│       └── success_banner.dart        # C1 / C2 / C3
```

### Reliquats / dépréciations

- Note « Fond perdu (bleed) » supprimée (FT-002).
- Dettes FT-011 levées : bannière sans ZIP maquettée, titre de l'étape 5.

## Précédents réutilisés

| Mécanisme | Précédent (fichier:lignes) | Réutilisé tel quel / étendu / aucun |
|-----------|----------------------------|--------------------------------------|
| Segmenté Échelle | `SettingsRow._ScaleSegmented` (FT-002) | même gabarit, généralisé en `ForgeSegmented<T>` (le segmenté Échelle reste tel quel — dette d'unification) |
| Menu Modèle | `SettingsRow._ModelMenu` | même gabarit pour Papier (largeur 130) |
| Rangée de réglage, aides, titres de section | `SettingsPanel` (FT-002) | tels quels |
| Ligne d'étape, barre | `StepList` (FT-002) | étendu d'une sous-ligne |
| Bannière | `SuccessBanner` (FT-002 / FT-011) | réécrite en trois variantes |
| `reveal` via `Process.run` | `ProcessFileRevealer` (FT-002) | étendu de `open` |
| Sélecteur de fichier | `FilePickerPathPicker.pickFile` | étendu de `pickImage` |

## Scénarios BDD de cadrage

```gherkin
Feature: Réglages d'impression
  Scenario: AC-1 - Defaults match artboard A1
    When the settings panel opens
    Then Sortie precedes Format de la face arrière, "Fond perdu (bleed)" is gone
    And "6 × 3 → 18 cartes par feuille · paysage" is shown
  Scenario: AC-1 - The indication follows paper and bleed
    When "3 mm" is tapped Then "4 × 4 → 16 cartes par feuille · portrait"
  Scenario: AC-1 - Disabled states (artboard A2)
    When "Désactivé" is tapped Then the back-image row is at opacity .4 with "Sans recto-verso, aucun verso n’est imprimé."
    When "ZIP Proxxied" is tapped Then the Impression section is at opacity .4 and tapping "2" changes nothing
  Scenario: AC-1 - A chosen back image shows its name and can be cleared

Feature: Étape 5 (artboard B)
  Scenario: AC-2 - Title, detail, bar and ZIP note

Feature: Terminé (artboards C1 / C2 / C3)
  Scenario: AC-3 - Two files
  Scenario: AC-3 - ZIP only is FT-002
  Scenario: AC-3 - PDF only opens the PDF

Feature: Cubit
  Scenario: AC-4 - Print setters, back image, reveal and open
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `settings_panel.dart`, `forge_segmented.dart` | widget | `forge_page_test.dart` | AC-1 ×4 |
| `step_list.dart`, `run_summary.dart` | widget | `forge_page_test.dart` | AC-2 ×1 |
| `success_banner.dart` | widget | `forge_page_test.dart` | AC-3 ×3 |
| `forge_cubit.dart`, `forge_state.dart` | Cubit | `forge_cubit_test.dart` | AC-4 ×4 |
| `process_file_revealer.dart` | données | `process_file_revealer_test.dart` | AC-5 ×2 |
| `formats.dart` | unitaire | `formats_test.dart` | AC-6 ×5 |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests | Code | Preuves |
|----|------------|---------------|-------|------|---------|
| 1 | Réglages | ×4 | `forge_page_test` | `settings_panel`, `forge_segmented`, Cubit | QA GO + captures A1/A2 |
| 2 | Étape 5, résumé | ×1 | `forge_page_test` | `step_list`, `run_summary`, `formats` | QA GO + capture B |
| 3 | Terminé | ×3 | `forge_page_test` | `success_banner` | QA GO + captures C1/C3 |
| 4 | — | ×1 | `forge_cubit_test` | Cubit, state | QA GO |
| 5 | — | — | `process_file_revealer_test` | données | QA GO |
| 6 | — | — | `formats_test` | `formats.dart` | QA GO |
| 7 | tous | — | captures | — | QA GO |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|------------------|------------------------|
| 2026-09-08 | Prompt : Sortie / Impression à la place de la note « Fond perdu » | en **tête** du panneau (maquette) | contrat UI |
| 2026-09-08 | Prompt : « Bord court » | « court » (maquette, largeur du segmenté) | copy |
| 2026-09-08 | Prompt : « 4 feuilles » pour 4 pages | feuilles = ⌈pages / 2⌉ en recto-verso (une feuille porte un recto et un verso) | détail PDF |
| 2026-09-08 (soir) | Maquette A1 : « Au verso » sélectionné par défaut | défaut **« Deux faces »** : l'utilisateur a généré un PDF et n'a pas trouvé de traits au recto, où il coupe ; l'artboard A1 diffère donc sur le segment sélectionné (écart consigné) | `PrintSettings`, test des défauts |
| 2026-09-09 | Trois segments « Au verso · Deux faces · Aucun », défaut « Deux faces » | **quatre** segments « Recto · Verso · Les deux · Aucun », défaut **« Recto »** (l'utilisateur coupe côté image et ne veut rien au verso) ; libellés raccourcis pour tenir dans la rangée ; aide « Recto : on découpe côté image. Verso : … » | `CutMarks.front`, formats, panneau |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| Segmenté Échelle non unifié avec `ForgeSegmented` | rendu identique | refactor à la prochaine retouche de `SettingsRow` | |
| Réglage d'orientation absent (A3 → 6 × 3 paysage) | indication visible dans le panneau | si l'usage le réclame : segment « auto / portrait / paysage » | |
| Icônes Lucide (`printer`, `image`) remplacées par Material outlined | `ForgeIcons` centralisé | dette FT-002 | |
| Segments Traits de coupe à padding 6 (maquette 8/10) | libellé entier, mesuré | si la fonte change | |

## Validation finale / preuves

- [x] `dart format .`
- [x] `flutter analyze`
- [x] `flutter test`
- [x] Design canonique figé (`refs/impression/`)
- [x] QA exécutée (captures)

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-08 | GO | aucun — 7/7 ACs, 224 tests verts (+16 : 8 page, 4 Cubit, 4 formats ; révélateur étendu), build macOS vert, 10 captures A1/A2/B/C1/C3 clair + sombre comparées à la maquette | `fd43ada` |

### Preuves collées

```
$ dart format .
Formatted 122 files (0 changed) in 0.25 seconds.
$ flutter analyze
No issues found! (ran in 3.3s)
$ flutter test
00:05 +224: All tests passed!
$ flutter build macos --debug
✓ Built build/macos/Build/Products/Debug/proxyforge.app
```

Captures (harnais jetable `plans/print-ui/capture_test.dart`, vraies polices
Inter / Menlo / Material Icons, 960 × 680, macOS, clair + sombre) : A1
défauts, A2 variante (PDF seul, A4 3 mm, recto-verso désactivé → Image de dos
grisée et aide « Sans recto-verso… »), B (étape 5 « Fichiers de sortie »,
`PDF · 12 / 60 images`, barre, sous-ligne `✓ ZIP · 71 fichiers`), C1 (deux
lignes, dossier, « Ouvrir le PDF »), C3 (PDF seul). Comparées à
`refs/impression/maquette/proxyforge-impression.dc.html`.

Trois défauts vus aux captures et corrigés (`[FIX]`) : segment sélectionné de
Sortie à largeur naturelle (la maquette fait `flex:1` sur les autres) ; les
contrôles de rangée gardent leur taille naturelle, le libellé prend le reste
(un `Flexible` partageait la ligne à parts égales et réduisait les segmentés) ;
méta du résumé de run jamais tronquée. Mesures en vraies polices : « Traits de
coupe » 109 px pour un segmenté de 230 px (padding 6 au lieu des 8 de la
maquette : Inter mesure ~8 px de plus dans Flutter — écart consigné).

**Non vérifié** : le `flutter run` réel (ouverture du PDF par `open`,
sélecteur d'image de dos via `file_picker`) — à faire par l'utilisateur.

## Hors scope

- Aperçu de la première feuille ; format personnalisé ; orientation forcée ; persistance des réglages entre sessions.

## Artefacts temporaires

- `plans/print-ui/` : gitignored (captures).
