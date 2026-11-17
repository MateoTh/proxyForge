---
id: FT-080
title: "Langue par carte : sélecteur « Langue » du panneau d'impressions, repères de langue dans la bande, autre impression dans la langue"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-079, FT-065, FT-009]
evolves: "FT-079 (choix par carte, liste « Restées en anglais »), FT-009 (bande d'impressions), FT-065 (groupes d'une carte répartie)"
created: 2026-11-16
updated: 2026-11-16
started: 2026-11-16
completed: 2026-11-16
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-080 : Langue par carte

## Contexte

FT-079 a posé la langue préférée : une ligne sans suffixe suit le réglage,
une ligne `[xx]` écrite à la main l'emporte, une impression absente dans la
langue retombe en anglais (repère `EN` ambre). Mais dans l'Aperçu, la langue
ne se choisit pas carte par carte et la bande des impressions est
**muette** : elle charge le catalogue anglais (`multilingual: false`) sans
dire quelles impressions existent dans la langue voulue. Choisir une
impression revient à tirer au sort : si elle n'existe pas en français, la
carte repasse en anglais **après** le clic (constat utilisateur du
2026-11-16).

Défaut trouvé au cadrage (2026-11-16) : `openVariants` marque l'impression
courante en comparant la clé de la carte (`frc-37~fr` pour une carte
localisée, FT-079) à celle des variantes (`frc-37`). Une carte en français
n'a donc **aucune** impression « Sélectionnée », la sienne n'est pas mise en
tête, ses exemplaires répartis n'ont pas de `×n`, et re-cliquer sa propre
impression relance une reconstruction. Corrigé ici (AC-0).

Le catalogue multilingue complet reste exclu (Forest : 3 963 impressions,
44 s, FT-009). Deux recherches Scryfall ciblées, vérifiées le 2026-11-16 sur
Swords to Plowshares, suffisent :

- `oracleid:<id> lang:<xx>` (`unique=prints`) : les impressions qui existent
  dans la langue, avec leur `image_status` (40 en français) → repères de la
  bande et « autre impression dans la langue ».
- `set:<set> cn:<numéro> lang:any` (`unique=prints`,
  `include_multilingual=true`) : toutes les langues d'**une** impression,
  avec leur `image_status` (MOC 211 : 8 langues, `en` haute déf., les autres
  `lowres`) → menu du sélecteur.

Écart avec le script Python : le script n'imprime qu'en anglais ; consigné
(comme FT-079).

## Objectif

1. Panneau desktop : sélecteur « **Langue** » dans l'en-tête (approche 1 de
   la maquette), à côté de « Appliquer à » ; menu « Langue préférée (…) »
   puis « Langues de <impression> » ; choix → suffixe `[xx]` sur les lignes
   du groupe ouvert, « Langue préférée » le retire.
2. Bande : sous chaque impression, repère `FR` (existe dans la langue du
   groupe) ou « pas en FR » ; vignette dans la langue quand elle existe ;
   badge basse définition sur l'impression dans la langue.
3. Carte qui n'existe qu'en anglais : sélecteur désactivé « EN Anglais ·
   seule langue », note calme, avec l'autre impression dans la langue si
   elle existe.
4. Liste « Restées en anglais » : « · MID 122 existe en français. » quand
   une autre impression existe dans la langue (dette FT-079).
5. Mobile : ligne « Langue » dans la feuille des impressions, sous-écran
   des langues, repères de la bande, encart « Imprimer en anglais » pour une
   image basse définition.

## Hiérarchie des sources

| Rang | Source | Référence | Notes |
|------|--------|-----------|-------|
| 1 | Spec active | `specs/active/FT-080-langue-par-carte.md` | Source de vérité |
| 2 | Demande produit | prompt `refs/proxyforge/PROMPT-CLAUDE-DESIGN-langue.md` (règles 1–8), arbitrages 2026-11-03 / 04, échange du 2026-11-16 | |
| 3 | Maquette | `refs/langue/maquette/proxyforge-langue.dc.html` | planches 1C–1F (approche 1), G3a / G3b, H (sélecteur, menu) |
| 4 | Précédents | FT-079 (langue, suffixe, repli), FT-065 (groupes, `rewriteCardLines`), FT-009 (catalogue, bande) | |

