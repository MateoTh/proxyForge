---
id: FT-095
title: "Recomposition Forge, lot 2 — retrait de la sortie ZIP"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-092]
evolves: "FT-002, FT-006, FT-011, FT-012, FT-053"
created: 2026-12-09
updated: 2026-12-09
started: 2026-12-09
completed: 2026-12-09
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-095 : Recomposition Forge, lot 2 — retrait de la sortie ZIP

## Contexte

La maquette `refs/maquette/` (page 0, « Décisions ») tranche :

> **Une seule sortie : le PDF.** La sortie ZIP pour Proxxied est abandonnée.
> L'étape 5 s'appelle « Mise en page du PDF » ; « Sortie » et « Format de la
> face arrière » quittent les Réglages.

Matéo a validé l'enchaînement des lots le 2026-12-09 (« oui, enchaîne »).
Ce lot est le deuxième des huit de FT-092 § Contexte. Il **retire** ; il ne
recompose aucun écran : En cours, Terminé et Réglages gardent leur
composition actuelle, amputée du ZIP, jusqu'aux lots 3, 4 et 6.

Le ZIP est né avec le script de référence (`refs/proxyforge/proxyforge.py`,
étape 5 « duplique selon les quantités et zippe ») ; depuis FT-053 le PDF
seul est déjà la sortie par défaut. Le script reste la référence du parsing,
de la résolution et de l'upscale ; son étape 5 n'est plus portée.

## Périmètre

### Domaine

- `OutputKind` disparaît, avec `ForgeSettings.output` et
  `ForgeSettings.backSuffix`.
- Le port `ZipWriter`, `ZipPlanner`, `zip_naming.dart` et les modèles
  `ZipEntry` / `ZipResult` sont supprimés, ainsi que les événements
  `ZipStarted` et `ZipCompleted`.
- L'orchestrateur écrit `<base>.decklist.txt` (FT-019), puis le ou les PDF,
  sans condition. `ForgeRequest.zipBaseName` devient `baseName`.
- `SettingsCodec` n'écrit plus `output` ni `backSuffix`. À la lecture, un
  fichier qui les porte encore est lu sans erreur et ces deux clés sont
  ignorées — y compris `"output": "zip"` : la forge produit le PDF. La
  version du fichier reste 1.

### Données et composition

- `ArchiveZipWriter` et `WebZipWriter` sont supprimés ; les trois racines de
  composition (desktop, mobile, web) ne les câblent plus.
- `BrowserFileRevealer` ne connaît plus le type `.zip`.
- `archive` quitte les dépendances directes de `pubspec.yaml` (il n'est
  importé que par les deux écrivains).

### Présentation

- `ForgeStep.zip` devient `ForgeStep.pdf`. Son titre est **« Mise en page du
  PDF »** sur desktop, web et mobile (le mobile disait « Construction du
  PDF »). La sous-ligne « ZIP · N fichiers » de l'étape 5 disparaît, et
  `StepProgress.note` avec elle.
- État : `ZipOutcome` et `ForgeOutcome.zip` disparaissent ; le fichier à
  révéler est le premier PDF. Cubit : `setOutput`, `setBackSuffix`,
  `revealZip` et `downloadOutputs` disparaissent (le web télécharge par
  `downloadPdfs`) ; Terminé arrive à `PdfCompleted`.
- Réglages desktop (`SettingsPanel`) : le groupe « Sortie » (segmenté et
  note) et le groupe « Format de la face arrière » (champ Suffixe, aperçu du
  nom, note) sont retirés. Plus aucun contrôle n'est grisé « parce que la
  sortie est ZIP seule » ; les autres grisages (recto-verso désactivé, pas
  de deck) sont inchangés.
- Terminé desktop (`SuccessBanner`) : il reste le PDF seul (C3) et le plan
  scindé en deux PDF (C4). Les cas ZIP + PDF (C1) et ZIP seul (C2), et
  « Révéler le ZIP », disparaissent.
