---
id: FT-071
title: "Mobile : jetons thermiques — recherche, résultats, aperçu du ticket, série"
status: done
priority: medium
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-070, EN-003]
created: 2026-10-07
updated: 2026-10-07
started: 2026-10-07
completed: 2026-10-07
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-071 : Jetons thermiques, recherche et série

## Contexte

Deuxième spec d'écrans du chantier thermique (découpage du 2026-10-07) :
rangées 2 à 5 de `refs/impression-thermique/proxyforge-mobile-jetons.html`.
Elle remplace la coquille technique de FT-070 par l'écran « Jetons
thermiques ». Le moteur existe (EN-002, EN-003) : `TokenSearch`,
`HttpArtFetcher`, `ImageTicketComposer` (384 × 536), `stackTickets`.

**Sans Bluetooth** : le bandeau imprimante, « Imprimer la série »,
« Imprimer maintenant » et l'engrenage sont **câblés par FT-072**. Ici, le
bandeau montre l'état « Aucune imprimante · Choisir » et les trois actions
sont inertes (désactivées) tant qu'aucun rappel n'est fourni.

Arbitrages du 2026-10-07 (proposés à l'utilisateur, sans objection) :
« Token » retiré de la ligne de type **dans la grille seulement** ;
« Imprimer maintenant » n'affecte pas la série (FT-072).

Fidélité à `proxyforge.py` : sans objet.

## Objectif

Taper un nom, choisir une illustration, voir le ticket réel, l'ajouter à
une série avec une quantité, gérer la série (quantités, suppression) et
voir la bande complète — chaque écran fidèle à la maquette.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-071-mobile-jetons-serie.md` | Source de vérité exécutable |
| 2 | Demande produit | Échanges des 2026-10-06 / 07 | Intention |
| 3 | UX / maquette | `refs/impression-thermique/proxyforge-mobile-jetons.html` rangées 2–5 et 10 | Figée ci-dessous |
| 4 | Précédent | `PrintingsSheet` (feuille en `Stack`), `TokenCounter`, `MobileFooter`, `MobilePrimaryButton`, `Skeleton` | Composants |

## Référence design canonique (si UI)

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| Série vide | 402 × 874 | `serie-vide-a/b/c` (2) | Tokens, dimensions, copy |
| Résultats | 402 × 874 | `resultats-a/b/c`, `resultats-d/e/f` (3) | idem |
| Aperçu | 402 × 874 | `apercu-a/b/c` (4) | idem |
| Série prête, bande | 402 × 874 | `serie-a/b/c`, `bande` (5) | idem |

## Contrat UI / copy / responsive (si UI)

| Flux / écran | Titres / copy figés | Blocs / ordre | Composants partagés | Variantes responsive | Notes |
|--------------|---------------------|---------------|---------------------|----------------------|-------|
| Barre | chevron · « Jetons thermiques » · engrenage | `MobileTopBar(onBack:, title:)` | `MobileTopBar` | — | Engrenage inerte (FT-072) ; chevron → Accueil |
| Champ de recherche | indice « Nom du jeton » (16 `fg4`) | 48, `padding 0 2 0 14`, `gap 10`, bordure 1 `bd` (focus : 2 `pr`), radius 12, fond `sf` ; loupe 20 `fg3` ; texte 16 `fg1` ; croix 44 × 44 `fg3` si texte | `TokenSearchField` | — | Recherche à la validation clavier (`TextInputAction.search`) ; croix → efface et rend la série |
| Bandeau imprimante (aucune) | « Aucune imprimante » 15 `fg3` · « Choisir » 14/500 `prt` | 52, `padding 0 12 0 16`, `gap 12`, bordure `hl` radius 12 fond `sf` ; icône imprimante 18 `fg4` ; chevron `fg4` | `PrinterBand` | — | FT-071 : seul état ; tap → rappel `null` (FT-072) |
| Série vide | « Cherche un jeton pour commencer une série. » 15 `fg3` centré, `max-width 240` | pastille 56 ronde `hl`, icône ticket 28 `fg3`, `gap 14`, centrée | — | — | — |
| Corps | — | colonne `padding 4 16 16`, `gap 12` | — | — | — |
| Résultats — compteur | « 34 illustrations » / « 1 illustration » 13 `fg3` | `padding 0 2` | — | — | — |
| Résultats — grille | — | 2 colonnes, `gap 16 12` | `TokenResultTile` | — | Remplace bandeau, série et pied tant qu'une recherche est affichée |
| Vignette | nom 13/500 `fg1` (ellipse) · F/E mono 12/500 `fg2` · type sans « Token » 12 `fg3` · code mono 12 `fg3` · artiste 11.5 `fg4` | image 626:457 radius 10 fond `hl` (illustration `cover`), `gap 7` ; texte `gap 1` | `TokenResultTile` | — | Tap → aperçu ; code = `SET NUMÉRO` (set en capitales) |
| Chargement | « Recherche sur Scryfall... » 13 `fg3`, spinner 16 `prt` | 6 squelettes : image 626:457 + barres 12 (70 %), 10 (90 %), 10 (50 %) `hl` | `Skeleton` | — | — |
| Aucun résultat | « Aucun jeton nommé “zzzz” » 16/600 · « Les noms de jetons sont en anglais, comme sur Scryfall. » 14 `fg3` | pastille 56 `hl`, icône 28, `gap 12`, centré, `padding 0 24 96` | `TokenSearchMessage` | — | — |
| Scryfall injoignable | « Scryfall injoignable » · « api.scryfall.com ne répond pas. Vérifie la connexion. » · « Réessayer » (44, `padding 0 20`, radius 12, `pr`) | idem | `TokenSearchMessage` | — | Réessayer → même recherche |
| Aperçu — feuille | nom 17/600 · type 12.5 `fg3` · croix 44 | voile `scrim` ; feuille `sf` radius 20 haut, poignée 36 × 5 `bd` ; en-tête `min-height 56`, `padding 4 8 4 20` | `TicketPreviewSheet` | — | Voile ou croix → ferme |
| Aperçu — ticket | — | cadre `bg` radius 12, `margin 4 16 0`, `padding 20 0` ; ticket **204** de large, 384:536, papier `#FFFFFF`, ombre légère ; image PNG du ticket réel, sans lissage | `TicketPaper` | — | Chargement : spinner centré ; échec : « Illustration indisponible » 13 `fg3` + « Réessayer » (`MobileChipButton`) — **écart** : état absent de la maquette |
| Aperçu — méta | code mono 12.5/500 `fg2` · « · » `fg4` · artiste 13 `fg3` | `padding 12 20 0`, `gap 6` | — | — | — |
| Aperçu — quantité | « Quantité » 15 | 52, `padding 0 20` ; compteur 36 | `TokenCounter` | — | 1 à 99 ; « − » inerte à 1, « + » inerte à 99 |
| Aperçu — actions | « Ajouter à la série » (48, icône +) · « Imprimer maintenant » (44, icône imprimante, secondaire) | colonne `gap 10`, `padding 4 16 12` | `MobilePrimaryButton`, `MobileSecondaryButton` | — | Ajouter : inerte tant que le ticket n'est pas prêt ; ferme la feuille et efface la recherche. Imprimer maintenant : rappel `null` (FT-072) |
| Série — en-tête | « SÉRIE » 13/600 `fg3` capitales · « 5 jetons · 12 tickets » 13 `fg4` · chip « Voir la bande » | `space-between`, `padding 4 2 0` | `MobileChipButton` | — | singulier : « 1 jeton · 1 ticket » |
| Série — ligne | nom 15/500 · « ×3 » mono 13 `fg3` · code mono 12 `fg3` | groupe bordure `hl` radius 12 `sf`, filets `hl` ; ligne `min-height 76`, `padding 10 2 10 12`, `gap 12` ; ticket 40 de large 384:536 blanc ombré ; compteur 36 ; corbeille 40 × 44 `fg4` | `SeriesRow`, `TokenCounter` | — | « − » inerte à 1 ; corbeille ou balayage vers la gauche → retire |
| Série — balayage | « Supprimer » 12.5/600 blanc, icône corbeille 18 | fond `#FF334C` (`er`), 88 de large à droite | `Dismissible` | — | — |
| Pied | « Imprimer la série — 12 jetons » (48, icône imprimante) · « ≈ 84 cm de papier » 12.5 `fg3` centré | `MobileFooter`, `gap 8` | `MobilePrimaryButton` | — | 7 cm par ticket ; singulier « — 1 jeton » ; série vide : « Imprimer la série », désactivé, sans ligne papier ; actif seulement si rappel fourni (FT-072) |
| Bande | chevron · « Bande à imprimer » 17/600 · « 12 tickets · ≈ 84 cm » 12 `fg3` · « Tickets séparés de 3 mm, pointillé de découpe entre chaque jeton. » 12.5 `fg3` | bande réelle (`stackTickets`) **220** de large, défilante ; même pied | `TicketPaper` | — | Chevron ou retour système → série |
| Retour système | — | — | — | — | Feuille ouverte → la ferme ; bande → série ; recherche affichée → l'efface ; sinon → Accueil |

### Copy interdite

| Libellé à proscrire | Pourquoi | Libellé retenu |
|---------------------|----------|----------------|
| « Token Creature — Goblin » dans la grille | maquette | « Creature — Goblin » |
| « Imprimer » seul dans le pied | maquette | « Imprimer la série — N jetons » |

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve |
|--------|--------------|--------|---------------------|--------|
| `TokenSearchStatus` | `idle`, `loading`, `done`, `failed` | — | `done` + `[]` = aucun résultat | AC-1 |
| Recherche | requête | vide après `trim` | efface la recherche | AC-1 |
| Recherche | réponse tardive | requête changée entre-temps | ignorée | AC-1 |
| `TicketPreviewStatus` | `loading`, `ready`, `failed` | — | — | AC-2 |
| `SeriesItem` | clé | `TokenArt.key` = `set-numéro-nom` | même clé ajoutée → quantités additionnées | AC-3 |
| Quantité | bornes | 1 – 99 | — | AC-2, AC-3 |
| Papier | estimation | 7 cm × tickets | — | AC-5 |

## Critères d'acceptation

- [x] AC-1 Recherche (Cubit) — `search(q)` passe en `loading`, puis
  `done` avec les `TokenArt` de `TokenSearch`, ou `failed` sur
  `ScryfallError` ; `retrySearch()` relance ; `clearSearch()` revient à
  `idle` ; une requête vide efface ; une réponse arrivée après un
  changement de requête est ignorée.
- [x] AC-2 Aperçu (Cubit) — `openPreview(art)` passe en `loading`,
  télécharge l'`art_crop`, compose le ticket, passe en `ready` (bitmap +
  PNG) ou `failed` ; `retryPreview`, `closePreview`, `setPreviewQuantity`
  (1–99).