## Référence design canonique

| Flux / écran | Breakpoint | Référence | Usage |
|--------------|------------|-----------|-------|
| Panneau, carte multilingue, menu ouvert | desktop | 1Ca, 1Cb | sélecteur, menu, repères `FR` / « pas en FR », basse déf. dans la bande |
| Carte anglaise seulement | desktop | 1Da, 1Db | sélecteur désactivé, note |
| Carte répartie EN + FR | desktop | 1Ea, 1Eb | sélecteur à côté du compteur, quantités `×6 FR` / `×5 EN` |
| Retour à la langue préférée | desktop | 1Fa, 1Fb | menu, « Langue préférée (Français) » en tête |
| Sélecteur, menu (composants) | desktop | H « Sélecteur de langue » | 4 états |
| Feuille des impressions | mobile | G3a | ligne « Langue », repères, encart basse déf. |
| Liste des langues | mobile | G3b | sous-écran « Langue » |

Hors de ce chantier : approche 2 (puces), écartée le 2026-11-03.

## Contrat UI / copy

| Flux | Copy figée | Notes |
|------|------------|-------|
| Sélecteur (desktop) | libellé « **Langue** » ; bouton : code mono (`FR`) + nom (« **Français** ») + suffixe `--fg4` : « **· préférée** » (suit la préférence), rien (choisie à la main), « **· seule langue** » (impression anglaise seulement, bouton désactivé, opacité 0,5) ; chevron | après le compteur « Appliquer à » s'il est là, sinon après le nom ; bordure `--pr` menu ouvert |
| Menu (desktop) | 1ʳᵉ entrée : icône annuler + « **Langue préférée** » + `--fg4` « **(Français)** » + coche si la carte suit la préférence + « **basse déf.** » si l'impression dans la langue préférée est en basse définition ; séparateur ; légende « **Langues de FRC 37** » ; une entrée par langue de l'impression, ordre Scryfall `en` d'abord puis les autres dans l'ordre de `CardLanguage`, code mono + nom, « **basse déf.** » si `lowres`, coche sur la langue choisie à la main | langues hors `CardLanguage` ignorées ; chargement : entrée « **Chargement…** » inerte ; échec : « **Langues indisponibles · Réessayer** » |
| Repère de bande | sous le code et l'année : `FR` (pastille `--prbg` / `--prt`, mono) si l'impression existe dans la langue du groupe, « **pas en FR** » (`--fg4`) sinon ; rien quand la langue du groupe est l'anglais ; rien tant que la recherche n'a pas répondu | le code suit la langue du groupe (`DE`, `pas en DE`) |
| Vignette de bande | dans la langue du groupe quand l'impression y existe, sinon anglaise ; l'impression sélectionnée montre la langue imprimée | |
| Basse déf. (bande) | icône basse déf. sur la vignette quand la vignette affichée est hors anglais et `lowres` ; infobulle « **Image française en basse définition — l'upscale la compense en partie.** » (FT-079) | desktop |
| Carte anglaise seulement (D) | sélecteur « EN Anglais · seule langue » désactivé ; note sous la bande (icône info) : « **PMID 122p n'existe qu'en anglais : la carte reste en anglais. MID 122 existe en français — cliquez-la pour l'utiliser.** » ; sans autre impression dans la langue : « **PMID 122p n'existe qu'en anglais : la carte reste en anglais.** » ; sous une préférence anglaise : pas de note | la note n'apparaît que si la langue du groupe ≠ anglais |
| Carte répartie (E) | en-tête « Plains · groupe OTJ 272 FR » ; sur l'impression partagée, quantités « **×6 FR** » / « **×5 EN** » | le sélecteur porte sur le groupe ouvert |
| Liste « Restées en anglais » | raison « **Cette impression n'existe qu'en anglais.** » + « **· MID 122 existe en français.** » quand une autre impression existe dans la langue | recherche lancée à l'ouverture de la liste |
| Feuille mobile (G3a) | titre = nom anglais, sous-titre « **Retour au pays · 9 impressions** » (nom imprimé en tête quand il existe) ; sous l'en-tête (« Swords to Plowshares » / « Retour au pays · 9 impressions »), ligne 48 px : « **Langue** » … `FR` « **Français** » « **· préférée** » chevron ; repère sous chaque impression (`FR` / « **pas en FR** ») ; badge « **Basse déf.** » ; encart (icône alerte) quand l'impression sélectionnée est hors anglais et `lowres` : « **Image française de MOC 211 en basse définition. Sans upscale sur mobile, elle sera floue à l'impression.** » + action « **Imprimer en anglais** » | l'action écrit `[en]` sur le groupe |
| Sous-écran mobile (G3b) | retour + titre « **Langue** » + sous-titre « **Swords to Plowshares · MOC 211** » ; « **Langue préférée** (Français) » coché si suivie ; légende « **Langues de MOC 211** » ; une ligne par langue (code, nom, « **Basse déf.** ») | ligne désactivée « seule langue » comme desktop |