- Clés retirées : `ForgeKeys.suffixField`, `ForgeKeys.revealZip`.

## Copy

| Où | Avant | Après |
|----|-------|-------|
| Étape 5 (desktop, web) | Fichiers de sortie | Mise en page du PDF |
| Étape 5 (mobile) | Construction du PDF | Mise en page du PDF |
| Résumé du run | ×2 · PDF | ×2 |
| Résumé du run, avec modèle | ×2 · `<modèle>` · PDF | ×2 · `<modèle>` |
| Upscale ignoré (3 raisons) | …, le ZIP contient les images brutes | …, le PDF contient les images brutes |
| Carte introuvable (desktop) | `<Nom>` — carte ignorée dans le ZIP | `<Nom>` — carte ignorée |
| Échec d'écriture | Le ZIP n'a pas pu être écrit dans `<chemin>` : `<raison>`. | Le fichier `<chemin>` n'a pas pu être écrit : `<raison>`. |

**Copy interdite** dans l'application : « ZIP », « Proxxied », « Suffixe »,
« Format de la face arrière », « Fichiers de sortie », « Les deux »,
« PDF imprimable », « Sans PDF, les réglages d'impression ne s'appliquent
pas. », « Le ZIP garde les couleurs d'origine. ».

## Invariants

1. Forger produit toujours un PDF (ou deux, plan scindé FT-054) et la
   decklist imprimée ; jamais d'archive.
2. Aucun fichier Dart sous `lib/` ne contient « zip », quelle que soit la
   casse.
3. Un fichier de réglages écrit par une version précédente se relit ; tous
   les autres réglages qu'il porte sont conservés.
4. Les fichiers `.zip` déjà présents dans le dossier de sortie ne sont ni
   lus, ni modifiés, ni supprimés.

## Hors scope

- Recomposition de En cours (lot 3), Terminé (lot 4), Réglages (lot 6),
  mobile (lot 7), web (lot 8) ; le titre de l'étape 1 (« Lecture de la
  decklist » dans la maquette) suit le lot 3.
- `tool/package_windows.ps1` et `tool/fetch_engine.sh` : leurs `.zip` sont
  ceux du paquet Windows et du moteur, sans rapport.
- `refs/proxyforge/PORTAGE.md` et `proxyforge.py` : pièces d'origine, non
  réécrites.

## Critères d'acceptation

- [x] **AC-1 — Une seule sortie.** Un run complet émet, après l'upscale,
  `PdfStarted`, des `PdfProgress`, `PdfCompleted`, et rien d'autre ; le
  dossier de sortie reçoit `<base>.decklist.txt` et le ou les PDF, aucun
  `.zip`. Le cubit passe à Terminé sur `PdfCompleted`.
- [x] **AC-2 — Réglages sans sortie ni suffixe.** `ForgeSettings` n'a plus
  `output` ni `backSuffix` ; `SettingsCodec.encode` n'écrit pas ces clés ;
  `decode` d'un fichier qui porte `"output": "zip"` et `"backSuffix": "_b"`
  rend les réglages attendus pour toutes les autres clés.
- [x] **AC-3 — Panneau Réglages.** Onglet Deck : pas de groupe « Sortie ».
  Onglet Installation : pas de groupe « Format de la face arrière ». Aucun
  texte de la copy interdite.
- [x] **AC-4 — Étape 5.** `stepTitle` et `mobileStepTitle` de la dernière
  étape rendent « Mise en page du PDF » ; l'étape n'a pas de sous-ligne.
- [x] **AC-5 — Terminé.** La bannière affiche le PDF (C3) ou les deux PDF
  (C4), sans ligne ni bouton de ZIP ; sur le web, le primaire à plusieurs
  fichiers télécharge chaque PDF.
