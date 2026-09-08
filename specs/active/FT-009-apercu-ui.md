---
id: FT-009
title: "Écran Aperçu des cartes — grille des cartes résolues, choix de l'artwork, réécriture de la decklist (maquette Claude Design)"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-002, FT-003, FT-008]
evolves: "FT-002"
created: 2026-09-08
updated: 2026-09-08
started: 2026-09-08
completed: 2026-09-08
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-009 : Écran Aperçu des cartes

## Contexte

Pivot produit du 2026-09-08 (consigné dans `agents/architecture/overview.md`) :
une étape **Aperçu, avant Forger**, où l'utilisateur voit toutes les cartes
résolues et peut **choisir l'artwork** de chacune ; le choix **réécrit la
ligne de decklist**, le pipeline ne change pas. FT-008 a livré le domaine
(`PrintingsGateway`, `PrintingCatalog`, `rewriteDecklist`,
`ResolvedCard.oracleId`). La maquette est figée :
`refs/apercu/maquette/proxyforge-apercu.dc.html` (export du 2026-09-08,
artboards A–E, clair / sombre, même projet et mêmes tokens que FT-002).

Fait de cadrage (FT-008 QA) : *Forest* = 3 963 impressions multilingues, 23
pages, 44 s. Donc : impressions chargées **au clic** sur une carte, **anglais
d'abord** (`include_multilingual=false`), mémorisées par `oracle_id` pour la
session.

## Objectif

Depuis Repos, « Aperçu des cartes » parse et résout la decklist, puis affiche
la grille ; cliquer une carte ouvre le panneau de ses impressions ; en
choisir une réécrit la decklist et met la tuile à jour ; « Forger » lance le
pipeline normal sur le texte réécrit ; « Retour » revient à Repos sans rien
perdre.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-009-apercu-ui.md` | Source de vérité |
| 2 | Décision produit | pivot du 2026-09-08 | Intention |
| 3 | UX / maquette | `refs/apercu/maquette/proxyforge-apercu.dc.html` | figée ci-dessous |
| 4 | Précédent UI | FT-002 (résumé de run, panneau d'avertissements, boutons, tokens) | composants réutilisés |
| 4 | Domaine | FT-008 | ports et fonctions pures |

## Référence design canonique

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| A Aperçu — grille | 960×680 (min 800×600) | `#A-light` / `#A-dark` (3 cartes modifiées, avertissements repliés) | copy, tokens, gabarits |
| B Aperçu — impressions | idem | `#B-light` (état initial, CMR 136 sélectionnée) / `#B-dark` (après choix de CMM 641, « 1 carte modifiée ») | idem |
| C Chargements et erreurs | idem | `#C-light` (squelettes grille + bande, « Chargement des impressions… ») / `#C-dark` (« Impressions indisponibles · Réessayer », infobulle carte sans `oracle_id`) | idem |
| D Repos + bouton | idem | `#D-light` (désactivé) / `#D-dark` (actif) | pied de l'écran Repos |
| E Composants | — | tuile de carte ×5 états, squelette, tuile d'impression ×3, étiquettes de cadre, bande en chargement, indisponible, infobulle, bouton Aperçu | gabarits |

Barre de titre : native (FT-002). Le contenu commence au `padding 24/28`.

## Contrat UI / copy / responsive

### Tokens ajoutés à `ForgeColors`

| Token | Clair | Sombre | Rôle |
|-------|-------|--------|------|
| `tip` / `tipFg` | `#303441` / `#ffffff` | `#f8f9fc` / `#161a2b` | infobulle |
| `shim` | `rgba(255,255,255,.55)` | `rgba(255,255,255,.14)` | balayage des squelettes |

Icônes ajoutées : `grid` (Aperçu des cartes), `dfc` (double face) — substitut Material comme FT-002 (`grid_view_outlined`, `flip_outlined`).

### Gabarits

