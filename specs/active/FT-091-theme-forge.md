---
id: FT-091
title: "Identité Forge : polices embarquées (Big Shoulders Display, Archivo, Martian Mono condensée), tokens encre / papier / orange des deux thèmes, arrondis 0 / 4 / 999, logo 3 × 3, orange réservé, sur desktop, mobile et web — sans recomposer les écrans"
status: in_progress
priority: medium
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-038, EN-005, FT-089]
evolves: "FT-038"
created: 2026-12-09
updated: 2026-12-09
started: 2026-12-09
completed: ""
sdd_pipeline: proxyforge-sdd
phase: P6
---

# FT-091 : Identité Forge

## Contexte

Depuis FT-038, l'identité de l'app repose sur Inter, un accent violet
`#7C5CF0` et des neutres gris-bleu : les choix par défaut des outils d'IA
(« AI slop »). Le 2026-12-09, quatre passes Claude Design ont produit le design
system **Forge**, validé et figé par Matéo dans `refs/theme-forge/` (voir son
README).

État du code sur `main` (`cfa9928`), mesuré pour cette spec :

- **L'accent** est référencé **166 fois** dans `lib/` : `pr` 64, `prt` 79,
  `prbg` 23, dont 6 dans `theme/`. Les références sont réparties dans 55 fichiers
  hors `theme/` et servent aussi aux sélections, aux liens, aux curseurs, au
  focus et aux numéros. S'y ajoutent les défauts Material dérivés de la graine
  `colorSchemeSeed` : sélection de texte, `TextButton`, soulignement des champs.
- **Les rayons** :
  - 67 fichiers ont un `BorderRadius.circular` littéral, avec 13 valeurs
    (2,5, 3, 4, 6, 7, 8, 9, 10, 12, 14, 18, 20 et 9999) ;
  - 14 `Radius.circular` littéraux (hauts de feuille mobile, peintres) ;
  - des rayons passés en paramètre (`SkeletonBox`, `ForgeButtons`,
    `MobileButtons`, `WebCardTile`, 35 `radius: <n>`) ;
  - les rayons par défaut de Material : `AlertDialog` à 28, `Tooltip`,
    `PopupMenuButton`, `SnackBar`, feuille modale.
- **Quatre niveaux de texte** (`fg1` à `fg4`), dont deux identiques en clair ;
  `fg4` sert d'état désactivé et de placeholder.
- **Trois polices** selon la plateforme : Inter, plus Menlo ou JetBrains Mono.
- **Des couleurs littérales** dans la présentation :
  - `Color(0x…)` dans 20 fichiers ;
  - `Colors.white` / `Colors.black` dans 16, dont le texte du bouton principal
    (`forge_buttons.dart:32,38`, `mobile_buttons.dart:37,43`) ;
  - `Color.fromRGBO` à 5 endroits.

La maquette Forge fixe deux choses distinctes :

1. une **identité**, qui s'applique à toutes les plateformes : polices,
   couleurs, arrondis, ombre, voile, logo et règle de l'orange ;
2. une **recomposition** des écrans desktop : un héros par écran et une
   planche vraie. Sur En cours, une grille des cartes qui arrivent ; sur
   Terminé, les planches en vedette.

FT-091 ne livre que le point 1. Le point 2 change la mise en page de cinq
écrans et leurs tests : c'est le chantier FT-092 (voir § Hors scope).

## Objectif

L'app porte l'identité Forge partout : desktop macOS et Windows, mobile iOS et
Android, web. La composition des écrans ne change pas.

- **Polices** :
  - Archivo 400 / 700 (texte) ;
  - Martian Mono condensée `wdth` 75 (données) ;
  - Big Shoulders Display 800, préparée pour FT-092.

  Les trois sont embarquées en assets (OFL) sur toutes les plateformes ;
  Inter, JetBrains Mono et Menlo disparaissent.
- **Couleurs** : les tokens de la maquette dans les deux thèmes, et un thème
  Material entièrement explicite : `ColorScheme` sans graine, plus les thèmes
  de sélection de texte, de champ, de bouton, de dialogue, de menu,
  d'infobulle, de feuille, de snackbar et de progression.
- **Arrondis** : trois valeurs, 0 (contrôles, zones, panneaux, feuilles,
  dialogues), 4 (images de cartes) et 999 (badges).
- **Orange réservé** à l'action principale, à ce qui est en cours et à la
  progression. Sélections, liens, curseurs, focus et numéros passent à
  l'encre.
- **Logo** : grille 3 × 3 de carrés à l'encre, celui du centre en orange
  (passe logo figée, § Logo). Il s'applique à la marque de l'app, au logotype
  et à l'écran de chargement web.
- **Aucun accès réseau** induit par les polices, web compris.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-091-theme-forge.md` | Source de vérité exécutable |
| 2 | Demande produit | Matéo, 2026-12-09 : « On abandonne Quadri et on conserve Forge », puis « Oui, on fige » | Intention |
| 3 | UX / maquette | `refs/theme-forge/maquette/proxyforge-forge.dc.html` : bloc « Tokens Forge — v3 », CSS `[data-ds="F"][data-theme=…]`, logo de la barre de titre | Figée ci-dessous |
| 4 | Refs temporaires | `refs/theme-forge/prompts/` | Historique des passes, non normatif |

## Référence design canonique

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| Tokens : couleurs, polices, rayons, ombre, opacité de l'état désactivé (`.dis`) | tous | `refs/theme-forge/maquette/proxyforge-forge.dc.html`, bloc « Tokens Forge — v3 » en fin de page et variables CSS `[data-ds="F"]` | Valeurs, avec les arbitrages du § Contrat UI |
| Logo, logotype, icônes | tous | `refs/theme-forge/logo/proxyforge-logo.html` (variante A) et `refs/theme-forge/logo/geometrie-logo.txt` (normatif) | Géométrie et couleurs (§ Logo) ; icônes OS : FT-093 |
| Règle de l'orange | tous | Même fichier : la règle 6 de chaque écran et `accent.usage` du bloc de tokens | § Règle de l'orange |
| Rendu des composants partagés : bouton principal (actif et désactivé), bouton secondaire, segmenté, impression sélectionnée, carte ouverte dans le panneau, étape en cours, progression | desktop | Même fichier, écrans R1, R2, E3, A2, S1 | Couleurs, bordures et rayons seulement, **pas** la mise en page (FT-092) |

Les maquettes des écrans gardent leur rang pour la **mise en page** :
`refs/forge-ui`, `refs/apercu`, `refs/reglages-v2`, `refs/rendu`,
`refs/mobile`, `refs/web-accueil`, etc. FT-091 ne change que les tokens
qu'elles consomment. Les tokens Forge valent sur mobile, comme le prévoit le
bloc de tokens (`control.h` mobile 44 / 48), y compris le rayon 0 des feuilles.
Il n'existe pas de maquette mobile Forge : ce choix est consigné au journal de
pivot.

**Vocabulaire.** « Encre » et « papier » désignent ici deux paires distinctes,
qu'il ne faut pas confondre :

- les **fonds** des thèmes : `bg` sombre `#0E0D0B`, `bg` clair `#E9E3D8` ;
- les tokens **`ink` / `paper`** de la planche imprimée, identiques dans les
  deux thèmes : `#14110D` / `#F2EDE4`.

## Contrat UI / copy / responsive

### Polices

| Rôle | Famille | Graisses | Asset (renommé depuis `google/fonts`) | Usage |
|------|---------|----------|---------------------------------------|-------|
| Texte | Archivo | 400, 700 | `assets/fonts/Archivo-Variable.ttf` ← `ofl/archivo/Archivo[wdth,wght].ttf` ; `OFL-Archivo.txt` | `forgeFontFamily`, `ForgeText.ui` |
| Données | Martian Mono | 400, 500 ; `wdth` 75 | `assets/fonts/MartianMono-Variable.ttf` ← `ofl/martianmono/MartianMono[wdth,wght].ttf` ; `OFL-MartianMono.txt` | `forgeMonoFamily`, `ForgeText.mono` |
| Affichage | Big Shoulders Display | 800 | `assets/fonts/BigShouldersDisplay-Variable.ttf` ← `ofl/bigshouldersdisplay/BigShouldersDisplay[wght].ttf` ; `OFL-BigShoulders.txt` | `ForgeText.display(size, …)` : `height` 0,92, `letterSpacing` 0. **Aucun usage dans FT-091** (FT-092) |

- **Les axes sont posés explicitement.**
  - `ForgeText.ui` : `fontWeight` et `fontVariations: [FontVariation('wght', w)]`.
  - `ForgeText.mono` : `FontVariation('wght', w)` et `FontVariation('wdth', 75)`.
  - `ForgeText.display` : `FontVariation('wght', 800)`.
  
  Sous `flutter_tester`, `FontWeight` pilote déjà l'axe `wght`, mais ce n'est
  vérifié ni sur CanvasKit / skwasm, ni sur iOS, ni sur Android.
- **La même famille partout** : `forgeMonoFamilyFor` et `forgeMonoFallback`
  sont supprimés. Cela annule la décision du 2026-09-07 (voir § Journal de
  pivot).
