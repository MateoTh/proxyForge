---
id: FT-093
title: "Icônes d'application Forge : tuile d'encre, marque 3 × 3 papier et centre orange sur macOS, Windows (première vraie icône .ico), iOS, Android (adaptatif + monochrome), web (favicon, PWA, maskable), écrans de lancement aux couleurs de fond — générées par script, calées au pixel"
status: done
priority: medium
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-042, FT-051, EN-005, FT-091]
evolves: "FT-051 (générateur d'icône), FT-042"
created: 2026-12-09
updated: 2026-12-09
started: 2026-12-09
completed: 2026-12-09
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-093 : Icônes d'application Forge

## Contexte

La charte Forge (FT-091) a un logo figé : `refs/theme-forge/logo/`,
variante A retenue par Matéo le 2026-12-09. C'est une grille 3 × 3 de carrés,
celui du centre en orange, posée sur une tuile d'encre.

Les icônes d'application sont restées sur l'ancienne identité : une carte
blanche arrondie et une grille violette sans centre, sur une tuile violette
`#7C5CF0`. Elles sont produites par `tool/gen_icon.swift` (FT-042, étendu par
FT-051) et `tool/gen_mobile_icons.sh` (FT-051, EN-005).

- **Windows n'a jamais eu d'icône.** `windows/runner/resources/app_icon.ico`
  est l'icône Flutter par défaut depuis le bootstrap. La pré-version v0.1.0
  (FT-083) l'embarque.
- **Les écrans de lancement sont blancs** :
  - iOS : `LaunchScreen.storyboard` a un fond blanc et une `LaunchImage` de
    1 × 1 transparente ;
  - Android : `launch_background.xml` est en `@android:color/white`.
  
  Ils flashent avant le premier écran, qui est en encre ou en papier.

**Chantier niveau 1** (assets et outillage, sans code de `lib/`). Le
pipeline est allégé et annoncé : `[SPEC]`, puis `[TEST]` rouge, `[NEW]` et
`[QA]`.

**Parallélisme.** FT-091 est en cours sur `ft/theme-forge`, dans un autre
worktree. FT-093 vit sur `ft/icones-forge`, créée depuis `ft/theme-forge`
(`f10d686`) pour disposer de `refs/theme-forge/logo/`. Les deux chantiers ne
touchent **aucun fichier commun** :
- FT-091 modifie `web/index.html` et `web/manifest.json` (couleurs) ;
- FT-093 ne touche ni l'un ni l'autre, seulement les fichiers d'icône
  qu'ils référencent, sous les mêmes noms.

Ordre de fusion recommandé : FT-091, puis FT-093.

## Objectif

Une seule commande (`tool/gen_icons.sh`) régénère toutes les icônes
d'application, à partir de la géométrie normative du logo :
- macOS ;
- Windows : `.ico` multi-tailles, créé ;
- iOS ;
- Android : lanceur classique, adaptatif et monochrome ;
- web : favicon, PWA, maskable.

