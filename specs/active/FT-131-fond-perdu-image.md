---
id: FT-131
title: "Fond perdu : prolonger l'image de la carte"
status: draft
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
phase: P1
---

# FT-131 : Fond perdu — prolonger l'image de la carte

> **Brouillon (P1, cadrage).** Cinq questions attendent Matéo (§ Questions
> ouvertes). La spec ne sera figée (`[SPEC]`, P2) qu'avec ses réponses.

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

`N/A` : aucun écran, flux ni copy nouveaux. L'aperçu des pages (vignettes
mobile et web, FT-046 / FT-086) garde sa mise en page ; seul le contenu des
tuiles change (voir Q5).

## Contrat UI / copy / responsive (si UI)

`N/A`. Le réglage « Fond perdu » (Aucun / 1 / 2 / 3 mm) ne change ni de place
ni de libellé.

## Questions ouvertes (à trancher par Matéo)

Prototypes et mesures du 2026-12-21 dans `refs/fond-perdu/` (banc
`tool/qa/ft131_fond_perdu_bench_test.dart` et `ft131_web_bench_test.dart`).

| # | Question | Options | Recommandation de l'agent | Réponse |
|---|----------|---------|---------------------------|---------|
| Q1 | Miroir ou étirement | (a) **miroir pour toutes les cartes** ; (b) étirement pour toutes ; (c) bascule de Proxxied : étirement si le bord est presque noir, miroir sinon | (a) : sur les huit cartes d'essai la bascule choisit déjà le miroir partout ; sur une carte à bordure noire classique (Lightning Bolt M10) miroir et étirement donnent le même noir à 3 mm (`bolt-miroir-etirement.jpg`). Une seule règle, plus simple à tester. Risque : image rognée avec très peu de bordure (Pokémon TCGdex) → reflet de l'intérieur du cadre, à vérifier en QA | inconnu |
| Q2 | Coins arrondis transparents | (a) **couleur moyenne du bord voisin**, prise le long des deux bords juste après l'arrondi, posée pleine (sans le liseré sombre des PNG Scryfall) ; le fond perdu prolonge ensuite cette carte « aux coins pleins » ; (b) prolonger les pixels voisins dans l'arrondi ; (c) garder la couleur de bordure actuelle | (a) : comportement de Proxxied sans repeindre l'illustration ; le coin est coupé en arrondi (Silhouette, emporte-pièce) et ne reste visible qu'au massicot, d'une teinte proche du bord | inconnu |
| Q3 | Périmètre | Les cinq jeux, les dos (y compris le dos par défaut), les jetons, les designs personnalisés, les trois dispositions (massicot, presse, Silhouette à 0,625 mm fixe), desktop, mobile et web | **Tout**, puisque toutes ces cartes passent par le même emplacement (`PrintSlot`) et le même aplatissement. Hors périmètre : planche couleur, page de calibrage, impression thermique (pas de fond perdu) | inconnu |
| Q4 | Couleur de bordure (`BorderColor`, `ImageEdgeSampler`) | (a) **supprimée de l'impression**, l'échantillonneur supprimé ; le texte Scryfall `border_color` reste pour le filtre « Sans bordure » ; (b) gardée en repli quand l'image est illisible | (a) : une image illisible arrête déjà le PDF (`FormatException`) ; il n'y a donc pas de cas où le repli servirait. On gagne un décodage par carte (Pokémon, Yu-Gi-Oh!, Riftbound) | inconnu |
| Q5 | Aperçu à l'écran | (a) **les vignettes de pages (mobile, web) montrent le même fond perdu que le PDF** ; (b) elles gardent l'aplat | (a) : sinon l'aperçu ment sur l'impression ; même fonction pure côté mobile, transformations du canevas côté web. Le desktop n'a pas de vignettes de pages | inconnu |

Autre point à signaler (hors questions) : `specs/active/` sur `main` contient
encore **FT-130** (fusionnée dans `main` en 8c23ef3 et poussée, pas encore
rangée dans `done`). FT-131 y est donc la deuxième spec active ; FT-130 n'est
pas touchée ici.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| `Bleed` | `none` | 0 mm | Aucun prolongement : image dans la carte, comme aujourd'hui (coins remplis selon Q2) | à écrire |
| `Bleed` | `mm1` / `mm2` / `mm3` | 1 / 2 / 3 mm | Image prolongée de `round(largeur px × bleed / largeur carte mm)` px de chaque côté, posée sur la tuile | à écrire |
| `CutLayout` | `guillotine` / `press` | — | Fond perdu du réglage | à écrire |
| `CutLayout` | `silhouette` | 0,625 mm fixe | Prolongement de 0,625 mm | à écrire |
| Image source | PNG avec alpha | coins transparents | Coins remplis (Q2) puis prolongement | à écrire |
| Image source | JPEG / sans alpha | — | Plus de passage direct du JPEG : décodé, prolongé, réencodé (coût mesuré, AC-9) | à écrire |
| `PrintSlot.upsideDown` | `true` | dos tête en bas | L'image prolongée tourne avec la tuile | à écrire |
| `ColorCorrection` | non neutre | FT-060 | Correction appliquée à toute l'image prolongée (fond perdu compris) | à écrire |
| `CardFormat` | Magic, Yu-Gi-Oh!, etc. | largeur mm | Échelle px/mm prise sur la carte de l'emplacement | à écrire |
| Mode (Q1) | miroir / étirement / bascule | — | Selon la réponse de Matéo | à écrire |

