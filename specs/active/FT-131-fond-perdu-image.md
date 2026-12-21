---
id: FT-131
title: "Fond perdu : prolonger l'image de la carte"
status: approved
priority: high
assigned_to: "Matéo"
assigned_agent: "Claude Code"
depends_on: []
evolves: "FT-010 (couleur du fond perdu), FT-011 (aplatissement), FT-046 (vignettes), FT-081 (Silhouette), FT-112 (échantillonneur)"
created: 2026-12-21
updated: 2026-12-21
started: 2026-12-21
completed:
sdd_pipeline: proxyforge-sdd
phase: P6
---

# FT-131 : Fond perdu — prolonger l'image de la carte

> **Figée (P2) le 2026-12-21** sur les réponses de Matéo : « Oui, tes 5
> recos » (Q1 à Q5, option recommandée partout).

## Contexte

Le fond perdu est aujourd'hui un **aplat d'une couleur unie** posé sous
chaque carte (tuile puis rectangle de la carte), et cette même couleur
remplit les coins arrondis transparents des PNG :

- Magic : `border_color` de Scryfall (`ScryfallCardMapper.borderColorOf`) ;
  `borderless`, absent ou inconnu → noir.
- Pokémon, Yu-Gi-Oh!, Riftbound : vote des pixels du bord entre des couleurs
  fixes (`ImageEdgeSampler`, `BorderColor`), jamais la vraie teinte.

Essai de Matéo du 2026-12-21 (huit cartes, planche Silhouette) : bande et
coins **noirs** autour de cartes claires (Dark Ritual, Arcane Signet, Go for
the Throat, Evolving Wilds), **blancs** autour de cartes sombres (Llanowar
Elves, Bloom Tender), gris trop clair sur la bordure argent (Bosom Buddy) ;
Sol Ring correct. Étude du coffre (1 028 images Scryfall) : couleur fausse sur
332 des 350 cartes sans bordure, 78 des 175 full art « noires », 157 des 175
argent.

**Décision de Matéo (2026-12-21, figée) : le fond perdu prolonge l'image de la
carte**, au lieu d'être un aplat.

Pas d'écart avec `refs/proxyforge/proxyforge.py` : le script n'a pas de fond
perdu (ajouté par FT-010).

## Objectif