Les petites tailles sont calées au pixel. Les écrans de lancement iOS et Android
prennent la couleur de fond du thème du système.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-093-icones-forge.md` | Source de vérité exécutable |
| 2 | Demande produit | Matéo, 2026-12-09 : « il va également nous falloir un nouveau logo », « j'aime beaucoup », « Oui, ouvre FT-093 » | Intention |
| 3 | Design | `refs/theme-forge/logo/geometrie-logo.txt` (**normatif**), `refs/theme-forge/logo/proxyforge-logo.html` (mises en situation) | Figé |
| 4 | Références visuelles | `refs/theme-forge/logo/icons/**` (SVG et PNG exportés) | Comparaison seulement, jamais copiés (voir AC-2) |

## Référence design canonique

| Élément | Référence | Contrat |
|---------|-----------|---------|
| Marque | `geometrie-logo.txt` § repère et cellules | Repère 64 × 64 ; carrés de 16 × 16 aux positions x, y ∈ {4, 24, 44} ; aucun arrondi |
| Couleurs | `geometrie-logo.txt` § couleurs | tuile encre `#0E0D0B` ; carrés papier de planche `#F2EDE4` ; centre orange `#FF8C1A` (seul orange) |
| Tuiles par plateforme | `geometrie-logo.txt` § macOS, Windows, iOS, Android, Web | § Contrat ci-dessous |
| Mises en situation (Dock, barre des tâches, masques Android, onglet) | `proxyforge-logo.html` § 4 à 8 | Inspection visuelle en QA |

## Contrat UI / copy / responsive

Aucune copy. Le contrat est géométrique : toutes les valeurs ci-dessous sont
reprises de `geometrie-logo.txt` et en font foi.

### Calage au pixel

**Tables normatives.** Pour les tailles listées, les carrés sont en pixels
entiers, sans antialiasing.

| Cible et taille | Côté d'un carré | Positions (x = y) | Tuile |
|-----------------|-----------------|-------------------|-------|
| marque 16, Windows 16, favicon 16 | 4 | 1, 6, 11 | — / carré plein |
| marque 24, Windows 24 | 6 | 2, 9, 16 | carré plein |
| Windows 32, favicon 32 | 6 | 5, 13, 21 | carré plein |
| marque 32 | 8 | 2, 12, 22 | — |
| marque 48 | 12 | 3, 18, 33 | — |
| Windows 48 | 10 | 6, 19, 32 | carré plein |
| Windows 256 | 56 | 30, 100, 170 | carré plein |
| macOS 32 | 6 | 5, 13, 21 | tuile 2, 2, 28 × 28, rayon 6,3 |
| macOS 16 | 4 | 1, 6, 11 | tuile 0, 0, 16 × 16, rayon 3 |

**Autres tailles : règle de calage** (décision FT-093, absente de la
géométrie). Pour une taille `S` et une échelle de marque `f` :

```
cellule  = round(S · f · 16 / 64)
gouttière = max(1, round(S · f · 4 / 64))
marque   = 3 · cellule + 2 · gouttière
décalage = round((S − marque) / 2)
```

Cette règle s'applique à partir du coin de la tuile. Exceptions :
- au-dessus de 256 px, les positions exactes en flottant de la géométrie
  sont gardées, avec l'antialiasing ;
- la tuile macOS (≥ 64) garde ses mesures en flottant.

### Habillages

| Cible | Mode du générateur | Contrat |
|-------|--------------------|---------|
| macOS 64 → 1024 | `macos` | Canevas transparent. Tuile `#0E0D0B` de 824/1024 du côté, décalée de 100/1024, rayon 22,5 % de la tuile. Marque à 70 % de la tuile, centrée (1024 : échelle 9,0125, décalage 223,6). 32 et 16 : tables. |
| Windows 16, 24, 32, 48, 256 | `windows` | Carré plein `#0E0D0B`, bord vif, **sans alpha**. Carrés selon les tables. |
| iOS (15 tailles du catalogue, 20 → 1024) | `square` | Carré plein `#0E0D0B` **sans canal alpha** (App Store), marque à 70 % (1024 : échelle 11,2, décalage 153,6). Règle de calage sous 256. |
| Android lanceur classique 48 dp (48 → 192 px) | `square` | Comme iOS. |
| Android fond adaptatif | couleur | `@color/ic_launcher_background` = `#0E0D0B`. |
| Android premier plan, 108 dp (108 → 432 px) | `foreground` | Canevas transparent. Marque de 44/108 du côté, décalée de 32/108 (échelle 0,6875 en dp) : sa diagonale (62,2) tient dans le cercle sûr de 66. Carrés `#F2EDE4`, centre `#FF8C1A`. |
| Android monochrome, 108 dp | `monochrome` | Même géométrie que le premier plan. Huit carrés opaques d'une seule couleur (blanc), **centre évidé** (transparent). Le système reteinte l'icône. |
| PWA 192 et 512 (`purpose: any`), `apple-touch-icon` | `square` | Comme iOS. |
| PWA maskable 192 et 512 | `maskable` | Carré plein `#0E0D0B`, marque à 52 % (diagonale 73,5 % < 80 %). |
| `web/favicon.png` (32) | `windows` | Table Windows 32. |

### Écrans de lancement

| Plateforme | Fichier | Contrat |
|------------|---------|---------|
| iOS | `ios/Runner/Base.lproj/LaunchScreen.storyboard` et `ios/Runner/Assets.xcassets/LaunchBackground.colorset/Contents.json` (nouveau) | Fond = couleur nommée `LaunchBackground` : `#E9E3D8` par défaut, `#0E0D0B` en apparence sombre. Sans image : la `LaunchImage` 1 × 1 transparente est gardée telle quelle. |
| Android | `android/app/src/main/res/drawable/launch_background.xml`, `drawable-v21/launch_background.xml`, `values/colors.xml` (nouveau), `values-night/colors.xml` (nouveau) | Fond = `@color/launch_background` : `#E9E3D8` dans `values`, `#0E0D0B` dans `values-night`. Android 12 et plus pose l'icône adaptative sur ce fond. |

Ce sont les fonds `bg` des deux thèmes de FT-091 : le premier écran de l'app
a donc la même couleur que l'écran de lancement.

### Copy interdite

`N/A`.

## Invariants de cohérence

1. **Un dessin, un générateur.** Toutes les icônes sortent de
   `tool/gen_icon.swift`. Aucun PNG de `refs/theme-forge/logo/icons/` n'est
   copié dans les dossiers de plateforme.
2. **Un seul orange** : la cellule centrale. Le monochrome n'a pas d'orange.
3. **Pas d'alpha là où le système le refuse** (iOS, Android classique, PWA,
   Windows). Transparence uniquement pour macOS, le premier plan et le
   monochrome Android.
4. **Les mêmes noms de fichiers** qu'aujourd'hui (catalogue iOS, mipmaps,
   `web/icons/Icon-*.png`, `web/favicon.png`, `app_icon_*.png`,
   `app_icon.ico`). Ni `Contents.json`, ni `web/manifest.json`, ni
   `Runner.rc` ne changent de structure.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| Mode du générateur | `macos` | — | tuile arrondie dans un canevas transparent | `app_icon_test` AC-3 |
| | `windows` | — | carré plein, tables | AC-4 |
| | `square` | — | carré plein, 70 %, sans alpha | AC-5, AC-6, AC-8 |
| | `maskable` | — | carré plein, 52 % | AC-8 |
| | `foreground` | — | transparent, 44/108 | AC-7 |
| | `monochrome` | — | transparent, 44/108, centre évidé | AC-7 |
| | `squircle`, `logo` (anciens) | — | **supprimés** (journal de pivot) | AC-1 |
| Apparence du système | clair / sombre | — | écran de lancement `#E9E3D8` / `#0E0D0B` | AC-9 |

## Persistance / offline

`N/A`.

## Critères d'acceptation

- [x] **AC-1 :** `tool/gen_icon.swift <sortie.png> <taille> <mode>` accepte
  les six modes du § Habillages et refuse les autres. Il applique les tables
  de calage et la règle de calage, et écrit du RVB sans alpha pour `windows`,
  `square` et `maskable`.
- [x] **AC-2 :** `tool/gen_icons.sh` remplace `tool/gen_mobile_icons.sh`.
  Exécuté depuis la racine sur macOS, il régénère tous les fichiers d'AC-3 à
  AC-8. Il assemble `windows/runner/resources/app_icon.ico` à partir des cinq
  PNG Windows (entrées PNG, 256 noté 0 dans le répertoire ICO). Il est
  idempotent : une deuxième exécution ne change aucun octet.
- [ ] **AC-3 : macOS.**
  - Les 7 `app_icon_{16…1024}.png` sont aux bonnes dimensions.
  - En 1024 :
    - (50, 50) est transparent ;
    - (150, 512) est `#0E0D0B` ;
    - (300, 300) est `#F2EDE4` ;
    - (512, 512) est `#FF8C1A`.
  - En 16 :
    - (2, 2) est `#F2EDE4` ;
    - (5, 5) est `#0E0D0B` (gouttière) ;
    - (7, 7) est `#FF8C1A`.
- [ ] **AC-4 : Windows.** `app_icon.ico` contient exactement 16, 24, 32, 48
  et 256. Chaque entrée décodée est opaque et respecte sa table :
  - le pixel du premier carré est papier ;
  - le pixel de gouttière juste après est encre ;
  - le centre est orange ;
  - le coin (0, 0) est encre.
- [ ] **AC-5 : iOS.**
  - Les 15 fichiers du catalogue sont aux dimensions déclarées par
    `Contents.json`.
  - Aucun n'a de canal alpha.
  - En 1024 :
    - (10, 10) est `#0E0D0B` ;
    - (250, 250) est `#F2EDE4` ;
    - (512, 512) est `#FF8C1A`.
- [ ] **AC-6 : Android, lanceur classique.**
  - Les 5 `ic_launcher.png` font 48, 72, 96, 144 et 192 px.
  - Ils sont sans alpha, en tuile encre, avec le centre orange.
  - `ic_launcher_background` vaut `#0E0D0B`.
- [ ] **AC-7 : Android, couches adaptatives.**
  - `ic_launcher_foreground.png` et `ic_launcher_monochrome.png` font 108,
    162, 216, 324 et 432 px.
  - En 432 :
    - premier plan : coin transparent, (140, 140) `#F2EDE4`, (216, 216)
      `#FF8C1A` ;
    - monochrome : (140, 140) opaque, (216, 216) transparent.
  - `ic_launcher.xml` est inchangé (trois couches).
- [ ] **AC-8 : web.**
  - `Icon-192` et `Icon-512` sont en marque 70 %, sans alpha. En 512,
    (110, 110) est `#F2EDE4`.
  - `Icon-maskable-192` et `Icon-maskable-512` sont en marque 52 %. En 512,
    (110, 110) est `#0E0D0B`, ce qui les distingue des PWA `any`.
  - `favicon.png` fait 32 px selon la table Windows 32 : (5, 5) papier,
    (11, 11) encre, (15, 15) orange.
- [ ] **AC-9 : Écrans de lancement.**
  - iOS : le storyboard référence la couleur nommée `LaunchBackground`, et le
    colorset déclare `#E9E3D8` et `#0E0D0B` pour l'apparence `dark`.
  - Android : les deux `launch_background.xml` utilisent
    `@color/launch_background`, défini en `#E9E3D8` dans `values` et en
    `#0E0D0B` dans `values-night`.
- [~] **AC-10 : Preuves** (tout sauf la CI Windows, qui attend un push).
  - `flutter analyze` sans nouvelle alerte, `flutter test` vert, `dart
    format` sans diff.
  - `flutter build macos` et `flutter build ios --no-codesign` passent ;
    l'icône apparaît dans le `.app` (`Assets.car`).
  - Comparaison visuelle côte à côte avec
    `refs/theme-forge/logo/icons/**`, en 1024, 32 et 16 px par cible, rangée
    dans `refs/theme-forge/qa/icones/` et liée dans la spec.
  - Le `.ico` est vérifié par la CI Windows (FT-083) au prochain run.

## Cible de convergence

### Architecture cible

- `tool/gen_icon.swift` : un générateur, six modes, tables de calage
  intégrées.
- `tool/gen_icons.sh` : écrit les 7 fichiers macOS, les 15 iOS et les 15
  Android, les 5 web et le `.ico` à 5 entrées.

### Reliquats / dépréciations

- `tool/gen_mobile_icons.sh` est supprimé, remplacé par `gen_icons.sh`.
  Le README est mis à jour.
- Les modes `squircle` et `logo` sont supprimés.

## Spécification technique

### Fichiers impactés

| AC | Zone | Fichier | Action |
|----|------|---------|--------|
| 1 | Outillage | `tool/gen_icon.swift` | Réécrit : nouvelle marque, six modes, calage |
| 2 | Outillage | `tool/gen_icons.sh` (nouveau), `tool/gen_mobile_icons.sh` (supprimé) | Toutes les cibles et l'assemblage du `.ico` (en Swift dans `gen_icon.swift --ico`, ou dans un petit `tool/pack_ico.swift`) |
| 3 | macOS | `macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_*.png` | Régénérés |
| 4 | Windows | `windows/runner/resources/app_icon.ico` | Créé |
| 5 | iOS | `ios/Runner/Assets.xcassets/AppIcon.appiconset/*.png` | Régénérés |
| 6, 7 | Android | `android/app/src/main/res/mipmap-*/ic_launcher*.png`, `values/ic_launcher_background.xml` | Régénérés, couleur `#0E0D0B` |
| 8 | Web | `web/icons/Icon-*.png`, `web/favicon.png` | Régénérés |
| 9 | iOS | `LaunchScreen.storyboard`, `LaunchBackground.colorset/Contents.json` | Couleur nommée |
| 9 | Android | `drawable*/launch_background.xml`, `values/colors.xml`, `values-night/colors.xml` | Couleur `launch_background` |
| tous | Tests | `test/app/app_icon_test.dart` | Réécrit : couleurs Forge, pixels de la géométrie, ICO, écrans de lancement |
| doc | — | `README.md` | « Régénérer les icônes : `tool/gen_icons.sh` » |

