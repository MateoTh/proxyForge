---
id: FT-084
title: "Aperçu desktop : voir une carte en grand (loupe, vue grande carte, depuis la grille et la bande des impressions)"
status: done
priority: medium
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-009, FT-060, FT-064, FT-065, FT-077, FT-080, FT-082]
evolves: "FT-009 (tuile et panneau de l'Aperçu), FT-064 (retournement de la tuile)"
created: 2026-12-07
updated: 2026-12-08
started: 2026-12-07
completed: 2026-12-08
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-084 : Voir une carte en grand dans l'Aperçu (desktop)

## Contexte

Demande du 2026-12-07 : à 136 px de large, on ne lit pas la carte (texte,
détails de l'illustration, cadre). Pour choisir entre deux impressions ou
vérifier un design perso, il faut pouvoir la voir en grand, sans perdre le
geste actuel (clic sur la tuile = ouvrir les impressions).

Prompt : `refs/proxyforge/PROMPT-CLAUDE-DESIGN-agrandir.md`. Maquette :
`refs/agrandir/` (export du 2026-12-07).

Arbitrages de l'utilisateur du 2026-12-07 :

- **Approche 2** (loupe + Espace + vue grande carte), recommandée par Claude
  Design ; l'approche 1 (aperçu au survol) est écartée. Espace et
  l'infobulle de la loupe sont retirés ensuite (pivot 2026-12-07).
- **Découpage** : FT-084 = desktop ; le mobile (appui long, plein écran,
  loupe de la feuille, planches G1 → G5) devient **FT-085**, ouverte après la
  clôture de FT-084.
- **Écrans sans planche** : la vue d'un **design perso** est extrapolée de
  2·B et de la légende « Perso · nom » de la tuile (FT-077) ; le plein écran
  mobile en mode impressions sera extrapolé de 2·E et G3 dans FT-085.
- **Coexistence** : FT-083 (build Windows, outillage) reste dans
  `specs/active/` en attente des essais sous Windows. FT-084 est menée sur la
  branche `ft/agrandir` (worktree `proxyforge-agrandir`), sans fichier commun
  avec FT-083.

Relecture adversariale du 2026-12-07 (24 points) intégrée dans cette
version : scans Gatherer gardés dans l'état, layouts arbitrés, clavier et
focus décrits, mesures reprises de la maquette, copieurs de `PreviewCard`
listés, mise à l'échelle recalculée.

Écart avec le script Python : aucun (pas d'Aperçu dans le script).

## Objectif

1. Une **loupe** sur la tuile survolée ouvre une **vue grande carte** centrée qui montre ce qui sera imprimé,
   avec ses infos, Recto / Verso, ← → vers la carte voisine et « Changer
   d'impression ».
2. La même vue depuis la **bande des impressions**, en mode « impressions » :
   ← → d'une impression à l'autre, rien n'est appliqué avant « Utiliser
   cette impression ».

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-084-agrandir-carte.md` | Source de vérité exécutable |
| 2 | Demande produit | échange du 2026-12-07, prompt `refs/proxyforge/PROMPT-CLAUDE-DESIGN-agrandir.md` | Intention + règles 1 à 6 du prompt |
| 3 | UX / maquette | `refs/agrandir/maquette/proxyforge-agrandir.dc.html`, planches 2·A → 2·F2 et H | Figée ci-dessous |
| 4 | Maquettes existantes | `refs/apercu/`, `refs/langue/`, `refs/designs-perso/` | Tuile, bande, légende « Perso », tokens |
| 5 | Précédents | FT-064 (verso), FT-077 (crop en overlay d'état), FT-080 (langue par carte), FT-082 (scans Gatherer) | Mécanismes réutilisés |

## Référence design canonique (si UI)

Une seule référence : `refs/agrandir/maquette/proxyforge-agrandir.dc.html`,
**planches 2·A → 2·F2 et H** (desktop). Les planches 1·* (approche 1) ne font
pas foi ; G1 → G5 relèvent de FT-085. Le source HTML fait foi (tokens,
dimensions, copy), pas un rendu.

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| Grille, tuile survolée | 960 × 680 | 2·A clair / sombre | Loupe, position, cohabitation avec les badges (l'infobulle de la planche est retirée, pivot 2026-12-07) |
| Vue grande carte, carte simple | 960 × 680 | 2·B | Mise en page, infos, actions, raccourcis affichés |
| Vue, double face | 960 × 680 | 2·C | Bascule Recto / Verso, titre de face, ligne de l'autre face |
| Vue, dernière colonne + panneau ouvert | 960 × 680 | 2·D | Vue centrée au-dessus du panneau ; retour à l'état d'avant |
| Vue depuis la bande | 960 × 680 | 2·E | Loupe des vignettes, mode « impressions », actions |
| Chargement / basse définition | 960 × 680 | 2·F1, 2·F2 | États de l'image |
| Composants | — | H clair / sombre | Dimensions, états, copy |
| Vue d'un design perso | 960 × 680 | **extrapolée** de 2·B + légende « Perso · nom » (`refs/designs-perso/`) | Arbitrage utilisateur du 2026-12-07 |

## Contrat UI / copy / responsive (si UI)

| Flux / écran | Titres / copy figés | Blocs / ordre | Composants partagés | Variantes responsive | Notes |
|--------------|---------------------|---------------|---------------------|----------------------|-------|
| Loupe sur la tuile (2·A, H) | **Pas d'infobulle** (pivot 2026-12-07) ; libellé d'accessibilité **« Agrandir »** | bas-droite de l'image, à 3 px du bord ; à **34 px** du bord droit quand le badge basse déf. est là | `ZoomButton` (nouveau) | — | 28 × 28, radius 6, icône `max` 14. Repos : fond `sf`, bordure `hl`, icône `fg1`, ombre `0 1 3 rgba(25,30,37,.18)` ; survol : fond et bordure `pr`, icône blanche, ombre `0 2 6 rgba(25,30,37,.25)` ; pressé : `pr`, ombre interne, échelle 0,94. Visible seulement sur la tuile survolée. Hors de l'ordre de tabulation |
| Fond (2·B) | — | `--scrim` sous la barre de 38 px (`BrandBar`), jusqu'en bas | — | — | Clic sur le fond = fermer |
| Boîte de la vue (2·B) | En-tête **« Carte {i} / {N} »** (mono 12, `fg3`) ; ✕ libellé **« Fermer (Échap) »** | boîte centrée 760 × 571, radius 12, fond `sf`, bordure `hl`, ombre `0 24 60 rgba(25,30,37,.35)`. À gauche une colonne de 420 px, fond `sf2`, bordure droite `hl`, qui centre la carte 380 × 531 radius 18 (anneau 1 px `hl`). À droite la colonne d'infos (marges 16 / 16 / 18 / 24) : en-tête, titre, ligne de l'autre face, ligne code + langue + étiquette de cadre, bascule, tableau d'infos, avertissement ; en bas l'action puis les raccourcis | `CardZoomView` (nouveau) | voir « Mise à l'échelle » | Titre 18 / 600, interlettrage −0,01 em |
| Flèches (2·B) | libellés **« Carte précédente »** / **« Carte suivante »** ; en mode impressions **« Impression précédente »** / **« Impression suivante »** | cercles 40 px de part et d'autre de la boîte, à 24 px d'elle, sur le fond | — | — | États repos / survol / **désactivée** (H) : désactivée à la première et à la dernière (pas de boucle) |
| Infos (2·B) | Libellés **« Impression »**, **« Langue »**, **« Artiste »**, **« Exemplaires »**, **« Image »** | Impression = nom de l'édition + année ; Langue = `CardLanguage.label` ; Artiste ; Exemplaires = `×{qty}` ; Image = voir Variantes | — | — | Une ligne sans valeur connue est masquée (artiste, année) |
| Ligne de l'autre face (2·C) | **« Verso : {nom du verso} »** quand le recto est affiché, **« Recto : {nom du recto} »** quand c'est le verso (13, `fg3`) | sous le titre | — | — | Double face avec verso connu seulement |
| Bascule (2·C, H) | **« Recto »** / **« Verso »** (h 32) | sous la ligne code / langue | `ForgeSegmented` existant | — | Double face avec verso connu seulement |
| Action, mode cartes (2·B) | **« Changer d'impression »** (h 36, icône `layers`) | bas de la colonne | `ForgeSecondaryButton` existant | — | Ferme la vue et ouvre le panneau de la carte affichée. Absente si la carte n'a pas d'autres impressions connues (`oracleId == null`) |
| Actions, mode impressions (2·E) | **« Utiliser cette impression »** (primaire) ; **« Retour aux impressions »** (secondaire) | bas de la colonne | `ForgePrimaryButton`, `ForgeSecondaryButton` | — | « Utiliser cette impression » absente quand l'impression affichée est déjà la sélectionnée |
| Pastille d'état, mode impressions (2·E, H) | **« Sélectionnée »** (fond `prbg`, texte `prt`) / **« Non appliquée »** (fond `hl`, texte `fg2`) | à droite de l'en-tête « Impression {i} / {N} » | — | — | — |
| Raccourcis affichés (2·B, H) | **« ← → Carte voisine »** (mode impressions : **« ← → Impression voisine »**), **« Échap Fermer »** ; double face : **« ↑ ↓ »** à côté de la bascule | sous l'action ; touches en pastille de touche (mono 11, bordure `bd`, fond `sf2`) | `KeyCap` (nouveau) | — | — |
| Loupe dans la bande (2·E) | Pas d'infobulle ; libellé d'accessibilité **« Agrandir — n'applique pas l'impression »** | bas-droite de la vignette (même règle de décalage que la tuile) | `ZoomButton` | — | Le clic sur la vignette applique toujours ; le clic sur la loupe n'applique rien |
| Chargement (2·F1) | **« Chargement de l'image HD… »** | pastille fond `tip`, texte `tipfg` 12, h 30, radius 6, avec rotor 14, centrée à 18 px du bas de la carte ; la vignette agrandie floutée 8 px derrière ; barre 3 px `pr` en bas de la carte | — | — | Infos et actions utilisables pendant le chargement |
| Échec du chargement (H) | **« Image HD indisponible — vignette affichée »** | même pastille, sans rotor | — | — | La vignette reste affichée, nette |
| Basse définition (2·F2) | Image = **« Scryfall · basse définition »** ; avertissement = `lowResTooltip(langue)` (« Image française en basse définition — l'upscale la compense en partie. ») | badge basse déf. `wa` en bas-droite de la carte ; avertissement sous les infos | `LowResBadge` (rendu public) | — | Image montrée telle quelle |
| Design perso (extrapolé) | Impression = **« Perso · {nom du design} »** (`persoLabel`) ; Image = **« Design perso · {W} × {H} »** | comme 2·B | — | — | Langue, Artiste masqués ; Exemplaires gardé |

### Mise à l'échelle

L'ensemble flèches + boîte mesure 888 × 571 (760 + 2 × (24 + 40)). Avec 24 px
de marge et la barre de 38 px, il tient tel quel dans une fenêtre d'au moins
936 × 657. En dessous, **l'ensemble** est réduit d'un seul facteur
`min(1, (largeur − 48) / 888, (hauteur − 38 − 48) / 571)`, ratio et
disposition gardés (à 800 × 600 : facteur 0,85, carte ≈ 322 px de large). Il
n'y a pas de taille de fenêtre minimale imposée par l'app (ni
`MainFlutterWindow.swift`, ni `windows/runner/main.cpp`) : le facteur continue
de baisser sous 800 × 600, sans autre changement.

### Copy interdite

| Libellé à proscrire | Pourquoi | Libellé retenu |
|---------------------|----------|----------------|
| Zoom, Loupe (comme libellé) | jargon ; « Zoom » est déjà le curseur du recadrage | Agrandir |
| Dos | réservé au dos de carte (FT-030) | Verso |
| Appliquer (dans la vue) | ambigu avec « Appliquer à n sur N » | Utiliser cette impression |
| Archive mystique (étiquette de cadre) | donnée d'exemple de la maquette, pas une sortie de `frameLabel` | sortie de `frameLabel` uniquement |

### Invariants de cohérence (si UI)

- Le clic sur une tuile ou une vignette garde son rôle (ouvrir les
  impressions, appliquer une impression). Le clic sur la loupe n'ouvre pas
  le panneau et n'applique rien.
- La vue montre **ce qui sera imprimé** : l'image d'impression de la carte
  (png Scryfall, ou scan Gatherer, FT-082), dans la langue de la tuile, ou
  le design perso (FT-077). Avec « couleurs d'impression » (FT-060)
  activées, la même correction que la grille. Pas l'image upscalée (elle
  n'existe qu'au forgeage).
- L'image grande vient **toujours du même objet** que la vignette de la
  tuile (même `ResolvedCard`, même `Printing`, même design) : elles ne
  peuvent pas montrer deux impressions ou deux langues différentes.
- Ouvrir, naviguer et fermer ne changent ni la decklist, ni la sélection,
  ni le panneau ouvert, ni le défilement de la grille. Seule exception : la
  face affichée (changer de face dans la vue retourne aussi la tuile, 2·C).
  Seuls « Changer d'impression » et « Utiliser cette impression » agissent.
- La face affichée est partagée entre la tuile et la vue (pivot de FT-064) ;
  changer d'impression remet au recto (comme FT-064).
- Échap ferme la vue **avant** tout le reste (crop, réglages, dos,
  panneau).
- Espace n'ouvre ni ne ferme la vue (pivot 2026-12-07) : il garde son rôle
  ordinaire (taper une espace, activer le bouton focalisé).
- Tant que la vue est ouverte, le Tab reste dans la vue ; à la fermeture,
  le focus revient à la page. Entrée sur un bouton focalisé active ce
  bouton, jamais l'action principale à sa place.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| Layout Scryfall | une seule image (`normal`, `split`, `flip`, `adventure`, `aftermath`, `saga`, `class`, `meld`, `leveler`…) | `image_uris` à la racine | une image grande (png > large) ; titre = `name` entier (« Fire // Ice » reste entier) ; pas de bascule | AC-1 |
| Layout Scryfall | deux images (`transform` dont les batailles, `modal_dfc`, `double_faced_token`, `reversible_card`) | `card_faces[0..1].image_uris` (règle `_twoSided` de `FaceExtractor`) | recto = face 0, verso = face 1, png > large ; titres = `card_faces[i].name` | AC-1 |
| Layout Scryfall | `reversible_card` | `oracle_id` absent à la racine | agrandissable (il a des images) ; « Changer d'impression » absente comme sur la tuile aujourd'hui | AC-1, AC-3 |
| Objet Scryfall | `artist` | racine, ou par face (`card_faces[i].artist`) | artiste de la face affichée, sinon celui de la racine ; absent → ligne masquée | AC-1 |
| Objet Scryfall | `set_name`, `released_at` | présents / absents | `set_name` absent → code d'édition en majuscules (règle de `Printing`) ; `released_at` absent → `releaseYear = null`, année masquée (le tri de `Printing` garde son repli 1993) | AC-1 |
| Objet Scryfall | `frame_effects`, `border_color`, `promo` | — | portés par `ResolvedCard` et `PreviewCard` pour que `frameLabel` serve aussi en mode cartes | AC-1, AC-2 |
| Nom affiché | carte hors anglais | `printedName` | **titre = `name` anglais**, comme la tuile (2·F2) ; le nom imprimé n'est pas montré | AC-5 |
| Double face | verso connu ? | `backLargeUrl == null` (faces sans image propre) | pas de bascule ni de ligne de l'autre face (comme le badge inerte de FT-064) | AC-5 |
| Source de l'image | Scryfall | URL `/png/` ou `/large/` | Image = « Scryfall png · 745 × 1040 » ou « Scryfall large · 672 × 936 » (dimensions **nominales** Scryfall, affichées dès l'ouverture) | AC-5 |
| Source de l'image | Gatherer (FT-082) | clé dans `PreviewState.sharp` | image = `Scan.front` / `Scan.back`, gardés dans l'état ; Image = « Gatherer » puis « Gatherer · W × H » une fois l'image décodée ; pas de badge ni d'avertissement basse déf. | AC-2, AC-5 |
| Source de l'image | design perso | `design != null` | recto = `frontPath` ; verso = `backPath`, sinon le verso Scryfall (règle de `withDesign`) ; Image = « Design perso · W × H » (`Design.size`) pour une face du design, ligne Scryfall pour un verso Scryfall ; pas de badge basse déf. (priorité design > Gatherer > Scryfall) | AC-5 |
| `PreviewCard` | `lowRes` | `true`, source Scryfall | Image = « Scryfall · basse définition » + badge + avertissement | AC-5 |
| `PreviewCard` | `fallback` (FT-080) | carte restée en anglais | Langue = « Anglais » ; la raison existante `fallbackReason` en note sous les infos | AC-5 |
| `PreviewCard` | `thumbnailUrl` | `null` (carte introuvable) | pas de loupe, sautée par la navigation | AC-3, AC-4 |
| `PreviewCard` | `missingDesign` | `true` | pas de loupe, sautée par la navigation | AC-3, AC-4 |
| Carte répartie (FT-065) | groupes | n ≥ 2 | **un arrêt par tuile** (par groupe) ; Exemplaires = `×n` du groupe ; N = nombre de tuiles agrandissables | AC-4 |
| Mode de la vue | `ZoomMode` | `cards` | ← → sur les tuiles agrandissables de la grille, dans l'ordre de `PreviewGrid.items` | AC-4 |
| Mode de la vue | `ZoomMode` | `printings` | ← → sur les impressions de la bande, **dans son ordre** (fonction pure partagée avec la bande), designs exclus ; image dans la langue que montre la bande (règle `shownLanguage` extraite en fonction pure) | AC-7 |
| Mode impressions | carte sur design perso | aucune variante `isCurrent` | toutes « Non appliquée » ; « Utiliser cette impression » = même effet qu'un clic sur la vignette (le design est retiré) | AC-7 |
| Mode impressions | carte répartie | `applyTo` < total | « Utiliser cette impression » = même effet qu'un clic sur la vignette, avec le compteur « Appliquer à » réglé dans le panneau | AC-7 |
| Clés de carte | reconstruction (langue, fusion, `_rebuildCards`) | clé de la vue disparue | la vue se ferme ; `flipped` ne garde que les clés encore présentes | AC-2 |
| Jetons | `TokenTile`, panneau des dos | — | hors périmètre (aucune loupe) | — |

## Persistance / offline

| Flux | Stockage | Succès | Échec | Notes |
|------|----------|--------|-------|-------|
| Image grande | cache image Flutter (comme les vignettes) | — | Scryfall ou Gatherer injoignable → « Image HD indisponible — vignette affichée » | pas de cache disque ; les images voisines (← →) sont préchargées (`precacheImage`) |
| Scans Gatherer | `PreviewState.scans` (`Map<String, Scan>`, clé `sharpKey`) | gardés avec le repère `sharp` | — | en mémoire seulement, comme `sharp` aujourd'hui |

## Critères d'acceptation

- [x] AC-1 Domaine : `ResolvedCard` et `Printing` portent l'image grande
      (recto, et verso pour les layouts à deux images ; png sinon large),
      les noms de face, l'artiste par face, `setName`, `releaseYear`,
      `frameEffects`, `promo` (`borderColor` existe déjà) ; fixtures `test/fixtures/scryfall/` :
      carte simple, `modal_dfc.json`, `transform.json`, `split.json`,
      `adventure.json` (nom entier, une image), `reversible_card.json`, carte sans `artist` ni `released_at`.
- [x] AC-2 Cubit / état : `PreviewCard` porte ces champs dans **ses huit
      copieurs** (`sharpened`, `withQty`, `withExplicitLang`, `onOwnLine`,
      `mergedWith`, `withDesign`, `withoutDesign` — qui retrouve l'image
      Scryfall via `printLargeUrl` —, `withPrinting`), chacun tiré du même
      objet que la vignette ; `_checkScan` garde `Scan` dans
      `PreviewState.scans` et la carte nette montre le scan ;
      `PreviewState.flipped` + `toggleFace(key)`, remis au recto par un
      changement d'impression ; `PreviewState.zoom` (`ZoomSession`) avec
      `openZoom`, `openZoomPrinting`, `zoomStep(±1)`, `zoomFace`,
      `closeZoom`, `useZoomedPrinting` ; la vue se ferme si sa clé disparaît ;
      `zoom` n'entre jamais dans l'instantané d'annulation (`PreviewUndo`).
- [x] AC-3 Loupe : au survol d'une tuile agrandissable, la loupe apparaît
      (3 px, ou 34 px avec le badge basse déf.) ; clic → vue sur cette carte
      et la face que montre la tuile, panneau inchangé ; pas d'infobulle ;
      pas de loupe sans vignette ni sur un design manquant.
- [x] AC-4 Clavier, navigation : Espace n'ouvre pas la vue (pivot
      2026-12-07). Dans la vue : Échap, clic sur le fond, ✕ ferment ; ← →
      passent à la tuile voisine, flèches désactivées aux bouts ; ↑ ↓
      changent de face (double face) ; Entrée = « Changer d'impression »
      quand aucun bouton n'a le focus, sinon Entrée active le bouton
      focalisé. Échap ferme la vue avant le crop, les réglages, le dos et le
      panneau. Tab reste dans la vue ; à la fermeture, le focus revient à la
      page (Échap y agit de nouveau).
- [x] AC-5 Contenu : en-tête « Carte i / N », titre, ligne de l'autre face,
      code, langue, étiquette de cadre, infos selon les variantes (Scryfall,
      Gatherer, design perso, basse définition, restée en anglais) ;
      chargement (vignette floutée, barre, pastille) puis image ; échec ;
      correction de couleurs quand elle est active ; mise à l'échelle sous
      936 × 657.
- [x] AC-6 Sans effet de bord : ouvrir, naviguer, fermer laissent decklist,
      sélection, panneau ouvert et défilement inchangés ; changer de face
      dans la vue retourne la tuile ; « Changer d'impression » ferme et ouvre
      le panneau de la carte affichée (qui peut être une autre que celle
      d'ouverture).
- [x] AC-7 Depuis la bande : loupe sur chaque vignette d'impression
      survolée ; vue en mode impressions
      (« Impression i / N », pastille « Sélectionnée » / « Non appliquée ») ;
      ← → entre impressions dans l'ordre de la bande, sans rien appliquer ;
      « Utiliser cette impression » (ou Entrée) = fermer la vue puis
      `selectVariant` ; « Retour aux impressions » ferme ; le panneau reste
      ouvert dans tous les cas.
- [x] AC-8 Pureté : `domain/` sans Flutter / `dart:io` / `http`.

## Cible de convergence

### Architecture cible

```
domain/
  face_extractor.dart            règle png > large et _twoSided exposées
  scryfall_card_mapper.dart      + noms et artistes de face, setName, releaseYear,
                                 frameEffects, promo, images grandes
  models/resolved_card.dart      + les mêmes champs (faces[].imageUrl déjà là)
  models/printing.dart           + imageUrl, backImageUrl, faceNames, faceArtists,
                                 releaseYear
  printing_strip.dart            ordre de la bande + langue montrée — fonctions pures
                                 extraites de printings_panel.dart (nouveau)
presentation/
  cubit/forge_state.dart         PreviewCard + largeUrl, backLargeUrl, printLargeUrl,
                                 printBackLargeUrl, faceNames, faceArtists, setName,
                                 releaseYear, frameEffects, promo ;
                                 PreviewState + scans, flipped, zoom (ZoomSession)
  cubit/forge_cubit.dart         openZoom, openZoomPrinting, zoomStep, zoomFace,
                                 closeZoom, useZoomedPrinting, toggleFace ;
                                 _checkScan garde le Scan
  widgets/zoom_button.dart       ZoomButton (nouveau)
  widgets/key_cap.dart           KeyCap, pastille de touche (nouveau)
  widgets/card_zoom_view.dart    CardZoomView : boîte, infos, actions, états image,
                                 mise à l'échelle (nouveau)
  widgets/card_tile.dart         loupe au survol, face lue dans l'état, LowResBadge public
  widgets/card_group_frame.dart  idem pour les groupes
  widgets/printing_tile.dart     loupe
  widgets/printings_panel.dart   ordre / langue via printing_strip.dart
  widgets/preview_grid.dart      branchements de la vue (TileZoomHooks)
  forge_page.dart                overlay de la vue (comme le crop), Échap en
                                 tête
  theme/forge_icons.dart         + max, layers, chevLeft, chevRight, spin
  formats.dart, forge_keys.dart  copy et clés
```

### API figée par les tests rouges (P3)

- Domaine : `CardDetails` (`domain/models/card_details.dart` : `faceNames`,
  `faceArtists`, `artist`, `setName`, `releaseYear`, `frameEffects`,
  `promo`, `titleOf(side, fallback:)`, `artistOf(side)`) ;
  `ScryfallCardMapper.detailsOf(json)` ; `FaceExtractor.isTwoSided(json)` ;
  `ResolvedCard.details` ; `Printing.details` et `Printing.faces`
  (`List<CardFace>`, png > large, gardés par `sharpened`) ;
  `CardFace.design` (source d'une face de design perso) ;
  `PrintingStrip.order` / `stops` / `shownLanguage`
  (`domain/printing_strip.dart`).
- État : `PreviewCard.large` (`List<CardFace>`, avec sa source),
  `largeOf(side)`, `details` ; `sharpened({Scan? scan})`,
  `withPrinting(…, large:, details:)` ; `PreviewState.zoom`
  (`ZoomSession`, constructeur `const` : `mode`, `card`, `variant`, `face`),
  `flipped`, `scans`, `zoomStops`, `zoomPrintings` ; `ZoomMode.cards` /
  `printings`.
- Cubit : `openZoom(key)`, `openZoomPrinting(variantKey)`, `zoomStep(±1)`,
  `zoomFace(side)`, `closeZoom()`, `toggleFace(key)` (sans effet sur une
  carte à une face), `useZoomedPrinting()`, `Future changeZoomedPrinting()`.
- Présentation : copy `zoomLoadingLabel`,
  `zoomFailedLabel` ; clés `ForgeKeys.cardZoom(key)`, `printingZoom(key)`,
  `zoomView`, `zoomClose`, `zoomPrev`, `zoomNext`, `zoomChange`, `zoomUse`,
  `zoomReturn`, `zoomImage`.

Le champ `large` regroupe les quatre champs d'image grande prévus en P2
(`largeUrl`, `backLargeUrl`, sources) ; `printLarge` (privé) sert
`withoutDesign`. `details` regroupe noms et artistes de face, édition,
année, cadre.

### Mécanisme clavier (décidé)

- **Pas d'Espace** (pivot 2026-12-07, arbitrage utilisateur) : ni pour
  ouvrir, ni pour fermer. Les tuiles ne sont pas des arrêts de Tab (comme
  avant FT-084) ; la loupe n'apparaît qu'au survol.
- **Dans la vue** : un `FocusScope` piège le Tab et **demande** le focus
  après la première frame (`autofocus` est ignoré : la page a déjà un nœud
  focalisé dans la même portée). Les `CallbackShortcuts` de `CardZoomView`,
  au-dessus de cette portée, mappent ← → → `zoomStep`, ↑ ↓ → `zoomFace`.
  **Entrée** = action principale tant
  qu'aucun bouton de la vue n'a le focus (action désactivée sinon : Entrée
  active alors le bouton focalisé, comme Espace).
- **Fermeture** : le focus revient au nœud qui l'avait à l'ouverture, sinon
  au premier nœud focalisable au-dessus de la vue (le `Focus` de la page) ;
  sans cela il retombe sur la portée de la route, au-dessus des raccourcis
  de la page, et Échap ne fait plus rien.
- **Image grande** : abonnement immédiat, une image en cache (voisine
  préchargée) s'affiche dès la frame sans « Chargement… » ; le parent est
  prévenu après la frame. L'auditeur ne doit rien lever pendant
  l'abonnement synchrone : une exception y serait signalée à tous les
  auditeurs du flux, dont les `Image` qui partagent l'image.
- **Échap** : `_ForgePageState._onEscape` (`forge_page.dart`) traite `zoom`
  en premier.
- **`KeyCap`** (`widgets/key_cap.dart`) : touches de la ligne des
  raccourcis (← →, ↑ ↓, Échap).

### Reliquats / dépréciations

- `CardTile._flipped` disparaît au profit de `PreviewState.flipped`
  (`MobileCardTile` garde son état local jusqu'à FT-085).
- Ordre de la bande et règle `shownLanguage` sortent de
  `printings_panel.dart` vers `domain/printing_strip.dart`.

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| 1 | domaine | `face_extractor.dart`, `scryfall_card_mapper.dart`, `models/resolved_card.dart`, `models/printing.dart` | images grandes, faces, artiste, édition, année, cadre |
| 2 | domaine + présentation | `printing_strip.dart`, `cubit/forge_state.dart`, `cubit/forge_cubit.dart` | propagation, `scans`, `flipped`, `zoom` |
| 3, 4, 5, 6 | présentation | `widgets/zoom_button.dart`, `widgets/key_cap.dart`, `widgets/card_zoom_view.dart`, `widgets/card_tile.dart`, `widgets/card_group_frame.dart`, `widgets/preview_grid.dart`, `forge_page.dart`, `theme/forge_icons.dart`, `formats.dart`, `forge_keys.dart` | loupe, vue, clavier |
| 7 | présentation | `widgets/printing_tile.dart`, `widgets/printings_panel.dart` | loupe de la bande, mode impressions |

## Précédents réutilisés

| Mécanisme | Précédent (fichier:lignes) | Réutilisé tel quel / étendu / aucun |
|-----------|----------------------------|--------------------------------------|
| Overlay modal dessiné depuis l'état (scrim + centre) | `forge_page.dart:180-211` (crop FT-077, réglages) | tel quel |
| Échap par priorité | `forge_page.dart:72-77`, `_onEscape` `:266-276` | étendu (la vue d'abord) |
| Choix png > large, deux faces | `face_extractor.dart:24-53` | exposé, réutilisé par `Printing` |
| Lecture des champs d'une impression | `printing.dart:40-113` (`setName`, `artist`, `releasedAt`, `frameEffects`, `promo`) | étendu à `ResolvedCard` |
| Scans Gatherer de l'Aperçu | `forge_cubit.dart:1760-1789` (`_checkScan`, `sharp`) | étendu (le `Scan` est gardé) |
| Retournement | `card_tile.dart:73-80` (FT-064) | remplacé par l'état partagé |
| Ordre de la bande, langue montrée | `printings_panel.dart:358-389`, `:480-491` | extrait en fonctions pures |
| Badge basse déf. | `card_tile.dart:162-170`, `printing_tile.dart:141-165` | tel quel, rendu public |
| Correction de couleurs | `corrected_image.dart`, `forge_page.dart:309-318` | même fournisseur que la grille |
| Segmenté | `widgets/forge_segmented.dart` | tel quel |
| Script Python | `refs/proxyforge/proxyforge.py` | aucun |

## Scénarios BDD de cadrage

### Couche domaine

```gherkin
Feature: Large image and printing details

  Scenario: AC-1 - A simple card exposes its large image and details
    Given the Scryfall object of a simple card
    Then the large image is the png URL
    And artist, set name, release year, frame effects and promo are read

  Scenario: AC-1 - A double-faced card exposes both faces
    Given the Scryfall object modal_dfc.json
    Then the front and back large images are the png of each face
    And the face names and artists are read per face

  Scenario: AC-1 - A split card keeps one image and its full name
    Given the Scryfall object split.json
    Then there is one large image and no back
    And the face title is the full "A // B" name

  Scenario: AC-1 - A reversible card is two-sided without root oracle id
    Given the Scryfall object reversible_card.json
    Then the front and back large images are read

  Scenario: AC-1 - Missing artist and release date stay unknown
    Given a Scryfall object without artist nor released_at
    Then artist is null and release year is null

  Scenario: AC-2 - The printing strip order is shared
    Given variants with a current one, a carried one and others
    Then the strip order is current, carried, separator, others
```

### Couche présentation (Cubit)

```gherkin
Feature: Zoom session

  Scenario: AC-2 - Copiers keep the large image with the thumbnail
    Given a preview card with a large image
    When it goes through each of the eight copiers
    Then its large image comes from the same object as its thumbnail
    And withoutDesign restores the Scryfall large image

  Scenario: AC-2 - A sharpened card shows the Gatherer scan
    Given a French low definition card and a Gatherer scan
    When the scan is checked
    Then the card's large image is the scan front and lowRes is false

  Scenario: AC-2 - The zoom closes when its card disappears
    Given the zoom open on a card
    When the preferred language changes and the card key changes
    Then the zoom is closed

  Scenario: AC-2 - Undo never reopens the zoom
    Given the zoom open in printings mode on a split card
    When I use a printing that merges two groups and then undo
    Then the zoom is closed

  Scenario: AC-4 - Navigation skips cards without image and stops at the ends
    Given cards A, B without thumbnail, C
    When I open the zoom on A and step forward
    Then the zoom shows C
    When I step forward
    Then it still shows C
```

### Couche présentation (widgets)

```gherkin
Feature: See a card large (desktop)

  Scenario: AC-3 - The magnifier opens the large view without opening the panel
    Given the preview grid with Kambal
    When I hover the Kambal tile and click its magnifier
    Then the large view shows "Carte 1 / N" and "Kambal, Profiteering Mayor"
    And the printings panel is closed

  Scenario: AC-3 - The magnifier moves left of the low definition badge
    Given a low definition card
    When I hover its tile
    Then the magnifier is 34 px from the right edge

  Scenario: AC-3 - No magnifier on a card without image
    Given a card without thumbnail
    When I hover its tile
    Then no magnifier is shown

  Scenario: AC-4 - Space opens nothing, the magnifier opens, arrows navigate, Escape closes
    Given the preview grid
    When I hover the first tile and press Space
    Then no large view opens
    When I click the magnifier of the first tile
    Then the large view shows "Carte 1 / N"
    When I press the right arrow
    Then it shows "Carte 2 / N"
    When I press Escape
    Then the large view is closed
    And Escape acts on the page again

  Scenario: AC-4 - Enter on a focused button activates that button
    Given the large view in printings mode with focus on "Retour aux impressions"
    When I press Enter
    Then the large view is closed and the printing is not applied

  Scenario: AC-4 - Escape closes the view before the panel
    Given the printings panel is open and the large view is open
    When I press Escape
    Then the large view is closed and the panel is still open

  Scenario: AC-4 - Arrows are disabled at the ends
    Given the large view on the last card
    Then "Carte suivante" is disabled

  Scenario: AC-5 - Double-faced card, back shown
    Given Invasion of Tolvada, its tile flipped to the back
    When I open the large view
    Then the title is "The Broken Sky" and "Recto : Invasion of Tolvada" is shown
    When I press the up arrow
    Then "Verso : The Broken Sky" is shown

  Scenario: AC-5 - Low definition image
    Given Skyclave Apparition in French with a low definition Scryfall image
    When I open the large view
    Then Image reads "Scryfall · basse définition" and the low definition warning is shown

  Scenario: AC-5 - Gatherer scan
    Given Skyclave Apparition in French sharpened by a Gatherer scan
    When I open the large view
    Then Image starts with "Gatherer" and no low definition warning is shown

  Scenario: AC-5 - Custom design
    Given a card on the design "Mon Kambal"
    When I open the large view
    Then Impression reads "Perso · Mon Kambal" and Image reads "Design perso · 744 × 1039"

  Scenario: AC-5 - Loading then failure
    Given the large image never loads
    When I open the large view
    Then "Chargement de l'image HD…" is shown
    When the image fails
    Then "Image HD indisponible — vignette affichée" is shown

  Scenario: AC-5 - Small window
    Given a window of 800 × 600
    When I open the large view
    Then the view is scaled by 0.85

  Scenario: AC-6 - Nothing changes when browsing
    Given the printings panel open on Swords to Plowshares and the grid scrolled
    When I open the large view on another card, step twice and close it
    Then the decklist, the selection, the open panel and the scroll offset are unchanged

  Scenario: AC-6 - Flipping in the view flips the tile
    Given the large view on Invasion of Tolvada, front shown
    When I choose "Verso" and close the view
    Then the tile shows the back

  Scenario: AC-6 - Change printing from the view
    Given the large view opened on Kambal and stepped to Baron Bertram Graywater
    When I click "Changer d'impression"
    Then the large view is closed and the printings panel is open on Baron Bertram Graywater

  Scenario: AC-7 - Compare printings without applying
    Given the printings panel of Swords to Plowshares, WHO 212 selected
    When I click the magnifier of CMR 41
    Then the view shows "Impression 2 / 3" and "Non appliquée"
    When I press the left arrow
    Then it shows "Impression 1 / 3" and "Sélectionnée" and no "Utiliser cette impression"
    And the decklist still reads WHO 212

  Scenario: AC-7 - Use a printing from the view
    Given the view on STA 10 in printings mode
    When I click "Utiliser cette impression"
    Then the view is closed, STA 10 is selected and the panel is still open

  Scenario: AC-7 - Back to the printings
    Given the view on STA 10 in printings mode
    When I click "Retour aux impressions"
    Then the view is closed, WHO 212 is still selected and the panel is still open
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `scryfall_card_mapper.dart`, `face_extractor.dart`, `models/card_details.dart`, `models/printing.dart`, `models/resolved_card.dart` | domaine | `test/features/forge/domain/card_details_test.dart` (nouveau, 15 cas) | AC-1 |
| `printing_strip.dart` | domaine | `test/features/forge/domain/printing_strip_test.dart` (nouveau, 8 cas) | AC-2 (ordre, langue montrée) |
| `forge_state.dart` (`PreviewCard`) | état | `test/features/forge/presentation/cubit/preview_card_test.dart` (nouveau, 8 cas) | AC-2 (huit copieurs, scan, design) |
| `forge_cubit.dart` | cubit | `test/features/forge/presentation/cubit/forge_cubit_zoom_test.dart` (nouveau, 17 cas) | AC-2, AC-4 (navigation), AC-6, AC-7 |
| `card_tile.dart`, `zoom_button.dart`, `card_zoom_view.dart`, `forge_page.dart`, `printing_tile.dart` | widget | `test/features/forge/presentation/card_zoom_test.dart` (nouveau, 40 cas après le pivot « sans Espace » du 2026-12-07 et la QA n° 2) | AC-3 → AC-7 |
| tests FT-064 du retournement | widget | `test/features/forge/presentation/widgets/card_tile_test.dart` | adaptés en P5 à `PreviewState.flipped` (le badge appelle `toggleFace`), sans affaiblir |
| `domain/` | pureté | `test/features/forge/domain/domain_purity_test.dart` | AC-8 |

Espace sans effet (AC-4, pivot 2026-12-07) : testé sur une tuile survolée
et dans la vue.

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests unitaires | Code | Preuves |
|----|------------|---------------|-----------------|------|---------|
| 1 | — | Large image and printing details | `card_details_test` | domaine | `flutter test` |
| 2 | — | strip order, Zoom session | `printing_strip_test`, `preview_card_test`, `forge_cubit_zoom_test` | domaine, state, cubit | idem |
| 3 | Loupe sur la tuile | magnifier opens / moves / absent | `card_zoom_test` | `card_tile`, `zoom_button` | idem |
| 4 | Raccourcis, mécanisme clavier | Space does nothing / Escape / ends / Enter on a focused button / focus back to the page | `forge_cubit_zoom_test`, `card_zoom_test` | `forge_page`, cubit | idem |
| 5 | Boîte, infos, états, mise à l'échelle | Double-faced / Low def / Gatherer / design / loading / small window | `card_zoom_test` | `card_zoom_view` | idem + essai réel |
| 6 | Invariants | Nothing changes / Flipping / Change printing | `card_zoom_test` | `card_zoom_view`, cubit | idem |
| 7 | Mode impressions | Compare / Use / Back | `forge_cubit_zoom_test`, `card_zoom_test` | `printing_tile`, `printings_panel`, cubit | idem |
| 8 | — | — | `domain_purity_test` | — | `flutter analyze` |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-12-07 | Approche 1 (aperçu au survol) de la maquette | Approche 2 (loupe + Espace + vue), arbitrage utilisateur | planches 1·* sans valeur de référence |
| 2026-12-07 | Desktop et mobile dans une même spec | FT-084 desktop, FT-085 mobile, arbitrage utilisateur | G1 → G5 renvoyées à FT-085 |
| 2026-12-07 | FT-064 : retournement **local** à la tuile, hors Cubit | Face affichée dans `PreviewState.flipped`, pour que la vue et la tuile restent d'accord (2·C) ; toujours sans effet sur decklist ni PDF | `card_tile.dart`, `card_group_frame.dart`, tests FT-064 |
| 2026-12-07 | FT-082 : l'Aperçu ne garde que le repère `sharp`, l'URL du scan est jetée | Le `Scan` est gardé (`PreviewState.scans`) pour que la vue montre le scan imprimé | `forge_cubit.dart` `_checkScan`, `forge_state.dart` |
| 2026-12-07 | Infobulle « Agrandir · Espace » et Espace pour ouvrir / fermer la vue (tuile survolée ou focalisée, bande), tuiles arrêts de Tab | Ni infobulle ni Espace ; loupe au survol seulement, tuiles hors Tab comme avant FT-084 — essai réel de l'utilisateur : infobulle trop grande et inutile, raccourci jugé inutile (arbitrage utilisateur) | contrat UI (loupe, tuile focalisée, bande), invariants, AC-3, AC-4, AC-7, mécanisme clavier ; `zoom_shortcuts.dart` supprimé ; `card_tile`, `printing_tile`, `printings_panel`, `preview_grid`, `card_group_frame`, `forge_page`, `zoom_button`, `key_cap`, `formats` ; tests Espace / focus / survol retirés, remplacés par « Espace sans effet » et « pas d'infobulle » |
| 2026-12-07 | Vue d'un design perso sans planche | Extrapolée de 2·B + légende « Perso » (arbitrage utilisateur) | contrat UI, ligne « Design perso » |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| Retour du focus : le garde `node.context != null` (`card_zoom_view.dart`, `_ZoomFocusState.dispose`) ne voit pas un nœud démonté (Flutter ne remet pas `context` à `null`) ; si le nœud focalisé à l'ouverture a disparu, le focus ne revient pas à la page. Rare : le panneau doit disparaître pendant que la vue est ouverte | Échap agit encore (vérifié par la relecture) ; branche « nœud précédent » sans test | tester `node.context?.mounted == true` et ajouter un test du nœud précédent, à la reprise de FT-085 ou avant | |
| Ombre interne de la loupe pressée (`BlurStyle.inner` en premier plan) : approximation de `inset 0 1 3`, non testée | aucune | contrôle visuel à la prochaine passe design | |
| Correction de couleurs (FT-060) faite pixel par pixel dans l'isolate UI (`corrected_image.dart:29-48`) : ≈ 3 Mo par png à chaque ← → | essai réel couleurs activées, mesurer le temps d'affichage | si une image met plus de 150 ms, décoder et corriger hors de l'isolate UI (spec à part) | |

## Validation finale / preuves

P3 (2026-12-07) : 87 cas dans 5 fichiers nouveaux, **rouges** —
`flutter test` sur ces fichiers : `+0 -5: Some tests failed.`, les 5
fichiers ne compilent pas faute de l'API ci-dessus (`flutter analyze` :
seules erreurs = noms non définis de l'API FT-084). Aucun fichier de `lib/`
modifié.

P5 (2026-12-07) : implémentation, les 87 cas verts.

- `flutter test` : `+1298 -1` ; seul échec `process_upscale_runner_test`
  AC-7 Kill, préexistant (déjà relevé en FT-082).
- `flutter analyze` : 108 infos, toutes « deprecated_member_use » du SDK
  3.50 sur `package:flutter/material.dart` / `cupertino.dart` (4 de plus
  qu'au départ : les 4 fichiers nouveaux qui importent material), aucune
  erreur ni alerte.
- `dart format .` : 0 fichier changé.
- Tests corrigés en P5, sans affaiblir : clé de scan du test Cubit
  (`PreviewState.sharpKey`, le format `otj/211/fr` était faux) ; mise à
  l'échelle mesurée par `getRect` (taille peinte, `getSize` rend la taille
  avant `FittedBox`) ; compteur du mode impressions « 3 / 3 » pour
  sta-10, ordre réel de la bande (`PrintingCatalog.build` retourne le
  catalogue : who-212, cmr-41, sta-10) ; tests FT-064 du badge : la face
  vient d'un ensemble `flipped` que le badge bascule, comme
  `toggleFace`.
- Écarts d'implémentation : l'abonnement à l'image grande se fait après la
  frame (un flux déjà en erreur prévient aussi les `Image` de la grille qui
  partagent l'image, pendant le build) ; compteur, pastille et textes des
  bulles passent en ellipse plutôt que de déborder.

- [x] `dart format .`
- [x] `flutter analyze`
- [x] `flutter test`
- [x] Design canonique figé : `refs/agrandir/` (approche 2, planches 2·A → 2·F2, H ; infobulle et Espace retirés par le pivot du 2026-12-07)
- [x] Essai réel desktop : Kambal, Invasion of Tolvada (verso), Swords to Plowshares (bande), Skyclave Apparition `[fr]` (basse déf. puis Gatherer), un design perso, couleurs d'impression activées, fenêtre 800 × 600
- [x] QA exécutée (2026-12-07 NEEDS_WORK, 2026-12-08 NEEDS_WORK, 2026-12-08 **GO** sur `b5bc032`)

P6 (2026-12-07), arbre propre `git worktree --detach` sur `fbd008b` :
`dart format --set-exit-if-changed .` → 0 changé ; `flutter analyze` →
108 infos, toutes `deprecated_member_use` du SDK, aucune erreur ;
`flutter test` → `+1298 -1`, seul échec AC-7 Kill (préexistant). Fichiers de
la matrice : tous présents ; 87 cas (15 + 8 + 8 + 17 + 39). Relecture
adversariale indépendante du diff `7a8a6dc..fbd008b`.

Constats :

1. **Bloquant (AC-4), reproduit par un test** : Espace ouvre la tuile
   **focalisée** avant la tuile **survolée** — le `FocusableActionDetector`
   de `CardTile` (`card_tile.dart:318-334`) capte Espace avant les
   `Shortcuts` de la page. Cas courant : ouvrir Kambal, fermer (le focus
   revient à Kambal), survoler Baron, Espace → Kambal se rouvre. Aucun test
   ne combine survol et focus.
2. Mineur : l'anneau de focus et la loupe restent sur la tuile après un
   usage à la souris seule (`onFocusChange` ignore le mode de surbrillance ;
   `onShowFocusHighlight` le respecte).
3. Mineur : clés de survol périmées (`_hoveredTile`, `_hoveredPrinting`) —
   `MouseRegion.onExit` ne part pas quand la tuile disparaît ; une vignette
   d'un panneau fermé peut gagner sur la tuile survolée ensuite.
4. Mineur : ← → montrent une frame floutée + « Chargement… » même quand la
   voisine est préchargée (`_CardImage` réutilisé, abonnement après la
   frame).
5. Mineur : Espace maintenu ouvre / ferme en boucle (répétition de touche
   non filtrée).
6. Mineur, écart maquette H : flèches sans état survol (`pr`, icône
   blanche) ni ombre, désactivée à .4 au lieu de `fg4` à .45 ; loupe
   pressée sans ombre interne.
7. Mineur, preuves : le test « Espace ferme même si un bouton a le focus »
   ne vérifie pas que le Tab a atteint le bouton ; « Tab reste dans la
   vue » sans test ; l'état chargé (`RawImage`, libellé
   « Gatherer · W × H », couleurs d'impression sur l'image grande) n'est
   jamais atteint en test (image factice jamais décodée).
8. Détails : scénario BDD encore à « Impression 2 / 3 » ; section
   « Mécanisme clavier » à resynchroniser (Espace posé au niveau de la page,
   gardé par `zoomShortcutAllowed`) ; invariant « retour sur la vignette »
   sans objet (vignettes hors Tab) ; `ImageInfo` cloné non libéré quand la
   vue est démontée ; `_tileNodes` jamais purgé.

Vérifié conforme : pureté du domaine, `zoom` hors annulation, fermeture
quand la clé disparaît, recto après changement d'impression, Échap en
premier, facteur 0,847 à 800 × 600, copy du contrat et copy interdite,
huit copieurs, verso Scryfall d'un design sans verso, ordre de la bande
partagé.

Correctifs après NEEDS_WORK (2026-12-07), 11 tests ajoutés dans
`card_zoom_test.dart`, groupe « FT-084 QA — corrections de fbd008b ».
Lancés sur le code de `fbd008b` : **7 rouges** (survolée avant
focalisée, tuile démontée, vignette d'une bande fermée, Espace maintenu sur
la tuile et dans la vue, anneau au clavier seulement, voisine préchargée
sans chargement) ; 4 verts dès `fbd008b` qui comblent des trous de preuve
(focalisée sans survol, Tab piégé, image chargée + « Gatherer · 1 × 1 »,
image grande corrigée). Le test « Espace ferme même si un bouton a le
focus » vérifie désormais que le Tab atteint le bouton.

1. Constat 1 : Espace de la tuile → `onSpace` → ordre de la page.
2. Constat 2 : `onShowFocusHighlight`.
3. Constat 3 : survol effacé au démontage + survol validé.
4. Constat 4 : abonnement immédiat (voir « Image grande »).
5. Constat 5 : `zoomSpace` / `ZoomSpaceRepeat`.
6. Constat 6 : flèches repos / survol `pr` + icône blanche / désactivée
   `fg4` à .45, ombre `0 4 12 rgba(25,30,37,.18)` ; loupe pressée avec
   ombre interne (`BlurStyle.inner`).
7. Constat 8 : scénario BDD, mécanisme clavier et invariant resynchronisés ;
   `ImageInfo` libéré quand la vue est démontée ; nœuds de focus purgés.
   Reste tel quel : `CardLanguage.fromCode(…) ?? CardLanguage.en` de la vue
   (même règle que le Cubit, code langue venant de Scryfall).

`flutter test` : `+1309 -1` (AC-7 Kill préexistant) ; `flutter analyze` :
108 infos SDK, aucune erreur ; `dart format .` : 0 changé. En attente de
QA.

Pivot « sans Espace ni infobulle » (2026-12-07, après l'essai réel de
l'utilisateur) : 15 tests retirés (Espace, focus des tuiles, survol suivi
par la page, infobulle), 2 ajoutés (« pas d'infobulle sur la loupe »,
« Espace n'ouvre rien sur une tuile survolée ») ; le test des raccourcis de
la vue vérifie qu'Espace ne ferme pas. Les constats 1, 2, 3 et 5 de la QA
n'ont plus d'objet (code retiré). `flutter test` : `+1296 -1` (AC-7 Kill
préexistant) ; `flutter analyze` : 108 infos SDK, aucune erreur ;
`dart format .` : 0 changé. En attente de QA.

P6 n° 2 (2026-12-08), arbre propre `git worktree --detach` sur `6d087f2` :
`dart format --set-exit-if-changed .` → 0 changé ; `flutter analyze` →
108 infos `deprecated_member_use`, aucune erreur ; `flutter test` →
`+1297: All tests passed!` (AC-7 Kill, instable, est passé cette fois).
Fichiers de la matrice : tous présents ; 85 cas (15 + 8 + 8 + 17 + 37).
Pureté du domaine vérifiée. **Essai réel desktop fait par l'utilisateur
le 2026-12-08 : conforme.** Relecture adversariale indépendante du diff
`fbd008b..6d087f2`.

Constats :

1. **Bloquant (gate : pivot non resynchronisé)** — la spec décrit encore
   Espace et le focus des tuiles comme comportement courant : scénarios
   BDD AC-4 « Space opens on the hovered tile … focus is on the first
   tile », « Space opens on the focused tile », « Space in the decklist »,
   « Space closes even when a button has focus » ; tableau des références
   (« tuile survolée / focalisée … infobulle ») ; architecture cible
   (`card_tile.dart` « Focus », `preview_grid.dart` « tuile survolée
   remontée à la page ») ; matrice AC-4 « Space / Escape / ends » ; hors
   scope « seul le Tab atteint les tuiles » ; `_onEscape` cité à
   `forge_page.dart:266` (désormais plus bas).
2. Mineur, reproduit par un test : dans la vue, Entrée déclenche l'action
   principale **même quand un autre bouton a le focus** — focus sur
   « Retour aux impressions » + Entrée → `useZoomedPrinting()` (applique au
   lieu de revenir) ; ✕ focalisé + Entrée → « Changer d'impression ».
3. Mineur : l'ombre interne de la loupe pressée (`BlurStyle.inner`) est
   peinte sous le fond `pr` opaque, donc invisible (constat 6 de la QA 1
   à moitié levé ; flèches conformes à H).
4. Mineur, preuves : `RawImage` est aussi construit par la vignette floutée
   ou en échec, donc « findsOneWidget RawImage » ne distingue pas l'état
   chargé ; « voisine préchargée » passerait si l'image tombait en échec
   (il faut aussi l'absence de `zoomFailedLabel` et du flou) ; le test des
   couleurs d'impression ne vérifie que le fournisseur passé à la vue.
5. Mineur, preuves : plus de test que le focus revient à la page après la
   fermeture (vérifié à part : Échap atteint bien `closeCard`).
6. Détails : commentaires « loupe, survol, focus » dans
   `card_group_frame.dart` / `preview_grid.dart`, en-tête de
   `card_zoom_test.dart` qui cite Espace ; raison inexacte dans le
   commentaire de `_CardImage._resolve` (un flux en erreur ne prévient que
   le nouvel auditeur).

Vérifié conforme : chargement de l'image grande (pas de setState pendant le
build, `onDecoded` différé, `ImageInfo` libérés, auditeurs retirés avant
chaque nouvel abonnement, pas d'image périmée au ← → rapide) ; aucun
reste du code Espace / infobulle / focus ; tuiles revenues à l'état
d'avant FT-084 ; flèches conformes à H ; constats 4 et 8 de la QA 1
levés.

Correctifs après la QA n° 2 (2026-12-08) : spec resynchronisée (scénarios
BDD AC-4, références, architecture, matrice, hors scope, mécanisme
clavier, invariants) ; Entrée n'agit comme action principale que si aucun
bouton n'a le focus ; le focus revient à la page à la fermeture (trouvé par
le nouveau test : il retombait sur la portée de la route, Échap ne faisait
plus rien) ; ombre interne de la loupe pressée peinte au premier plan ;
état chargé vérifié sans vignette, sans flou, sans pastille ; test des
couleurs d'impression sur le fournisseur de l'image grande ; commentaires
resynchronisés. 3 tests ajoutés, **rouges sur `6d087f2`** (Entrée sur
« Retour aux impressions », Entrée sur ✕, focus rendu à la page).
`flutter test` : `+1299 -1` (AC-7 Kill instable) ; `flutter analyze` :
108 infos SDK, aucune erreur ; `dart format .` : 0 changé. En attente de
QA.

P6 n° 3 (2026-12-08), arbre propre `git worktree --detach` sur `b5bc032` :
`dart format --set-exit-if-changed .` → 0 changé ; `flutter analyze` →
108 infos `deprecated_member_use`, aucune erreur ; `flutter test` →
`+1299 -1`, seul échec AC-7 Kill (instable, hors FT-084). Fichiers de la
matrice : tous présents ; 88 cas (15 + 8 + 8 + 17 + 40). Essai réel
desktop de l'utilisateur (2026-12-08) conforme. Relecture adversariale
indépendante du diff `6d087f2..b5bc032` : les 5 constats de la QA n° 2
sont levés — spec sans texte vivant contraire au code ; Entrée vérifiée
sur chaque bouton de la vue (Verso, « Changer d'impression », « Utiliser
cette impression », ✕, « Retour aux impressions »), mutation du garde de
focus → 2 tests rouges ; état chargé strict ; retour du focus à la page
(mutation → test rouge). Restent deux points mineurs, portés au registre
des dettes (retour du focus sur un nœud démonté ; ombre interne non
testée) et des détails corrigés ici (puces du mécanisme clavier fusionnées,
date de mise à jour).

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-12-07 | **NEEDS_WORK** — 7/8 AC (AC-4 rompu) | constat 1 (Espace : focalisée avant survolée) ; essai réel desktop pas fait | `fbd008b` |
| 2026-12-08 | **NEEDS_WORK** — 8/8 AC dans le code, essai réel conforme | constat 1 (spec non resynchronisée après le pivot « sans Espace ») | `6d087f2` |
| 2026-12-08 | **GO** — 8/8 AC, essai réel conforme | aucun ; 2 dettes mineures au registre | `b5bc032` |

## Hors scope

- **Mobile** (FT-085) : appui long, aide « appui long » persistée, plein
  écran (balayage, pincer-zoomer, double tap, pagination), loupe de la
  feuille, mode impressions extrapolé, geste retour. Points relevés pour
  FT-085 : conflits de gestes (balayage de page / fermeture / déplacement
  zoomé / tap pour retourner / double tap), indicateur à points pour
  82 cartes, encart basse déf. sans le lien « Imprimer en anglais »,
  `PopScope`.
- Approche 1 (aperçu au survol) et l'option « Espace maintenu = aperçu tant
  que la touche est enfoncée ».
- Agrandir un jeton, un dos de carte ou un design dans la bande des
  impressions.
- Zoom à l'intérieur de la vue desktop.
- Navigation au clavier dans la grille (tuiles hors Tab, pivot
  2026-12-07).
- Comparaison côte à côte, aperçu de la planche, image upscalée.
- Taille minimale de fenêtre (n'existe pas aujourd'hui).

## Artefacts temporaires

- `refs/agrandir/` : maquette canonique, **reste** après la clôture (sert
  aussi à FT-085).
- `refs/proxyforge/PROMPT-CLAUDE-DESIGN-agrandir.md` : référence permanente.
- `plans/agrandir/` : gitignored, jamais source de vérité.
