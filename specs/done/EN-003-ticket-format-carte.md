---
id: EN-003
title: "Ticket de jeton au format carte (48 × 67 mm), texte de règles, contraste, mode série"
status: done
priority: medium
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [EN-002]
evolves: "EN-002 (AC-1 TokenArt, AC-4 ticket)"
created: 2026-10-06
updated: 2026-10-06
started: 2026-10-06
completed: 2026-10-06
sdd_pipeline: proxyforge-sdd
phase: P7
---

# EN-003 : Ticket au format carte et mode série

## Contexte

Retours utilisateur du 2026-10-06 sur les aperçus d'EN-002 :

- le ticket d'EN-002 a une hauteur **variable** (Goblin 70 mm, Treasure
  52 mm), car le cadrage `art_crop` suit la zone d'illustration de la carte
  (plus basse quand elle a un cadre de texte), et le texte de règles est
  **perdu** ;
- un prototype « recadrage + texte de règles » (Treasure, Angel, Food, Clue,
  Goblin : 61 à 70 mm) a été jugé bon ; l'utilisateur veut une **hauteur
  fixe** de 48 × 67 mm (une carte de 63 × 88 réduite à 48 mm de large) et un
  **mode série** (plusieurs jetons d'affilée, petit espace et trait de
  découpe).

Estimation présentée : rouleau 57 × 30 (environ 10 m) ≈ 140 jetons en série,
≈ 130 un par un ; rouleau 57 × 25 (environ 6 m) ≈ 85 / 78.

Fidélité à `proxyforge.py` : sans objet.

## Objectif

Chaque ticket fait exactement **384 × 536 points** (48 × 67 mm à 8 points
/ mm), porte le texte de règles du jeton, une illustration au contraste
étiré, et plusieurs tickets s'enchaînent en un seul envoi.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve |
|--------|--------------|--------|---------------------|--------|
| `TokenArt` | `oracleText` | `oracle_text` de la face, sinon de la carte ; `''` / absent → `null` | — | AC-1 |
| Texte de règles | symboles | `{T}` → `(T)`, `{2}` → `(2)`, `{W/U}` → `(W/U)` | puis translittération `ticketText` ; retours à la ligne gardés | AC-2 |
| Texte de règles | police | 24 px si ≤ 4 lignes, sinon 14 px | au-delà de la place laissée à une illustration de 120 points minimum : dernière ligne tronquée `...` | AC-3 |
| Ticket | hauteur | **536** points, toujours | l'illustration prend la hauteur restante | AC-3 |
| Illustration | cadrage | remplit sa zone (364 × hauteur restante), **recadrée au centre** | rapport conservé, rien d'étiré | AC-3 |
| Illustration | contraste | luminance étirée du 1er au 99e centile vers 0–255 | image uniforme inchangée | AC-4 |
| Série | espace | 24 points (3 mm) entre deux tickets, trait pointillé de 2 points au milieu | un seul ticket → aucun trait | AC-5 |
| Série | largeur | tickets de 384 points | autre largeur → refus | AC-5 |

## Critères d'acceptation

- [x] AC-1 Recherche (domaine) — `TokenArt.oracleText` porte le texte de
  règles de la face (double face) ou de la carte ; vide → `null`.
- [x] AC-2 Texte (domaine) — `ticketRules(texte)` remplace chaque symbole
  `{X}` par `(X)`, puis translittère ; les retours à la ligne restent.
- [x] AC-3 Ticket (data) — `ImageTicketComposer.compose` rend **384 × 536**
  pour un jeton sans texte, avec 2 lignes, avec un texte très long, avec ou
  sans F/E ; le cadre de 2 points est conservé ; un trait sépare le texte de
  règles de la ligne de type ; l'illustration remplit sa zone (aucune rangée
  blanche à ses bords haut et bas sur un dégradé horizontal) ; avec un texte
  très long, l'illustration garde au moins 120 points.
- [x] AC-4 Contraste (domaine) — `autoLevels(luma)` : une image de 100 à
  150 s'étale de 0 à 255 (à ±2) ; quelques pixels extrêmes (< 1 %) ne
  bloquent pas l'étirement ; une image uniforme est rendue telle quelle.