- [x] **AC-6 — Copy.** Les sept lignes du tableau § Copy.
- [x] **AC-7 — Aucun résidu.** Invariant 2 ; `pubspec.yaml` sans `archive`
  en dépendance directe ; les fichiers `archive_zip_writer.dart`,
  `web/web_zip_writer.dart`, `ports/zip_writer.dart`, `zip_planner.dart`,
  `zip_naming.dart`, `models/zip_entry.dart` n'existent plus.
- [x] **AC-8 — Zéro régression.** `dart format`, `flutter analyze` (pas de
  nouvelle alerte), `flutter test`, `flutter build macos --debug`,
  `flutter build web`.

## Scénarios BDD de cadrage

```gherkin
Feature: Le PDF est la seule sortie

  Scenario: AC-1 - Forger n'écrit que la decklist et le PDF
    Given une decklist de deux cartes résolues
    When le pipeline va au bout
    Then les événements de sortie sont PdfStarted, PdfProgress, PdfCompleted
    And aucun écrivain d'archive n'existe

  Scenario: AC-2 - un ancien fichier de réglages se relit
    Given un fichier de réglages avec "output": "zip" et "backSuffix": "_b"
    And le papier A3 et l'échelle ×4
    When l'application le lit
    Then le papier est A3 et l'échelle ×4
    And le fichier réécrit ne porte ni "output" ni "backSuffix"

  Scenario: AC-3 - les Réglages n'offrent plus le choix de la sortie
    Given le panneau Réglages ouvert sur l'onglet Deck
    Then aucun groupe « Sortie » n'est affiché
    When l'onglet Installation est ouvert
    Then aucun champ « Suffixe » n'est affiché

  Scenario: AC-4 - la cinquième étape met le PDF en page
    Then le titre de la dernière étape est « Mise en page du PDF »
    And il est le même sur mobile

  Scenario Outline: AC-6 - plus de ZIP dans les messages
    Then <message> ne contient pas « ZIP »

    Examples:
      | message                              |
      | l'upscale ignoré (moteur en échec)   |
      | l'upscale ignoré (moteur absent)     |
      | l'upscale ignoré (désactivé)         |
      | l'échec d'écriture                   |
      | le résumé du run                     |

  Scenario: AC-7 - aucun résidu dans le code
    Then aucun fichier Dart de lib ne contient « zip »
    And pubspec.yaml ne dépend plus d'archive
```

## Tests requis

- Nouveau `test/features/forge/zip_removed_test.dart` : AC-2 (codec),
  AC-4, AC-6, AC-7 — rouges avant P5.
- `forge_page_test` : AC-3 (panneau), AC-5 (bannière).
- Resynchronisés en P5 : `forge_orchestrator_test` et ses variantes (AC-1),
  `forge_cubit_test`, `formats_test`, `settings_codec_test`,
  `json_settings_store_test`, `web_writers_test`, `web_io_test`,
  `web_seams_test`, faux de `test/support/`.
- Supprimés avec leur sujet : `zip_planner_test`, `zip_naming_test`,
  `archive_zip_writer_test`, le groupe `WebZipWriter` de `web_writers_test`.

## Architecture cible

- `domain/` : `forge_orchestrator.dart` sans `_zip` ; `forge_event.dart`
  sans les deux événements ; `forge_request.dart` (`baseName`) ;
  `forge_settings.dart`, `print_settings.dart`, `settings_codec.dart`.
- `data/` : deux fichiers supprimés ; `browser_file_revealer.dart`.
- `app/` : `composition_root.dart`, `mobile_composition_root.dart`
  (`enforce` ne force plus que `skipUpscale`), `mobile_defaults.dart`,
  `web_composition_root.dart`.
- `presentation/` : `forge_state.dart`, `forge_cubit.dart`, `formats.dart`,
  `mobile_formats.dart`, `settings_panel.dart`, `success_banner.dart`,
  `step_list.dart`, `warnings_panel.dart`, `forge_page.dart`,
  `forge_keys.dart`.