### Copy interdite

| À proscrire | Pourquoi | Retenu |
|-------------|----------|--------|
| Traduire / traduction | on choisit une impression imprimée (FT-079) | « en français » |
| « Indisponible » seul sur une impression | ambigu (stock ?) | « pas en FR » |

## Invariants de cohérence

- Un clic sur une vignette garde le geste FT-009 / FT-065 : il applique
  l'impression **dans la langue du groupe** ; le repère « pas en FR » prévient
  du repli, il ne bloque pas.
- L'app ne change jamais d'impression toute seule pour trouver une langue
  (règle 3 du prompt).
- Desktop et mobile écrivent la même decklist pour le même geste.

## Variantes de domaine

| Entité | Valeur | Comportement décidé | Preuve |
|--------|--------|---------------------|--------|
| Langue du groupe | `[xx]` sur ses lignes | `xx`, choisie à la main (pas de « · préférée ») | AC-4 |
| | sans suffixe | langue préférée, « · préférée » | AC-4 |
| Choix « Langue préférée » | | retire le suffixe des lignes du groupe | AC-4 |
| Choix d'une langue `xx` | `xx` = préférée | écrit quand même `[xx]` (choisie à la main : survit à un changement de préférence) | AC-4 |
| | `xx` = `en` sous une préférence anglaise | écrit `[en]` (même règle) | AC-4 |
| Portée du choix | carte répartie (FT-065) | **le groupe ouvert entier**, le compteur « Appliquer à » ne s'applique qu'aux impressions ; deux groupes de même impression et même langue fusionnent (règle FT-065) | AC-4 |
| | jeton | pas de sélecteur (jetons toujours en anglais, FT-079) | AC-6 |
| | design lié (FT-077) | sélecteur visible, le suffixe s'écrit, l'image reste le design | AC-4 |
| Langues d'une impression | réponse `lang:any` | langues de `CardLanguage` seulement (`ph`, `la`… ignorées) ; `en` toujours présent | AC-2 |
| | `cn:122p` rend aussi `122s` (constat réel, fixture) | filtrage sur `set` + numéro **exacts** | AC-1 |
| | une seule langue (`en`) | sélecteur désactivé « seule langue » | AC-6 |
| | erreur réseau | menu « Langues indisponibles · Réessayer », la carte ne change pas | AC-2, AC-6 |
| Repères de bande | langue du groupe `en` | aucune recherche, aucun repère | AC-3 |
| | ≠ `en` | une recherche `oracleid lang:` par carte × langue et par session | AC-3 |
| | erreur réseau | aucun repère (la bande reste utilisable) | AC-3 |
| Autre impression dans la langue | plusieurs | la plus récente (ordre Scryfall `released` décroissant) hors l'impression courante | AC-5 |
| | aucune | phrase courte, sans « existe en … » | AC-5 |
| Vignette de bande | impression dans la langue, `lowres` | vignette localisée + badge basse déf. | AC-3 |
| Mobile, encart basse déf. | impression sélectionnée hors anglais et `lowRes` | encart + « Imprimer en anglais » → `[en]` | AC-8 |