Sur toute planche imprimée, la bande de fond perdu et les coins de la carte
continuent l'image elle-même : un léger décalage de coupe ne laisse plus voir
une couleur étrangère à la carte.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-131-fond-perdu-image.md` | Source de vérité exécutable |
| 2 | Demande produit | Décision de Matéo du 2026-12-21 ; carte « Fond perdu (bleed) » du coffre | Intention |
| 3 | UX / maquette | `N/A` : aucun écran nouveau ni modifié | — |
| 4 | Refs temporaires | `refs/fond-perdu/` | Planches avant / prototypes, gros plans, temps |
| 5 | Référence externe | Proxxied, `acoreyj/proxies-at-home`, `client/src/helpers/ImageHelper.ts`, `addBleedEdge` (poussé le 2026-09-17) | **Lue, pas copiée** : le dépôt ne déclare aucune licence (API GitHub `license: null`, vérifié le 2026-12-21). Code réécrit à partir de la description seulement. |

### Ce que fait Proxxied (description, pour mémoire)

Carte ramenée à 750 × 1050 px. Coins : un carré de 30 px est repeint de la
couleur moyenne d'une zone de 10 px prise 10 px à l'intérieur, s'il contient
un pixel transparent ou très clair. Tous les pixels presque noirs (< 30) de la
carte deviennent noir pur. Si la colonne de gauche est presque noire sur plus
de 70 % de sa hauteur, le fond perdu **étire** une tranche de 8 px de chaque
bord ; sinon il **recopie le bord en miroir**. Nous ne reprenons ni le
noircissement de la carte (il modifie l'image imprimée), ni le carré de 30 px
(il repeint aussi de l'illustration).

## Référence design canonique (si UI)

`N/A` : aucun écran, flux ni copy nouveaux. Les aperçus de planches gardent
leur mise en page : vignettes de pages mobile (FT-046) et web (FT-086),
feuilles de l'écran Terminé desktop et web large (`done_view.dart`, FT-097).
Seul le contenu de chaque tuile change (Q5) : l'image prolongée remplace la
boîte colorée.

## Contrat UI / copy / responsive (si UI)

`N/A`. Le réglage « Fond perdu » (Aucun / 1 / 2 / 3 mm) ne change ni de place
ni de libellé.

## Questions tranchées par Matéo (2026-12-21)

Prototypes et mesures du 2026-12-21 dans `refs/fond-perdu/` (banc
`tool/qa/ft131_fond_perdu_bench_test.dart` et `ft131_web_bench_test.dart`).

| # | Question | Options | Recommandation de l'agent | Réponse |
|---|----------|---------|---------------------------|---------|
| Q1 | Miroir ou étirement | (a) **miroir pour toutes les cartes** ; (b) étirement pour toutes ; (c) bascule de Proxxied : étirement si le bord est presque noir, miroir sinon | (a) : sur les huit cartes d'essai la bascule choisit déjà le miroir partout ; sur une carte à bordure noire classique (Lightning Bolt M10) miroir et étirement donnent le même noir à 3 mm (`bolt-miroir-etirement.jpg`). Une seule règle, plus simple à tester. Risque : image rognée avec très peu de bordure (Pokémon TCGdex) → reflet de l'intérieur du cadre, à vérifier en QA | **(a)**, « Oui, tes 5 recos » |
| Q2 | Coins arrondis transparents | (a) **couleur moyenne du bord voisin**, prise le long des deux bords juste après l'arrondi, posée pleine (sans le liseré sombre des PNG Scryfall) ; le fond perdu prolonge ensuite cette carte « aux coins pleins » ; (b) prolonger les pixels voisins dans l'arrondi ; (c) garder la couleur de bordure actuelle | (a) : comportement de Proxxied sans repeindre l'illustration ; le coin est coupé en arrondi (Silhouette, emporte-pièce) et ne reste visible qu'au massicot, d'une teinte proche du bord | **(a)**, « Oui, tes 5 recos » |
| Q3 | Périmètre | Les cinq jeux, les dos (y compris le dos par défaut), les jetons, les designs personnalisés, les trois dispositions (massicot, presse, Silhouette à 0,625 mm fixe), desktop, mobile et web | **Tout**, puisque toutes ces cartes passent par le même emplacement (`PrintSlot`) et le même aplatissement. Hors périmètre : planche couleur, page de calibrage, impression thermique (pas de fond perdu) | **(a)**, « Oui, tes 5 recos » |
| Q4 | Couleur de bordure (`BorderColor`, `ImageEdgeSampler`) | (a) **supprimée de l'impression**, l'échantillonneur supprimé ; le texte Scryfall `border_color` reste pour le filtre « Sans bordure » ; (b) gardée en repli quand l'image est illisible | (a) : une image illisible arrête déjà le PDF (`FormatException`) ; il n'y a donc pas de cas où le repli servirait. On gagne un décodage par carte (Pokémon, Yu-Gi-Oh!, Riftbound) | **(a)**, « Oui, tes 5 recos » |
| Q5 | Aperçu à l'écran | (a) **les vignettes de pages (mobile, web) montrent le même fond perdu que le PDF** ; (b) elles gardent l'aplat | (a) : sinon l'aperçu ment sur l'impression ; même fonction pure partout. Correction du 2026-12-21 : le desktop a aussi un aperçu des planches (écran Terminé, `done_view.dart`, boîte à la couleur de bordure) ; il est compris dans (a) | **(a)**, « Oui, tes 5 recos » |

Point signalé à Matéo (hors questions) : `specs/active/` sur `main` contient
encore **FT-130** (fusionnée dans `main` en 8c23ef3 et poussée, pas encore
rangée dans `done`). FT-131 y est donc la deuxième spec active ; FT-130 n'est
pas touchée ici.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| `Bleed` | `none` | 0 mm | Pas de prolongement (b = 0) : image dans la carte ; coins remplis (AC-2) ; un JPEG sans correction passe tel quel | `bleed_extension_test`, `jpeg_flattener_test` |
| `Bleed` | `mm1` / `mm2` / `mm3` | 1 / 2 / 3 mm | b = `round(largeur image px × fraction)`, fraction = fond perdu / largeur de la carte de l'emplacement ; image posée sur la tuile | `print_slot_bleed_test`, `pdf_bleed_test` |
| `CutLayout` | `guillotine` / `press` | — | Fond perdu du réglage | `print_slot_bleed_test` |
| `CutLayout` | `silhouette` | 0,625 mm fixe | Prolongement de 0,625 mm, quel que soit le réglage | `print_slot_bleed_test` |
| Image source | PNG avec alpha | coins transparents | Pixels non opaques = couleur pleine de leur quart (AC-2), puis miroir | `bleed_extension_test` |
| Image source | PNG avec alpha hors des coins (design perso) | — | Même règle : chaque pixel non opaque prend la couleur pleine de son quart | `bleed_extension_test` |
| Image source | sans alpha (JPEG, PNG RGB) | — | Rien à remplir ; miroir. JPEG : décodé et réencodé dès que b > 0 ou qu'une correction s'applique | `jpeg_flattener_test` |
| Quart sans pixel opaque | — | image entièrement transparente | Couleur de repli : noir | `bleed_extension_test` |
| `PrintSlot.upsideDown` | `true` | dos tête en bas | L'image prolongée tourne de 180° dans la tuile | `pdf_bleed_test`, `image_page_renderer_test` |
| `ColorCorrection` | non neutre | FT-060 | Appliquée à toute l'image prolongée | `jpeg_flattener_test` |
| `CardFormat` | cinq jeux | largeur mm | Fraction prise sur la géométrie de l'emplacement (carte / tuile), pas sur une constante Magic | `print_slot_bleed_test` |
| Mode (Q1) | miroir | — | Seule règle, pour toutes les cartes | `bleed_extension_test` |
| `Printing.borderColor`, `CardDetails.borderColor` | texte Scryfall | `borderless`… | **Gardés** : filtre « Sans bordure » (FT-123) et fiche de la carte, sans lien avec l'impression | tests existants des filtres |

## Persistance / offline

`N/A` : aucun réglage ni fichier nouveau. Les caches d'images ne changent pas.

## Critères d'acceptation

- [x] AC-1 : Miroir — `extendForBleed(pixels, b)` rend une image RGBA opaque
  de (W + 2b) × (H + 2b). Son centre est l'image (coins remplis, AC-2) ; un
  pixel à d px hors d'un bord (1 ≤ d ≤ b) vaut le pixel à d − 1 px en dedans,
  par axe (les coins du fond perdu sont donc le reflet des deux axes) ;
  b = 0 rend la même taille.
- [x] AC-2 : Coins — tout pixel non opaque (alpha < 255) prend, en couleur
  pleine, la moyenne des pixels opaques de son quart, prise le long des deux
  bords juste après l'arrondi (de 7 % à 14 % de la largeur depuis le coin, sur
  1,2 % de profondeur). Aucun pixel transparent, aucun liseré mêlé ; les
  pixels opaques sont identiques à la source. Quart sans pixel opaque → noir.
- [x] AC-3 : PDF (`writePdfDocument`, desktop, mobile, web) — chaque image est
  posée sur la **tuile** ; plus aucun aplat (`rg … f`) sous les cartes ; une
  image PDF par triplet (fichier, fraction de fond perdu, correction) ; à 0 mm
  la tuile est la carte, comme aujourd'hui.
- [x] AC-4 : Échelle — `PrintSlot.bleed` = (fond perdu mm) / (largeur de la
  carte mm), tiré de la géométrie de l'emplacement ; l'aplatissement en déduit
  b = `round(largeur px × fraction)`.
- [x] AC-5 : Recto-verso — un emplacement `upsideDown` (FT-056) pose l'image
  prolongée tournée de 180° dans sa tuile (PDF et vignettes).
- [x] AC-6 : Correction de couleur (FT-060) appliquée à toute l'image
  prolongée, fond perdu compris.
- [x] AC-7 : Périmètre — cartes des cinq jeux, faces arrière, dos (dont le dos
  par défaut), jetons, designs personnalisés, planche couleur et calibrage
  passent par le même emplacement sans couleur ; les trois dispositions
  donnent la bonne fraction.
- [x] AC-8 : `BorderColor`, `ResolvedCard.borderColor` / `withBorderColor`,
  `RenderSample.borderColor`, `PrintSlot.bleedColor`, `EdgeColorSampler`,
  `ImageEdgeSampler`, `Game.edgeSampler`, `yugiohWebBorders` et
  `ScryfallCardMapper.borderColorOf` sont supprimés ; plus aucune lecture du
  bord des images au téléchargement. Le texte Scryfall `border_color` reste.
- [x] AC-9 : Temps — planche pleine mesurée avant / après, desktop (×2) et web
  (build release dans Chrome) ; chiffres consignés ici ; hausse visée ≤ 25 %
  (au-delà : signalé à Matéo, pas bloquant sans son avis).
- [x] AC-10 : Aperçus — vignettes de pages mobile (`renderPageBytes`) et web
  (`WebPageRenderer`), feuilles de l'écran Terminé (`done_view.dart`) : l'image
  prolongée couvre la tuile, plus de couleur de bordure.
- [x] AC-11 : Planche des huit cartes d'essai à 3 mm, avant (main) et après
  (cette branche, vrai code), montrée à Matéo ; GO visuel de sa part.

## Cible de convergence

### Architecture cible

- `domain/bleed_extension.dart` : `RgbaPixels` (octets RGBA, largeur,
  hauteur) et `extendForBleed` — Dart pur sur `Uint8List`, sans Flutter ni
  `package:image`, donc partagé par les données (PDF, vignettes) et la
  présentation (écran Terminé).
- `PrintSlot` : plus de `bleedColor` ; getter `bleed` (fraction, AC-4).
- `jpeg_flattener.dart` : `FlattenFn(path, bleed, {quality, color})` ;
  `flattenBytes` décode, prolonge, corrige, encode.
- `pdf_document.dart` : images posées sur `tile`, clé
  `(chemin, bleed, correction)`.
- `image_page_renderer.dart` : image prolongée (cache par fichier et fraction)
  redimensionnée sur la tuile.
- `web_page_renderer.dart` : image décodée par le navigateur à la taille de la
  carte, pixels lus (`rawRgba`), prolongés, rendus en `ui.Image`, posés sur la
  tuile.
- `presentation/widgets/bleed_image.dart` : `ImageProvider` qui prolonge la
  vignette d'un autre fournisseur ; utilisé par `done_view.dart`.

### Reliquats / dépréciations

- Supprimés (AC-8) : `domain/models/border_color.dart`,
  `domain/ports/edge_color_sampler.dart`, `data/image_edge_sampler.dart` et
  son test ; les fumées `tool/smoke/ft112`, `ft116`, `ft119` perdent leur
  lecture de couleur de bordure.

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| 1, 2 | domaine | `lib/features/forge/domain/bleed_extension.dart` | créer |
| 4, 7 | domaine | `domain/models/print_plan.dart` (`PrintSlot.bleed`, `uniqueImageCount`) | modifier |
| 7, 8 | domaine | `print_planner.dart`, `models/resolved_card.dart`, `models/render_sample.dart`, `forge_orchestrator.dart`, `design_binding.dart`, `game/game.dart` | modifier |
| 8 | domaine / données | `models/border_color.dart`, `ports/edge_color_sampler.dart`, `data/image_edge_sampler.dart` | supprimer |
| 8 | données | `magic/scryfall_card_mapper.dart`, `yugioh/yugioh_card_mapper.dart`, `yugioh/yugioh_game.dart`, `pokemon/pokemon_game.dart`, `riftbound/riftbound_game.dart`, `lorcana/lorcana_game.dart` | modifier |
| 8 | app | `composition_root.dart`, `mobile_composition_root.dart`, `web_composition_root.dart`, `yugioh_web_wiring.dart` | modifier |
| 3, 5, 6 | données | `data/pdf/jpeg_flattener.dart`, `data/pdf/pdf_document.dart`, `data/web/web_pdf_writer.dart` | modifier |
| 10 | données | `data/image_page_renderer.dart`, `data/web/web_page_renderer.dart` | modifier |
| 10 | présentation | `presentation/widgets/bleed_image.dart` (créer), `presentation/widgets/done_view.dart`, `presentation/cubit/forge_cubit.dart` | modifier |

## Précédents réutilisés

| Mécanisme | Précédent (fichier:lignes) | Réutilisé tel quel / étendu / aucun |
|-----------|----------------------------|--------------------------------------|
| Aplatissement en isolate, cœur pur partagé web | `data/pdf/jpeg_flattener.dart` (FT-011, EN-005) | étendu |
| Vignettes = même géométrie que le PDF | `data/image_page_renderer.dart` (FT-046), `web_page_renderer.dart` (FT-086) | étendu |
| Dos tête en bas dans sa case | `pdf_document.dart` (FT-056, `cm` inversé) | étendu à la tuile |
| Correction de couleur sur octets RGB | `domain/color_correction.dart` (`applyRgb`) | tel quel |
| Lecture du bord de l'image | `data/image_edge_sampler.dart` (FT-112) | supprimé |

## Scénarios BDD de cadrage

### Couche domaine

```gherkin
Feature: Prolonger l'image dans le fond perdu

  Scenario: AC-1 - Le fond perdu est le reflet de la carte
    Given une image opaque de 4 × 3 px aux pixels tous différents
    When elle est prolongée de 2 px
    Then l'image rendue fait 8 × 7 px, opaque
    And son centre est l'image source
    And le pixel à 1 px hors du bord gauche vaut le pixel de la colonne 0
    And le pixel à 2 px hors du bord gauche vaut le pixel de la colonne 1
    And le coin haut-gauche du fond perdu vaut le reflet sur les deux axes

  Scenario: AC-1 - Sans fond perdu, la taille est gardée
    Given une image opaque de 4 × 3 px
    When elle est prolongée de 0 px
    Then l'image rendue est identique, opaque

  Scenario: AC-2 - Les coins transparents prennent la couleur du bord voisin
    Given une carte de 100 × 140 px au bord bleu, à l'intérieur rouge
    And un coin haut-gauche transparent avec un liseré à demi transparent sombre
    When elle est prolongée de 5 px
    Then aucun pixel du coin n'est transparent ni sombre : tous sont bleus
    And les pixels opaques sont inchangés

  Scenario: AC-2 - Chaque quart a sa couleur
    Given une carte au bord haut bleu et au bord bas vert, coins transparents
    When elle est prolongée
    Then les coins du haut sont bleus et ceux du bas verts

  Scenario: AC-2 - Un quart sans pixel opaque tombe sur le noir
    Given une image entièrement transparente
    When elle est prolongée
    Then tous ses pixels sont noirs et opaques

  Scenario: AC-4 - La fraction vient de l'emplacement
    Given une grille A4 à 3 mm, une grille sans fond perdu et une grille Silhouette
    Then la fraction d'un emplacement vaut 3 / 63, 0, puis 0,625 / 63
    And tous les emplacements d'une grille ont la même fraction
