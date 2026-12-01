---
id: FT-082
title: "Images nettes des cartes hors anglais depuis Gatherer"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-079, FT-080]
evolves: "FT-079"
created: 2026-12-01
updated: 2026-12-01
started: 2026-12-01
completed: 2026-12-01
sdd_pipeline: proxyforge-sdd
---

# FT-082 : Images nettes des cartes hors anglais depuis Gatherer

> **Statut : DONE.** Parti d'un POC, arbitré par l'utilisateur le
> 2026-12-01 (§ Arbitrages), essayé sur papier par l'utilisateur, fusionné
> sur `main` à sa demande (« ça fonctionne bien, fusionne sur main »).

## Contexte

Les exports en français sont flous. Constat du 2026-12-01 :

- Scryfall n'a presque que des images `lowres` hors anglais, y compris sur
  les extensions récentes (10 extensions sondées, 175 premières cartes
  françaises de chacune : toutes `lowres`, sauf 10 cartes de FDN). FT-079 le
  signalait déjà (« toutes les FR du deck-test le sont »).
- Les forums (r/bootlegmtg, r/mpcproxies) confirment, et citent les images
  de Wizards comme contournement.
- **Gatherer** (site officiel de Wizards) sert, par impression et par
  langue, un **rendu numérique** (pas un scan) net, aux coins transparents
  comme les PNG Scryfall :
  - page `https://gatherer.wizards.com/{SET}/{locale}/{numéro}/{slug}` ;
  - image dans `<meta property="og:image">` :
    `https://gatherer-static.wizards.com/Cards/medium/{HASH}.webp`
    (`medium` est la plus grande taille servie).

Couverture relevée le 2026-12-01 (40 cartes françaises sur 20 extensions,
34 utilisables) :

| Taille | ≈ dpi à 63×88 mm | Extensions |
|--------|------------------|------------|
| 744×1039 | 300 | 10E, RAV, LRW, M10, ISD, KTK, NEO, TDM, FIN |
| 646×902 | 260 | DOM, M19, WAR, ELD, LTR, WOE, LCI, MKM, OTJ, BLB, DSK, FDN |
| 599×837 | 240 | MH2, 2X2, CMM, EOE |
| 200×285 | inutilisable | ZEN |
| 404 en `fr-fr` | — | TMP, USG, 5ED |

Locales vérifiées le 2026-12-01 (DOM, WAR, NEO, MKM, FDN) — les 10 langues
d'impression hors anglais sont servies :

| Langue | Locale Gatherer | Titre de page |
|--------|-----------------|---------------|
| fr | `fr-fr` | (Français) |
| de | `de-de` | (Deutsch) |
| es | `es-es` | (Español) |
| it | `it-it` | (Italiano) |
| pt | `pt-br` | (Português) |
| ja | `ja-jp` | (日本語) |
| ko | `ko-ko` (pas `ko-kr`) | (한국어) |
| ru | `ru-ru` | (русский язык) |
| zhs | `zh-cn` | (简体中文) |
| zht | `zh-tw` | (繁體中文) |

FDN n'a que fr, de, es, it, ja sur Scryfall comme sur Gatherer : les 404 du
premier relevé venaient de l'extension, pas des locales.

Slug vérifié : nom **anglais** de la face avant, en minuscules, accents
gardés (`lórien-revealed`, `éowyn-fearless-knight`), apostrophes et
virgules retirées (`sazacaps-brew`, `karn-scion-of-urza`), espaces → `-`.
Sensible à la casse ; un slug faux donne 404.

**Écart avec `AGENTS.md` § Limites** : appel d'un service réseau autre que
Scryfall (`gatherer.wizards.com`, `gatherer-static.wizards.com`). Demandé
explicitement par l'utilisateur le 2026-12-01 (« cadre la, puis tire une
branche et fais moi un poc ») ; à confirmer à l'approbation de la spec.

## Objectif

À l'export (ZIP / PDF), **toute carte imprimée hors anglais** prend, quand
elle existe, l'image Gatherer de la même impression dans la même langue,
quel que soit l'état de l'image Scryfall (`lowres` ou non). Les cartes en
anglais restent sur Scryfall. Sinon (pas de page, image trop petite, double
face, erreur), rien ne change : image Scryfall, repère « basse déf. »
inchangé.