- [x] AC-5 Série (domaine) — `stackTickets(tickets)` empile les tickets avec
  24 points d'espace et un pointillé de 2 points au milieu ; hauteur
  `n × 536 + (n − 1) × 24` ; un seul ticket → identique ; liste vide ou
  largeur différente → `ArgumentError`. L'encodage d'une série reste un seul
  `CatPrinterProtocol.encode` (une préparation, une avance finale).

## Spécification technique

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| AC-1 | domaine | `token_print/domain/models/token_art.dart`, `token_search.dart` | `oracleText` |
| AC-2 | domaine | `token_print/domain/ticket_text.dart` | `ticketRules` |
| AC-3 | data | `token_print/data/image_ticket_composer.dart` | hauteur fixe, texte de règles, cadrage au centre |
| AC-4 | domaine | `token_print/domain/auto_levels.dart` | créer |
| AC-5 | domaine | `token_print/domain/ticket_series.dart` | créer |

## Précédents réutilisés

| Mécanisme | Précédent | Réutilisé tel quel / étendu / aucun |
|-----------|-----------|--------------------------------------|
| Ticket mini-carte | `ImageTicketComposer` (EN-002) | étendu |
| Repli de police + troncature | `_fit` (EN-002) | étendu au texte multiligne |
| Encodage | `CatPrinterProtocol.encode` (EN-002) | tel quel |

## Scénarios BDD de cadrage

```gherkin
Feature: Ticket au format carte

  Scenario: AC-3 - Hauteur fixe
    Given un Goblin 1/1 sans texte et un Treasure avec deux lignes de règles
    When je compose leurs tickets
    Then les deux font 384 × 536 points

  Scenario: AC-3 - Texte de règles
    Given le Treasure "{T}, Sacrifice this token: Add one mana of any color."
    Then le ticket écrit "(T), Sacrifice this token: Add one mana of any color." sous un trait

  Scenario: AC-5 - Série de trois jetons
    Given trois tickets
    When je les empile
    Then la bande fait 3 × 536 + 2 × 24 points, avec deux traits de découpe
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `token_search.dart` | domaine | `token_search_test.dart` | oracleText carte / face / vide |
| `ticket_text.dart` | domaine | `ticket_text_test.dart` | symboles, retours à la ligne |
| `image_ticket_composer.dart` | data | `image_ticket_composer_test.dart` | 536 dans tous les cas, trait, remplissage, minimum |
| `auto_levels.dart` | domaine | `auto_levels_test.dart` | étirement, centiles, uniforme |
| `ticket_series.dart` | domaine | `ticket_series_test.dart` | hauteur, pointillé, un seul, refus |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Scénarios BDD | Tests unitaires | Code | Preuves |
|----|---------------|-----------------|------|---------|
| AC-1 | — | token_search | domaine | — |
| AC-2 | texte de règles | ticket_text | domaine | — |
| AC-3 | hauteur fixe, texte | composer | data | aperçus `refs/impression-thermique/` |
| AC-4 | — | auto_levels | domaine | aperçus |
| AC-5 | série | ticket_series | domaine | aperçu d'une série |

## Journal de pivot

| Date | Décision | Impacts |
|------|----------|---------|
| 2026-10-06 | La hauteur variable d'EN-002 (rapport de l'`art_crop` gardé) est remplacée par 536 points fixes, illustration recadrée au centre | EN-002 AC-4 réécrit par AC-3 |

## Validation finale

- [x] `flutter analyze` — `No issues found!`
- [x] `flutter test` — `+802 -1` ; seul échec `process_upscale_runner_test.dart:
  AC-7 - Kill`, préexistant (voir EN-002, FT-069). Fichiers `token_print`
  seuls : `+69`, tous verts.
- [x] Docs synchronisées (`agents/architecture/overview.md`, `PROTOCOLE.md`)
- [x] Preuves : aperçus réels `refs/impression-thermique/carte-{goblin,
  treasure,angel,food,clue}.png` (tous 384 × 536) et `serie-3.png`
  (384 × 1656 = 207 mm).

### Verdicts QA

| Date | Verdict | Notes |
|------|---------|-------|
| 2026-10-06 | GO | 5/5 AC. Contraste et lisibilité du texte de 14 px à confirmer sur le vrai papier à réception. |

## Hors scope

- Symboles de mana dessinés (on écrit `(T)`).
- Choix de la série dans un écran (FT écran).
- Carte entière comme second style.