## Précédents réutilisés

| Mécanisme | Précédent (fichier) | Réutilisé tel quel / étendu |
|-----------|---------------------|------------------------------|
| Générateur CoreGraphics sans dépendance, chaque taille rendue | `tool/gen_icon.swift` (FT-042, FT-051) | Étendu : nouvelle marque et nouveaux modes |
| Script qui régénère toutes les cibles | `tool/gen_mobile_icons.sh` (FT-051, EN-005) | Renommé et étendu (Windows, maskable distinct) |
| Test qui décode les PNG et vérifie des pixels | `test/app/app_icon_test.dart` (FT-051) avec `package:image` | Réécrit ; ajout du décodage ICO (`img.IcoDecoder`) |
| Fichiers de plateforme vérifiés par lecture | `test/app/platform_files_test.dart` (EN-001) | Repris pour le storyboard et les XML |

## Scénarios BDD de cadrage

```gherkin
Feature: Icônes d'application Forge

  Scenario: AC-3 - macOS
    Given macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_1024.png
    Then (50, 50) est transparent, (150, 512) #0E0D0B, (300, 300) #F2EDE4, (512, 512) #FF8C1A
    Given app_icon_16.png
    Then (2, 2) est #F2EDE4, (5, 5) #0E0D0B, (7, 7) #FF8C1A

  Scenario Outline: AC-4 - Windows, calé au pixel
    Given l'entrée <taille> de windows/runner/resources/app_icon.ico
    Then elle est opaque, son coin (0, 0) est #0E0D0B
    And le pixel (<p>, <p>) est #F2EDE4, (<g>, <g>) #0E0D0B, (<c>, <c>) #FF8C1A
    Examples:
      | taille | p  | g   | c   |
      | 16     | 1  | 5   | 7   |
      | 24     | 2  | 8   | 11  |
      | 32     | 5  | 11  | 15  |
      | 48     | 6  | 16  | 23  |
      | 256    | 30 | 86  | 127 |

  Scenario: AC-4 - Windows, cinq tailles
    Given windows/runner/resources/app_icon.ico
    Then il contient exactement les entrées 16, 24, 32, 48 et 256

  Scenario: AC-5 - iOS sans alpha
    Given chaque fichier déclaré par ios/.../AppIcon.appiconset/Contents.json
    Then il existe aux dimensions taille × échelle et n'a pas de canal alpha
    And en 1024, (10, 10) est #0E0D0B, (250, 250) #F2EDE4, (512, 512) #FF8C1A

  Scenario: AC-7 - Android adaptatif et monochrome
    Given mipmap-xxxhdpi/ic_launcher_foreground.png et ic_launcher_monochrome.png (432 px)
    Then le premier plan a un coin transparent, (140, 140) #F2EDE4, (216, 216) #FF8C1A
    And le monochrome est opaque en (140, 140) et transparent en (216, 216)

  Scenario: AC-8 - PWA any et maskable se distinguent
    Given web/icons/Icon-512.png et Icon-maskable-512.png
    Then (110, 110) est #F2EDE4 dans Icon-512 et #0E0D0B dans Icon-maskable-512

  Scenario: AC-9 - écrans de lancement
    Given LaunchScreen.storyboard et LaunchBackground.colorset
    Then le fond est la couleur nommée LaunchBackground, #E9E3D8 et #0E0D0B en sombre
    Given res/values/colors.xml et res/values-night/colors.xml
    Then launch_background vaut #E9E3D8 puis #0E0D0B, et les deux launch_background.xml le référencent
```