## Arbitrages (utilisateur, 2026-12-01)

- **Pas de réglage dédié** : c'est la langue qui décide. Anglais → Scryfall ;
  toute langue servie par Gatherer → Gatherer. Langue **de la carte** (son
  suffixe `[xx]`, sinon la langue préférée), pas seulement la préférence : un
  `[en]` dans un deck français reste sur Scryfall.
  — « Dans les réglages, en français on passe par ce système, en anglais on
  garde scryfall. » ; « même règle pour toutes les langues servies par
  Gatherer, on garde scryfall que pour l'anglais ».
- **Règle simple**, sans comparaison de netteté : même une impression
  Scryfall `highres_scan` passe par Gatherer. Coût connu accepté : MH2
  (599 px) un peu moins net que Scryfall.
- Les replis restent : pas de page, image < 500 px, erreur → Scryfall.
- **Doubles faces** (demandées le 2026-12-01, règle posée par Claude) : recto
  **et** verso sur Gatherer, ou la carte entière reste sur Scryfall — jamais
  un recto Gatherer avec un verso Scryfall. Voir § Doubles faces.

## Doubles faces (relevé du 2026-12-01)

La page Gatherer d'une carte à deux faces porte deux images :
`<img data-testid="cardFrontImage" … src="…">` (= `og:image`) et
`<img data-testid="cardBackImage" … src="…">`.

| Carte | Layout Scryfall | Recto / verso Gatherer FR | Décision |
|-------|-----------------|---------------------------|----------|
| MID 47 Delver of Secrets | transform | 599×837 / 599×837, les deux en français (vérifié à l'œil) | Gatherer |
| NEO 172 | transform | 744×1039 / 744×1039 | Gatherer |
| MOM 230 (bataille) | transform | 744×1039 / 744×1039 | Gatherer |
| ZNR 90, KHM 40 | modal_dfc | 265×370 / 265×370 | Scryfall (< 500 px) |
| ELD 115 Bonecrusher Giant | adventure | « verso » **identique** au recto, 265×370 | une seule face : recto seul (refusé ici, < 500 px) |

Pièges :

- Le titre d'une page à deux faces peut rester en **anglais** (MID 47 :
  « Delver of Secrets … (Français) ») alors que les images sont en français.
  Scryfall n'a pas de `printed_name` racine pour ces cartes (il est sur
  `card_faces`) : le contrôle du titre ne s'applique donc pas aux doubles
  faces.
- Une carte à une seule image (aventure, split, flip) peut avoir un
  `cardBackImage` identique au recto : ignoré, seul le recto compte.