- **Retirés** : `Inter-Variable.ttf`, `JetBrainsMono-Variable.ttf` et leurs
  licences.
- **Licences** : les trois `OFL-*.txt` sont déclarés sous `assets:` et ajoutés
  à `proxyforgeLicenses` (`lib/app/licenses.dart`). La page des licences les
  affiche.
- **Téléchargement des TTF en P5, avec l'accord explicite de Matéo** :
  nom, source et taille de chaque fichier.
- **Couverture des glyphes.** Archivo et Martian Mono doivent contenir tous
  les caractères non ASCII de la copy : `→ ← ↑ ↓ ≈ − ᵉ × · … « » ’ é è ê à ç ù
  ô î ï É`, et ceux qu'un test extrait des chaînes de `lib/`. Sur le web, un
  glyphe manquant ferait télécharger une police Noto depuis
  `fonts.gstatic.com`, ce qui viole la règle « Scryfall seul ». Un glyphe
  absent est remplacé dans la copy (par exemple `−` par `-`), avec une entrée
  au journal de pivot.

### Couleurs : `ForgeColors`

Les noms des champs actuels ne changent pas (217 appels `ForgeColors.of`) ;
seules leurs valeurs changent. Cinq champs s'ajoutent : `onAccent`, `onError`,
`paper`, `ink` et `pln`.

| Champ | Rôle | Sombre | Clair | Source |
|-------|------|--------|-------|--------|
| `bg` | fond | `#0E0D0B` | `#E9E3D8` | `--bg` |
| `sf` | surface | `#191714` | `#F6F2EA` | `--sf` |
| `sf2` | surface 2, contrôle désactivé | `#24211C` | `#DED6C8` | `--sf2` |
| `hl` | **survol uniquement** | `#302C26` | `#D5CCBC` | **dérivé** (Forge n'a pas de token de survol) : contraste de survol sur `sf` de 1,29 en sombre (1,35 aujourd'hui) et 1,43 en clair |
| `bd` | filet, bordure | `#34302A` | `#CDC3B3` | `--ln` |
| `fg1`, `fg2` | texte | `#F3EEE4` | `#14110D` | `--tx` (Forge a deux niveaux de texte) |
| `fg3` | texte secondaire | `#A89F90` | `#5C5347` | `--tx2` |
| `fg4` | désactivé, placeholder | `#99A89F90` | `#995C5347` | `--tx2` à 60 % (opacité `.dis` de la maquette) |
| `pr` | accent en aplat | `#FF8C1A` | `#FF8C1A` | `--ac` |
| `prt` | accent en texte | `#FF9A33` | `#A8480A` | `--act` |
| `prbg` | fond teinté d'accent | `#3A1E08` | `#FFE1C2` | `--acbg` |
| `onAccent` (nouveau) | texte sur `pr` | `#140A02` | `#140A02` | `--acfg` |
| `ok` | succès | `#6FCF8E` | `#276D44` | bloc de tokens (le CSS indique `#2E7D4F` en clair, sous AA) |
| `okbg` | fond succès | `#14291C` | `#D9EBDF` | `--okbg` |
| `wa` | avertissement | `#F5C451` | `#835900` | bloc de tokens (le CSS indique `#9A6A00` en clair, sous AA) |
| `wabg` | fond avertissement | `#2E2715` | `#FCEDCB` | **dérivé**, absent de la maquette |
| `er` | erreur | `#F2545B` | `#C0262D` | `--er` |
| `erbg` | fond erreur | `#2E1716` | `#F7E4E4` | **dérivé**, absent de la maquette (`er` sur `erbg` ≥ 4,5:1) |
| `onError` (nouveau) | texte sur `er` (bouton destructif) | `#0E0D0B` | `#FFFFFF` | **dérivé** : 5,73 et 5,90 |
| `scrim` | voile | `#8C0E0D0B` | `#8C0E0D0B` | maquette : `rgba(14,13,11,.55)` |
| `tip`, `tipFg` | infobulle, inverse | `#F3EEE4` / `#14110D` | `#14110D` / `#F3EEE4` | `--inv` / `--invfg` |
| `shim` | reflet du squelette | `#24FFFFFF` | `#8CFFFFFF` | inchangé |
| `paper` (nouveau) | papier de la planche | `#F2EDE4` | `#F2EDE4` | `paper` |
| `ink` (nouveau) | encre de la planche | `#14110D` | `#14110D` | `ink` |
| `pln` (nouveau) | traits de la planche (pointillés, cellules) | `#2414110D` | `#2414110D` | `--pln` `rgba(20,17,13,.14)` |

**Usages de `hl` changés.** `hl` sert 134 fois, dont 73 en bordure
(`Border`, `BorderSide`), par exemple sous `BrandBar` (`brand.dart:86`). Toute
bordure ou tout filet en `hl` passe à `bd`. `hl` ne reste que pour les fonds de
survol et de ligne active.

**Contrastes vérifiés** (WCAG, texte normal 4,5:1) :

| Texte | sur | Clair | Sombre |
|-------|-----|-------|--------|
| `fg3` | `bg` / `sf` / `sf2` | 5,91 / 6,76 / 5,23 | 7,42 / 6,84 / 6,13 |
| `prt` | `bg` / `sf` / `sf2` | 4,57 / 5,23 / 4,05 | 9,18 / 8,45 / 7,58 |
| `ok` | `bg` / `sf` / `sf2` / `okbg` | 4,90 / 5,60 / 4,34 / 5,03 | 10,17 / 9,36 / 8,39 / 8,06 |
| `wa` | `bg` / `sf` / `sf2` / `wabg` | 4,84 / 5,54 / 4,29 / 5,34 | 11,93 / 10,99 / 9,85 / 9,10 |
| `er` | `bg` / `sf` / `sf2` / `erbg` | 4,62 / 5,29 / 4,09 / 4,83 | 5,73 / 5,28 / 4,73 / 4,95 |
| `onAccent` | `pr` | 8,40 | 8,40 |
| `onError` | `er` | 5,90 | 5,73 |

Sur `sf2` en clair, `prt`, `ok`, `wa` et `er` restent sous 4,5:1 : ils ne
servent qu'en libellé de 14 px et 700 ou plus (invariant 5). En élément non
textuel, `pr` sur fond clair donne 1,82 sur `bg` et 1,61 sur `sf2`, sous le
seuil 3:1 de WCAG 1.4.11 (barre de progression, contour de la carte en cours).
C'est un choix de la maquette, consigné en dette.

### `ThemeData` : tout est explicite

Plus de `colorSchemeSeed`. `forgeTheme(brightness)` construit :

- **`ColorScheme`** : `brightness`, `primary` = `pr`, `onPrimary` =
  `onAccent`, `secondary` = `fg1`, `onSecondary` = `bg`, `error` = `er`,
  `onError` = `onError`, `surface` = `sf`, `onSurface` = `fg1`,
  `onSurfaceVariant` = `fg3`, `outline` = `bd`, `outlineVariant` = `bd`,
  `surfaceTint` = transparent, `scrim` = `scrim`, `inverseSurface` = `tip`,
  `onInverseSurface` = `tipFg`.
- **`textSelectionTheme`** : `cursorColor` = `fg1`, `selectionColor` = `fg1`
  à 25 %, `selectionHandleColor` = `fg1`.
- **`inputDecorationTheme`** : bordures `bd`, `focusedBorder` `fg1` en 2 px,
  rayon 0.
- **`textButtonTheme`, `filledButtonTheme`, `outlinedButtonTheme`,
  `elevatedButtonTheme`** : forme `RoundedRectangleBorder` de rayon 0.
  - Les boutons texte sont en `fg1`.
  - Le bouton rempli par défaut est le bouton principal (`pr` / `onAccent`).
  - Le bouton destructif (fond `er`, `design_dialogs.dart:962`) prend
    `onError`.
- **`dialogTheme`, `popupMenuTheme`, `tooltipTheme`, `bottomSheetTheme`,
  `snackBarTheme`** : rayon 0 ; fond `sf` (infobulle et snackbar en `tip`) ;
  ombre Forge.
- **`progressIndicatorTheme`** : `color` = `pr`, `linearTrackColor` = `sf2`.
  C'est par là, et non par un `.pr` dans les écrans, que les indicateurs de
  `token_print`, de `card_zoom_view` et des listes d'étapes deviennent orange.
- **`scrollbarTheme`** : pouce `fg3`, rayon 0.
- `scaffoldBackgroundColor` = `bg`, `fontFamily` = Archivo, `NoSplash`
  conservé.

### Arrondis : `ForgeRadius`

`theme/forge_radius.dart` :

```dart
abstract final class ForgeRadius {
  static const double none = 0, card = 4, pill = 999;
}
```

L'usage attendu est `BorderRadius.circular(ForgeRadius.card)`,
`Radius.circular(ForgeRadius.card)` ou `BorderRadius.zero`. Aucun nombre
littéral comme argument de rayon : le garde-fou d'AC-4 cherche
`(Border)?Radius\.circular\(\s*[0-9]`, `radius\s*[:=]\s*[0-9]` et
`this\.radius\s*=\s*[0-9]`. Les rayons passés en paramètre (`SkeletonBox`,
`ForgeButtons`, `MobileButtons`, `WebCardTile`) prennent par défaut une
constante `ForgeRadius`. Chaque forme reçoit son rayon selon **ce qu'elle
représente**, pas selon sa valeur actuelle :