```

### Couche données

```gherkin
Feature: Aplatissement et PDF

  Scenario: AC-3 - L'image aplatie inclut le fond perdu
    Given un PNG de 63 × 88 px aux coins transparents
    When il est aplati avec une fraction de 3 / 63
    Then le JPEG fait 69 × 94 px et ses coins ne sont pas noirs

  Scenario: AC-3 - Un JPEG sans fond perdu ni correction passe tel quel
    Given un JPEG
    When il est aplati avec une fraction de 0, sans correction
    Then les octets rendus sont ceux du fichier

  Scenario: AC-6 - La correction s'applique au fond perdu
    Given un PNG gris uni et une correction qui assombrit
    When il est aplati avec un fond perdu
    Then le pixel du fond perdu est assombri comme celui de la carte

  Scenario: AC-3 - Le PDF pose l'image sur la tuile, sans aplat
    Given un plan A4 à 3 mm d'une carte
    When le PDF est écrit
    Then la matrice de l'image a la taille et l'origine de la tuile
    And aucune couleur de remplissage n'est posée
    And l'aplatissement reçoit la fraction 3 / 63

  Scenario: AC-5 - Un dos tête en bas tourne dans sa tuile
    Given un emplacement upsideDown
    Then la matrice est inversée et ancrée au coin opposé de la tuile

  Scenario: AC-10 - Vignette mobile : le fond perdu prolonge l'image
    Given une image bleue en haut, rouge en bas
    When la page est rendue à 3 mm
    Then le fond perdu au-dessus de la carte est bleu, celui du dessous rouge

  Scenario: AC-10 - Vignette web : même géométrie que la vignette mobile