Coordonnées Windows : `p` est le coin du premier carré, `g` le premier pixel
de gouttière après lui (`p` + côté), et `c` un pixel du carré central.

Dérivation de la table Windows 256 : carrés de 56 en 30, 100 et 170, donc la
gouttière commence à 86 et le centre va de 100 à 155. 127 est dedans.

## Tests requis

| Fichier impacté | Couche de test | Fichier de test | Cas minimum |
|-----------------|----------------|-----------------|-------------|
| Icônes de toutes les plateformes, écrans de lancement | app (lecture de fichiers, `package:image`) | `test/app/app_icon_test.dart` (réécrit) | AC-3 à AC-9 |
| `tool/gen_icon.swift` | exécution | — | AC-1, AC-2 : exécution du script, idempotence par `git diff --exit-code` après une deuxième exécution |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Scénarios BDD | Tests | Code | Preuves |
|----|---------------|-------|------|---------|
| AC-1 | — | via AC-3 à AC-8 | `gen_icon.swift` | exécution |
| AC-2 | — | idempotence | `gen_icons.sh` | deux exécutions, `git diff` vide |
| AC-3 | macOS | `app_icon_test` | PNG macOS | `flutter test` |
| AC-4 | Windows | idem | `app_icon.ico` | idem, CI FT-083 |
| AC-5 | iOS | idem | PNG iOS | idem |
| AC-6 | — | idem | mipmaps, couleur | idem |
| AC-7 | Android | idem | couches | idem |
| AC-8 | PWA | idem | PNG web | idem |
| AC-9 | lancement | idem | storyboard, colorset, XML | idem |
| AC-10 | — | tous | — | analyze, test, format, builds, comparaisons |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-12-09 | Logo FT-038 / FT-042 : carte blanche arrondie, grille violette sans centre, tuile violette | Logo Forge, variante A : carrés de 16, centre orange, tuile d'encre | toutes les icônes, `app_icon_test` |
| 2026-12-09 | Squircle macOS plein cadre (FT-042) | Tuile de 824/1024 décalée de 100, la grille d'icônes d'Apple depuis Big Sur | AC-3 |
| 2026-12-09 | Un seul mode `logo` pour le premier plan et le monochrome (FT-051) | Deux modes : le monochrome a le **centre évidé**, le premier plan le centre orange | AC-7 |
| 2026-12-09 | Maskable = même dessin que la PWA `any` (EN-005) | Maskable à 52 % (zone sûre de 80 %) | AC-8 |
| 2026-12-09 | Icône Windows hors scope (dettes FT-042 et FT-051) | Créée : 5 entrées calées au pixel | AC-4 ; dette levée |
| 2026-12-09 | Écrans de lancement hors scope (FT-051) | Couleur de fond du thème, sans image | AC-9 |
| 2026-12-09 | Écran Android : seul `launch_background.xml` | `NormalTheme` (fond de la fenêtre derrière Flutter pendant l'initialisation) prend aussi `@color/launch_background`, sinon il flashe en blanc après l'écran de lancement | `values*/styles.xml` |
| 2026-12-09 | Comparer aux PNG de `refs/theme-forge/logo/icons` | Comparer aux **SVG** : les PNG exportés par Claude Design ont perdu la tuile d'encre (fond transparent, alors que leurs SVG l'ont) | AC-10 |
| 2026-12-09 | Petites tailles iOS et Android rendues à l'échelle | Règle de calage au pixel, absente de la géométrie Claude Design | § Calage |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| Générateur lié à macOS (Swift / CoreGraphics) | La machine de build est un Mac (FT-051) | Réécrire en Dart avec `image` si besoin | |
| Icône Windows vue seulement par le test et la CI, pas sur un vrai bureau | AC-4 et CI FT-083 | Matéo, à l'essai de la prochaine pré-version | |
| Lanceurs Android 21 à 25 sans icône adaptative | FT-051, inchangé | — | |
| Pas de variantes d'icône sombre ou teintée pour iOS 18 | Le système assombrit lui-même | Si Matéo le demande | |