| Ce que c'est | Rayon | Exemples |
|--------------|-------|----------|
| Image ou vignette de carte, dos de carte, miniature de planche | `card` (4) | `card_tile`, `printing_tile`, `mobile_card_tile`, `back_tile`, `page_thumbnail`, `web_card_tile`, `card_zoom_view` |
| Badge de quantité, compteur (aujourd'hui `9999`) | `pill` (999) | badge ×4, compteur d'avertissements |
| Tout le reste | `none` (0) | boutons, champs, zone de dépôt, segmentés, **interrupteur (piste et pouce)**, case, curseur, panneaux, feuilles mobiles (coins du haut compris), dialogues, menus, cartes d'erreur ou d'avertissement, bannières, infobulles, barres de progression, squelette |

**Cercles (`BoxShape.circle`, 12 occurrences).** Seuls restent ronds les
points d'état de 12 px ou moins, et l'indicateur de chargement circulaire de
Material. Le
reste devient carré. La liste des fichiers autorisés à garder `BoxShape.circle`
est figée au § Listes autorisées.

L'écran de chargement web passe aussi tous ses `rx` et `border-radius` à 0.

### Ombre et anneaux

**Une seule ombre**, `ForgeShadow.of(brightness)` :
- sombre : `0 10 30 rgba(0,0,0,.45)` ;
- clair : `0 10 30 rgba(20,17,13,.18)`.

Elle s'applique aux éléments qui flottent : dialogues, menus, feuilles,
panneau des réglages, infobulles. Ailleurs, aucune ombre.

Sur les 48 `BoxShadow(` de `lib/` (22 dans `widgets/`, 21 côté mobile, 5 côté
web), une vingtaine ne sont pas des ombres. Ce sont des **anneaux** :
`spreadRadius` seul, sans flou, par exemple `card_tile.dart:158`,
`mobile_card_tile.dart:85`, `back_tile.dart:58`, `printings_sheet.dart:801`,
`settings_panel.dart:1102` et `web_home_view.dart:442`. Ils deviennent des
**bordures** :
- l'élément **choisi** (impression sélectionnée, dos choisi) reçoit un filet
  `fg1` de 2 px ;
- l'élément **en cours** (carte ouverte dans le panneau des impressions)
  reçoit un filet `pr` de 2 px.

Les fenêtres de la maquette portent `0 0 0 1px var(--ln), 0 20px 30px …`.
C'est la présentation du canevas, pas celle de l'app : écart consigné au
journal de pivot.

### Règle de l'orange

**L'accent ne sert qu'à trois choses :**

1. **l'action principale de l'écran**, une seule : Forger, Révéler dans le
   Finder ou l'Explorateur, Télécharger, Imprimer, Appliquer ;
2. **ce qui est en cours** :
   - l'étape `active` de la liste des étapes, son icône et son libellé ;
   - la carte ouverte dans le panneau des impressions (maquette A2) ;
3. **la progression** : barres et indicateurs, via `progressIndicatorTheme`.

**États des étapes (`StepStatus`)** :

| État | Couleur |
|------|---------|
| `active` | `prt` (libellé), `pr` (icône) |
| `done` | `ok` (icône), `fg1` (libellé) |
| `todo` | `fg4` |
| `skipped` | `fg3`, icône tiret |

**Tout le reste passe à l'encre**, comme dans la maquette :

| Usage actuel de l'accent | Devient | Référence maquette |
|--------------------------|---------|--------------------|
| Option choisie d'un `ForgeSegmented` | fond `fg1`, texte `bg` ; les autres options en `fg3` | R2 « ×2 », S1 « Bord long », « Massicot » |
| Interrupteur activé, case cochée | piste ou case `fg1`, pouce ou coche `bg` | « sélections : non » |
| Curseur (`ForgeSlider`) | piste active et pouce `fg1` | S2 |
| Lien, bouton texte (« Choisir un fichier… », « Réglages… », « Comment ça marche › ») | `fg1` souligné, ou `fg1` avec une icône | passe 4, point 7 |
| Impression sélectionnée, dos choisi, carte modifiée | filet `fg1` de 2 px ; badge « Sélectionnée » en `fg1` | A2, S1 « Officiel » |
| Curseur de saisie, bordure de champ au focus (`cursorColor: c.pr` dans 5 champs, `focusedBorder` de `drop_zone.dart:214`, `mobile_decklist_field.dart:87`, `settings_panel.dart:655`, `token_search_field.dart:66`) | `fg1` ; focus en 2 px | — |
| Carte decklist du web, remplie (`web_home_view.dart:440-470` : bordure et anneau `pr`, badge `prbg` / `prt`) | bordure `fg1` 2 px ; badge `sf2` / `fg1` | — |
| Anneau de focus clavier | `fg1`, 2 px | — |
| Numéros, compteurs, badges d'information, étapes de l'accueil web (01 · 02 · 03) | `fg1` ou `fg3` | « numéros : non » |
| Onglet courant mobile | inchangé (`sf`, ombre, `fg1` : il n'utilise pas l'accent) | — |
| Bouton secondaire (Aperçu des cartes, Retour, Nouvelle decklist, Annuler) | fond `sf` ou transparent, filet `bd`, texte `fg1`, rayon 0 | R2, T, A1 |
| Bouton principal | fond `pr`, texte `onAccent`, rayon 0 | R2 « Forger », T « Révéler » |
| Bouton principal désactivé | fond `sf2`, texte `fg3`, opacité 0,6 (`.dis`) | R1 « Forger » |
| `token_print` : Imprimer, réglages de l'imprimante, choix de l'imprimante, champ de recherche | même règle : Imprimer en action principale, le reste à l'encre | — |

### Listes autorisées (figées en P2)

Toute modification de ces listes passe par une entrée au journal de pivot.

**A. Références directes à `.pr`, `.prt` et `.prbg` hors `theme/` (AC-6) :**
- `lib/features/forge/presentation/widgets/forge_buttons.dart`
- `lib/features/forge/presentation/mobile/widgets/mobile_buttons.dart`
- `lib/features/forge/presentation/widgets/step_list.dart`
- `lib/features/forge/presentation/mobile/widgets/mobile_step_list.dart`
- `lib/features/forge/presentation/mobile/widgets/progress_band.dart`
- `lib/features/forge/presentation/widgets/card_tile.dart`, pour la carte
  ouverte dans le panneau
- `lib/features/forge/presentation/mobile/widgets/mobile_card_tile.dart`,
  pour la carte ouverte dans la feuille
- `lib/features/forge/presentation/widgets/brand.dart`, pour le logo

**B. Couleurs littérales hors `theme/` dans `lib/features/**/presentation/`
(AC-8).** Le garde-fou cherche `Color\(`, `Color\.from` et
`Colors\.(?!transparent)`. Exceptions, chacune justifiée en commentaire dans le
code :
- `lib/features/token_print/presentation/mobile/widgets/ticket_paper.dart`
  et `ticket_preview_sheet.dart` : le ticket thermique est du papier blanc
  réel ;
- `lib/features/forge/presentation/widgets/card_zoom_view.dart` et
  `zoom_button.dart` : uniquement le voile noir posé sur l'image agrandie
  (`Colors.black` à opacité).

**C. `BoxShape.circle` (AC-4)**, réservé aux points d'état de 12 px ou moins :
- `widgets/forge_segmented.dart:108` (6 px) ;
- `widgets/card_tile.dart:443` (6 px, point « modifiée », qui passe de `pr` à
  `fg1`) ;
- `token_print/…/mobile_welcome_screen.dart:92`,
  `mobile_print_settings_screen.dart:221` et `printer_band.dart:92` (8 px).

Deviennent carrés :
- le pouce de `forge_switch` (12 px, l'interrupteur est un contrôle) ;
- les pastilles d'icône de 56 et 64 px (`mobile_token_print_screen`,
  `mobile_print_screen`, `printer_picker_sheet`, `token_search_message`) ;
- les numéros d'étape de `web_steps` ;
- les flèches de `card_zoom_view`.

### Logo

Marque figée le 2026-12-09 par la passe logo (`refs/theme-forge/logo/`,
variante A retenue par Matéo). Géométrie normative :
`refs/theme-forge/logo/geometrie-logo.txt`.

**Marque.** Dans un repère 64 × 64, une grille 3 × 3 de carrés de 16 × 16
aux positions x, y ∈ {4, 24, 44} (gouttière 4, marge 4). Pas d'arrondi, pas
de tuile de fond. Huit carrés à l'encre, celui du centre (24, 24) en orange :
c'est le seul orange du logo.

**`ProxyforgeMark`** (`widgets/brand.dart:10`) :
- **Couleurs** : huit carrés en `fg1`, le centre en `pr`. Les fichiers du
  logo utilisent `#0E0D0B` et `#F2EDE4`, l'app utilise `fg1` (`#14110D` en
  clair, `#F3EEE4` en sombre). L'écart est imperceptible et évite des couleurs
  littérales (journal de pivot).
