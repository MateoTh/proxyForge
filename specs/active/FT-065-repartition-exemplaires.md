---
id: FT-065
title: "Aperçu : répartir les exemplaires d'une carte entre plusieurs impressions"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-008, FT-009, FT-045, FT-049, FT-064]
evolves: "FT-009 (Aperçu : une tuile par ligne, un clic = une impression pour tous les exemplaires), FT-045 (Aperçu mobile)"
created: 2026-09-25
updated: 2026-09-25
started: 2026-09-25
completed: 2026-09-25
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-065 : Répartir les exemplaires d'une carte entre plusieurs impressions

## Contexte

Remontée du 2026-09-25 : avec `11 Plains`, on ne peut pas en imprimer 5 d'un
artwork et 6 d'un autre. Tous les exemplaires d'une tuile partagent la même
impression (FT-009 : un clic réécrit toutes les lignes de la clé).

Maquette Claude Design du 2026-09-25 rangée dans `refs/exemplaires/`
(prompt `refs/proxyforge/PROMPT-CLAUDE-DESIGN-exemplaires.md`). Arbitrages
utilisateur du même jour :

- **Approche 1** de la maquette : compteur « Appliquer à [n] sur N » dans le
  panneau (desktop) / la feuille (mobile) des impressions.
- Une decklist **déjà écrite en plusieurs lignes** d'une même carte s'affiche
  comme une carte répartie.
- Les lignes des groupes s'écrivent **à la place de la ligne d'origine**.
- **Desktop et mobile** dans ce chantier.

Règles métier fixées par le prompt (non rediscutées) : total inchangé ; un
groupe = une ligne de decklist ; deux groupes sur la même impression
fusionnent ; groupe ≥ 1 ; groupes côte à côte ; réversible ; une carte
répartie compte pour **une** carte modifiée. Jetons exclus.