- Un verso égal au recto, absent, illisible ou < 500 px → toute la carte
  reste sur Scryfall.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-082-images-gatherer.md` | Source de vérité |
| 2 | Demande produit | Conversation du 2026-12-01 | « imprimer proprement des cartes en français » |
| 3 | UX / maquette | N/A pour le POC | Voir questions ouvertes |
| 4 | Fixtures | `test/fixtures/gatherer/` | Page et image réelles du 2026-12-01 |

## Référence design canonique (si UI)

Aucun nouvel écran ni élément : FT-082 ne change que **la condition
d'affichage** de repères existants, figés par FT-079 / FT-080.

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| Aperçu desktop + mobile (repères « basse déf. », encart mobile G3a) | desktop, mobile | `refs/langue/maquette/proxyforge-langue.dc.html` (FT-079 / FT-080) | Repères et copy inchangés ; seule leur condition change |

Un repère « image Gatherer » (nouvel élément) reste hors scope : il
exigerait une maquette (option écartée par l'utilisateur le 2026-12-01).

## Contrat UI / copy / responsive (si UI)

Arbitrage utilisateur du 2026-12-01 : « Corriger les repères » — l'Aperçu
interroge Gatherer en arrière-plan et retire « basse déf. » (et l'encart
mobile « Imprimer en anglais ») quand une image Gatherer existe ; vignettes
Scryfall inchangées ; aucun nouvel élément visuel.

| Flux / écran | Titres / copy figés | Blocs / ordre | Composants partagés | Variantes responsive | Notes |
|--------------|---------------------|---------------|---------------------|----------------------|-------|
| Tuile de carte (desktop `card_tile`, mobile `mobile_card_tile`) | `lowResShort` / `lowResMobileLabel`, `lowResTooltip` inchangés | inchangés | — | desktop + mobile | Repère montré si `lowRes` Scryfall **et** pas d'image Gatherer connue |
| Encart mobile G3a (`printings_sheet`) | `lowResMobileInset`, `printInEnglishLabel` inchangés | inchangés | — | mobile | Même condition |
| Menu Langue (desktop `language_selector`, mobile `printings_sheet`) | `lowResShort` inchangé | inchangés | — | desktop + mobile | Par langue de l'impression ouverte |
| Bande des impressions (`printing_tile`, mobile `printings_sheet`) | `lowResTooltip` inchangé | inchangés | — | desktop + mobile | Par impression dans la langue du groupe ouvert |

Vérification en arrière-plan, jamais bloquante :
- cartes de l'Aperçu hors anglais en `lowres` (hors designs, hors replis) :
  dès l'Aperçu affiché ;
- langues `lowres` de l'impression ouverte, et impressions `lowres` de la
  bande dans la langue du groupe ouvert (30 au plus) : à l'ouverture d'une
  carte, une fois chargées.
Un repère disparaît dès que sa réponse arrive ; une impression × langue
reconnue nette le reste pour la session (pas de clignotement à la
reconstruction). Erreur ou absence : le repère reste.

### Copy interdite

| Libellé à proscrire | Pourquoi | Libellé retenu |
|---------------------|----------|----------------|
| Toute mention de « Gatherer » dans l'Aperçu | Nouvel élément non maquetté | — (aucun texte ajouté) |

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| ResolvedCard | `lang` | `en` | Jamais Gatherer | localizer |
| ResolvedCard | `lowRes` | `false` (`highres_scan`) | Gatherer tenté (arbitrage du 2026-12-01) | localizer |
| ResolvedCard | `lowRes` | `true` | Gatherer tenté | localizer |
| ResolvedCard | `faces.length` | 1 (normal, aventure, split, flip…) | recto Gatherer ; `cardBackImage` ignoré | localizer, gateway |
| ResolvedCard | `faces.length` | 2 (transform, modal_dfc, bataille…) | recto **et** verso Gatherer, sinon tout Scryfall | localizer, gateway |
| Page Gatherer | `cardBackImage` | égal au recto / absent / < 500 px | double face : tout Scryfall | gateway |
| CardLanguage | fr, de, es, it, pt, ja, ko, ru, zhs, zht | locale du § Contexte | Gatherer tenté | `gathererLocale` |
| Page Gatherer | 200 + `og:image` | — | Image retenue | gateway |
| Page Gatherer | 404 / pas d'`og:image` | — | Repli Scryfall | gateway |
| Page Gatherer | 5xx / réseau | — | Repli Scryfall, jamais un échec du run | gateway |
| Image Gatherer | WebP | — | Convertie en PNG au cache | DiskImageCache |
| Lignes `[perso]` | design | — | Inchangées (FT-077 prime) | — |

## Persistance / offline

| Flux | Stockage | Succès | Échec | Notes |
|------|----------|--------|-------|-------|
| Image Gatherer | cache `scryfall/` sous la clé `<impression>~<lang>@gatherer` | PNG | repli Scryfall | Clé distincte : ni le cache brut, ni l'upscale, ni le mélange ne reprennent l'ancienne image floue |
| Page Gatherer | mémo de session du localisateur | URL | non gardée en échec | Pas de cache disque des pages (POC) |

## Critères d'acceptation

- [x] AC-1 : une carte hors anglais (`lowres` ou non) dont la page Gatherer existe est exportée avec l'image Gatherer, convertie en PNG.
- [x] AC-2 : carte en anglais, page absente (404), sans `og:image`, image < 500 px : image Scryfall, comme avant.
- [x] AC-8 : dans l'Aperçu, « basse déf. » (tuile, menu Langue, bande) et l'encart mobile disparaissent pour une impression × langue dont Gatherer a une image ; ils restent sinon ; l'ouverture de l'Aperçu n'attend pas Gatherer.
- [x] AC-7 : une carte à deux faces prend recto et verso de Gatherer quand les deux existent, sont distincts et ≥ 500 px ; sinon ses deux faces restent sur Scryfall.
- [x] AC-3 : une erreur réseau sur Gatherer ne fait jamais échouer le run.
- [x] AC-4 : l'image Gatherer a sa propre clé de cache (brut, upscale, mélange) : un run précédent en basse déf. n'est pas réutilisé.
- [x] AC-5 : slug et locale conformes au § Contexte.
- [x] AC-6 (essai réel) : un deck en français imprimé est net sur papier — deck LTC du 2026-12-01, sauf les deux cartes que Gatherer n'a qu'en 265×370 (§ Essai papier).

## Spécification technique

### Fichiers impactés (POC)

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| 5 | domaine | `lib/features/forge/domain/gatherer_naming.dart` | Créé : `gathererSlug`, `gathererLocale` |
| 1-3 | domaine | `lib/features/forge/domain/ports/scan_source.dart` | Créé : port `ScanSource` |
| 1-3 | données | `lib/features/forge/data/http_gatherer_scans.dart` | Créé : page → `og:image` |
| 1, 2 | domaine | `lib/features/forge/domain/language_binding.dart` | `LanguageLocalizer(scans:)` |
| 4 | domaine | `lib/features/forge/domain/models/card_face.dart` | `CardFace.source` |
| 4 | domaine | `lib/features/forge/domain/forge_orchestrator.dart` | Clé de cache par source |
| 1 | données | `lib/features/forge/data/disk_image_cache.dart` | WebP → PNG |
| 2 | données | `lib/features/forge/data/webp_header.dart` | Créé : taille d'un WebP par son en-tête |
| 1, 7 | domaine | `lib/features/forge/domain/models/resolved_card.dart` | `withScan(front:, back:)` |
| — | présentation | `lib/features/forge/presentation/cubit/forge_cubit.dart` | `withScans: false` (Aperçu inchangé) |
| — | app | `lib/app/composition_root.dart`, `mobile_composition_root.dart` | Câblage |

## Précédents réutilisés

| Mécanisme | Précédent | Réutilisé |
|-----------|-----------|-----------|
| Mémo de session des requêtes | `LanguageLocalizer._localized` | étendu |
| Clé distincte pour une autre image | `perso-<id>` (FT-077), `~<lang>` (FT-079) | étendu (`@gatherer`) |
| Débit poli | `ScryfallThrottle` | tel quel |
| Écriture `.part` + renommage | `DiskImageCache.fetch` | tel quel |

## Scénarios BDD de cadrage

```gherkin
Feature: Image Gatherer pour une carte hors anglais

  Scenario: AC-1 - Carte française basse déf. trouvée sur Gatherer
    Given "1 Sire of Seven Deaths (FDN) 1 [fr]"
    And Scryfall donne l'impression française en lowres
    And Gatherer sert /FDN/fr-fr/1/sire-of-seven-deaths avec une og:image
    When le pipeline télécharge les images
    Then la face avant vient de gatherer-static.wizards.com, en PNG
    And la carte n'est plus marquée basse déf.

  Scenario: AC-1 - Impression Scryfall déjà nette
    Given l'impression française est en highres_scan sur Scryfall
    When le pipeline télécharge les images
    Then Gatherer est quand même demandé, son image retenue

  Scenario: AC-2 - Page absente
    Given Gatherer répond 404
    Then l'image Scryfall basse déf. est gardée

  Scenario: AC-3 - Gatherer injoignable
    Given Gatherer échoue (réseau)
    Then le run continue avec l'image Scryfall

  Scenario: AC-4 - Ancien upscale en basse déf.
    Given un upscale en cache sous "fdn-1~fr"
    When la carte prend l'image Gatherer
    Then l'upscale est cherché sous "fdn-1~fr@gatherer"
