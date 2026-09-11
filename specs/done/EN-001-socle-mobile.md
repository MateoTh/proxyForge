---
id: EN-001
title: "Socle mobile — plateformes iOS / Android, racine de composition mobile, port de partage"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [EN-000, FT-043]
created: 2026-09-11
updated: 2026-09-11
started: 2026-09-11
completed: 2026-09-11
sdd_pipeline: proxyforge-sdd
phase: P7
---

# EN-001 : Socle mobile

## Contexte

Décision utilisateur du 2026-09-11 : porter proxyforge sur iPhone et Android
dans la **même base de code** (branche `ft/mobile`, maquette canonique
`refs/mobile/`). Le domaine (`lib/features/forge/domain/`) et l'essentiel de
`data/` (Scryfall, cache disque, écrivain PDF maison, écriture texte, dos
intégrés) n'ont aucune dépendance desktop et tournent tels quels sur mobile.
Ce qui est propre au desktop se concentre dans une seule racine de
composition ([lib/app/composition_root.dart](../../lib/app/composition_root.dart)) :
lanceur de processus d'upscale, espace de travail temporaire, détection du
moteur embarqué, révélation Finder / Explorateur, glisser-déposer.

Arbitrages utilisateur du 2026-09-11, qui cadrent tout le chantier mobile :