| Élément | Gabarit |
|---------|---------|
| Résumé de run (Aperçu) | composant FT-002 **sans chevron** : icône `fileText`, `<nom>` mono 13/500, « — N lignes, M cartes » 13 `fg3`, espace, « ×S · modèle » mono 12 `fg4` |
| Zone de grille | `flex:1`, défilement vertical, `margin 0 -6`, `padding 2 6` (place pour l'anneau de survol) |
| Grille | colonnes `auto-fill minmax(136, 1fr)`, `gap 14 (lignes) × 12 (colonnes)` → 5 colonnes à 960 px |
| Tuile de carte | colonne `gap 6` : image ratio **63:88**, radius 8, fond `hl`, anneau 1 px `hl` ; **survol** : anneau 2 px `pr` + ombre `0 6 14 rgba(25,30,37,.18)` + translation −2 px ; **ouverte** (panneau) : anneau 2 px `pr` sans ombre ; nom 13/500 `fg1` ellipse ; code mono 12 `fg3` (`CMR 136`), `margin-top −3` ; **modifiée** : point 6 px `pr` après le code |
| Badge quantité | haut-droit `6,6` : mono 12/500 `fg1`, fond `sf`, bordure `hl`, radius 6, `padding 1 6`, « ×4 » — seulement si quantité > 1 |
| Badge double face | haut-gauche `6,6` : 22×22, fond `sf`, bordure `hl`, radius 6, icône `dfc` 13 `fg1` |
| Squelette | fond `hl`, radius 8 (image) / 4 (lignes 80 %×13 et 45 %×11), balayage dégradé `transparent → shim → transparent` 1,6 s en boucle |
| Barre d'avertissements repliée | h 40, bordure `hl`, radius 12, fond `sf`, `padding 0 16`, `gap 10` : `alert` 16 `wa`, « Avertissements » 13/500, `(n)` mono 12 `fg4`, résumé 13 `fg3`, espace, `chevDown` 16 `fg4` ; clic → panneau d'avertissements FT-002 déplié à sa place |
| Pied (Aperçu) | trait `hl`, `padding-top 16`, `gap 12` : texte 13 `fg3` à gauche, espace, « Retour » secondaire h 36 `padding 0 16`, « Forger » primaire h 36 `padding 0 18` icône `hammer` |
| Panneau d'impressions | ancré `left 0, right 0, bottom 77` (au-dessus du pied), h 316, fond `sf`, trait haut `hl`, ombre `0 −8 24 rgba(25,30,37,.14)` ; en-tête h 52 `padding 0 16 0 28` : nom 16/600 `fg1` `letter-spacing −.01em`, espace, méta 13 `fg3`, bouton `x` 18 `fg3` 32×32 radius 8 ; bande `flex gap 14`, `padding 16 28`, défilement horizontal |
| Tuile d'impression | l 136, colonne `gap 6` : image h 190 radius 8 fond `hl` anneau 1 px `hl` (survol : 2 px `pr`) ; **sélectionnée** : anneau 2 px `pr` + badge « Sélectionnée » haut-gauche (11/600 blanc sur `pr`, radius 6, `padding 2 7`) ; ligne 1 mono 12.5 : code `fg1` ellipse + année `fg4` 12 à droite ; ligne 2 (`margin-top −2`) : artiste 13 `fg3` ellipse + étiquette de cadre 11/500 `prt` sur `prbg` radius 4 `padding 1 6` |
| Bande en chargement | 4 squelettes : image h 190 + lignes 60 %×12 et 80 %×12 |
| Indisponible | centré : `alert` 16 `fg4`, « Impressions indisponibles », « · » `fg4`, lien « Réessayer » `prt` souligné |
| Infobulle | fond `tip`, texte `tipFg` 12, radius 6, `padding 5 9`, ombre `0 4 12 rgba(25,30,37,.2)` |
| Bouton « Aperçu des cartes » (Repos) | secondaire h 36 `padding 0 16`, icône `grid` 16 `fg3` ; **désactivé** : bordure `hl`, texte et icône `fg4` |

### Copy figée

| Écran | Libellé | Notes |
|-------|---------|-------|
| Repos | « Aperçu des cartes » | à gauche de « Forger », mêmes conditions d'activation |
| Aperçu | « Avertissements » `(n)` « — 2 lignes non reconnues, 1 introuvable » | résumé : parties non nulles jointes par « , » ; singulier / pluriel : « 1 ligne non reconnue », « 2 lignes non reconnues », « 1 introuvable », « 2 introuvables » ; barre absente si n = 0 |
| Aperçu | « 3 cartes modifiées » / « 1 carte modifiée » / (rien) | texte du pied |
| Aperçu | « Retour » · « Forger » | |
| Panneau | `<nom Scryfall>` · « 6 impressions » / « 1 impression » | méta = nombre de **variantes** |
| Panneau | « Chargement des impressions… » | méta pendant le chargement |
| Panneau | « Sélectionnée » | badge |
| Panneau | « Cadre inversé » · « Bordure étendue » · « Sans bordure » · « Promo » | étiquettes de cadre |
| Panneau | « Impressions indisponibles · Réessayer » | méta vide dans ce cas |
| Grille | « Pas d'autres impressions connues » | infobulle des cartes sans `oracle_id` (non cliquables) |
| Tuile | `CMR 136` | `SET` majuscules + numéro tel quel |
| Tuile | `2024` | année de `releasedAt` |

### Copy interdite

| Libellé à proscrire | Pourquoi | Libellé retenu |
|---------------------|----------|----------------|
| « Prévisualisation », « Preview », « Galerie » | maquette | « Aperçu des cartes » |
| « Version », « Édition » | Scryfall dit *printing* | « impression(s) » |
| « Valider », « Appliquer » | la sélection est immédiate | — |
| « Annuler » dans l'Aperçu | réservé au run | « Retour » |

### Variantes responsive

Desktop ≥ 800×600. La grille adapte son nombre de colonnes (`auto-fill`) ; la bande d'impressions défile horizontalement ; le panneau garde 316 px.

## Invariants de cohérence

- Une seule décision par carte, immédiate : cliquer une impression la sélectionne, met la tuile à jour et réécrit la decklist — pas de bouton de validation.
- Le texte de la decklist est la **seule** source des choix : « Retour » puis « Aperçu des cartes » retrouve les modifications ; « Forger » depuis l'Aperçu forge exactement le texte affiché à Repos.
- Le pipeline (`ForgeOrchestrator`) et les écrans En cours / Terminé / Erreur ne changent pas.
- Une carte sans `oracle_id` n'est pas cliquable ; une carte dont le catalogue est indisponible reste cliquable (« Réessayer »).
- Aucune requête d'impressions avant un clic ; une requête par `oracle_id` et par session (mémo), sauf « Réessayer ».

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| `ForgePhase` | | `preview` (nouveau) | écran Aperçu ; `PreviewState` non nul | AC-2 |
| « Aperçu des cartes » | activation | `canForge` | mêmes conditions que « Forger » (decklist non vide, Upscayl détecté ou « continuer sans ») | AC-1 |
| Ouverture | parsing | 0 carte reconnue | `failed` + `NoCardRecognized` (carte d'erreur FT-002), pas d'Aperçu | AC-2 |
| Ouverture | résolution | en cours | `preview.loading = true` : résumé « — N lignes, M cartes », grille de **squelettes** (un par carte unique parsée), pied sans texte, « Forger » actif (il forge sans attendre) | AC-2 |
| Ouverture | résolution | `ScryfallError` | `failed` + `ScryfallUnreachable` (mapping FT-003), retour au formulaire | AC-2 |
| Ouverture | résolution | OK | `preview.cards` dans l'ordre de première apparition ; `warnings` (non reconnues + introuvables) ; les introuvables n'ont **pas** de tuile | AC-2 |
| `PreviewCard` | champs | `key`, `name` (Scryfall), `set`, `number`, `qty` (Σ par clé), `dfc` (`faces.length > 1`), `thumbnailUrl`, `oracleId?`, `modified` | | AC-2 |
| `PreviewCard.thumbnailUrl` | source | `ResolvedCard.thumbnailUrl` (nouveau : `image_uris.normal` ou celle de la première face) | vignette `normal` 488×680, pas le PNG | AC-2 |
| `PreviewCard.modified` | | `key != originalKey` où `originalKey` est la clé à l'ouverture de l'Aperçu | point `pr` ; compteur du pied | AC-4 |
| Clic tuile | `oracleId == null` | | rien (non cliquable, infobulle) | AC-3 |
| Clic tuile | `oracleId` connu | | `preview.open = key` ; `printings` : mémo → `ready`, sinon `loading` puis `PrintingsGateway.printings(oracleId, multilingual: false)` | AC-3 |
| `PrintingsGateway.printings` | `multilingual` | `false` | `include_multilingual` absent ; le port FT-008 gagne ce paramètre nommé, défaut `true` (tests FT-008 inchangés) | AC-3 |
| Catalogue | résultat | `[]` | `ready([])` : méta « 0 impression », bande vide — cas théorique | AC-3 |
| Catalogue | erreur | `ScryfallError` | `failed` : « Impressions indisponibles · Réessayer » ; le mémo ne garde pas l'échec | AC-3 |
| Sélection | variante | ≠ courante | `rewriteDecklist(text, key, set, number)` → `input` réécrit ; tuile : `key`, `set`, `number`, `thumbnailUrl = variant.primary.thumbnailUrl`, `modified` recalculé ; le mémo des impressions est **re-clé** sur la nouvelle clé courante (`isCurrent`) ; panneau reste ouvert | AC-4 |
| Sélection | variante | == courante | aucun changement | AC-4 |
| Sélection | retour à l'originale | | `modified = false`, compteur décrémenté | AC-4 |
| Étiquette de cadre | `frameEffects` contient `inverted` | « Cadre inversé » | priorité 1 | AC-5 |
| Étiquette de cadre | `frameEffects` contient `extendedart` | « Bordure étendue » | priorité 2 | AC-5 |
| Étiquette de cadre | `borderColor == borderless` | « Sans bordure » | priorité 3 — `Printing.borderColor` (nouveau, `border_color`) | AC-5 |
| Étiquette de cadre | `promo == true` | « Promo » | priorité 4 — `Printing.promo` (nouveau) | AC-5 |
| Étiquette de cadre | aucun | pas d'étiquette | | AC-5 |
| « Retour » | | | `idle`, `input` conservé (réécrit), `preview = null` | AC-6 |
| « Forger » (Aperçu) | | | `forge()` sur `input` courant ; `preview = null` ; écran En cours | AC-6 |
| Fermeture du panneau | `x` | | `open = null`, catalogue mémorisé | AC-3 |
| Barre d'avertissements | clic | | bascule vers le `WarningsPanel` FT-002 déplié (mêmes sections) ; re-clic sur son en-tête → repli | AC-7 |
| Vignettes | chargement | | `Image.network` (pas de throttle : CDN `cards.scryfall.io`) ; squelette pendant le chargement ; en cas d'échec : tuile `hl` vide ; **injectable** (`thumbnailImage`) pour les tests widget | AC-7 |
| Réglages | pendant l'Aperçu | | bouton absent (comme En cours) | AC-7 |

## Persistance / offline

`N/A` — le choix vit dans le texte de la decklist.

## Critères d'acceptation

- [x] AC-1 Repos : « Aperçu des cartes » à gauche de « Forger », actif si et seulement si `canForge`, style désactivé conforme.
- [x] AC-2 Ouverture : clic → `preview` avec résumé et squelettes pendant la résolution, puis tuiles (nom Scryfall, `SET num`, ×qty si > 1, badge DFC, vignette) et avertissements ; 0 carte → `NoCardRecognized` ; erreur Scryfall → `ScryfallUnreachable`.
- [x] AC-3 Impressions : clic tuile → panneau, « Chargement des impressions… » + 4 squelettes, une requête `printings(oracleId, multilingual: false)` ; puis « N impressions » + tuiles (code, année, artiste, étiquette, « Sélectionnée » sur la courante) ; erreur → « Impressions indisponibles · Réessayer » (nouvelle requête au clic) ; second clic sur la même carte → aucune requête ; carte sans `oracleId` → non cliquable + infobulle.
- [x] AC-4 Sélection : clic sur une autre impression → decklist réécrite (`(CMR) 136` → `(CMM) 641`), tuile mise à jour (code, vignette, point), « 1 carte modifiée » ; retour à l'originale → « » ; trois cartes → « 3 cartes modifiées ».
- [x] AC-5 Étiquettes : `inverted` → « Cadre inversé », `extendedart` → « Bordure étendue », `borderless` → « Sans bordure », `promo` → « Promo », priorité dans cet ordre, une seule étiquette.
- [x] AC-6 Sortie : « Retour » → Repos avec le texte réécrit dans le champ ; « Forger » → En cours avec `ForgeRequest.text` = texte réécrit.
- [x] AC-7 Gabarits : tokens `tip`/`tipFg`/`shim` ; barre d'avertissements repliée avec résumé pluralisé, dépliable ; pas de « Réglages… » en Aperçu ; vignettes injectables.
- [x] AC-8 Invariance : les tests FT-002…FT-008 restent verts ; garde de pureté verte.

## Cible de convergence

### Architecture cible

```
lib/features/forge/
├── domain/
│   ├── models/printing.dart             # + borderColor, promo
│   ├── models/resolved_card.dart        # + thumbnailUrl
│   ├── ports/printings_gateway.dart     # printings(oracleId, {multilingual = true})
│   └── scryfall_resolver.dart           # thumbnailUrl
├── data/http_scryfall_gateway.dart      # include_multilingual conditionnel
└── presentation/
    ├── cubit/forge_state.dart           # ForgePhase.preview, PreviewState, PreviewCard, PrintingsLoad
    ├── cubit/forge_cubit.dart           # openPreview, closePreview, openCard, closeCard, selectVariant, retryPrintings
    ├── formats.dart                     # warningsSummary, modifiedCount, printingsMeta, frameLabel, cardCode
    ├── theme/forge_colors.dart          # tip, tipFg, shim
    ├── theme/forge_icons.dart           # grid, dfc
    ├── forge_page.dart                  # phase preview ; bouton Aperçu à Repos
    └── widgets/
        preview_grid.dart, card_tile.dart, skeleton.dart, warnings_bar.dart,
        printings_panel.dart, printing_tile.dart
```

`ForgeCubit` reçoit deux ports de plus : `CardResolver` et `PrintingsGateway`
(le `DecklistParser` est pur, instancié directement).

### Reliquats / dépréciations

- `RunSummaryBar` gagne un paramètre `showChevron` (faux en Aperçu).
- `WarningsPanel` réutilisé tel quel pour l'état déplié.

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| 2,3,5 | domaine | `resolved_card.dart`, `scryfall_resolver.dart`, `printing.dart`, `printings_gateway.dart` | étendre |
| 3 | données | `http_scryfall_gateway.dart` | `multilingual` |
| 2–6 | présentation | `forge_state.dart`, `forge_cubit.dart` | étendre |
| 1,7 | présentation | `forge_colors.dart`, `forge_icons.dart`, `forge_page.dart`, `run_summary.dart`, `forge_buttons.dart` | étendre |
| 2–5,7 | présentation | `widgets/preview_grid.dart`, `card_tile.dart`, `skeleton.dart`, `warnings_bar.dart`, `printings_panel.dart`, `printing_tile.dart`, `formats.dart` | créer / étendre |
| 8 | app | `composition_root.dart` | injecter `ScryfallResolver` et `HttpScryfallGateway` dans le Cubit |
| — | test | `test/support/forge_fakes.dart` | `MockCardResolver`, `MockPrintingsGateway`, fixtures de variantes |

### Modèle d'état

```
PreviewState {
  RunSummary summary; bool loading;
  List<PreviewCard> cards; ForgeWarnings warnings;
  CardKey? open;
  Map<String /*oracleId*/, List<ArtworkVariant>> catalogs;   // mémo
  PrintingsLoad printings;   // idle | loading | ready | failed   (pour la carte ouverte)
  int get modifiedCount;
}
PreviewCard { CardKey key, originalKey; String name, set, number; int qty; bool dfc; Uri? thumbnailUrl; String? oracleId; bool get modified }
```

## Précédents réutilisés

| Mécanisme | Précédent (fichier:lignes) | Réutilisé tel quel / étendu / aucun |
|-----------|----------------------------|--------------------------------------|
| Résumé de run, panneau d'avertissements, boutons, tokens | FT-002 | tel quel / étendu (`showChevron`) |
| Résolution + mapping d'erreurs | `ForgeOrchestrator` étapes 1–2 (FT-007) | même code de mapping, appelé depuis le Cubit |
| Catalogue, réécriture | FT-008 | tel quel |
| Vignette DFC | `Printing._thumbnail` (FT-008) | même règle pour `ResolvedCard.thumbnailUrl` |
| Bande d'impressions (Archidekt) | inspiration UX | aucun code |

## Scénarios BDD de cadrage

### Couche présentation — ForgeCubit

```gherkin
Feature: Aperçu

  Scenario: AC-2 - Opening the preview resolves the decklist and lists cards
    Given a pasted decklist "4 Lightning Bolt (2ED) 162\n1 Delver of Secrets (ISD) 51\nSideboard"
      and a resolver answering Bolt (oracle O1, thumb T1) and Delver (two faces, oracle O2, thumb T2)
    When the user opens the preview
    Then the phase is preview, loading is true with 2 skeletons (unique keys), then loading is false
    And cards are [Bolt ×4 not dfc, Delver ×1 dfc] with codes "2ED 162" / "ISD 51" and thumbnails T1 / T2
    And warnings hold the unrecognized line "Sideboard"

  Scenario: AC-2 - No card / Scryfall down
    Given "Deck\nSideboard" → phase failed with NoCardRecognized(2)
    Given a resolver throwing ScryfallNetworkError(3, 30) → phase failed with ScryfallUnreachable(3, 30)

  Scenario: AC-3 - Opening a card loads its printings once, English first
    Given the preview above and a printings gateway answering the Nadier fixture for O1
    When the user opens Bolt
    Then printings is loading, then ready with 6 variants ; gateway was called once with (O1, multilingual: false)
    When the user closes and reopens Bolt
    Then no new gateway call

  Scenario: AC-3 - Failure and retry
    Given a gateway throwing then answering
    When the user opens Bolt → printings failed ; retries → ready ; the gateway was called twice

  Scenario: AC-3 - Card without oracle id is inert
    Given a card with oracleId null
    When the user opens it → open stays null, no gateway call

  Scenario: AC-4 - Selecting another printing rewrites the decklist and marks the card
    Given Bolt open with variants
    When the user selects (cmm, 641) [fixture variant]
    Then input text is "4 Lightning Bolt (CMM) 641\n…", Bolt's key is cmm-641, code "CMM 641", thumbnail = variant thumb, modified true, modifiedCount 1
    And the ready catalog now marks cmm-641 as current
    When the user selects (2ed, 162) again → modified false, modifiedCount 0

  Scenario: AC-6 - Back and Forge keep the rewritten text
    When the user goes back → phase idle, input text rewritten, preview null
    When the user forges from the preview → phase running, pipeline request text is the rewritten text
```

### Couche présentation — ForgePage (widget)

```gherkin
Feature: Aperçu page

  Scenario: AC-1 - Repos shows the preview button next to Forger
    Given idle without decklist → "Aperçu des cartes" present and disabled ; with decklist → enabled ; running → absent

  Scenario: AC-2 - Grid copy
    Given a preview state with Bolt ×4 (modified), Delver (dfc), Kambal
    Then it shows "Lightning Bolt", "CMM 641", "×4", "Delver of Secrets // Insectile Aberration", "ISD 51", the dfc badge, one modified dot, "1 carte modifiée", "Retour", "Forger", no "Réglages…"
    Given loading → 3 skeleton tiles and no card names

  Scenario: AC-7 - Warnings bar
    Given 2 unrecognized + 1 not found → "Avertissements", "(3)", "— 2 lignes non reconnues, 1 introuvable" ; tap → "Lignes non reconnues" visible
    Given 1 unrecognized only → "— 1 ligne non reconnue" ; none → no bar

  Scenario: AC-3 - Panel states
    Given open Bolt with printings loading → "Chargement des impressions…" and 4 skeletons
    Given ready with the 6 Nadier variants (current cmr-136) → "6 impressions", "PLST BLC-184", "2024", "Randy Vargas", "Cadre inversé" on CMM 641, "Sélectionnée" once, on CMR 136
    Given failed → "Impressions indisponibles", "Réessayer"

  Scenario: AC-3 - Card without oracle id has a tooltip
    Then a Tooltip "Pas d'autres impressions connues" wraps it

  Scenario: AC-7 - Tokens
    Then light tip is #303441, tipFg #ffffff, shim rgba(255,255,255,.55) ; dark tip #f8f9fc, tipFg #161a2b
```

### Couche présentation — formats

```gherkin
Feature: Aperçu formats
  Scenario: AC-7 - warningsSummary pluralizes and joins
    Then (2,1) → "2 lignes non reconnues, 1 introuvable" ; (1,0) → "1 ligne non reconnue" ; (0,2) → "2 introuvables" ; (0,0) → ""
  Scenario: AC-4 - modifiedLabel
    Then 0 → "" ; 1 → "1 carte modifiée" ; 3 → "3 cartes modifiées"
  Scenario: AC-3 - printingsMeta
    Then 6 → "6 impressions" ; 1 → "1 impression" ; 0 → "0 impression"
  Scenario: AC-5 - frameLabel priority
    Then [inverted, extendedart] → "Cadre inversé" ; [extendedart] → "Bordure étendue" ; borderless → "Sans bordure" ; promo → "Promo" ; none → null
```

### Couche domaine / données

```gherkin
Feature: FT-008 extensions
  Scenario: ResolvedCard.thumbnailUrl from normal image (normal.json and transform.json)
  Scenario: Printing.borderColor and promo decoded from the fixture (CMM 641 border black, promo false)
  Scenario: printings(multilingual: false) omits include_multilingual ; default keeps it
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `forge_cubit.dart`, `forge_state.dart` | bloc_test | `forge_cubit_test.dart` (groupe Aperçu) | 9 cas AC-2..6 |
| `forge_page.dart`, widgets | widget | `forge_page_test.dart` (groupe Aperçu) | 8 cas AC-1..3, 7 |
| `formats.dart` | unitaire | `formats_test.dart` | 4 cas |
| `scryfall_resolver.dart`, `printing.dart`, gateway | unitaire | tests FT-003 / FT-008 étendus | 3 cas |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests | Code | Preuves |
|----|------------|---------------|-------|------|---------|
| 1 | D | Page ×1 | page | `forge_page.dart`, `forge_buttons.dart` | QA GO |
| 2 | A, C | Cubit ×2, Page ×1 | cubit, page | cubit/state, `preview_grid`, `card_tile`, `skeleton`, résolveur | QA GO |
| 3 | B, C | Cubit ×3, Page ×2 | cubit, page | `printings_panel`, `printing_tile`, gateway | QA GO |
| 4 | B | Cubit ×1 | cubit | cubit, `rewriteDecklist` | QA GO |
| 5 | E | formats ×1, page | formats, page | `formats.dart`, `printing.dart` | QA GO |
| 6 | A | Cubit ×1 | cubit | cubit | QA GO |
| 7 | A, E | Page ×2, formats ×3 | page, formats | `warnings_bar`, tokens | QA GO |
| 8 | — | suites existantes | toutes | — | QA GO |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|------------------|------------------------|
| 2026-09-08 | Prompt : « la grille défile toujours derrière le panneau » ; maquette B : `overflow: hidden` | la grille **défile** (la maquette est statique, le figeage concerne le visuel) | variantes |
| 2026-09-08 | Prompt : impressions « toutes langues » | anglais d'abord (fait Forest, FT-008) | AC-3, port FT-008 |
| 2026-09-08 | Vignettes échelonnées de 110 ms (prototype) | pas d'échelonnement : CDN, pas l'API | variantes |
| 2026-09-08 | Maquette B : bande `padding 16` haut et bas, contenu rogné de 6 px par `overflow: hidden` | `padding` bas 8 px : rien n'est rogné | gabarit panneau |
| 2026-09-08 | Prompt / maquette : PLST BLC-184 daté 2024 | la fixture réelle dit **2026-11-09** (reprise « The List » à venir) ; l'app affiche la donnée, pas le tableau | tests |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| Icônes `grid` / `dfc` en Material outlined | mapping `forge_icons.dart` | comme FT-002 | |
| Pas de plafond sur le nombre de variantes — **mesuré** : Forest anglais = 949 impressions, 865 variantes, 6 pages, **13 s** au premier clic (44 s en multilingue) | anglais d'abord + chargement au clic + mémo | « Charger plus » ou pagination de la bande si l'usage le justifie (terrains de base) | |
| Langues non exposées (`ArtworkVariant.languages` inerte) | FT-008 | chantier langue | |

## Validation finale / preuves

- [x] `dart format .`
- [x] `flutter analyze`
- [x] `flutter test`
- [x] Design canonique figé (`refs/apercu/maquette/proxyforge-apercu.dc.html`)
- [x] QA exécutée (captures A, B, C, D clair/sombre comparées à la maquette ; run réel : Forest anglais mesuré)

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-08 | GO | aucun — 8/8 ACs, 175 tests verts (9 Cubit Aperçu, 6 page Aperçu, 5 formats, 3 extensions FT-003/FT-008 ; suites FT-001…FT-008 inchangées et vertes), captures A/B/C1/C2/D0/D1 × clair/sombre avec vraies vignettes Scryfall comparées à la maquette, un défaut corrigé (`[FIX]` étiquette de cadre), build macOS vert. Réserve : run réel dans l'app à faire par l'utilisateur (vignettes réseau, Forger depuis l'Aperçu) | `93e221d` |

### Preuves collées

```
$ dart format .
Formatted 105 files (0 changed)
$ flutter analyze
No issues found! (ran in 3.3s)
$ flutter test
00:03 +175: All tests passed!
$ flutter build macos --debug
✓ Built build/macos/Build/Products/Debug/proxyforge.app
```

Captures (scratchpad, non versionnées, polices Inter + Menlo + MaterialIcons,
23 vignettes Scryfall réelles téléchargées par `curl`) : `A-grille`,
`B-impressions`, `C1-chargement`, `C2-indisponible`, `D0-repos-vide`,
`D1-repos-actif` × clair / sombre. Écarts acceptés : icônes Material `grid_view`
/ `flip` en substitut des Lucide ; ombre de survol non capturable en statique.

Mesure réelle (test jetable) : `printings(Forest, multilingual: false)` →
949 impressions, 865 variantes, 13 028 ms (6 pages) — contre 3 963 / 44 s en
multilingue (FT-008). Au passage : Scryfall exige **`User-Agent` et `Accept`**
(400 sinon) — le code produit envoie les deux depuis FT-003 ; seuls mes tests
jetables l'avaient oublié.

## Hors scope

- Choix de la langue, tri/filtre/recherche dans la grille, édition des quantités.
- Cache disque des vignettes.

## Artefacts temporaires

- `refs/apercu/` : maquette **canonique**, reste après clôture.
- `plans/apercu-ui/` : gitignored.