## Critères d'acceptation (provisoires, à figer après Q1–Q5)

- [ ] AC-1 : Prolongement (selon Q1) — une fonction pure rend, pour une image
  W × H et un fond perdu de b px, une image (W + 2b) × (H + 2b) dont le centre
  est l'image (coins remplis) et dont la bande prolonge l'image.
- [ ] AC-2 : Coins (selon Q2) — aucun pixel transparent ni liseré sombre ;
  hors des coins, la carte est identique au pixel près à la source.
- [ ] AC-3 : PDF (desktop, mobile, web) — chaque image est posée sur la tuile
  entière ; plus aucun aplat de couleur sous les cartes ; à 0 mm, la carte
  occupe son rectangle comme aujourd'hui.
- [ ] AC-4 : Échelle — le fond perdu en pixels suit la largeur réelle de la
  carte de l'emplacement (formats des cinq jeux, Silhouette 0,625 mm).
- [ ] AC-5 : Recto-verso — les dos tête en bas (FT-056) gardent leur fond
  perdu prolongé, dans le bon sens.
- [ ] AC-6 : Correction de couleur (FT-060) appliquée aussi au fond perdu
  prolongé.
- [ ] AC-7 : Périmètre (selon Q3) — cinq jeux, dos, jetons, designs
  personnalisés, trois dispositions.
- [ ] AC-8 : Couleur de bordure (selon Q4).
- [ ] AC-9 : Temps — génération d'une planche pleine mesurée avant et après,
  desktop et web, chiffres consignés ; hausse visée ≤ 25 %.
- [ ] AC-10 : Vignettes de pages (selon Q5).
- [ ] AC-11 : Planche des huit cartes d'essai à 3 mm, avant et après,
  montrée à Matéo ; GO visuel de sa part.

## Cible de convergence

### Architecture cible

- `data/bleed_extender.dart` (nom provisoire) : fonction pure sur
  `package:image`, sans `dart:io` (web) — remplissage des coins puis
  prolongement. Utilisée par `flattenBytes` (PDF natif et web) et
  `renderPageBytes` (vignettes mobile).
- `flattenBytes(bytes, bleedPx, …)` : la clé d'image du PDF devient
  `(chemin, fond perdu en px, correction)` au lieu de `(chemin, rgb, correction)`.
- `pdf_document.dart` : l'image est posée sur `tile`, plus de `rg … f`.
- `web_page_renderer.dart` : prolongement par transformations du canevas
  (miroir = image retournée et découpée), sans décodage `package:image`.

### Reliquats / dépréciations

- `PrintSlot.bleedColor`, `ResolvedCard.borderColor`, `BorderColor`,
  `ImageEdgeSampler`, `EdgeColorSampler` : supprimés ou gardés selon Q4.

## Spécification technique

### Fichiers impactés (prévision)

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| 1, 2 | data | `lib/features/forge/data/bleed_extender.dart` | créer |
| 3, 6 | data | `lib/features/forge/data/pdf/jpeg_flattener.dart`, `pdf_document.dart`, `data/web/web_pdf_writer.dart` | modifier |
| 4 | domaine | `lib/features/forge/domain/models/print_plan.dart` | modifier (`bleedColor` selon Q4) |
| 7, 8 | domaine / data | `print_planner.dart`, `resolved_card.dart`, `forge_orchestrator.dart`, `magic/scryfall_card_mapper.dart`, `image_edge_sampler.dart`, `yugioh/yugioh_game.dart` | modifier / supprimer selon Q4 |
| 10 | data | `image_page_renderer.dart`, `web/web_page_renderer.dart` | modifier |

## Précédents réutilisés

| Mécanisme | Précédent (fichier:lignes) | Réutilisé tel quel / étendu / aucun |
|-----------|----------------------------|--------------------------------------|
| Aplatissement en isolate, cœur pur partagé web | `data/pdf/jpeg_flattener.dart` (FT-011, EN-005) | étendu |
| Vignettes = même géométrie que le PDF | `data/image_page_renderer.dart` (FT-046), `web_page_renderer.dart` (FT-086) | étendu |
| Lecture du bord de l'image | `data/image_edge_sampler.dart` (FT-112) | remplacé (Q4) |

## Scénarios BDD de cadrage

À écrire après les réponses à Q1–Q5.

## Tests requis

À écrire après les réponses à Q1–Q5.

## Matrice AC → BDD → unitaires → code → preuves

À écrire après les réponses à Q1–Q5.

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

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| | | | |

## Validation finale / preuves

- [ ] `dart format .`
- [ ] `flutter analyze`
- [ ] `flutter test`
- [ ] Design canonique figé ou `N/A`
- [ ] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| | | | |

## Hors scope

- Planche couleur, page de calibrage, impression thermique (pas de fond perdu).
- Toute retouche de l'image à l'intérieur de la carte (pas de noircissement à
  la Proxxied).
- Nouveau réglage visible (choix du mode par l'utilisateur) : non demandé.

## Artefacts temporaires

- `refs/fond-perdu/` : planches avant / prototypes, gros plans, temps → purger
  à la clôture (garder au besoin les planches finales).
- `tool/qa/ft131_*` : bancs hors suite (desktop, web) ; serviront à AC-9.