## Arbitrages de l'agent (validés par Matéo le 2026-12-09)

La maquette ne les dessine pas ; ils sont posés ici plutôt qu'improvisés
dans le code.

1. **Anciens réglages** : `output` et `backSuffix` sont ignorés en silence,
   sans migration ni message.
2. **Résumé du run** : « · PDF » disparaît (une seule sortie : l'écrire
   n'apprend rien).
3. **Messages** : les trois réécritures « upscale ignoré », « carte
   ignorée » et « Le fichier … n'a pas pu être écrit » du tableau § Copy.
4. **Mobile** : l'étape s'appelle « Mise en page du PDF » dès ce lot (la
   page 6 de la maquette l'écrit ainsi).
5. **Dépendance** : `archive` est retirée des dépendances directes.

## Preuve du rouge (P3)

Dix échecs, aucun de compilation (les tests n'utilisent que l'API présente
avant et après). AC-1 se prouve en P5 par la resynchronisation de
`forge_orchestrator_test`.

```text
$ flutter test test/features/forge/zip_removed_test.dart \
    test/features/forge/presentation/forge_page_test.dart --plain-name FT-095
AC-2 - le fichier écrit ne porte ni output ni backSuffix [E]
  Expected: not contains 'output'
AC-2 - un ancien fichier se relit, ses autres réglages gardés [E]
  Expected: not contains 'output'
AC-4 - la dernière étape met le PDF en page [E]
  Expected: 'pdf'   Actual: 'zip'
AC-6 - upscale ignoré : le PDF contient les images brutes [E]
  Actual: 'Moteur d’upscale indisponible, le ZIP contient les images brutes '
AC-6 - échec d'écriture [E]
  Actual: 'Le ZIP n’a pas pu être écrit dans /out/deck.pdf : Disk full.'
AC-6 - résumé du run : échelle, puis modèle s'il est connu [E]
  Expected: '×2'   Actual: '×2 · PDF'
AC-7 - aucun fichier Dart de lib ne contient « zip » [E]
AC-7 - pubspec.yaml ne dépend plus d'archive [E]
  Actual: ['  archive: ^4.2.0']
AC-3 - Réglages : ni « Sortie » ni suffixe du verso [E]
  Actual: Found 1 widget with text "SORTIE"
AC-5 / AC-6 - Terminé : le PDF, sans ZIP nulle part [E]
  Actual: Found 1 widget with text containing .zip
00:00 +0 -10: Some tests failed.
```

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-12-09 | FT-002 / FT-006 / FT-011 / FT-012 : sortie ZIP d'images pour Proxxied, seule ou avec le PDF ; suffixe du verso paramétrable | Abandonnées (maquette page 0, « Une seule sortie : le PDF ») | Ce lot |
| 2026-12-09 | Spec : « Révéler » du PDF conservé | `ForgeCubit.revealPdf`, `ForgeKeys.revealPdf` et `SuccessBanner.onRevealPdf` retirés aussi : ils ne servaient qu'à la ligne PDF du cas C1 (ZIP + PDF). Le PDF s'ouvre (C3) ou son dossier se révèle (C4) | `success_banner.dart`, `forge_cubit.dart`, `forge_keys.dart`, tests |
| 2026-12-09 | Tests de domaine (designs, langue, illustration, Gatherer, orchestrateur) : l'image retenue se lisait dans les entrées du ZIP | Elle se lit dans le plan du PDF (`FakePdfWriter.images`). Les assertions sur les **noms** de fichiers du ZIP (« (perso …) », « (OTJ 272 FR) », « [n] », « (back) ») disparaissent avec le nommage | `test/support/orchestrator_fakes.dart`, cinq fichiers de test |
| 2026-12-09 | Conseil de remplissage de l'Aperçu absent « sans PDF » ; résumés mobiles composés avec le libellé de la sortie | Le conseil est toujours calculé ; les résumés mobiles écrivent « PDF » en dur (texte inchangé à l'écran) | `forge_cubit.dart`, `mobile_formats.dart` |
| 2026-12-09 | Invariant 2 lu au sens large (« Proxxied » aussi) | Deux commentaires de code citent encore Proxxied comme origine d'une cote (63 × 88 mm, 1 mm) : laissés, ce n'est pas un texte de l'application | — |

## Validation finale / preuves

Relevé le 2026-12-09 sur `ft/maquette-forge`, après `b769319` ([NEW]).

```text
$ dart format --output=none --set-exit-if-changed lib test tool
Formatted 450 files (0 changed) in 1.23 seconds.

$ flutter analyze
131 issues found.      # 131 deprecated_member_use du SDK, fichier par fichier
                       # les mêmes qu'avant le lot (579f208) ; ni erreur ni alerte

$ flutter test
00:39 +1609 -1: Some tests failed.
Failing: test/features/forge/data/process_upscale_runner_test.dart: AC-7 - Kill

$ flutter test test/features/forge/zip_removed_test.dart \
    test/features/forge/presentation/forge_page_test.dart --plain-name FT-095
00:00 +11: All tests passed!

$ flutter build macos --debug
✓ Built build/macos/Build/Products/Debug/proxyforge.app

$ flutter build web --no-web-resources-cdn --base-href /
✓ Built build/web
```

« Kill » : dette connue (délai dépassé dans la suite complète, échoue aussi
sur `main`), sans lien avec ce lot. La suite passe de 1 635 à 1 609 tests :
les tests du ZIP sont partis avec lui (`zip_planner_test`, `zip_naming_test`,
`archive_zip_writer_test`, groupe `WebZipWriter`, cas C1 / C2 de la bannière,
« ZIP seul » des Réglages et du cubit), onze tests FT-095 sont arrivés.

| AC | Preuve |
|----|--------|
| AC-1 | `forge_orchestrator_test` « FT-095 AC-1 - One output » ; `forge_cubit_test` « FT-095 AC-1 - Step 5 follows the PDF » |
| AC-2 | `zip_removed_test` AC-2 (deux tests) ; `settings_codec_test` |
| AC-3 | `forge_page_test` « AC-3 - Réglages : ni « Sortie » ni suffixe du verso » ; capture [Réglages](../../refs/maquette/qa/ft095/reglages-light.png) |
| AC-4 | `zip_removed_test` AC-4 ; `mobile_forge_page_test` ; capture [En cours](../../refs/maquette/qa/ft095/en-cours-light.png) |
| AC-5 | `forge_page_test` « AC-5 / AC-6 - Terminé » ; `web_seams_test` (C4 sur le web) ; capture [Terminé](../../refs/maquette/qa/ft095/termine-light.png) |
| AC-6 | `zip_removed_test` AC-6 (trois tests) ; `forge_page_test` |
| AC-7 | `zip_removed_test` AC-7 (deux tests) |
| AC-8 | relevé ci-dessus |

Captures : rendu du moteur Flutter par le banc `tool/qa/ft091_desktop_captures_test.dart`
(sombre et clair), rangées dans `refs/maquette/qa/ft095/`. La fenêtre macOS
réelle n'a pas été capturée (pas de droit d'enregistrement d'écran pour
l'agent) : le build debug se construit, son lancement reste à voir par Matéo.

| Date | Verdict | Par | Réserves |
|------|---------|-----|----------|
| 2026-12-09 | **GO** (AC-1 à AC-8) | agent | Fenêtre réelle non vue |

### Clôture (P7, 2026-12-09)

Matéo a validé les cinq arbitrages (« Oui, tout valider »). Lot suivant :
FT-096, En cours desktop. Non fusionné dans main : la branche
`ft/maquette-forge` porte les lots à la suite.