## Persistance / offline

| Flux | Stockage | Notes |
|------|----------|-------|
| Choix de langue | la decklist (suffixe `[xx]`, FT-079) | rien d'autre |
| Langues d'une impression, impressions d'une langue | mémoire du Cubit pour la session (comme `catalogs`) | jamais sur disque |
| Hors connexion | menu « Langues indisponibles · Réessayer » ; aucun repère de bande | jamais bloquant |

## Critères d'acceptation

- [x] AC-0 Correctif : la bande compare les variantes à la **clé
      d'impression** de la carte (`printKey`, sans `~xx`) : impression
      « Sélectionnée » (desktop) / coche (mobile), mise en tête, `×n` des
      groupes portés (par impression, toutes langues confondues) ; re-cliquer
      l'impression courante ne fait rien (`_selectVariant`).
- [x] AC-1 Données : `HttpScryfallGateway` gagne `printLanguages(set,
      number)` (`/cards/search`, `q=set:<set> cn:<numéro> lang:any`,
      `unique=prints`, `include_multilingual=true`, pagination) et
      `printingsIn(oracle, lang)` (`q=oracleid:<id> lang:<code>`,
      `unique=prints`, `order=released`, `dir=desc`, première page) ; 404
      `not_found` → liste vide ; via le throttle existant. Fixtures réelles
      `moc-211-langs.json`, `swords-fr.json`.
- [x] AC-2 Domaine : `PrintLanguage {lang, lowRes}` ; `printLanguages`
      rend les langues connues de `CardLanguage`, `en` en tête, puis l'ordre
      de `CardLanguage` ; `Printing` rend `lowRes` pour `printingsIn`.