Écart avec le script Python : aucun (pas d'Aperçu dans le script).

## Objectif

1. Domaine pur : déplacer `n` exemplaires d'un groupe vers une impression
   (création, fusion, disparition du groupe vidé), regrouper, et réécrire
   les lignes d'une carte dans la decklist.
2. Cubit : compteur du panneau, choix d'impression à `n` exemplaires, « Tout
   regrouper », annulation de la dernière fusion / du dernier regroupement.
3. Grille desktop et mobile : cadre commun pour une carte répartie.
4. Panneau desktop et feuille mobile : compteur, `×n` sur les impressions
   portées, ordre de la bande, « Tout regrouper », message avec « Annuler ».

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec clôturée | `specs/done/FT-065-repartition-exemplaires.md` | Source de vérité |
| 2 | Demande produit | échanges du 2026-09-25 | Règles + arbitrages ci-dessus |
| 3 | UX / maquette | `refs/exemplaires/maquette/proxyforge-repartition.dc.html` | Approche 1 (1A–1G, H, I) ; approche 2 non retenue |
| 4 | Précédent métier | FT-009 (Aperçu), FT-045 (feuille mobile), FT-064 (verso), FT-029 (cibles) | Composants réutilisés |

## Référence design canonique (si UI)

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| Grille, carte répartie | desktop | `refs/exemplaires/…` 1C, 1D, 1E, 1G, I « Cadre de carte répartie » | Cadre, légende, tuiles de groupe |
| Panneau des impressions | desktop | 1B, 1D, 1E, 1F, 1G, I « Compteur », « Tuile d'impression » | Compteur, `×n`, séparateur, Tout regrouper |
| Message d'annulation | desktop | 1E, 1F, I « Action · Retours » | Bandeau sombre au-dessus du panneau |
| Aperçu mobile | mobile | H1a/H1b (feuille), H2a/H2b (grille) | Compteur 44 px, cadre pleine largeur, note sous la bande |

## Contrat UI / copy / responsive (si UI)

| Flux / écran | Titres / copy figés | Blocs / ordre | Composants partagés | Variantes responsive | Notes |
|--------------|---------------------|---------------|---------------------|----------------------|-------|
| Cadre (grille) | Légende : nom 13/500 `fg1` puis `11 = 5 + 6` mono 12 `fg3` | tuiles de groupe côte à côte, gap 12 (mobile 14), puis légende min-h 24 ; gap 8 | `CardTile(compact)` | desktop : k cases de la grille ; mobile : pleine largeur | Bordure 1 `bd`, fond `sf`, radius 12 (mobile 14), padding 6 6 8, débord −6 ; contour `pr` 2 si un groupe est ouvert |
| Tuile de groupe | code mono 12 `fg3` + point `pr` si modifiée ; **pas de nom** ; badge `×n` **toujours** (même ×1) | image puis code | `CardTile` | — | Badge verso FT-064 conservé par groupe |
| En-tête du panneau | `Plains` · (carte répartie) `· groupe BLB 262` 13 `fg3` · séparateur 1 × 20 `hl` · **« Appliquer à »** [− n +] **« sur N »** · … · **« Tout regrouper »** (si répartie) · `12 impressions` · `x` | gauche → droite | `ForgeSecondaryButton` h 32 | — | Compteur h 32, cases 30, radius 8, bordure `bd` ; `−` grisé à 1, `+` grisé à N ; groupe ×1 : « **1 exemplaire** » à la place du compteur |
| Bande | impressions portées d'abord (groupe ouvert en tête, puis les autres groupes) avec badge `×n` haut-droite ; séparateur vertical 1 × 190 `bd` ; puis les autres | `HorizontalStrip` | `PrintingTile` | — | Infobulle au survol : « **Appliquer à 6 exemplaires** » si n < N, « **Appliquer à tous les exemplaires** » si n = N |
| Tout regrouper | Infobulle « **Remettre les 11 exemplaires sur OTJ 272** » | — | — | — | Regroupe sur l'impression du groupe ouvert |
| Message | « **Groupes fusionnés : 7 × BLB 262** » · « **Plains regroupé : 11 × OTJ 272** » + bouton **« Annuler »** | au-dessus du panneau (bas 332), sinon bas 96 | — | mobile : au-dessus de la feuille | Fond `tip`, texte `tipFg` 13, h 40, radius 8 ; disparaît après **6 s** ou à l'action suivante |
| Hors connexion | « Impressions indisponibles · Réessayer » (existant) | compteur grisé 0,45 | — | — | Pas de nouvelle copy |
| Pied | « 3 cartes modifiées » (une carte répartie compte pour une) | — | `modifiedLabel` | — | inchangé en forme |
| Feuille mobile | même en-tête ramassé : nom, méta, puis rangée « Appliquer à [− n +] sur N » (boutons 44) ; note sous la bande « **Touchez une impression pour y placer 6 exemplaires ; les 5 autres gardent OTJ 272.** » (n < N seulement) ; « Tout regrouper » sous la rangée si répartie | — | `PrintingsSheet` | — | Bouton du bas « Conserver / Utiliser » inchangé |

### Copy interdite

| Libellé à proscrire | Pourquoi | Libellé retenu |
|---------------------|----------|----------------|
| Split / Diviser | anglicisme / flou | Répartir (dans la doc) — aucun bouton « Répartir » en approche 1 |
| Copies | pas le mot de l'utilisateur | exemplaires |
| Dos | réservé au dos de carte | — |

### Invariants de cohérence (si UI)

- Cliquer une impression avec n = N sur une carte non répartie = comportement
  FT-009 à l'identique (tests FT-009 inchangés).
- Le total d'exemplaires d'une carte ne change jamais dans ce flux.
- Jamais deux groupes d'une même carte sur la même impression.
- Les jetons (section Jetons, FT-022) n'ont ni compteur ni cadre.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| Identité de carte | `oracleId` | présent | groupes = cartes de même `oracleId` (hors jetons), dans l'ordre de première apparition | AC-2 |
| Identité de carte | `oracleId` | absent | identité = clé de ligne ; tuile inerte (FT-009), jamais répartie | AC-2 |
| Lignes d'une même impression | 2 lignes `4 Bolt (2ED) 162` | | un seul groupe (quantités additionnées), comme aujourd'hui | AC-2 |
| Ligne simple | `11 Plains` | | groupe de l'impression résolue ; réécrite avec `(SET) numéro` dès qu'on la répartit | AC-1 |
| Déplacement | n = qté du groupe | | le groupe prend l'impression visée (ou fusionne) | AC-1 |
| Déplacement | 1 ≤ n < qté | | n exemplaires partent ; nouveau groupe **juste après** la source, ou fusion | AC-1 |
| Déplacement | cible = groupe courant | | sans effet | AC-1 |
| Regrouper | | | un groupe, impression du groupe ouvert, total | AC-1 |
| Réécriture | lignes de la carte | | 1ʳᵉ ligne (section principale) = gabarit, remplacée par une ligne par groupe ; les autres lignes de la carte sont supprimées ; quantité, `x`, nom, suffixes d'export et fin de ligne du gabarit conservés | AC-1 |
| Réécriture | ligne paire `//` (FT-023), section Jetons | | jamais touchées | AC-1 |
| Carte modifiée | composition `{impression → qté}` | ≠ composition au chargement | compte pour 1 dans le pied | AC-3 |
| Point `pr` d'un groupe | `key != originalKey` | | un nouveau groupe hérite de l'`originalKey` de sa source | AC-3 |

## Persistance / offline

Rien de persisté hors la decklist (texte). Hors connexion, le compteur est
grisé et la bande remplacée (état FT-009 « Impressions indisponibles »).

## Critères d'acceptation

- [x] AC-1 Domaine (`CardSplit`, `rewriteCardLines`) :
      - `move([otj272×11], from otj272, to blb262, n 6)` → `[otj272×5,
        blb262×6]` ; `n 11` → `[blb262×11]` ; vers un groupe existant →
        fusion (`[otj272×4, blb262×4, dsk272×3]`, dsk272 → blb262, n 3 →
        `[otj272×4, blb262×7]`, `merged` vrai) ; n borné à [1, qté] ; cible =
        source → inchangé.
      - `regroup([otj272×4, blb262×7], onto otj272)` → `[otj272×11]`.
      - `rewriteCardLines` sur `…\n11 Plains (OTJ) 272\n…` avec
        `[5 OTJ 272, 6 BLB 262]` → `5 Plains (OTJ) 272\n6 Plains (BLB) 262` à
        la même place, autres lignes octet pour octet ; `4x Plains (OTJ) 272
        [Land]` garde `x` et `[Land]` sur chaque ligne ; lignes éparses d'une
        même carte regroupées à la 1ʳᵉ ; `11 Plains` (simple) gagne
        `(SET) numéro` ; une ligne paire `//` et la section `// Jetons` ne
        sont pas touchées ; `rewriteCardLines(regroup)` redonne le texte
        d'origine après un aller-retour 11 → 5 + 6 → 11.
- [x] AC-2 Construction de l'Aperçu : `4 Plains (OTJ) 272` + `Sol Ring` +
      `7 Plains (BLB) 262` → cartes `[Plains OTJ×4, Plains BLB×7, Sol Ring]`
      (même `groupId`, adjacentes) ; deux lignes de la même impression = un
      groupe ; une carte sans `oracleId` n'est jamais regroupée ; les jetons
      ne sont pas concernés.
- [x] AC-3 Cubit :
      - `openCard` met le compteur à N (qté du groupe ouvert) ;
        `setApplyCount` borne à [1, N].
      - `selectVariant` avec n = N sur une carte non répartie = FT-009
        (réécriture, `open` suit, tests FT-009 verts).
      - n = 6 sur `Plains ×11` → cartes `OTJ×5, BLB×6`, decklist réécrite,
        `open` = BLB 262, compteur = 6 ; `modifiedCount` compte Plains une
        fois ; BLB 262 porte `modified`, OTJ 272 non.
      - fusion (dsk → blb) → `undo` « Groupes fusionnés : 7 × BLB 262 » ;
        `undoPreview` restaure decklist, cartes, `open` ; `dismissUndo`
        l'efface ; toute autre action l'efface.
      - `regroupOpen` → une carte `×11` sur l'impression ouverte, `undo`
        « Plains regroupé : 11 × OTJ 272 », `modifiedCount` revient à celui
        du chargement si l'impression est celle d'origine.
      - Jeton ouvert : compteur sans effet, chemin FT-022/FT-024 inchangé.
- [x] AC-4 Grille desktop : une carte répartie est **un** cadre de k
      tuiles (clé `ForgeKeys.cardGroup(groupId)`), légende `Plains` +
      `11 = 5 + 6`, tuiles sans nom avec `×n` ; un cadre ne se coupe pas entre
      deux rangées (passe à la suivante s'il manque de place ; k > colonnes :
      pleine rangée, tuiles rétrécies) ; clic sur une tuile de groupe ouvre ce
      groupe.
- [x] AC-5 Panneau desktop : compteur « Appliquer à [n] sur N » (−/+ bornés,
      grisé hors connexion) ; « 1 exemplaire » pour un groupe ×1 ; en-tête
      `· groupe BLB 262` et « Tout regrouper » seulement si répartie ; bande :
      impressions portées en tête avec `×n` puis séparateur ; infobulle
      « Appliquer à 6 exemplaires » ; message + « Annuler » après fusion /
      regroupement, retiré après 6 s.
- [x] AC-6 Mobile : grille avec cadre pleine largeur (clé
      `MobileKeys.cardGroup(groupId)`) ; feuille avec compteur (44 px), note
      « Touchez une impression pour y placer 6 exemplaires ; les 5 autres
      gardent OTJ 272. », « Tout regrouper », message + « Annuler ».
- [x] AC-7 Pureté : `domain/` sans Flutter / `dart:io` / `http`.

## Cible de convergence

### Architecture cible

```
domain/card_split.dart            SplitGroup, CardSplit.move / regroup (pur)
domain/decklist_rewriter.dart     + rewriteCardLines (pur)
presentation/cubit/forge_state    PreviewCard.groupId / lineKeys ; PreviewState.applyCount,
                                  originals, undo (PreviewUndo) ; groupOf, isSplit
presentation/cubit/forge_cubit    _previewCards regroupe ; setApplyCount, selectVariant(n),
                                  regroupOpen, undoPreview, dismissUndo
presentation/widgets/preview_grid rangées de cellules : tuiles et cadres
presentation/widgets/card_group_frame.dart   cadre desktop
presentation/widgets/printings_panel         compteur, ordre, ×n, Tout regrouper
presentation/widgets/undo_banner.dart        message + Annuler (6 s)
presentation/widgets/printing_tile           badge ×n, infobulle
mobile/…                          grille, feuille, bandeau
formats.dart                      copy
```

### Reliquats / dépréciations

- Aucun : `rewriteDecklist` (FT-009) reste le chemin d'une carte non
  répartie.

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| 1 | domaine | `card_split.dart` (nouveau), `decklist_rewriter.dart` | calcul + réécriture |
| 2, 3 | présentation | `cubit/forge_state.dart`, `cubit/forge_cubit.dart` | état + actions |
| 4, 5 | présentation | `preview_grid.dart`, `card_tile.dart`, `card_group_frame.dart`, `printings_panel.dart`, `printing_tile.dart`, `undo_banner.dart`, `forge_page.dart`, `formats.dart`, `forge_keys.dart` | desktop |
| 6 | présentation | `mobile_preview_screen.dart`, `mobile_card_tile.dart`, `printings_sheet.dart`, `mobile_forge_page.dart`, `mobile_formats.dart`, `mobile_keys.dart` | mobile |

### Règles de calcul

```
move(groups, from, to, n):
  n ← clamp(n, 1, qty(from)) ; si to == from → groups
  qty(from) -= n ; retirer from si 0
  si to ∈ groups : qty(to) += n (merged)
  sinon : insérer (to, n) juste après from (ou à sa place s'il a disparu)
regroup(groups, onto) = [(onto, Σ qty)]
rewriteCardLines(text, lineKeys, groups):
  lignes de la section principale, non paires, dont la clé ∈ lineKeys
  1ʳᵉ → une ligne par groupe (gabarit : quantité remplacée, (SET) numéro
  remplacés, suffixes et fin de ligne conservés) ; suivantes → supprimées
```

## Précédents réutilisés

| Mécanisme | Précédent (fichier:lignes) | Réutilisé tel quel / étendu / aucun |
|-----------|----------------------------|--------------------------------------|
| Réécriture d'une ligne | `decklist_rewriter.dart` `_rewriteLine` (FT-009 / FT-026) | étendu (quantité) |
| Bande d'impressions | `horizontal_strip.dart` (fix du 2026-09-24) | tel quel |
| Badge `×n` | `card_tile.dart` `_QtyBadge` | tel quel |
| Verso | FT-064 `_FlipButton` | tel quel dans chaque groupe |
| Feuille mobile | `printings_sheet.dart` (FT-045) | étendu |
| Script Python | `refs/proxyforge/proxyforge.py` | aucun |

## Scénarios BDD de cadrage

### Couche domaine

```gherkin
Feature: Split a card's copies between printings

  Scenario: AC-1 - Moving 6 of 11 creates a group right after the source
    Given groups [OTJ 272 x11]
    When I move 6 copies to BLB 262
    Then groups are [OTJ 272 x5, BLB 262 x6]

  Scenario: AC-1 - Moving onto a printing already carried merges
    Given groups [OTJ 272 x4, BLB 262 x4, DSK 272 x3]
    When I move 3 copies from DSK 272 to BLB 262
    Then groups are [OTJ 272 x4, BLB 262 x7] and the move merged

  Scenario: AC-1 - The decklist gets one line per group in place
    Given the decklist "11 Plains (OTJ) 272" between two other lines
    When the card is written as [5 OTJ 272, 6 BLB 262]
    Then the line becomes "5 Plains (OTJ) 272" then "6 Plains (BLB) 262"
    And the other lines are unchanged
```

### Couche présentation

```gherkin
Feature: Apply to n copies

  Scenario: AC-3 - n = N keeps today's gesture
    Given Plains x11 opened with the counter at 11
    When I pick BLB 262
    Then all 11 become BLB 262

  Scenario: AC-3 - n < N splits and opens the new group
    Given Plains x11 opened with the counter at 6
    When I pick BLB 262
    Then the grid shows one frame "Plains 11 = 5 + 6" and BLB 262 is open

  Scenario: AC-5 - Undo a merge
    Given a merge message is shown
    When I press Annuler
    Then the previous split and decklist are back
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `card_split.dart` | domaine | `test/features/forge/domain/card_split_test.dart` | AC-1 |
| `decklist_rewriter.dart` | domaine | `decklist_rewriter_test.dart` | AC-1 |
| `forge_cubit.dart` | cubit | `forge_cubit_test.dart` | AC-2, AC-3 |
| grille / panneau desktop | widget | `forge_page_test.dart` | AC-4, AC-5 |
| mobile | widget | `mobile_preview_test.dart` | AC-6 |
| `formats.dart` | présentation | `formats_test.dart` | copy |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests unitaires | Code | Preuves |
|----|------------|---------------|-----------------|------|---------|
| 1 | — | domaine | `card_split_test`, `decklist_rewriter_test` | domaine | `flutter test` |
| 2 | — | — | cubit | `_previewCards` | idem |
| 3 | pied, compteur | présentation | cubit | cubit | idem |
| 4 | cadre | — | widget | grille | idem |
| 5 | panneau, message | Undo | widget | panneau | idem |
| 6 | mobile | — | widget | mobile | idem |
| 7 | — | — | `domain_purity_test` | — | `flutter analyze` |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-09-25 | FT-009 : une tuile par clé de ligne ; « édition des quantités hors périmètre » | Une carte = un ou plusieurs groupes ; répartition du total (sans l'éditer) | grille, panneau, feuille |
| 2026-09-25 | FT-009 : `modifiedCount` = tuiles dont la clé a changé | = cartes dont la composition a changé depuis le chargement | pied desktop / mobile |
| 2026-09-25 | Données de test FT-009 : Bolt et Delver partageaient l'`oracle_id` `O` | Delver reçoit `O-delver` (deux cartes différentes n'en partagent jamais) | `forge_page_test.dart` |
| 2026-09-25 | Maquette : pas de « Tout regrouper » sur mobile | Bouton sous le compteur de la feuille + sa phrase d'aide (pas d'infobulle au doigt) | `printings_sheet.dart` |
| 2026-09-25 | Maquette 1B : `×11` et séparateur même avant répartition | Suivi ; absents pour un exemplaire unique (1G) et pour les jetons | `printings_panel.dart` |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|

## Validation finale / preuves

- [x] `dart format .` — 242 files, 0 changed (2026-09-25)
- [x] `flutter analyze` — No issues found (4.1s)
- [x] `flutter test` — 675 verts, 1 rouge hors périmètre : `process_upscale_runner_test.dart` « AC-7 - Kill » (intermittent préexistant, cf. FT-059 / FT-064)
- [x] Rendu de contrôle (Inter, vignettes Scryfall OTJ 272 / BLB 262 / DSK 272) : cadre `Plains 11 = 5 + 6`, panneau `· groupe BLB 262`, compteur, Tout regrouper, bande portées → séparateur → autres
- [ ] Essai dans l'app (desktop + mobile) — à l'utilisateur

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-25 | GO (automatisé) | Essai réel à faire par l'utilisateur | `8de8484` |

## Hors scope

- Édition du total, ajout / retrait de cartes, jetons, langue, tri / filtre,
  glisser-déposer entre groupes.
- Approche 2 de la maquette (icône « Répartir », compteurs ± par groupe).

## Artefacts temporaires

- Aucun.