- **Calage au pixel** : aux tailles 16, 24, 32 et 48, le peintre utilise le
  tableau « petites tailles » de la géométrie, en pixels entiers.

  | Taille | Côté d'un carré | Positions |
  |--------|-----------------|-----------|
  | 16 | 4 | 1, 6, 11 |
  | 24 | 6 | 2, 9, 16 |
  | 32 | 8 | 2, 12, 22 |
  | 48 | 12 | 3, 18, 33 |

  Aux autres tailles, il met le repère 64 à l'échelle.
- **API** : les paramètres `card` / `cell` deviennent `ink` (défaut `fg1`) et
  `accent` (défaut `pr`). L'appelant `web_app_bar.dart:45` (`cell: c.bg`)
  migre.

**Logotype** (`BrandBar`, `brand.dart:74`) :
- « proxyforge » en Archivo 700, minuscules, interlettrage −1 %, couleur `fg1` ;
- marque de côté égal à 1,25 × le corps du texte, arrondi à une taille calée :
  13 px de corps donnent une marque de 16 ;
- espace entre la marque et le texte = 0,4 × le côté de la marque, soit 6 px
  pour une marque de 16 (aujourd'hui 7) ;
- la taille du texte ne change pas (13, invariant 7).

Les barres du haut web et mobile (marque de 24) gardent leur texte.

Écran de chargement web (`web/index.html`) :
- la marque seule, en SVG inline de 56 px, comme
  `logo/icons/web/chargement-56-{clair,sombre}.svg` : carrés `#0E0D0B` en
  clair, `#F2EDE4` en sombre, centre `#FF8C1A` ;
- fonds `#E9E3D8` / `#0E0D0B` et textes `#14110D` / `#F3EEE4`, selon
  `prefers-color-scheme` ;
- barre indéterminée en `#FF8C1A` sur `#DED6C8` / `#24211C`, rayons 0 ;
- texte en `system-ui` : l'écran s'affiche avant les polices de l'app, c'est
  voulu ;
- deux `<meta name="theme-color">` avec `media="(prefers-color-scheme: light|dark)"`,
  en `#E9E3D8` / `#0E0D0B`.

`web/manifest.json` : `theme_color` et `background_color` en `#0E0D0B`, la
couleur de la tuile des icônes PWA. Une seule valeur est possible ; elle sert
d'écran d'ouverture de l'app installée.

Les **icônes d'application** (tuile d'encre `#0E0D0B`, marque papier
`#F2EDE4` et centre orange, par plateforme) sont décrites dans la même
géométrie. Elles relèvent de FT-093 (§ Hors scope).

### Copy

**Aucune copy ne change dans FT-091**, sauf le remplacement d'un glyphe absent
des polices (§ Polices), consigné au journal.

| Libellé | Décision |
|---------|----------|
| « Aperçu des cartes » (desktop et web) | **gardé** ; la maquette propose « Changer les artworks », à trancher dans FT-092 |
| « Visualiser les cartes » (mobile) | gardé |

### Copy interdite

| Libellé à proscrire | Pourquoi | Libellé retenu |
|---------------------|----------|----------------|
| — | FT-091 ne touche pas la copy | — |

### Variantes responsive

Aucune : les tokens sont les mêmes à toutes les largeurs et sur toutes les
plateformes. La hauteur des contrôles (32 / 40 desktop, 44 / 48 mobile) ne
change pas.

## Invariants de cohérence

1. **Une source par token.** Aucune couleur littérale hors `theme/` dans la
   présentation, sauf la liste autorisée B.
2. **Trois rayons.** Aucun nombre littéral en argument de rayon dans `lib/`,
   seulement `ForgeRadius` ; `BoxShape.circle` est limité à la liste
   autorisée C ; les formes Material ont un rayon fixé par le thème.
3. **L'orange est réservé.** `.pr`, `.prt` et `.prbg` n'apparaissent hors
   `theme/` que dans la liste autorisée A. Les défauts Material ne produisent
   pas d'orange, sauf la progression et le bouton rempli principal.
4. **Deux graisses de texte.** `ForgeText.ui` n'accepte que 400 et 700 (une
   assertion le vérifie en debug). Les 85 `w500` et 65 `w600` de `lib/`
   deviennent `w700` pour un libellé ou un titre, `w400` pour une valeur ou un
   texte courant. La mono garde 400 et 500.
5. **Le contraste ne baisse pas.** Un texte en `prt`, `ok`, `wa` ou `er` posé
   sur `sf2` en clair fait au moins 14 px en 700.
6. **La planche est du papier dans les deux thèmes.** Les aperçus de planche
   (calibrage, planche couleur, miniatures de pages, vitrine web) utilisent
   `paper`, `ink` et `pln`, jamais `bg` ni `sf`.
7. **Composition inchangée.** Les tailles de `ForgeText`, les espacements et
   l'ordre des blocs ne bougent pas. **Exception autorisée** : si un libellé
   déborde ou se tronque avec Archivo 700, on réduit le padding horizontal du
   contrôle concerné (jamais la taille du texte ni le libellé). Chaque
   retouche est listée dans la spec (§ Validation finale). L'échelle
   typographique 12 / 14 / 20 / 44 / 96 vient avec FT-092.
8. **Pas de réseau.** Aucune police n'est chargée hors du bundle de l'app,
   web compris.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| `Brightness` | thème | `light` | `ForgeColors.light` = colonne Clair | `forge_colors_test` AC-1 |
| `Brightness` | thème | `dark` | `ForgeColors.dark` = colonne Sombre | `forge_colors_test` AC-1 |
| Plateforme | `kIsWeb` | `true` / `false` | même famille mono, `Martian Mono` ; `forgeMonoFamilyFor` supprimé | `forge_theme_test` AC-2 (`forgeMonoFamily` est une constante) |
| `StepStatus` | état d'étape | `todo` | `fg4` | `forge_accent_rule_test` AC-6 |
| `StepStatus` | état d'étape | `active` | `prt` / `pr` | `forge_accent_rule_test` AC-6 |
| `StepStatus` | état d'étape | `done` | icône `ok`, libellé `fg1` | `forge_accent_rule_test` AC-6 |
| `StepStatus` | état d'étape | `skipped` | `fg3`, icône tiret | `forge_accent_rule_test` AC-6 |
| Bouton | variante | principal / secondaire / destructif / désactivé | § Règle de l'orange et § `ThemeData` | `forge_accent_rule_test` AC-5, AC-6 |

## Persistance / offline

`N/A`. Les polices sont des assets embarqués (invariant 8).

## Critères d'acceptation

- [x] **AC-1 :** `ForgeColors.light` et `ForgeColors.dark` ont exactement les
  valeurs du § Couleurs, y compris `onAccent`, `onError`, `paper`, `ink` et
  `pln`, et `copyWith` et `lerp` les couvrent. Aucune bordure n'utilise `hl`.
- [x] **AC-2 :** Polices.
  - `forgeFontFamily` vaut `Archivo` et `forgeMonoFamily` vaut `Martian Mono`.
  - Les variations attendues sont posées : `ForgeText.mono` porte
    `wdth` 75 et `wght`, `ForgeText.ui` porte `wght`, `ForgeText.display`
    utilise `Big Shoulders Display` avec `wght` 800, `height` 0,92 et
    `letterSpacing` 0.
  - Les trois TTF et leurs trois OFL sont dans `assets/fonts/` et déclarés dans
    `pubspec.yaml` ; les OFL sont enregistrés dans `proxyforgeLicenses`.
  - Inter et JetBrains Mono ont disparu.
  - Un build réel pour **macOS** et pour le **web** affiche Martian Mono
    condensée : capture comparée à la largeur `wdth` 100, collée.
- [x] **AC-3 :** `forgeTheme(b)` est entièrement explicite, selon le
  § `ThemeData`. `colorScheme.primary` vaut `#FF8C1A`, `onError` est défini,
  `surfaceTint` est transparent. La sélection de texte, le curseur, la bordure
  de focus et les `TextButton` sont en `fg1`. Les formes de dialogue, menu,
  infobulle, feuille, snackbar et bouton ont un rayon 0.
- [x] **AC-4 :** Rayons.
  - `ForgeRadius` n'expose que 0, 4 et 999.
  - Aucun nombre littéral en argument de rayon dans `lib/`.
  - `BoxShape.circle` n'apparaît que dans la liste C.
  - Les anneaux (`BoxShadow` à `spreadRadius` seul) sont remplacés par des
    bordures.
- [x] **AC-5 :** Règle de l'orange, la part à l'encre.
  - L'option choisie de `ForgeSegmented` est en inverse (`fg1` / `bg`).
  - `ForgeSwitch` activé, `ForgeCheckbox` cochée et `ForgeSlider` sont en
    `fg1`, avec un rayon 0.
  - Les liens, les boutons texte et la carte decklist web remplie sont en
    `fg1`.
  - L'impression sélectionnée porte un filet `fg1` de 2 px.
  - Aucun de ces composants n'utilise `pr`, `prt` ni `prbg`.