```

### Couche présentation

```gherkin
Feature: Écran Terminé

  Scenario: AC-10 - La feuille montre l'image prolongée sur la tuile
    Given un plan à 3 mm
    When l'écran Terminé est affiché
    Then chaque emplacement occupe sa tuile avec une image prolongée
    And aucune boîte colorée n'est posée sous l'image
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `domain/bleed_extension.dart` | domaine | `test/features/forge/domain/bleed_extension_test.dart` | AC-1, AC-2 (5 scénarios) |
| `domain/models/print_plan.dart` | domaine | `test/features/forge/domain/models/print_slot_bleed_test.dart` | AC-4, AC-7 |
| `data/pdf/jpeg_flattener.dart` | données | `test/features/forge/data/pdf/jpeg_flattener_test.dart` (réécrit) | AC-3, AC-6 |
| `data/pdf/pdf_document.dart` | données | `test/features/forge/data/pdf/pdf_bleed_test.dart` | AC-3, AC-5 |
| `data/image_page_renderer.dart` | données | `test/features/forge/data/image_page_renderer_test.dart` (adapté) | AC-10, AC-5 |
| `data/web/web_page_renderer.dart` | données | `test/features/forge/data/web/web_page_renderer_test.dart` (adapté) | AC-10 |
| `presentation/widgets/done_view.dart` | présentation | `test/features/forge/presentation/done_view_test.dart` (adapté) | AC-10 |
| suppression `BorderColor` & co | toutes | tests existants adaptés (compilation) ; `image_edge_sampler_test.dart` supprimé | AC-8 |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests unitaires | Code | Preuves |
|----|------------|---------------|-----------------|------|---------|
| AC-1 | N/A | domaine 1, 2 | `bleed_extension_test` | `bleed_extension.dart` | P6 |
| AC-2 | N/A | domaine 3, 4, 5 | `bleed_extension_test` | `bleed_extension.dart` | P6 |
| AC-3 | N/A | données 1, 2, 4 | `jpeg_flattener_test`, `pdf_bleed_test` | `jpeg_flattener.dart`, `pdf_document.dart` | P6 |
| AC-4 | N/A | domaine 6 | `print_slot_bleed_test` | `print_plan.dart` | P6 |
| AC-5 | N/A | données 5 | `pdf_bleed_test`, `image_page_renderer_test` | `pdf_document.dart`, `image_page_renderer.dart` | P6 |
| AC-6 | N/A | données 3 | `jpeg_flattener_test` | `jpeg_flattener.dart` | P6 |
| AC-7 | N/A | domaine 6 | `print_slot_bleed_test`, tests du planificateur | `print_planner.dart` | P6 |
| AC-8 | N/A | — (suppression) | suite complète verte | voir fichiers | P6 : `grep` vide |
| AC-9 | N/A | — | `tool/qa/ft131_*` (hors suite) | — | P6 : chiffres |
| AC-10 | aperçus existants | données 6, 7 ; présentation 1 | `image_page_renderer_test`, `web_page_renderer_test`, `done_view_test` | renderers, `bleed_image.dart`, `done_view.dart` | P6 + capture |
| AC-11 | — | — | — | — | planche montrée, GO de Matéo |