- [x] AC-3 Cubit : panneau ouvert sur un groupe de langue ≠ `en`,
      `printingsIn(oracle, langue)` est demandé une fois par carte × langue
      et par session ; `openVariants` portent `inLanguage` (`true` / `false`
      / `null` tant que rien n'est connu), `languageThumbnail` et
      `languageLowRes` ; langue du groupe `en` : aucune requête, `null`.
- [x] AC-4 Cubit : `openLanguages()` charge les langues de l'impression du
      groupe ouvert (une fois par impression et par session) ;
      `setGroupLanguage(CardLanguage?)` réécrit les lignes du groupe ouvert
      (`[xx]`, `null` = retrait du suffixe) puis reconstruit les cartes
      (FT-079, une seule localisation nouvelle) ; le groupe reste ouvert sur
      sa nouvelle clé ; fusion FT-065 si un groupe de même impression et même
      langue existe ; pas de résumé « appliqué ».
- [x] AC-5 Cubit : `fallbacks` portent `alternative` (code de la plus
      récente autre impression dans la langue, `null` sinon), demandée par
      `printingsIn` à l'ouverture de la liste « Restées en anglais » et à
      l'ouverture d'une carte retombée ; une requête par carte × langue et par
      session (partagée avec AC-3).
- [x] AC-6 UI desktop, en-tête : sélecteur « Langue » (code, nom,
      « · préférée » / rien / « · seule langue » désactivé), menu
      (« Langue préférée (Français) », coche, « basse déf. », légende
      « Langues de FRC 37 », entrées, chargement, échec + Réessayer) ;
      absent pour un jeton ; note D sous la bande.
- [x] AC-7 UI desktop, bande et liste : repère `FR` / « pas en FR »,
      vignette localisée, badge basse déf. ; quantités « ×6 FR » / « ×5 EN »
      sur l'impression partagée par deux groupes ; liste « Restées en
      anglais » : « · MID 122 existe en français. ».
- [x] AC-8 UI mobile : ligne « Langue » (48 px) dans la feuille,
      sous-écran des langues (G3b), repères et badge « Basse déf. » dans la
      bande, encart basse déf. + « Imprimer en anglais » (→
      `setGroupLanguage(en)`).
- [x] AC-9 Pureté : `domain/` sans `dart:io` ni `http` ; aucune requête
      hors `api.scryfall.com` / `cards.scryfall.io`.

## Cible de convergence

### Architecture cible

- Port `PrintingsGateway` étendu (`printLanguages`, `printingsIn`) plutôt
  qu'un nouveau port : même gateway HTTP, même throttle, même faux de test.
- Mémos du Cubit à côté de `catalogs` : `printLanguages` par clé
  d'impression, `languagePrintings` par (oracle, langue).

### Reliquats / dépréciations

- Dette FT-079 « choix de la langue par carte » et « · <autre impression>
  existe en <langue> » levées.

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| 0 | présentation | `forge_state.dart` (`openVariants`), `forge_cubit.dart` (`_selectVariant`), `printings_panel.dart` / `printings_sheet.dart` (`carried`, ordre) | `printKey` au lieu de `key` |
| 1 | domaine / données | `ports/printings_gateway.dart`, `data/http_scryfall_gateway.dart` | `printLanguages`, `printingsIn` |
| 2 | domaine | `models/print_language.dart` (nouveau), `models/printing.dart` | langues d'une impression |
| 3–5 | présentation | `forge_state.dart` (`printLanguages`, `languagePrintings`, champs de `ArtworkVariant` vus du panneau, `LanguageFallback.alternative`), `forge_cubit.dart` (`openLanguages`, `retryLanguages`, `setGroupLanguage`, chargement à `openCard` et `showFallbacks`) | mémos, choix |
| 4 | domaine | `decklist_rewriter.dart` | aucun changement attendu (`CardLine.lang`) |
| 6–7 | présentation | `printings_panel.dart` (sélecteur, note D), `printing_tile.dart` (repère, vignette, basse déf., quantités par langue), `language_menu.dart` (nouveau), liste « Restées en anglais » (`forge_page.dart` / widget existant), `formats.dart`, `forge_keys.dart` | desktop |
| 8 | présentation | `printings_sheet.dart` (ligne « Langue », nom imprimé, encart), `mobile_language_screen.dart` (nouveau, G3b), `MobileVariantTile`, `mobile_formats.dart`, `mobile_keys.dart`, `mobile_preview_screen.dart` | mobile |
| 1 | tests | `test/fixtures/scryfall/moc-211-langs.json`, `swords-fr.json` (réelles, 2026-11-16), faux `PrintingsGateway` | fixtures |

### Règles

```
langue du groupe   = explicitLang ?? préférence
repère de bande    = langue du groupe ≠ en ? (impression ∈ printingsIn(oracle, langue) ? CODE : « pas en CODE ») : rien
choix de langue    = rewriteCardLines(lignes du groupe, lang: xx | null) → _rebuildCards
autre impression   = premier de printingsIn(oracle, langue) dont la clé ≠ impression courante
```

## Précédents réutilisés

| Mécanisme | Précédent | Réutilisé |
|-----------|-----------|-----------|
| Catalogue chargé à la demande, mémo de session | `ForgeCubit.openCard` / `_loadPrintings`, `PreviewState.catalogs` (FT-009) | même schéma |
| Réécriture des lignes d'un groupe | `rewriteCardLines` (FT-065 / FT-077 / FT-079) | tel quel (`CardLine.lang`) |
| Reconstruction des cartes, une localisation nouvelle | `_rebuildCards` + mémo `LanguageLocalizer` (FT-079, correctif du 2026-11-16) | tel quel |
| Menu ancré | `_PaperMenu` (FT-032) | même rendu |
| Sous-écran mobile | `showMobileOptionSheet` (FT-047) | étendu ou écran dédié |
| Débit Scryfall | `scryfall_throttle.dart` | tel quel |

## Scénarios BDD de cadrage

### Couche données / domaine

```gherkin
Feature: Languages of a print

  Scenario: AC-1 - Languages of one print
    Given Scryfall answers the fixture moc-211-langs.json
    When I ask the languages of MOC 211
    Then I get EN, FR, DE, IT, ES, PT, JA, ZHS with EN first
    And every language but EN is low resolution

  Scenario: AC-1 - Prints in a language
    Given Scryfall answers the fixture swords-fr.json
    When I ask the French prints of Swords to Plowshares
    Then FRC 37 is in the list, high resolution, and MOC 211 low resolution
```

### Couche présentation

```gherkin
Feature: Card language in the printings panel

  Scenario: AC-0 - A French card shows its print as selected
    Given the preferred language is French
    And Kambal, Profiteering Mayor is printed in French (OTJ 211)
    When I open it
    Then OTJ 211 is marked "Sélectionnée" and comes first in the band
    And clicking OTJ 211 changes nothing

  Scenario: AC-3 - The band tells which prints exist in French
    Given the preferred language is French
    And the panel is open on Swords to Plowshares
    Then FRC 37 shows "FR" and SLD 2167 shows "pas en FR"

  Scenario: AC-4 - Choosing a language writes the suffix of the open group
    Given the panel is open on Swords to Plowshares (MOC 211) following French
    When I choose "Anglais" in the language menu
    Then the line reads "1 Swords to Plowshares (MOC 211) [en]"
    And the selector reads "EN Anglais" without "· préférée"

  Scenario: AC-4 - Back to the preferred language
    Given the line "1 Swords to Plowshares (MOC 211) [en]" under a French preference
    When I choose "Langue préférée"
    Then the line reads "1 Swords to Plowshares (MOC 211)" and the card is in French

  Scenario: AC-6 - A print only in English
    Given the preferred language is French
    When I open Slaughter Specialist (PMID 122p)
    Then the selector reads "EN Anglais · seule langue" and is disabled
    And the note reads "PMID 122p n'existe qu'en anglais : la carte reste en anglais. MID 122 existe en français — cliquez-la pour l'utiliser."

  Scenario: AC-8 - Print in English from the mobile sheet
    Given the mobile sheet is open on MOC 211 in French, low resolution
    When I tap "Imprimer en anglais"
    Then the line reads "1 Swords to Plowshares (MOC 211) [en]"
```

## Tests requis

| Fichier lib impacté | Couche | Fichier de test | Cas minimum |
|---------------------|--------|-----------------|-------------|
| `http_scryfall_gateway.dart` | données | `test/features/forge/data/http_scryfall_gateway_language_test.dart` (étendu) | AC-1 |
| `models/print_language.dart`, `models/printing.dart` | domaine | `test/features/forge/domain/print_language_test.dart` | AC-2 |
| `forge_cubit.dart`, `forge_state.dart` | Cubit | `test/features/forge/presentation/cubit/forge_cubit_card_language_test.dart` | AC-3, AC-4, AC-5 |
| `printings_panel.dart`, `formats.dart` | widget | `test/features/forge/presentation/card_language_panel_test.dart` | AC-6, AC-7 |
| `printings_sheet.dart`, `mobile_formats.dart` | widget | `test/features/forge/presentation/mobile/mobile_card_language_test.dart` | AC-8 |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests unitaires | Code | Preuves |
|----|------------|---------------|-----------------|------|---------|
| AC-0 | Bande | — | Cubit, widget | état, panneau, feuille | |
| AC-1 | — | Languages of one print, Prints in a language | gateway | gateway | |
| AC-2 | — | — | print_language | domaine | |
| AC-3 | Repère de bande | band tells | Cubit | Cubit | |
| AC-4 | Sélecteur, menu | choosing, back | Cubit | Cubit | |
| AC-5 | Liste | — | Cubit | Cubit | |
| AC-6 | Sélecteur, D | only English | widget | panneau | |
| AC-7 | Bande, liste | — | widget | panneau, liste | |
| AC-8 | Feuille mobile | mobile | widget | feuille | |
| AC-9 | — | — | analyse | — | |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts |
|------|---------------------|-------------------|---------|
| 2026-11-17 | `bindLanguages` (FT-079) complétait l'extension et le numéro des lignes localisées | la ligne garde ce qui est écrit : sur une ligne sans extension (`1 Kambal, Profiteering Mayor`) en français, la carte visait la ligne `otj-211` au lieu de `name-…`, la réécriture ne la trouvait pas et la reconstruction remettait l'ancien artwork 1 à 2 s après le choix (essai réel) | FT-079 AC-2, FT-080 AC-4 |
| 2026-11-16 | Sélecteur complet partout (maquette 1E le montre à côté du compteur) | **compact** (code + chevron, libellé en infobulle) quand le sélecteur complet + le compteur + 120 px de nom ne tiennent pas, largeurs mesurées (`TextPainter`) ; masqué seulement si même compact il ne tient pas (jamais avec Inter, mesuré à 800 et 960 px) : l'en-tête réel porte aussi « Tout regrouper » / « Revenir à Scryfall », absents de 1E | AC-6 |
| 2026-11-16 | Fusion « 11 Plains (OTJ) 272 » sans fin de ligne | la fin de ligne de la ligne gabarit est gardée (`rewriteCardLines`, comme « Tout regrouper ») | AC-4, test |
| 2026-11-16 | Fixture `oracleid lang:fr` complète (40 impressions, 208 Ko) | réduite à 9 impressions représentatives (haute et basse déf.), documentée dans `test/fixtures/scryfall/README.md` | AC-1 |
| 2026-11-16 | Brouillon | **APPROVED** par l'utilisateur avec les arbitrages : portée = groupe ouvert entier ; langue choisie = `[xx]` même égale à la préférence ; clic sur « pas en FR » permis (repli) ; autre impression cherchée à l'ouverture de la liste / de la carte | Variantes, AC-4, AC-5 |
| 2026-11-16 | Maquette : choisir la langue préférée explicitement ne laisse pas de trace | « Langue préférée » retire le suffixe ; une langue choisie dans la liste écrit toujours `[xx]`, même égale à la préférence (arbitrage README `refs/langue/`) | Variantes, AC-4 |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| Essai réel (deck en français, Scryfall réel, desktop et mobile) | fixtures réelles + tests ; en-tête mesuré avec Inter à 800 / 960 px | essai utilisateur | |

## Validation finale

- [x] `dart format .` — 363 fichiers, 0 modifié
- [x] `flutter analyze` — No issues found!
- [x] `flutter test` — `+1161 -0` (y compris `AC-7 - Kill`, intermittent préexistant, passé sur ce passage)
- [x] Design canonique figé (`refs/langue/`, approche 1)
- [x] QA exécutée — `flutter build macos --debug` ✓ (`build/macos/Build/Products/Debug/proxyforge.app`)

Preuves du 2026-11-16 :

```text
$ dart format .
Formatted 363 files (0 changed) in 1.34 seconds.
$ flutter analyze
No issues found! (ran in 4.7s)
$ flutter test
00:28 +1161: All tests passed!
```

- Gateway mesuré sur Scryfall réel (2026-11-16) : `set:moc cn:211 lang:any`
  → 8 langues ; `cn:122p` rend aussi `122s` (filtré) ; `oracleid lang:fr` de
  Swords to Plowshares → 40 impressions.
- En-tête du panneau mesuré avec Inter chargé (test jetable, non commité) :
  960 px + compteur → sélecteur complet ; carte répartie (800 et 960 px) et
  800 px + compteur → sélecteur compact.

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-11-16 | **GO** — 10/10 AC (AC-0 à AC-9) | aucun ; essai réel (deck en français, desktop et mobile) à faire | `e69658b` |

## Hors scope

- Approche 2 (puces de langue sous chaque impression).
- Traduction des jetons, langue de l'interface, recherche par nom traduit.
- Catalogue multilingue complet dans la bande.
- Bascule automatique vers une autre impression pour trouver la langue.

## Artefacts temporaires

- `plans/langue-par-carte/` : gitignored, jamais source de vérité.