- [x] **AC-6 :** Règle de l'orange, la part à l'accent.
  - Le bouton principal de `ForgeButtons` et de `MobileButtons` est en `pr`,
    texte `onAccent` (**plus de `Colors.white`**), rayon 0. Désactivé, il est
    en `sf2` / `fg3` à opacité 0,6.
  - Le bouton destructif est en `er` / `onError`.
  - Les quatre états de `StepStatus` suivent le § Règle de l'orange.
  - La carte ouverte dans le panneau des impressions porte un filet `pr` de
    2 px.
  - Hors `theme/`, seuls les fichiers de la liste A référencent `.pr`, `.prt`
    ou `.prbg`.
- [x] **AC-7 :** Logo.
  - `ProxyforgeMark` dessine 9 carrés sans arrondi, huit en `fg1` et le centre
    en `pr`.
  - En 64 px, ce sont des carrés de 16 aux positions 4, 24 et 44.
  - En 16 et 24 px, ils suivent le tableau des petites tailles, en pixels
    entiers.
  - `BrandBar` respecte le logotype (Archivo 700, `fg1`, espace de 6 px).
  - L'écran de chargement web et le manifeste suivent le § Logo.
- [x] **AC-8 :** Hors `theme/`, la présentation n'a aucune couleur littérale
  (`Color(`, `Color.from`, `Colors.` sauf `transparent`), hors liste B.
- [x] **AC-9 :** Couverture des glyphes. Tout caractère non ASCII des chaînes
  littérales de `lib/` existe dans la table `cmap` d'Archivo, et dans celle de
  Martian Mono pour les chaînes affichées en mono.
- [x] **AC-10 :** Pas de débordement avec les vraies polices. Les tests qui
  rendent les segmentés des Réglages (Découpe, Fond perdu, Recto-verso, Traits
  de coupe), les boutons de Repos, d'En cours et de Terminé, et la barre du
  haut mobile chargent les polices embarquées (`loadBundledFonts`). Ils ne
  lèvent aucune erreur de débordement, en 960 × 680 et en 375 × 812.
- [x] **AC-11 :** Suite verte et preuves. Les éléments suivants sont collés
  dans la spec :
  - `flutter analyze`, sans nouvelle alerte ;
  - `flutter test`, entièrement vert ;
  - builds macOS, web et iOS ;
  - captures clair et sombre, rangées dans `refs/theme-forge/qa/` et liées
    depuis la spec :
    - desktop : Repos, En cours, Terminé, Aperçu, Réglages ;
    - mobile (simulateur iOS) : accueil, En cours, Terminé, et l'écran
      d'impression `token_print` ;
    - web : accueil 1280 et 720.

  Windows et Android ne sont pas capturables depuis le Mac : vérification
  visuelle par Matéo, notée en dette.

## Cible de convergence

### Architecture cible

- `presentation/theme/` contient seul les tokens :
  - `forge_colors.dart`, aux valeurs Forge ;
  - `forge_text.dart` : `ui`, `mono` condensée, `display` ;
  - `forge_radius.dart` (nouveau) ;
  - `forge_shadow.dart` (nouveau) ;
  - `forge_theme.dart` : thème Material entièrement explicite.
- Les widgets de la liste A portent seuls l'accent. Les écrans ne choisissent
  plus de couleur d'accent eux-mêmes ; la progression passe par le thème.

### Reliquats / dépréciations

- `forgeMonoFamilyFor(isWeb:)` et `forgeMonoFallback` sont supprimés.
- `fg2` reste un alias de `fg1` : dette.
- Inter, JetBrains Mono et leurs OFL sont supprimés.

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| 1 | présentation | `theme/forge_colors.dart` | valeurs Forge ; ajout de `onAccent`, `onError`, `paper`, `ink`, `pln` dans `copyWith` et `lerp` |
| 1 | présentation | les fichiers qui posent `hl` en `Border` ou `BorderSide` | passage à `bd` |
| 2 | présentation | `theme/forge_theme.dart`, `theme/forge_text.dart` | familles, variations, `display`, suppression de `forgeMonoFamilyFor` |
| 2 | assets, légal | `pubspec.yaml`, `assets/fonts/`, `lib/app/licenses.dart` | 3 TTF et 3 OFL ajoutés et enregistrés ; Inter et JetBrains Mono retirés |
| 3 | présentation | `theme/forge_theme.dart` | `ColorScheme` et thèmes de composants explicites |
| 3 | présentation | `widgets/design_dialogs.dart` (dialogues, `TextField`, bouton destructif) et les 5 `cursorColor: c.pr` | rendus par le thème, ou passés à `fg1` |
| 4 | présentation | `theme/forge_radius.dart` (nouveau), les 67 fichiers à `BorderRadius.circular`, les 14 `Radius.circular`, les rayons en paramètre, les 12 `BoxShape.circle` | § Arrondis |
| 4 | présentation | `theme/forge_shadow.dart` (nouveau) et les 48 `BoxShadow(` | ombre unique ; anneaux remplacés par des bordures |
| 5, 6 | présentation | `forge_segmented`, `forge_switch`, `forge_checkbox`, `forge_slider`, `forge_buttons`, `mobile_buttons`, `printing_tile`, `printings_panel`, `printings_sheet`, `step_list`, `mobile_step_list`, `drop_zone`, `back_picker_panel`, `back_tile`, `design_tiles`, `settings_panel`, `settings_row`, `language_selector`, `token_section`, `engine_indicator`, `card_group_frame`, `card_tile`, `mobile_card_tile`, et les 55 fichiers hors `theme/` qui lisent l'accent, `token_print` compris | règle de l'orange |
| 7 | présentation, web | `widgets/brand.dart`, `web/web_app_bar.dart`, `web/index.html`, `web/manifest.json` | logo Forge, nouvelle API |
| 8 | présentation | les fichiers à `Color(0x` (20), `Colors.` (16) et `Color.fromRGBO` (5) | tokens, ou exception de la liste B |
| 9 | présentation | chaînes de `lib/` | remplacement d'un glyphe absent, s'il y en a |
| 10 | tests | `test/support/web_home_support.dart` (`loadBundledFonts`) | charge Archivo, Martian Mono et Big Shoulders |

## Précédents réutilisés

| Mécanisme | Précédent (fichier:lignes) | Réutilisé tel quel / étendu / aucun |
|-----------|----------------------------|--------------------------------------|
| Garde-fou sur les sources (regex sur les fichiers de `lib/`) | `test/features/forge/domain/domain_purity_test.dart:8-25` | étendu : rayons, couleurs, accent, cercles |
| Bascule de tokens testée par valeur | FT-038, `test/features/forge/presentation/theme/forge_colors_test.dart` | étendu à tous les tokens |
| Polices embarquées chargées dans les tests | EN-005 / FT-089, `test/support/web_home_support.dart:11-17` | étendu (3 familles, tests desktop et mobile) |
| `ThemeExtension` `ForgeColors` | `lib/features/forge/presentation/theme/forge_colors.dart` | tel quel, avec 5 champs de plus |
| Licences embarquées dans `LicenseRegistry` | FT-036, `lib/app/licenses.dart`, `lib/main.dart:27` | étendu (3 OFL) |
| Écran de chargement HTML/CSS pur | FT-089, `web/index.html` | tel quel, couleurs et logo changés |

## Scénarios BDD de cadrage

### Couche présentation : tokens et thème

```gherkin
Feature: Tokens Forge

  Scenario: AC-1 - thème sombre
    Given le thème sombre
    Then bg vaut #0E0D0B, sf #191714, sf2 #24211C, hl #302C26, bd #34302A
    And fg1 vaut #F3EEE4, fg3 #A89F90, fg4 #99A89F90
    And pr vaut #FF8C1A, prt #FF9A33, prbg #3A1E08, onAccent #140A02
    And ok vaut #6FCF8E, wa #F5C451, er #F2545B, onError #0E0D0B
    And paper vaut #F2EDE4, ink #14110D, pln #2414110D

  Scenario: AC-1 - thème clair
    Given le thème clair
    Then bg vaut #E9E3D8, sf #F6F2EA, sf2 #DED6C8, hl #D5CCBC, bd #CDC3B3
    And fg1 vaut #14110D, fg3 #5C5347, fg4 #995C5347
    And pr vaut #FF8C1A, prt #A8480A, prbg #FFE1C2
    And ok vaut #276D44, wa #835900, erbg #F7E4E4, onError #FFFFFF

  Scenario: AC-2 - polices identiques sur toutes les plateformes
    Given n'importe quelle plateforme, web compris
    Then ForgeText.ui est en Archivo avec la variation wght
    And ForgeText.mono est en Martian Mono avec les variations wdth 75 et wght
    And ForgeText.display est en Big Shoulders Display, wght 800, height 0.92

  Scenario: AC-3 - thème Material sans orange parasite
    Given forgeTheme(dark) et forgeTheme(light)
    Then colorScheme.primary vaut #FF8C1A et surfaceTint est transparent
    And textSelectionTheme.cursorColor et selectionHandleColor valent fg1
    And un TextButton par défaut a un texte fg1
    And un AlertDialog, un Tooltip, un PopupMenu et une feuille modale ont un rayon 0

  Scenario: AC-9 - glyphes couverts
    Given les caractères non ASCII des chaînes littérales de lib/
    Then chacun figure dans la table cmap d'Archivo-Variable.ttf
```