- [x] AC-3 Série (Cubit) — `addPreviewToSeries()` ajoute (ou additionne)
  l'élément avec son bitmap, ferme l'aperçu et efface la recherche ;
  `setSeriesQuantity` (1–99), `removeFromSeries` ; `tokenCount` (jetons
  distincts) et `ticketCount` (somme des quantités).
- [x] AC-4 Bande (Cubit) — `openStrip()` empile les tickets de la série
  (chaque bitmap répété selon sa quantité, `stackTickets`) et expose le PNG ;
  `closeStrip()`.
- [x] AC-5 Écran — copy, géométrie et états du contrat : série vide,
  bandeau « Aucune imprimante », résultats (compteur, vignettes, type sans
  « Token »), chargement, aucun résultat, injoignable + Réessayer, aperçu
  (ticket, méta, quantité, Ajouter), série (en-tête, lignes, compteur,
  corbeille, balayage, pied « Imprimer la série — 12 jetons » + « ≈ 84 cm de
  papier »), bande ; retour système selon le contrat ; thème sombre.
- [x] AC-6 Composition hors du fil d'interface (data) —
  `ImageTicketComposer.compose` et `png` s'exécutent dans un isolate
  (résultat identique au calcul direct).

## Spécification technique

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| AC-1–4 | présentation | `token_print/presentation/cubit/token_print_cubit.dart`, `token_print_state.dart` | étendre |
| AC-3 | domaine | `token_print/domain/models/token_art.dart` | `key` |
| AC-5 | présentation | `token_print/presentation/mobile/screens/mobile_token_print_screen.dart`, `…/screens/mobile_strip_screen.dart`, `…/widgets/{token_search_field,printer_band,token_result_tile,token_search_message,ticket_preview_sheet,ticket_paper,series_row}.dart`, `token_print_formats.dart`, `token_print_keys.dart` | créer |
| AC-5 | app | `lib/app/mobile_shell_page.dart`, `mobile_composition_root.dart` | remplacer la coquille, câbler recherche / illustrations / composition |
| AC-6 | data | `token_print/data/image_ticket_composer.dart`, `domain/ports/ticket_composer.dart` | `Isolate.run`, `png` |