## Mesures de cadrage (2026-12-21)

Planche pleine A4 à 3 mm (8 cartes d'essai, 4 × 2 paysage). Médiane de trois
passages. Prototype = remplissage des coins + miroir dans l'aplatissement.

| Cible | Images | Avant | Prototype miroir | Écart |
|-------|--------|-------|------------------|-------|
| Desktop (`NativePdfWriter`, 4 en vol) | taille upscale ×2 (≈ 1 490 × 2 080) | 1 101 ms | 1 248 ms | +13 % |
| Desktop, 1 en vol | idem | 3 585 ms | 4 097 ms | +14 % |
| Web (cœur PDF dans Chrome, 1 en vol) | PNG Scryfall bruts (≈ 745 × 1 040) | 17 630 ms | 20 238 ms | +15 % |

Réserves : le web est mesuré par `flutter test --platform chrome` (compilation
de test, bien plus lente que le build release : seul l'écart compte) ; les
cinq images ×2 qui manquaient au cache ont été agrandies par `sips` à la même
taille ; le cas JPEG (perte du passage direct) n'est pas encore mesuré. La
mesure finale (AC-9) se fera sur le code livré, build release pour le web.

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-12-21 | Fond perdu = aplat de la couleur de bordure (FT-010 AC-6, FT-112) | Fond perdu = prolongement de l'image (décision de Matéo) | FT-010, FT-011, FT-046, FT-081, FT-112 : comportement d'impression remplacé |
| 2026-12-21 | Q5 : « le desktop n'a pas de vignettes de pages » | L'écran Terminé desktop / web large montre les feuilles avec la couleur de bordure : compris dans Q5 (même image prolongée) | AC-10, `done_view.dart`, `bleed_image.dart` |
| 2026-12-21 (P5) | Tests de la couleur de bordure : `image_edge_sampler_test`, « bleed colour read on the image » (Pokémon, Riftbound, Yu-Gi-Oh! web), « Border colour is decoded » (résolveur, planificateur), assertions `borderColor` des sources | Supprimés avec le code (AC-8) ; remplacés, là où le test portait sur le plan, par la part de fond perdu commune à tous les emplacements | suite complète |
| 2026-12-21 (P5) | Empreinte du PDF de référence FT-060 AC-4 (`color_pdf_test`, 7 633 octets) | Relevée à nouveau : les images portent leur fond perdu et le contenu n'a plus d'aplat (changement voulu, AC-3) | `color_pdf_test.dart` |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| | | | |

## Validation finale / preuves

- [x] `dart format .` — « Formatted 770 files (0 changed) »
- [x] `flutter analyze` — 0 erreur, 0 avertissement ; 224 infos, autant que
  sur `main` (d196367), toutes antérieures (`material.dart` déprécié, etc.)
- [x] `flutter test` — « 02:47 +3369: All tests passed! » (2106521)
- [x] Design canonique figé ou `N/A` — `N/A`
- [x] QA exécutée — preuves ci-dessous ; GO de Matéo le 2026-12-21

### Mesures finales (AC-9, 2026-12-21)

Planche pleine A4 à 3 mm, 8 cartes d'essai. Les lancements séparés étant
bruités sur ce Mac (de 1 056 à 1 224 ms pour un même code), l'ancien
aplatissement (main d196367, recopié dans le banc) et le nouveau tournent en
alternance dans le même processus ; médiane de 5 passages.

| Cible | Images | Avant (main) | Après (2106521) | Écart |
|-------|--------|--------------|-----------------|-------|
| Desktop, VM, un fil, 8 aplatissements | PNG ×2 (≈ 1 490 × 2 080) | 5 524 ms | 4 860 ms | −12 % |
| Desktop, `NativePdfWriter` 4 en vol (lancements séparés) | PNG ×2 | 1 020 ms | 1 056 à 1 224 ms | +3,5 à +20 % (bruit) |
| Web, JS `-O2` dans Chrome, même page, 8 aplatissements | PNG Scryfall (≈ 745 × 1 040) | 3 507 ms | 3 615 ms | +3,1 % |
| Desktop, JPEG ×2, `NativePdfWriter` 4 en vol | JPEG ×2 | 47 ms | 1 205 à 2 794 ms | passage direct perdu |

- PNG (cas courant : Scryfall, sorties d'upscale) : dans la cible (≤ 25 %).
- **JPEG : hors cible, par construction** — un JPEG passait tel quel dans le
  PDF ; il faut désormais le décoder pour y ajouter le fond perdu, puis le
  réencoder (≈ 0,6 s par image ×2 sur un fil). Concerne les sources JPEG
  sans upscale (Yu-Gi-Oh! YGOPRODeck, designs et dos en JPEG). À 0 mm, le
  passage direct reste. Signalé à Matéo.
- Le premier code livré était à +27 % desktop / +40 % web : l'encodeur JPEG
  de `package:image` est 60 % plus lent sur 4 canaux ; corrigé (2106521)
  en sortant du RVB.
- Bancs : `tool/qa/ft131_fond_perdu_bench_test.dart` (desktop),
  `tool/qa/ft131_web_bench.dart` (web) ; l'A/B a utilisé une copie de
  l'ancien `flattenBytes`, hors dépôt.

### Planche des huit cartes (AC-11)

`refs/fond-perdu/pdf-avant-3mm.jpg` (PDF de main) et `pdf-apres-3mm.jpg`
(PDF de la branche), rendus par Aperçu (`qlmanage`) à 300 dpi ; gros plans
`pdf-*-jonction.jpg` et `pdf-*-haut.jpg`. Dans le fond perdu, aux coins des
tuiles, le reflet du coin rempli dessine une petite étoile d'un ton proche :
elle tombe dans la coupe.

### Points relevés en QA

- `process_upscale_runner_test.dart` « AC-7 - Kill » est instable : 1 succès
  sur 5 sur `main`, 1 sur 3 sur la branche, vert dans la dernière suite
  complète. Code non touché par FT-131 ; antérieur.
- Écran Terminé (AC-10) : vérifié par test de widget (image prolongée sur la
  tuile, plus de boîte colorée), pas dans l'app lancée.

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-12-21 | en attente | AC-11 : GO visuel de Matéo sur la planche ; JPEG hors cible de temps (à accepter ou non) | 2106521 |
| 2026-12-21 | **GO** | Aucun. Matéo : « la planche est super » (planche avant / après), puis « Oui, GO » après essai de l'app macOS release de la branche ; chiffres JPEG présentés avant le GO, sans objection | 9dc1b38 |

## Hors scope

- Ajouter un fond perdu à la planche couleur ou au calibrage (ils restent à
  0 mm ; seuls leurs coins suivent AC-2) ; impression thermique.
- Toute retouche de l'image à l'intérieur de la carte (pas de noircissement à
  la Proxxied).
- Nouveau réglage visible (choix du mode par l'utilisateur) : non demandé.

## Artefacts temporaires

- `refs/fond-perdu/` : planches avant / prototypes, gros plans, temps → purger
  à la clôture (garder au besoin les planches finales).
- `tool/qa/ft131_*` : bancs hors suite (desktop, web) ; serviront à AC-9.