```

## Questions ouvertes (à arbitrer avant APPROVED)

1. ~~**Toujours, ou sur réglage ?**~~ : tranché, la langue décide (§ Arbitrages).
2. ~~**Aperçu**~~ : tranché, « Corriger les repères » (§ Contrat UI, AC-8).
3. ~~**Cartes à deux faces**~~ : traitées (§ Doubles faces, AC-7).
4. ~~**Locales pt / ko / ru / zh**~~ : vérifiées, toutes servies (§ Contexte).
5. ~~**ZEN et le très ancien (200×285)**~~ : tranché dans le POC, largeur
   minimale 500 px lue dans l'en-tête WebP (voir § Journal de pivot).
6. ~~**Dépendance à un site non documenté**~~ : risque accepté de fait —
   l'utilisateur a demandé la fusion le 2026-12-01 ; si Wizards change les
   adresses, le repli Scryfall est automatique (AC-2, AC-3). Suivi au
   registre des dettes.
7. ~~**Le `lowres` de Scryfall n'est pas uniforme**~~ (essai réel ci-dessous) :
   tranché, règle simple pour toute carte hors anglais (§ Arbitrages).

### Essai réel du POC (2026-12-01)

Pipeline réel (Scryfall + Gatherer, sans upscale, ZIP + PDF) sur 9 cartes
préférées en français : `PdfCompleted`, 6 images Gatherer
(10E 744×1039, FDN / LTR / OTJ 646×902, MH2 / VOW 599×837), 3 restées sur
Scryfall comme prévu (MID double face, TMP absente de Gatherer en français,
ZEN refusée car 200×285).

Netteté (variance du laplacien sur la zone de texte, les deux images ramenées
à 745 px de large ; plus haut = plus net) :

| Carte | Scryfall `lowres` | Gatherer |
|-------|-------------------|----------|
| 10E 61 | 111 | 2 250 |
| VOW 63 | 228 | 1 604 |
| FDN 1 | 1 680 | 1 741 |
| OTJ 213 | 5 839 | 6 613 |
| MH2 138 | 3 471 | 2 669 |

Comparaison zoomée (gauche Scryfall, droite Gatherer ; 10E, VOW, MH2, FDN) :
`refs/images-gatherer/comparaison-scryfall-gatherer.png`.

### Essai réel après arbitrages (2026-12-01)

Langue préférée français ; `PdfCompleted`. Gatherer : FDN 731 en français
(`highres_scan` sur Scryfall, 744×1039), DOM 1 `[ko]`, WAR 1 `[ru]`,
MKM 1 `[pt]` (646×902), NEO 1 `[zhs]` (744×1039). Restés sur Scryfall :
FDN 1 `[en]` et le jeton (anglais).

### Essai réel de l'Aperçu (2026-12-01, AC-8)

Vrai Cubit de l'Aperçu branché sur Scryfall et Gatherer (ports de fichiers
factices), langue préférée français, 6 cartes. Aperçu affiché en 1,2 s, tous
les repères Scryfall présents (sauf TMP 151, déjà nette sur Scryfall). 9 s
plus tard : « basse déf. » retiré pour 10E 61, VOW 63, MID 47 ; gardé pour
ZEN 1 et ZNR 90 (Gatherer < 500 px). Carte MID 47 ouverte : aucune langue du
menu en basse déf. ; bande FR : seule ISD 51 garde le repère.

L'app macOS a été construite et lancée (`flutter build macos --debug`), mais
macOS refuse à l'agent le pilotage (osascript sans accès d'aide) et la
capture d'écran : **rendu à vérifier à l'œil par l'utilisateur.** Les widgets
ne changent pas (ils lisent `PreviewCard.lowRes`, `openPrintLanguages`,
`openVariants`, déjà couverts par leurs tests FT-079 / FT-080).

### Essai papier de l'utilisateur (2026-12-01, deck LTC en français)

Toutes les cartes nettes sauf le commandant : Aragorn, King of Gondor LTC 5
n'existe sur Gatherer en français qu'en **265×370** (comme Sunset Revelry
LTC 177) → refusé (< 500 px), repli Scryfall `lowres`, flou. Gatherer a des
trous **à l'intérieur** d'une extension bien couverte, pas seulement des
extensions entières en petit (ZEN). Contournement : l'autre impression
française LTC 85 (illustration étendue) est en 646×902 sur Gatherer, nette ;
l'Aperçu la montre sans « basse déf. » dans la bande.

### Essai réel des doubles faces (2026-12-01)

Langue préférée français ; `PdfCompleted`. Recto + verso Gatherer :
MID 47 (599×837), NEO 172 et MOM 230 (744×1039 ; verso de la bataille
« Éveiller le Maelstrom » vérifié à l'œil). Restés sur Scryfall, recto et
verso : ZNR 90 (Gatherer en 265×370). ELD 115 (aventure, une image) : Scryfall
(Gatherer en 265×370).

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-12-01 | Toute image Gatherer acceptée | Largeur ≥ 500 px, lue dans les 64 premiers octets (`Range: bytes=0-63`, `webpSize` : VP8 / VP8L / VP8X) ; en-tête illisible → Scryfall | Essai réel : ZEN 1 arrivait en 200×285 ; `webp_header.dart`, tests `webp_header_test`, `http_gatherer_scans_test` |
| 2026-12-01 | Corps de page décodé selon l'en-tête HTTP | Toujours UTF-8 | Un repli latin-1 casse le titre comparé au nom imprimé |
| 2026-12-01 | Gatherer seulement pour les impressions Scryfall `lowres` | Toute impression hors anglais (arbitrage utilisateur) | `LanguageLocalizer._sharpen`, `gatherer_scan_test` |
| 2026-12-01 | Doubles faces toujours sur Scryfall (POC) | Recto + verso Gatherer, ou tout Scryfall | `ScanSource.scan(twoSided:)` rend `Scan(front, back)`, `ResolvedCard.withScan`, fixture `mid-47-fr.html` |
| 2026-12-01 | Locales fr, de, es, it, ja seulement | Les 10 langues hors anglais (`pt-br`, `ko-ko`, `ru-ru`, `zh-cn`, `zh-tw` en plus) | `gathererLocale`, `gatherer_naming_test` |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| Vignettes de l'Aperçu restées sur Scryfall | arbitrage du 2026-12-01 | — (choix assumé) | |
| Pas d'essai papier (AC-6) | comparaison zoomée | impression réelle | 2026-12-01 (deck LTC, § Essai papier) |
| Rendu de l'Aperçu non vu par l'agent (permissions macOS) | essai réel du Cubit + tests des widgets FT-079 / FT-080 | coup d'œil de l'utilisateur dans l'app | 2026-12-01 (« ça fonctionne bien ») |
| Site Gatherer non documenté (adresses, hash, `cardBackImage`) | repli Scryfall automatique, tests sur fixtures réelles | nouvelle spec si Wizards change le site | |
| Trous de Gatherer en petit (265×370) dans une extension couverte (LTC 5, LTC 177) | repli Scryfall `lowres`, autre impression dans la bande | — (pas d'autre source nette sans navigateur) | |
| `process_upscale_runner_test` « AC-7 - Kill » en échec (délai 30 s) | échoue aussi sur `06f6862`, sans le POC | hors FT-082 | |

## Validation finale / preuves

- [x] `dart format` — 372 fichiers, 0 modifié
- [x] `flutter analyze` — 104 infos `deprecated_member_use`, toutes l'import de `package:flutter/material.dart` / `cupertino.dart` déprécié par le SDK Flutter 3.50 (aucune dans un fichier FT-082) ; 0 erreur, 0 avertissement
- [x] `flutter test` — `+1211 -1` ; seul échec `process_upscale_runner_test` « AC-7 - Kill » (délai 30 s), préexistant hors FT-082 (registre des dettes)
- [x] Design canonique : aucune nouvelle UI (repères existants FT-079 / FT-080, `refs/langue/`)
- [x] QA exécutée — dans un arbre propre détaché sur `e12c538` (sans modifications locales)

Preuves du 2026-12-01 :

```text
$ dart format --output=none lib test
Formatted 372 files (0 changed) in 1.53 seconds.
$ flutter analyze
104 issues found. (ran in 3.3s)   # infos deprecated_member_use du SDK
$ flutter test
00:45 +1211 -1: Some tests failed.   # AC-7 - Kill [E]
```

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-12-01 | **GO** — 8/8 AC | aucun ; essai papier fait par l'utilisateur (LTC) | `e12c538` |

## Hors scope

- Galeries `magic.wizards.com/…/card-image-gallery` (pas de numéro de collection).
- Jetons (toujours en anglais, FT-079).
- Upscale ou rendu de texte (Proxyshop).

## Artefacts temporaires

- `test/fixtures/gatherer/` : page (en-tête seul) et image réelles du 2026-12-01.