## Précédents réutilisés

| Mécanisme | Précédent | Réutilisé tel quel / étendu / aucun |
|-----------|-----------|--------------------------------------|
| Feuille en `Stack` + voile | `PrintingsSheet` (FT-045) | même forme |
| Compteur 36 | `TokenCounter` (FT-048) | tel quel |
| Pied collé | `MobileFooter` | tel quel |
| Squelettes | `Skeleton` | tel quel |
| Vignettes injectables | `ThumbnailImage` (FT-045) | même forme |

## Scénarios BDD de cadrage

```gherkin
Feature: Jetons thermiques, série

  Scenario: AC-1 / AC-5 - Recherche
    Given l'écran Jetons thermiques
    When je cherche "goblin"
    Then je vois "6 illustrations" et des vignettes "Creature — Goblin"

  Scenario: AC-2 / AC-3 - Ajouter à la série
    Given l'aperçu du Treasure HOB 13 prêt
    When je règle la quantité à 4 puis touche "Ajouter à la série"
    Then la série contient "Treasure ×4" et le pied dit "Imprimer la série — 4 jetons" et "≈ 28 cm de papier"

  Scenario: AC-3 - Retirer d'un balayage
    Given une série avec Treasure ×4
    When je balaie la ligne vers la gauche
    Then la série est vide
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `token_print_cubit.dart` | présentation | `token_print/presentation/token_print_cubit_series_test.dart` | AC-1 à AC-4 |
| écran, feuille, bande | présentation | `token_print/presentation/mobile_token_print_screen_test.dart` | AC-5 |
| `mobile_shell_page.dart` | présentation | `test/app/mobile_shell_page_test.dart` | l'entrée ouvre l'écran (remplace la coquille) |
| `image_ticket_composer.dart` | data | `image_ticket_composer_test.dart` | isolate = direct |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests unitaires | Code | Preuves |
|----|------------|---------------|-----------------|------|---------|
| AC-1 | résultats | recherche | cubit | cubit | — |
| AC-2 | aperçu | ajouter | cubit | cubit | — |
| AC-3 | série | ajouter, balayage | cubit | cubit | — |
| AC-4 | bande | — | cubit | cubit | — |
| AC-5 | tout | tout | écran | écrans, widgets | captures simulateur iOS |
| AC-6 | — | — | composer | data | — |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-10-07 | « HOB 13 » de l'aperçu (donnée du prompt) | code Scryfall en capitales, comme la grille de la maquette (`THOB 13`, `TECL 6`) | contrat UI (code = `SET NUMÉRO`) |
| 2026-10-07 | — | État d'échec de l'aperçu absent de la maquette : « Illustration indisponible » + « Réessayer » dans le cadre du ticket | contrat UI |

## Validation finale

- [x] `flutter analyze` — `No issues found!`
- [x] `flutter test` — suite verte (`+858` au dernier passage complet ;
  `AC-7 - Kill` de `process_upscale_runner_test.dart` reste intermittent,
  préexistant).
- [x] Docs synchronisées (`agents/architecture/overview.md`)
- [x] Simulateur iOS (iPhone 17), Scryfall réel : recherche « goblin »
  (51 illustrations), aperçu du ticket composé, quantité 3, série, bande ;
  captures `refs/impression-thermique/preuve-ft071-{resultats,apercu,serie,bande}.png`.
  Corrigé en route : le titre de la barre avec retour était tronqué
  (« Jetons thermiq... ») — il prend désormais toute la largeur (test ajouté).

### Verdicts QA

| Date | Verdict | Notes |
|------|---------|-------|
| 2026-10-07 | GO | 6/6 AC. Impression, choix de l'imprimante et réglages volontairement inertes jusqu'à FT-072. |

## Hors scope

- Choix de l'imprimante, connexion, impression, réglages d'impression,
  bandeau « connectée » (FT-072).
- Pont depuis la decklist (FT-073).
- Persistance de la série entre deux lancements.