## Validation finale / preuves

- [x] `dart format .` sans diff
- [x] `flutter analyze` : aucune erreur ; 2 avertissements et 124 infos, tous
  antérieurs à la branche (avertissements : `web_home_test.dart:2,38`, fichier
  inchangé depuis `main`)
- [x] `flutter test` complet vert
- [x] Idempotence : deuxième exécution de `tool/gen_icons.sh`, `git diff` vide
- [x] `flutter build macos` et `flutter build ios --no-codesign`
- [x] Icônes embarquées : `AppIcon.icns` du `.app` macOS (tuile d'encre, centre
  orange) ; `Assets.car` iOS (24 `AppIcon`, `LaunchBackground` clair et
  sombre)
- [x] Conformité à la référence, sondée rectangle par rectangle contre les SVG
  de `refs/theme-forge/logo/icons`
- [x] Planche de comparaison : `refs/theme-forge/qa/icones/comparaison.html`
  (à servir depuis la racine du dépôt)
- [ ] CI Windows (FT-083) sur le `.ico` : au prochain push, avec l'accord de
  Matéo

```
$ tool/gen_icons.sh
(7 macOS, 5 Windows + .ico, 15 iOS, 15 Android, 5 web)   7,4 s

$ tool/gen_icons.sh && git diff --exit-code --stat
IDEMPOTENT

$ flutter test test/app/app_icon_test.dart
00:00 +23: All tests passed!          (rouge au commit [TEST] : +4 −19)

$ flutter test
00:48 +1501: All tests passed!

$ flutter build macos
✓ Built build/macos/Build/Products/Release/proxyforge.app (65.5MB)

$ flutter build ios --no-codesign
✓ Built build/ios/iphoneos/Runner.app (29.7MB)
```