| Sujet | Décision |
|-------|----------|
| Upscale | **Aucun** sur mobile (le moteur ne tourne pas sur un téléphone) ; `skipUpscale` forcé, `UpscaleSkipReason.skippedByUser` (FT-043) |
| ZIP Proxxied | **Retiré** sur mobile : PDF seul ; la **decklist réécrite** (impressions choisies à l'Aperçu) reste récupérable en texte |
| Partage | `share_plus` (nouvelle dépendance, **acceptée**) ; pas de package `printing` : la feuille de partage iOS / Android propose déjà l'impression |
| Dossier de sortie | Documents de l'application (`getApplicationDocumentsDirectory()/proxyforge`), exposé dans l'app Fichiers sur iOS ; pas de sélecteur |
| Vérification | L'utilisateur lance lui-même l'app en debug sur simulateur / appareil ; l'agent ne pilote pas le simulateur |

Cet enabler pose le socle **sans écran produit** (design-freeze : shell
technique autorisé). Les écrans arrivent dans FT-044 → FT-048, une spec à la
fois.

## Objectif

Une app qui compile pour iOS et Android, démarre sur une racine de
composition mobile (pipeline complet sans upscale, PDF seul, sortie dans
Documents), avec un port de partage câblé sur `share_plus`, et un `main`
qui choisit desktop ou mobile selon la plateforme. Zéro régression desktop.

## Critères d'acceptation

- [x] AC-1 : `ios/` et `android/` existent (générés par `flutter create --platforms=ios,android --org dev.thiebaultmateo --project-name proxyforge .`), identifiant `dev.thiebaultmateo.proxyforge`, nom affiché `proxyforge`. iOS : `UIFileSharingEnabled` et `LSSupportsOpeningDocumentsInPlace` à `true` dans `Info.plist` (Documents visibles dans Fichiers). Android : permission `INTERNET` dans le manifeste principal. Aucun fichier existant du dépôt modifié par la génération (sinon reverté).
- [x] AC-2 : dépendance `share_plus` ajoutée à `pubspec.yaml` ; port domaine `Sharer` (`lib/features/forge/domain/ports/sharer.dart`) : `Future<void> shareFile(String path)` et `Future<void> shareText(String text)` ; adaptateur `SharePlusSharer` (`data/share_plus_sharer.dart`) qui délègue à `SharePlus.instance.share(...)`, injectable pour les tests. Le domaine reste pur (`domain_purity_test`).
- [x] AC-3 : `ForgeCubit` accepte un `Sharer? sharer` optionnel (`null` sur desktop). `sharePdf()` partage `outcome.pdf.path` si un PDF existe (`pageCount > 0`), sinon ne fait rien ; `shareDecklist()` partage `input.text` (la decklist telle que réécrite par l'Aperçu) si non vide, sinon ne fait rien. Sans `sharer`, les deux sont des no-op.
- [x] AC-4 : `mobileInitialSettings(String outputDir)` (`lib/app/mobile_defaults.dart`, pur) renvoie `ForgeSettings(outputDir, skipUpscale: true, output: OutputKind.pdf, print: PrintSettings(paper: PaperSize.a4))`, les autres champs aux défauts desktop. Racine `buildMobileForgeCubit()` (`lib/app/mobile_composition_root.dart`) : mêmes adaptateurs réels que desktop pour Scryfall, cache disque, PDF, texte, dos intégrés ; `outputDir = <Documents>/proxyforge` ; `EngineLocator` → `const NoEngineLocator()` (renvoie `EngineUnavailable`) ; `UpscaleRunner` / `WorkspaceFactory` → `UnsupportedUpscaleRunner` / `UnsupportedWorkspaceFactory` (lèvent `UnsupportedError` : jamais atteints car `skipUpscale` est vrai) ; `FileRevealer` → `NoopFileRevealer` ; `PathPicker` → `MobilePathPicker` (`pickDirectory()` renvoie `null`, `pickImage()` délègue à `file_picker`) ; `sharer: SharePlusSharer()`. Le cache d'upscale n'est pas purgé (`pruneExcept` non appelé : rien à périmer).
- [x] AC-5 : `isMobilePlatform(TargetPlatform)` (`lib/app/platform.dart`, pur) vrai pour `iOS` et `android`, faux sinon. `main()` appelle `buildMobileForgeCubit()` et monte `MobileForgePage` (shell technique : `Scaffold` + `BrandBar`, sans copy produit) quand `isMobilePlatform(defaultTargetPlatform)`, sinon la racine et la page desktop existantes. `ProxyforgeApp` prend un `home` optionnel (défaut : `ForgePage`, test `app_smoke_test` inchangé).
- [x] AC-6 : `flutter analyze` propre, `flutter test` vert, `dart format` sans diff. Les fichiers desktop existants ne changent que pour l'injection optionnelle (`ForgeCubit`, `ProxyforgeApp`, `main`).

## Spécification technique

### Fichiers impactés

| AC | Zone | Fichier | Action |
|----|------|---------|--------|
| AC-1 | Plateforme | `ios/**`, `android/**` | Générés ; `ios/Runner/Info.plist` (+2 clés), `android/app/src/main/AndroidManifest.xml` (+INTERNET) |
| AC-1 | Ignore | `.gitignore` | Entrées iOS / Android du template Flutter si absentes |
| AC-2 | Dépendances | `pubspec.yaml` | `share_plus` |
| AC-2 | Domaine (port) | `lib/features/forge/domain/ports/sharer.dart` | Nouveau |
| AC-2 | Data | `lib/features/forge/data/share_plus_sharer.dart` | Nouveau |
| AC-3 | Présentation (Cubit) | `lib/features/forge/presentation/cubit/forge_cubit.dart` | `Sharer? sharer`, `sharePdf()`, `shareDecklist()` |
| AC-4 | App | `lib/app/mobile_defaults.dart` | Nouveau : `mobileInitialSettings` |
| AC-4 | App | `lib/app/mobile_composition_root.dart` | Nouveau : `buildMobileForgeCubit` |
| AC-4 | Domaine | `lib/features/forge/domain/no_engine_locator.dart` | Nouveau : `NoEngineLocator` |
| AC-4 | Data | `lib/features/forge/data/unsupported_upscale.dart` | Nouveau : `UnsupportedUpscaleRunner`, `UnsupportedWorkspaceFactory` |
| AC-4 | Data | `lib/features/forge/data/noop_file_revealer.dart` | Nouveau |
| AC-4 | Data | `lib/features/forge/data/mobile_path_picker.dart` | Nouveau |
| AC-5 | App | `lib/app/platform.dart` | Nouveau : `isMobilePlatform` |
| AC-5 | App | `lib/main.dart`, `lib/app/app.dart` | Sélection de la racine ; `home` optionnel |
| AC-5 | Présentation (shell) | `lib/features/forge/presentation/mobile/mobile_forge_page.dart` | Nouveau : shell technique, remplacé par FT-044 |

## Tests / preuves

| AC | Preuve | Commande / artefact |
|----|--------|---------------------|
| AC-1 | `ios/Runner/Info.plist` contient les deux clés ; manifeste Android contient `INTERNET` ; `git status` propre hors ajouts | `test/app/platform_files_test.dart` (lit les fichiers) |
| AC-2 | `SharePlusSharer.shareFile` / `shareText` appellent le délégué injecté avec le bon `ShareParams` ; purity test inchangé | `test/features/forge/data/share_plus_sharer_test.dart`, `domain_purity_test.dart` |
| AC-3 | `sharePdf` appelle `sharer.shareFile(pdf.path)` ; rien sans PDF ; `shareDecklist` appelle `shareText(input.text)` ; rien à vide ; no-op sans `sharer` | `test/features/forge/presentation/cubit/forge_cubit_share_test.dart` |
| AC-4 | `mobileInitialSettings('/docs')` égal au `ForgeSettings` attendu ; `NoEngineLocator.detect()` → `EngineUnavailable` ; `UnsupportedUpscaleRunner.start` lève ; `MobilePathPicker.pickDirectory()` → `null` | `test/app/mobile_defaults_test.dart`, `test/features/forge/domain/no_engine_locator_test.dart`, `test/features/forge/data/unsupported_upscale_test.dart`, `test/features/forge/data/mobile_path_picker_test.dart` |
| AC-5 | `isMobilePlatform` sur les 6 plateformes ; `ProxyforgeApp(home: X)` monte `X` ; défaut inchangé | `test/app/platform_test.dart`, `test/app_smoke_test.dart` (+1 cas) |
| AC-6 | Sorties collées dans § Verdicts QA | `flutter analyze`, `flutter test`, `dart format --set-exit-if-changed .` |

Pas de build natif iOS / Android exigé comme preuve (décision utilisateur :
vérification en debug par l'utilisateur) ; si `flutter build` est tenté, son
résultat est collé tel quel.

## Journal de pivot

| Date | Décision | Impacts |
|------|----------|---------|
| 2026-09-11 | Pas de `printing`, `share_plus` seul | Terminé mobile (FT-046) : « Imprimer » disparaît, « Partager » devient l'action principale |
| 2026-09-11 | Papier par défaut **A4** sur mobile (desktop : A3) | `mobileInitialSettings` ; la maquette mobile n'affiche que A4 |
| 2026-09-11 | La racine mobile ne purge pas le cache d'upscale | Aucun upscale, donc rien à périmer ; le dossier n'est jamais créé |

## Validation finale

- [x] `flutter analyze` (si code)
- [x] `flutter test` (si code)
- [x] Docs synchronisées (`agents/architecture/overview.md` : couche app à deux racines ; `AGENTS.md` : mobile dans le périmètre)

### Verdicts QA

| Date | Verdict | Notes |
|------|---------|-------|
| 2026-09-11 | **GO** | HEAD `1781d13`. Preuves collées ci-dessous. Pas de build natif tenté (vérification en debug par l'utilisateur, décision du 2026-09-11). `flutter create` a régénéré les registrants macOS / Windows (ajout de `share_plus`) et écrasé `.metadata` (entrées macOS / Windows restaurées à la main) ; `test/widget_test.dart` du template supprimé. |

```
$ dart format --set-exit-if-changed .
Formatted 177 files (0 changed)

$ flutter analyze
No issues found! (ran in 4.2s)

$ flutter test
00:09 +391: All tests passed!
```

Nouveaux tests (EN-001) : `test/app/platform_files_test.dart` (4),
`test/app/mobile_defaults_test.dart` (2), `test/app/platform_test.dart` (1),
`test/app_smoke_test.dart` (+1), `test/features/forge/data/share_plus_sharer_test.dart` (3),
`test/features/forge/data/unsupported_upscale_test.dart` (2),
`test/features/forge/data/mobile_path_picker_test.dart` (2),
`test/features/forge/domain/no_engine_locator_test.dart` (1),
`test/features/forge/presentation/cubit/forge_cubit_share_test.dart` (6).
Suite : 369 → 391 tests.

## Hors scope

- Tous les écrans mobile (FT-044 Repos / En cours / Erreur, FT-045 Aperçu, FT-046 Terminé, FT-047 Réglages, FT-048 Jetons).
- Impression directe (`printing`), ZIP sur mobile, sélecteur de dossier mobile.
- Signature, icônes, splash, stores.
- Sujets à reprendre avec l'utilisateur plus tard : interrupteur « Repères de coupe » (FT-047), jetons recto-verso sur mobile (FT-048).
