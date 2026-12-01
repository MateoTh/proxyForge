---
id: FT-082
title: "Images nettes des cartes hors anglais depuis Gatherer"
status: draft
priority: high
assigned_to: ""
assigned_agent: "claude"
depends_on: [FT-079, FT-080]
evolves: "FT-079"
created: 2026-12-01
updated: 2026-12-01
started: 2026-12-01
completed:
sdd_pipeline: proxyforge-sdd
phase: P2 (POC)
---

# FT-082 : Images nettes des cartes hors anglais depuis Gatherer

> **Statut : DRAFT + POC.** Le POC (branche `ft/images-gatherer`) prouve la
> faisabilité côté domaine / données, sans UI. La spec n'est **pas**
> APPROVED : les arbitrages du § « Questions ouvertes » sont à trancher par
> l'utilisateur avant P3.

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

Locales vérifiées : `fr-fr`, `de-de`, `es-es`, `it-it`, `ja-jp`.
En 404 sur FDN : `pt-br`, `ko-kr`, `ru-ru`, `zh-cn`, `zh-tw`, `zh-hans`,
`zh-hant` (non conclu : peut-être absentes de FDN seulement).

Slug vérifié : nom **anglais** de la face avant, en minuscules, accents
gardés (`lórien-revealed`, `éowyn-fearless-knight`), apostrophes et
virgules retirées (`sazacaps-brew`, `karn-scion-of-urza`), espaces → `-`.
Sensible à la casse ; un slug faux donne 404.

**Écart avec `AGENTS.md` § Limites** : appel d'un service réseau autre que
Scryfall (`gatherer.wizards.com`, `gatherer-static.wizards.com`). Demandé
explicitement par l'utilisateur le 2026-12-01 (« cadre la, puis tire une
branche et fais moi un poc ») ; à confirmer à l'approbation de la spec.

## Objectif

À l'export (ZIP / PDF), une carte imprimée hors anglais dont l'image
Scryfall est `lowres` prend, quand elle existe, l'image Gatherer de la même
impression dans la même langue. Sinon, rien ne change (image Scryfall, repère
« basse déf. » inchangé).

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-082-images-gatherer.md` | Source de vérité |
| 2 | Demande produit | Conversation du 2026-12-01 | « imprimer proprement des cartes en français » |
| 3 | UX / maquette | N/A pour le POC | Voir questions ouvertes |
| 4 | Fixtures | `test/fixtures/gatherer/` | Page et image réelles du 2026-12-01 |

## Référence design canonique (si UI)

`N/A` pour le POC (domaine + données seulement). Toute surface UI
(réglage, repère « image Gatherer ») exigera une maquette.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| ResolvedCard | `lang` | `en` | Jamais Gatherer | localizer |
| ResolvedCard | `lowRes` | `false` (`highres_scan`) | Scryfall gardé | localizer |
| ResolvedCard | `lowRes` | `true` | Gatherer tenté | localizer |
| ResolvedCard | `faces.length` | 2 (transform, MDFC…) | POC : Scryfall gardé (verso non traité) | localizer |
| CardLanguage | fr, de, es, it, ja | locale connue | Gatherer tenté | `gathererLocale` |
| CardLanguage | pt, ko, ru, zhs, zht | locale non vérifiée | POC : jamais Gatherer | `gathererLocale` |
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

- [ ] AC-1 : une carte FR `lowres` dont la page Gatherer existe est exportée avec l'image Gatherer, convertie en PNG.
- [ ] AC-2 : page absente (404), sans `og:image`, langue non gérée, carte à deux faces, carte non `lowres` : image Scryfall, comme avant.
- [ ] AC-3 : une erreur réseau sur Gatherer ne fait jamais échouer le run.
- [ ] AC-4 : l'image Gatherer a sa propre clé de cache (brut, upscale, mélange) : un run précédent en basse déf. n'est pas réutilisé.
- [ ] AC-5 : slug et locale conformes au § Contexte.
- [ ] AC-6 (essai réel) : un deck en français imprimé est net sur papier.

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
| 1 | domaine | `lib/features/forge/domain/models/resolved_card.dart` | `withFrontScan` |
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

1. **Toujours, ou sur réglage ?** Gatherer automatiquement pour toute carte
   hors anglais `lowres`, ou un interrupteur dans les réglages ?
2. **Aperçu** : la vignette et le repère « basse déf. » doivent-ils refléter
   l'image Gatherer avant l'export ? (UI → maquette nécessaire.)
3. **Cartes à deux faces** : Gatherer a `cardFrontImage` / `cardBackImage` ;
   traiter le verso (et vérifier que l'adventure n'a pas un faux verso).
4. **Locales pt / ko / ru / zh** : à vérifier sur d'autres extensions.
5. ~~**ZEN et le très ancien (200×285)**~~ : tranché dans le POC, largeur
   minimale 500 px lue dans l'en-tête WebP (voir § Journal de pivot).
7. **Le `lowres` de Scryfall n'est pas uniforme** (essai réel ci-dessous) :
   très flou sur 10E / VOW, à peu près égal à Gatherer sur FDN / OTJ / MH2.
   Garder la règle simple (« `lowres` → Gatherer »), ou mesurer la netteté
   des deux images et prendre la meilleure ?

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
6. **Dépendance à un site non documenté** : Wizards peut changer les
   adresses ; accepter le risque (repli Scryfall automatique) ?

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-12-01 | Toute image Gatherer acceptée | Largeur ≥ 500 px, lue dans les 64 premiers octets (`Range: bytes=0-63`, `webpSize` : VP8 / VP8L / VP8X) ; en-tête illisible → Scryfall | Essai réel : ZEN 1 arrivait en 200×285 ; `webp_header.dart`, tests `webp_header_test`, `http_gatherer_scans_test` |
| 2026-12-01 | Corps de page décodé selon l'en-tête HTTP | Toujours UTF-8 | Un repli latin-1 casse le titre comparé au nom imprimé |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| POC sans UI ni réglage | tests domaine / données | questions ouvertes 1-2 | |
| Verso des doubles faces non traité | AC-2 | question 3 | |
| Aperçu inchangé (`localize(withScans: false)` dans le Cubit) | essai réel du pipeline | question 2 | |
| Pas d'essai papier (AC-6) | comparaison zoomée | impression réelle | |
| `process_upscale_runner_test` « AC-7 - Kill » en échec (délai 30 s) | échoue aussi sur `06f6862`, sans le POC | hors FT-082 | |

## Validation finale / preuves

- [ ] `dart format .`
- [ ] `flutter analyze`
- [ ] `flutter test`
- [ ] Design canonique figé ou `N/A`
- [ ] QA exécutée

## Hors scope

- Galeries `magic.wizards.com/…/card-image-gallery` (pas de numéro de collection).
- Jetons (toujours en anglais, FT-079).
- Upscale ou rendu de texte (Proxyshop).

## Artefacts temporaires

- `test/fixtures/gatherer/` : page (en-tête seul) et image réelles du 2026-12-01.