**Identité au pixel**

- `.ico` Windows 16, 48 et 256 face aux PNG de référence : écart 0.
- `favicon.png` face à `favicon-32.png` : écart 0.

**Rectangles des SVG** (centre et 4 points intérieurs de chaque rectangle,
points recouverts par un carré exclus) : **tous conformes**. Fichiers sondés :

- macOS 16, 32 et 1024 ;
- Windows 16, 24, 48 et 256 ;
- iOS 1024 ;
- Android premier plan et monochrome, en 108 et en 432 ;
- PWA any et maskable, en 192 et en 512 ;
- favicon 32.

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-12-09 | **GO** après fusion de `main` (FT-091 clos) dans `ft/icones-forge` (`f8189a3`) : format sans diff, analyze sans erreur ni avertissement (127 infos), `flutter test` +1591 vert ; seul `process_upscale_runner_test` « AC-7 - Kill » échoue par intermittence (instable connu, antérieur, sans lien) ; logo de l'app (`ProxyforgeMark`), écran de chargement et manifeste (FT-091) concordants avec les icônes | Reste la CI Windows au prochain push. | `f8189a3` |
| 2026-12-09 | **GO** (AC-1 à AC-9 ; AC-10 sauf la CI Windows) | Aucun. Reste la CI Windows au prochain push, et l'essai de l'icône sur un vrai bureau Windows (dette). | `6c95178` |

## Hors scope

- Thème de l'app (FT-091) et recomposition des écrans (FT-092).
- Couleurs de `web/manifest.json` et écran de chargement web : FT-091.
- Icônes de documents, captures des stores, signature et notarisation.

## Artefacts temporaires

- `refs/theme-forge/qa/icones/` : comparaisons d'AC-10, purgées ou gardées
  en P7.