### Couche présentation : composants

```gherkin
Feature: L'orange est réservé

  Scenario: AC-5 - une sélection est à l'encre
    Given un ForgeSegmented « ×2 · ×3 · ×4 » avec ×2 choisi
    Then l'option ×2 a le fond fg1 et le texte bg
    And aucune option n'utilise pr, prt ni prbg

  Scenario: AC-5 - interrupteur, case, curseur, lien
    Given un ForgeSwitch activé, une ForgeCheckbox cochée, un ForgeSlider et un lien « Choisir un fichier… »
    Then leur couleur active est fg1 et leurs rayons valent 0

  Scenario: AC-5 - impression sélectionnée
    Given le panneau des impressions avec CMM 641 sélectionnée
    Then sa vignette porte un filet fg1 de 2 px

  Scenario: AC-6 - action principale
    Given un bouton principal « Forger », actif puis désactivé
    Then actif, il a le fond pr, le texte onAccent et un rayon 0
    And désactivé, il a le fond sf2, le texte fg3 et l'opacité 0.6

  Scenario Outline: AC-6 - états d'étape
    Given la liste des étapes avec une étape <état>
    Then son libellé est <couleur>
    Examples:
      | état    | couleur |
      | active  | prt     |
      | done    | fg1     |
      | todo    | fg4     |
      | skipped | fg3     |

  Scenario: AC-6 - carte en cours
    Given le panneau des impressions ouvert sur Nadier's Nightblade
    Then sa carte dans la grille porte un filet pr de 2 px

  Scenario: AC-6 - liste autorisée A
    Given les sources de lib/ hors theme/
    Then seuls les fichiers de la liste A référencent .pr, .prt ou .prbg

  Scenario: AC-4 - trois rayons
    Given les sources de lib/
    Then aucune ne passe un nombre littéral en argument de rayon
    And BoxShape.circle n'apparaît que dans la liste C
    And ForgeRadius expose 0, 4 et 999

  Scenario: AC-7 - logo
    Given ProxyforgeMark dessiné en 64 × 64
    Then il peint 9 carrés de 16 × 16 aux positions 4, 24 et 44, sans arrondi
    And le carré central est pr, les huit autres fg1

  Scenario Outline: AC-7 - logo calé au pixel
    Given ProxyforgeMark dessiné en <taille>
    Then ses carrés font <côté> px aux positions <positions>
    Examples:
      | taille | côté | positions |
      | 16     | 4    | 1, 6, 11  |
      | 24     | 6    | 2, 9, 16  |

  Scenario: AC-8 - pas de couleur littérale
    Given les sources de lib/features/**/presentation/ hors theme/
    Then aucune ne contient Color(, Color.from ni Colors. (sauf transparent), hors liste B

  Scenario: AC-10 - rien ne déborde avec Archivo 700
    Given les polices embarquées chargées
    When les Réglages (onglet Deck) s'affichent en 960 × 680
    Then aucune erreur de débordement n'est levée
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `forge_colors.dart` | unitaire | `test/features/forge/presentation/theme/forge_colors_test.dart` (réécrit) | AC-1, deux thèmes, tous les champs, `lerp` |
| `forge_theme.dart`, `forge_text.dart`, `pubspec.yaml`, `licenses.dart` | unitaire | `test/features/forge/presentation/theme/forge_theme_test.dart` (nouveau) | AC-2, AC-3 ; assets et OFL présents ; Inter et JetBrains Mono absents |
| sources de `lib/` | garde-fou | `test/features/forge/presentation/theme/forge_tokens_guard_test.dart` (nouveau, sur le modèle de `domain_purity_test`) | AC-4 (rayons, cercles), AC-6 (liste A), AC-8 (liste B), aucune bordure en `hl` |
| polices et chaînes | unitaire (lecture de `cmap`) | `test/features/forge/presentation/theme/forge_glyphs_test.dart` (nouveau) | AC-9 |
| widgets partagés | widget | `test/features/forge/presentation/widgets/forge_accent_rule_test.dart` (nouveau) | AC-5, AC-6 |
| `brand.dart`, `web_app_bar.dart` | widget | `test/features/forge/presentation/widgets/brand_test.dart` (réécrit) | AC-7 |
| `web/index.html`, `web/manifest.json` | unitaire | `test/web/loading_screen_test.dart:22-36` (réécrit : `#7c5cf0`, `pf-in`, `#161a2b`, `#f8f9fc`) | AC-7 |
| écrans desktop et mobile | widget, vraies polices | `forge_page_test.dart`, `mobile_forge_page_test.dart` (étendus) | AC-10 |
| tests existants qui figent l'ancien thème | existants | `forge_page_test.dart:1355-1379` (« AC-7 - Theme tokens » : violet, `'Inter'`, `'Menlo'`, Consolas) et `forge_page_test.dart:1661-1670` (« AC-7 - Tokens » : `tip`, `tipFg`, `shim`) ; `web_seams_test.dart:206-207` (`forgeMonoFamilyFor`) | réécrits sur les valeurs Forge |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests | Code | Preuves |
|----|------------|---------------|-------|------|---------|
| AC-1 | § Couleurs | Tokens sombre / clair | `forge_colors_test`, `forge_tokens_guard_test` | `forge_colors.dart`, bordures en `hl` | — |
| AC-2 | § Polices | polices identiques | `forge_theme_test` | `forge_text.dart`, `pubspec.yaml`, `licenses.dart` | captures macOS et web (wdth) |
| AC-3 | § `ThemeData` | thème sans orange parasite | `forge_theme_test` | `forge_theme.dart` | — |
| AC-4 | § Arrondis, § Ombre | trois rayons | `forge_tokens_guard_test` | `forge_radius.dart`, `forge_shadow.dart`, fichiers concernés | — |
| AC-5 | § Règle de l'orange | sélection, interrupteur, impression | `forge_accent_rule_test` | widgets partagés | — |
| AC-6 | § Règle, liste A | action principale, étapes, carte en cours, liste A | `forge_accent_rule_test`, `forge_tokens_guard_test` | widgets de la liste A, écrans | — |
| AC-7 | § Logo | logo | `brand_test`, `loading_screen_test` | `brand.dart`, `web_app_bar.dart`, `web/` | — |
| AC-8 | liste B | pas de couleur littérale | `forge_tokens_guard_test` | fichiers concernés | — |
| AC-9 | § Polices | glyphes couverts | `forge_glyphs_test` | — | — |
| AC-10 | invariant 7 | rien ne déborde | `forge_page_test`, `mobile_forge_page_test` | paddings retouchés, listés | — |
| AC-11 | tous | — | suite complète | — | analyze, test, builds, captures |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-12-09 | FT-038 : accent violet `#7C5CF0`, neutres gris-bleu | Forge : orange `#FF8C1A`, fonds encre et papier (maquette `refs/theme-forge`) | `forge_colors_test` et `forge_page_test` réécrits |
| 2026-12-09 | Décision du 2026-09-07 : mono système (Menlo / Consolas) hors web, JetBrains Mono sur le web, Inter partout | Archivo, Martian Mono condensée et Big Shoulders Display, embarquées partout | `forgeMonoFamilyFor` supprimé, `loadBundledFonts`, `web_seams_test` |
| 2026-12-09 | Rayons libres (13 valeurs) et défauts Material | Trois rayons, 0 / 4 / 999, fixés aussi dans le thème | fichiers concernés |
| 2026-12-09 | Accent pour les sélections, les liens, le curseur et le focus ; graine Material violette | Orange réservé ; le reste à l'encre ; thème Material explicite | widgets partagés, `forge_theme.dart` |
| 2026-12-09 | Bloc de tokens de la maquette : `seed : #FF8C1A` | Pas de graine : `ColorScheme` explicite (une graine génère des tons non maîtrisés) | § `ThemeData` |
| 2026-12-09 | CSS de la maquette : vert `#2E7D4F` et ambre `#9A6A00` en clair | Bloc de tokens : `#276D44` et `#835900` (AA) | § Couleurs |
| 2026-12-09 | `hl` = surface 2 et filet | `hl` = survol seulement, valeur dérivée ; les filets passent à `bd` | § Couleurs |
| 2026-12-09 | `fg4` distinct (gris clair) | `fg4` = `tx2` à 60 % (opacité `.dis`) | § Couleurs |
| 2026-12-09 | Ombre des fenêtres de la maquette (`0 0 0 1px --ln, 0 20px 30px`) | Ombre `--sh` du bloc de tokens ; l'ombre des fenêtres relève du canevas | § Ombre |
| 2026-12-09 | Pas de maquette mobile Forge | Tokens Forge (rayon 0 des feuilles compris) appliqués au mobile sans recomposition, comme le prévoit le bloc de tokens | § Référence design canonique |
| 2026-12-09 | Maquette : « Changer les artworks », grille En cours à 6 colonnes | Non retenus dans FT-091 : copy gardée, grille à trancher dans FT-092 (8 colonnes recommandées) | `refs/theme-forge/README.md` |
| 2026-12-09 | Marque provisoire de la barre de titre (carrés de 17 × 18) | Passe logo, variante A : carrés de 16, gouttière 4, marge 4, calés au pixel en 16 / 24 / 32 / 48 ; logotype Archivo 700 ; tuile d'icône en encre | § Logo, AC-7 |
| 2026-12-09 | Couleurs exactes des fichiers du logo (`#0E0D0B`, `#F2EDE4`) dans l'app | `fg1` des tokens (écart imperceptible) | § Logo |
| 2026-12-09 | Accroche web en Big Shoulders dans FT-091 | Renvoyée à FT-092, avec l'échelle typographique (la maquette met 84 px, le code 38 / 32 et 24 en web étroit) | § Polices |
| 2026-12-09 (P3) | Bouton destructif écrit à la main dans `design_dialogs.dart` (`FilledButton.styleFrom(backgroundColor: er)`) | `ForgeDestructiveButton` (`forge_buttons.dart`, liste A inchangée) : `er` / `onError`, rayon 0, testable seul | `forge_accent_rule_test` AC-6 |
| 2026-12-09 (P3) | Bouton secondaire `active` (Réglages ouverts) en `prbg` / `prt` ; bouton tonal (« Essayer avec un exemple ») en `prbg` / `prt` | Lecture de « tout le reste passe à l'encre » : secondaire actif = filet `fg1`, texte `fg1` (élément choisi) ; tonal = texte `fg1`, sans accent | `forge_accent_rule_test` AC-5 |
| 2026-12-09 (P3) | Carte decklist web remplie testée dans `forge_accent_rule_test` | Testée dans `web_home_test` (groupe FT-091 AC-5), qui a déjà le harnais de l'accueil web | — |
| 2026-12-09 (P3) | AC-9 Martian Mono : « chaînes affichées en mono » | Heuristique : chaînes littérales des `Text` / `TextSpan` dont le style est `ForgeText.mono(…)` ; une valeur calculée ailleurs n'est vue que par le contrôle Archivo | `forge_glyphs_test` |
| 2026-12-09 (P3) | — | Vérification précoce de `wdth` 75 : rapport de largeur 75 / 100 = 0,857 sous `flutter_tester`, sur un vrai build macOS et sur un vrai build web (`refs/theme-forge/qa/ac2-wdth-macos.png`, `ac2-wdth-web.jpg`) | AC-2 |
| 2026-12-09 (P5) | Copy « la 2ᵉ face reste celle de … » (`formats.dart:674`) | « la 2e face … » : `ᵉ` (U+1D49) est absent d'Archivo (AC-9) ; seul glyphe manquant | `designs_widgets_test` resynchronisé |
| 2026-12-09 (P5) | Chip « Coller » mobile (`MobileChipButton`) en `prbg` / `prt` | À l'encre : `sf2` / `fg1`, rayon 0 (pas l'action principale) | `mobile_buttons.dart` |
| 2026-12-09 (P5) | Numéro d'étape en `fg4` | `fg3` (« numéros : non », § Règle de l'orange) ; libellé selon l'état | `step_list`, `mobile_step_list` |
| 2026-12-09 (P5) | Pouce de curseur rond à anneau `pr` | Pouce carré plein `fg1`, piste rectangulaire (contrôle, rayon 0) | `forge_slider.dart` |
| 2026-12-09 (P5) | Fond du héros web (`web_hero.dart`, repris par le décor de l'accueil téléphone) : base violette et halos `pr` | Aplat `sf2`, sans halo (l'orange n'est pas un décor) | `web_hero.dart` |
| 2026-12-09 (P5) | Ombres floues de la vitrine web, du décor mobile, des miniatures de pages, du bouton loupe | Supprimées (« ailleurs, aucune ombre ») ; `ForgeShadow` sur ce qui flotte : panneaux des impressions, des dos et des réglages, agrandissement et ses flèches, feuilles mobiles, bandeau d'annulation, infobulles. L'ombre des panneaux passe de (0, −8) à (0, 10) | fichiers concernés |
| 2026-12-09 (P5) | Survol des tuiles (carte, impression, dos, jeton) : anneau `pr` ou `hl` | Filet `bd` de 1 px au repos comme au survol ; la carte garde son soulèvement de 2 px ; seules la carte ouverte (`pr`) et l'élément choisi (`fg1` 2 px) changent de filet | `card_tile`, `printing_tile`, `back_picker_panel`, `token_section` |
| 2026-12-09 (P5) | Cadre d'un groupe de cartes ouvert (`card_group_frame.dart`) en `pr` | `fg1` 2 px (fichier hors liste A) ; la tuile ouverte du groupe garde son filet `pr`. Le cadre de groupe mobile (`mobile_card_tile.dart`, liste A) garde `pr` | à revoir à l'œil (AC-11) |
| 2026-12-09 (P5) | Fonds de remplacement des images en `hl` | `sf2` (`hl` = survol seulement) | fichiers concernés |
| 2026-12-09 (P5) | `token_print` : « Ouvrir les réglages » / « Relancer » (sélecteur d'imprimante) et « Réessayer » (recherche) en bouton principal orange | Boutons secondaires (même hauteur) : ce ne sont pas l'action principale de l'écran. « Ajouter à la série » reste orange dans l'aperçu du ticket, « Imprimer maintenant » reste secondaire : **question ouverte pour Matéo** | `printer_picker_sheet`, `token_search_message` |
| 2026-12-09 (P5) | Ticket thermique : anneaux et ombres | Filet `bd` de 1 px, sans ombre ; le blanc du papier reste littéral (liste B) | `ticket_paper.dart` |
| 2026-12-09 (P5) | Tests : `licenses_test` attendait 3 licences ; deux tests des Réglages exigeaient aucune `Opacity` dans toute la page | 6 licences (3 OFL) ; l'absence d'`Opacity` est vérifiée dans le panneau des Réglages, le bouton principal désactivé derrière portant son opacité `.dis` | `licenses_test`, `forge_page_test` |
| 2026-12-09 (P5) | Garde-fous P3 : lexeur sans interpolations ; liste de caractères de la spec avec `ᵉ` | Lexeurs qui suivent `${…}` ; `ᵉ` retiré de la liste (remplacé dans la copy), un test vérifie qu'il ne revient pas | `forge_glyphs_test`, `forge_tokens_guard_test` |
| 2026-12-09 (P6) | Thème : `border`, `enabledBorder` et `focusedBorder` posés séparément | Une seule `border` d'état (`WidgetStateInputBorder` : `bd`, `fg1` 2 px au focus, `er` en erreur). Relevé sur le simulateur : `InputDecoration.collapsed` du champ de recherche des jetons héritait de l'`enabledBorder` du thème (double cadre) | `forge_theme_test` AC-3 (commit b7f40ae) |
| 2026-12-09 (P6) | Libellé de `MobileSecondaryButton` aligné à gauche quand il passe sur deux lignes | Centré : Archivo 700 est plus large qu'Inter 500 et « Copier la decklist actualisée » passe sur deux lignes en 402 pt de large. Seule retouche de mise en page de l'invariant 7, sans changer padding ni taille | `mobile_buttons.dart` (b7f40ae) |
| 2026-12-09 (P6) | Captures mobiles En cours et `token_print` sur le simulateur iOS | La course réelle (une carte en cache) se termine avant la capture : « En cours » mobile est rendu par le harnais `tool/qa/ft091_desktop_captures_test.dart` (375 × 812, polices embarquées). « `token_print` » = l'écran Jetons thermiques (recherche + imprimante) ; l'aperçu du ticket demande une imprimante BLE | AC-11 |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| `fg2` alias de `fg1` | AC-1 vérifie l'égalité | renommage `text` / `text2` dans un chantier de nettoyage | |
| `hl`, `wabg`, `erbg`, `onError` dérivés, absents de la maquette | AC-1 fixe les valeurs, contrastes calculés | à valider à l'œil dans les captures d'AC-11 | |
| `pr` en élément non textuel sur fond clair : 1,82:1 (< 3:1) | choix de la maquette | à reconsidérer si un retour d'accessibilité le demande | |
| Axes variables non vérifiés sur iOS et Android | AC-2 prouve macOS et web | capture iOS en AC-11 ; Android chez Matéo | |
| Windows et Android non capturés | builds CI (FT-083) | vérification visuelle par Matéo | |
| Échelle typographique non harmonisée (11 à 16 px, demi-points) | invariant 7 | FT-092 | |
| Interrupteur mobile natif (`CupertinoSwitch`, `mobile_switch_row.dart`) : piste et pouce restent ronds, couleurs Forge (`fg1`) | `mobile_settings_test` lit un `CupertinoSwitch` | interrupteur carré mobile avec la recomposition mobile | |
| Icônes d'app OS encore violettes (Windows : icône Flutter par défaut) ; `LaunchScreen` iOS blanc ; `ic_launcher_background` Android `#7C5CF0` ; favicon et icônes PWA | — | FT-093, après la passe logo | |
| `process_upscale_runner_test` « AC-7 - Kill » : délai de 30 s dépassé dans la suite complète, vert seul ; **même échec sur `main` (cfa9928)**, sans lien avec FT-091 | `main` : 1487 + 1 échec ; branche : 1577 + 1 échec ; le fichier seul : 9 / 9 | rendre le test indépendant de la charge (FT-031 / FT-083) | |

## Validation finale / preuves

Relevé le 2026-12-09, branche `ft/theme-forge` à b7f40ae (+ ce commit [QA]).

**Retouches de mise en page (invariant 7).** Aucun padding ni aucune taille
modifiés. Une seule retouche : libellé de `MobileSecondaryButton` centré
quand il passe sur deux lignes (journal P6).

**Format.**

```text
$ dart format --output=none --set-exit-if-changed lib test tool
Formatted 452 files (0 changed) in 1.09 seconds.
```

**Analyse.** 127 infos, toutes `deprecated_member_use` du SDK
(`package:flutter/material.dart` → `material_ui`, `cacheExtent`). `main`
(cfa9928) en a 124 ; les 3 de plus sont l'import de `material.dart` des trois
nouveaux fichiers de test (`forge_theme_test`, `forge_accent_rule_test`,
harnais `tool/qa`). Aucune autre alerte.

```text
$ flutter analyze
127 issues found. (ran in 3.7s)
```

**Tests.**

```text
$ flutter test
00:36 +1577 -1: Some tests failed.
Failing tests:
  test/features/forge/data/process_upscale_runner_test.dart: AC-7 - Kill
    TimeoutException after 0:00:30.000000: Test timed out after 30 seconds.

$ flutter test test/features/forge/data/process_upscale_runner_test.dart
00:00 +9: All tests passed!

# même suite sur main (cfa9928), worktree jetable :
00:39 +1486 -1: …/process_upscale_runner_test.dart: AC-7 - Kill [E]
00:39 +1487 -1: Some tests failed.
```

L'échec « Kill » précède FT-091 (identique sur `main`) : il est inscrit au
registre des dettes. Tous les tests de FT-091 sont verts (1577).

**Builds** (après b7f40ae) :

```text
$ flutter build macos --release
warning: moteur d'upscale absent (…/third_party/engine) — lancez tool/fetch_engine
✓ Built build/macos/Build/Products/Release/proxyforge.app (65.4MB)

$ flutter build web --no-web-resources-cdn --base-href /
✓ Built build/web

$ flutter build ios --simulator
Xcode build done.                                           12,5s
✓ Built build/ios/iphonesimulator/Runner.app
```

Le web servi en local ne charge que des ressources locales : les trois TTF
depuis `assets/assets/fonts/`, aucune requête vers un CDN de polices.

**AC-2, `wdth` 75 sur de vrais builds** :
[macOS](../../refs/theme-forge/qa/ac2-wdth-macos.png),
[web](../../refs/theme-forge/qa/ac2-wdth-web.jpg) ; sur iOS, la decklist et
les détails d'étape s'affichent en Martian Mono condensée
([accueil](../../refs/theme-forge/qa/ios-accueil-light.png)).

**Captures (AC-11)**, dans `refs/theme-forge/qa/` :

| Écran | Clair | Sombre | Source |
|-------|-------|--------|--------|
| Desktop Repos | [clair](../../refs/theme-forge/qa/desktop-repos-light.png) | [sombre](../../refs/theme-forge/qa/desktop-repos-dark.png) | harnais `tool/qa`, 960 × 718 |
| Desktop En cours | [clair](../../refs/theme-forge/qa/desktop-en-cours-light.png) | [sombre](../../refs/theme-forge/qa/desktop-en-cours-dark.png) | harnais |
| Desktop Terminé | [clair](../../refs/theme-forge/qa/desktop-termine-light.png) | [sombre](../../refs/theme-forge/qa/desktop-termine-dark.png) | harnais |
| Desktop Aperçu | [clair](../../refs/theme-forge/qa/desktop-apercu-light.png) | [sombre](../../refs/theme-forge/qa/desktop-apercu-dark.png) | harnais |
| Desktop Réglages | [clair](../../refs/theme-forge/qa/desktop-reglages-light.png) | [sombre](../../refs/theme-forge/qa/desktop-reglages-dark.png) | harnais, vrai cubit |
| Mobile lanceur | [clair](../../refs/theme-forge/qa/ios-lanceur-light.png) | [sombre](../../refs/theme-forge/qa/ios-lanceur-dark.png) | simulateur iOS (iPhone 17) |
| Mobile accueil | [clair](../../refs/theme-forge/qa/ios-accueil-light.png) | [sombre](../../refs/theme-forge/qa/ios-accueil-dark.png) | simulateur iOS |
| Mobile En cours | [clair](../../refs/theme-forge/qa/mobile-en-cours-light.png) | [sombre](../../refs/theme-forge/qa/mobile-en-cours-dark.png) | harnais, 375 × 812 |
| Mobile Terminé | [clair](../../refs/theme-forge/qa/ios-termine-light.png) | [sombre](../../refs/theme-forge/qa/ios-termine-dark.png) | simulateur iOS, vraie course Scryfall |
| Mobile `token_print` | [clair](../../refs/theme-forge/qa/ios-jetons-light.png) | [sombre](../../refs/theme-forge/qa/ios-jetons-dark.png) | simulateur iOS |
| Web accueil 1280 | [clair](../../refs/theme-forge/qa/web-accueil-1280-light.jpg) | [sombre](../../refs/theme-forge/qa/web-accueil-1280-dark.jpg) | build web, panneau navigateur |
| Web accueil 720 | [clair](../../refs/theme-forge/qa/web-accueil-720-light.jpg) | [sombre](../../refs/theme-forge/qa/web-accueil-720-dark.jpg) | build web |

**Revue à l'œil des captures.**

- Orange seulement sur Forger / Ouvrir le PDF / Partager le PDF, l'étape en
  cours (icône, libellé, barre) et la progression ; carré central du logo.
- Sélections des segmentés en inverse (`fg1` / `bg`), focus du champ en `fg1`
  2 px, boutons secondaires en filet `bd`, tout est carré.
- `ok` / `okbg` du bandeau Terminé, `wa` de l'avertissement et `erbg` / `er`
  du bandeau d'erreur mobile lisibles dans les deux thèmes ; `hl` n'est vu
  qu'au survol (non capturable).
- Deux défauts relevés et corrigés (b7f40ae) : double cadre du champ de
  recherche des jetons, libellé sur deux lignes aligné à gauche.
- « court » (Recto-verso) est la copy existante (`formats.dart:118`), pas
  une troncature.

**Non vérifié ici.** Windows et Android (dette) ; le cadre `fg1` 2 px d'un
groupe ouvert dans le panneau des impressions (`card_group_frame`) n'est
couvert que par les tests ; l'aperçu du ticket thermique demande une
imprimante BLE.

**Question ouverte pour Matéo** (journal P5) : dans l'aperçu du ticket,
« Ajouter à la série » reste orange et « Imprimer maintenant » secondaire.

**Verdict : GO** pour le périmètre FT-091 (AC-1 à AC-11), avec une réserve
sur la lettre d'AC-11 : la suite n'est pas entièrement verte à cause du seul
test « Kill », dont l'échec est identique sur `main` et inscrit au registre
des dettes.

## Hors scope

- **Recomposition des écrans desktop (FT-092)**, sur la maquette
  `refs/theme-forge`, avec un héros par écran :
  - Repos : planche vide en pointillé, puis « 71 cartes reconnues » ;
  - En cours : compteur héros avec son unité, grille des cartes qui arrivent
    (la carte en cours atténuée et entourée d'orange), upscale avec compteur ;
  - Terminé : « 8 planches » en Big Shoulders 44, planches sur plusieurs
    rangées, ZIP en ligne secondaire ;
  - Aperçu : badges sortis de l'image ;
  - échelle typographique 12 / 14 / 20 / 44 / 96 et accroche web en Big
    Shoulders ;
  - deux points à trancher : « Changer les artworks », et la grille à 8
    colonnes.
- **Icônes d'application (FT-093)**, sur la passe logo figée
  (`refs/theme-forge/logo/`) : macOS, Windows `.ico`, iOS, Android
  adaptatif et monochrome, favicon, PWA, `LaunchScreen`. Le chantier reprend
  `tool/gen_icon.swift` et `tool/gen_mobile_icons.sh` (FT-042, FT-051,
  EN-005).
  - Les fichiers générés sont comparés aux PNG de la passe logo.
  - Les PNG de l'export ne sont **pas** copiés tels quels : l'iOS 1024 a un
    canal alpha, que l'App Store refuse.
- **Mobile et accueil web recomposés** façon Forge : aucune maquette.
- Captures des stores, README illustré.

## Artefacts temporaires

- `refs/theme-forge/prompts/` : historique des passes et prompt de la passe
  logo, gardé tant que la maquette est canonique.
- `refs/theme-forge/logo/` : **canonique** (marque, logotype, icônes),
  gardé jusqu'à son remplacement.
- `refs/theme-forge/qa/` : captures d'AC-11, à garder ou purger en P7.
