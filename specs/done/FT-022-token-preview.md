---
id: FT-022
title: "Section « Jetons » de l'Aperçu — logique (état, actions, écriture de la section) puis UI sur maquette"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [FT-009, FT-020, FT-021]
evolves: "FT-009 (Aperçu : cartes → cartes + jetons ; sélection d'impression sur un jeton)"
created: 2026-09-09
updated: 2026-09-09
started: 2026-09-09
completed: 2026-09-09
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-022 : Section « Jetons » de l'Aperçu

## Contexte

Troisième volet du chantier jetons (cadrage du 2026-09-09, voir FT-020).
L'Aperçu doit montrer les jetons détectés, laisser l'utilisateur les cocher,
régler leur quantité et changer leur illustration, et **écrire la section
`// Jetons`** dans la decklist (FT-021 : section autoritaire) pour que Forger
imprime exactement ce qui est à l'écran.

Le chantier est mené en **deux temps** : d'abord la **logique** (fonction
pure d'écriture de la section, état et actions du Cubit — aucun écran, donc
pas bloquée par la maquette), puis l'**UI** dès que la maquette Claude Design
issue de `refs/proxyforge/PROMPT-CLAUDE-DESIGN-jetons.md` est figée dans
`refs/jetons/` (les ACs UI seront ajoutés à ce moment, § Journal de pivot).

## Objectif (temps 1 — logique)

1. `writeTokenSection(text, lines)` (pur) : remplace la section `// Jetons`
   existante ou l'ajoute en fin de texte, sans toucher au reste.
2. `PreviewState.tokens` : les jetons de l'Aperçu (`PreviewToken` = tuile +
   nature + coché), `tokensLoading`, `tokenCount`.
3. `ForgeCubit` : à l'ouverture, partition cartes / extras par `kind`, puis
   détection et résolution des jetons proposés (après les cartes, sans bloquer
   la grille) ; actions `toggleToken`, `setTokenQty`, `setAllTokens` ;
   `openCard` / `selectVariant` valables sur un jeton ; **toute action réécrit
   la section** ; conseil de remplissage recalculé avec les jetons cochés.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-022-token-preview.md` | Source de vérité |
| 2 | Demande produit | cadrage du 2026-09-09 | Intention |
| 3 | UX / maquette | **à figer** dans `refs/jetons/` (export Claude Design) | UI seulement |
| 4 | Refs | `refs/proxyforge/PROMPT-CLAUDE-DESIGN-jetons.md` | prompt de la maquette |

## Référence design canonique (si UI)

Temps 1 : `N/A` (aucun widget). Temps 2 : à compléter à réception de l'export.

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| Aperçu — section Jetons, mode Recto-verso (A1a/A1b), survol du verso (A2a/A2b), mode Simple face (Ca/Cb) | 960 × 680 | `refs/jetons/maquette/proxyforge-jetons-recto-verso.dc.html` (export du 2026-09-09 16:45) | tokens, dimensions, copy |
| Panneau « Choisir le dos » (Ba/Bb) | 960 × 680 | idem, planches B | idem |
| Composants (D) : tuile paire, segmenté h 28, tuiles du panneau | — | idem, planche D | idem |
| Aucun jeton détecté | 960 × 680 | **non maquetté** — prompt « Jetons » § B : la section n'apparaît pas | copy arbitrée |
| Détection en cours | 960 × 680 | **non maquetté** — prompt « Jetons » § C : en-tête + `Détection…` + deux squelettes | copy arbitrée |

## Contrat UI / copy / responsive (temps 2)

| Bloc | Copy figée | Composants | Notes |
|------|------------|------------|-------|
| Résumé de run | `deck-test.txt — 68 lignes, 71 cartes · 6 jetons` | `RunSummaryBar` | suffixe ` · N jetons` = exemplaires cochés (`tokenCount`) ; absent à 0 |
| Défilement | cartes puis section dans **le même** défilement | `SingleChildScrollView` + `PreviewGrid` embarquée | trait `hl` au-dessus de la section, padding-top 12, gap 8 |
| En-tête de section (h 36, gap 12) | `Jetons` 14/600 ; `6 jetons · 3 cartes recto-verso` (nombres mono 12, texte 13 `fg3`) ou `6 jetons` en simple face ; `Détection…` pendant la résolution ; segmenté h 28 `Simple face` · `Recto-verso` ; liens `Tout cocher` · `Tout décocher` 13 `prt`, point `fg4` | `ForgeSegmented(height: 28)` | ordre : titre, sous-titre, espace, segmenté, liens |
| Grille | mêmes colonnes que les cartes (`minmax 136`, gap 14 × 12) | `TokenTile` | une tuile **par carte à produire** (`tokenPairings`) + une par jeton décoché |
| Tuile (cochée) | case 18 `pr` + coche blanche 12 (haut-gauche 6) ; compteur h 22 `sf`/`hl` radius 6 : `−` (fg4 si qté ≤ 1) · qté mono 12/500 · `+` (haut-droite 6) ; badge recto/verso 22 en bas-gauche si déjà double face | `TokenTile` | le compteur d'une paire compte des **cartes** (les deux jetons bougent ensemble) |
| Tuile (décochée) | case vide 18 `sf`/`hl` ; image et vignette à 40 % ; nom `fg3` ; pas de compteur | | la case coche/décoche **tous** les jetons de la tuile |
| Vignette verso | 40 % de la largeur (60 % au survol, recto réduit à 70 % en haut-gauche), ratio 63:88, radius 6, bordure 2 `sf`, ombre `0 4 12 rgba(25,30,37,.24)`, débord 8 en bas-droite | | recto-verso seulement |
| Sous la tuile (gap 3) | nom 13/500 ; ligne verso : icône recto/verso 13 `fg4` + nom du dos 13 `fg3` ; étiquette `Emblème` / `Donjon` / `Aide` 11/500 `prt`/`prbg` radius 4 ; codes mono 12 `fg3` `TAFR 15 · TMKC 3` + point « modifiée » ; lien 12 `prt` `Changer le dos` (paire) / `Ajouter un dos` (seul, appariable) ; note 12 `fg4` `Déjà recto-verso` (double face) | | en simple face : ni lien ni note |
| Clic image | ouvre le panneau d'impressions (existant) | `PrintingsPanel` | ferme le panneau « Choisir le dos » |
| Panneau « Choisir le dos » (h 316, au-dessus du pied) | en-tête h 52 : `Au dos de Treasure` 16/600, `× 2 cartes` (`× 2` mono 12) 13 `fg3`, `x` 32 ; bande gap 14, padding 16 × 28 ; tuile `Aucun — simple face` (117 × 164, pointillé `bd`, icône carte 22 `fg4`, 13 `fg3`) ; tuiles jetons 117 (image h 164 radius 8, anneau `hl` / `pr` 2 px sélectionné + badge `Sélectionné`, nom 13/500, code mono 12, mention `au dos de Food` 12 `fg3`) | `BackPickerPanel` | jamais le jeton ouvert ni un jeton déjà double face ; un clic applique, le panneau reste ouvert |
| Pied, avertissements | inchangés | | |

### Copy interdite

| Libellé à proscrire | Pourquoi | Libellé retenu |
|---------------------|----------|----------------|
| « Tokens » à l'écran | l'app est en français | « Jetons » |
| « Recto/verso » dans le segmenté | maquette | « Recto-verso » |

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve |
|--------|--------------|--------|---------------------|--------|
| `writeTokenSection` | section | absente, texte vide | `// Jetons\n` + lignes | AC-1 |
| `writeTokenSection` | section | absente, texte non vide | fin de ligne assurée, **une ligne vide**, en-tête, lignes | AC-1 |
| `writeTokenSection` | section | présente (en-tête `DecklistParser.tokenHeader`) | remplacée de l'en-tête jusqu'à la prochaine ligne `//` (exclue) ou la fin ; le reste octet pour octet | AC-1 |
| `writeTokenSection` | `lines` | `[]` | en-tête seul (section vide = aucun jeton) | AC-1 |
| `writeTokenSection` | fins de ligne | `\r\n` | conservées (celle de l'en-tête, sinon la première du texte, sinon `\n`) | AC-1 |
| Aperçu | carte résolue | `kind.isExtra` | va dans `tokens` (cochée, quantité de la ligne), pas dans `cards` | AC-2 |
| Aperçu | détection | sans section | jetons proposés **cochés ×1** (ce que Forger ferait) | AC-2 |
| Aperçu | détection | avec section | jetons proposés **décochés** ; ceux de la section restent tels quels | AC-3 |
| Aperçu | `excludeOracleIds` | | tous les `oracle_id` résolus (cartes et section) | AC-2, AC-3 |
| Aperçu | `ScryfallError` (jetons) | | **pas d'échec** : `tokensLoading = false`, aucune proposition (c'est une suggestion ; Forger, lui, échoue — FT-021) | AC-6 |
| Aperçu | pendant la résolution des jetons | | `tokensLoading = true`, cartes déjà affichées | AC-2 |
| Actions | `toggleToken`, `setTokenQty` (≥ 1), `setAllTokens`, `selectVariant` sur un jeton | | état mis à jour **et** section réécrite avec les jetons cochés (`qté Nom (SET) n°`, impression courante) | AC-4, AC-5 |
| Actions | `setTokenQty(0)` | | ignoré | AC-4 |
| Section écrite | ordre | | ordre de `tokens` (section d'abord, puis détectés) | AC-4 |
| `openCard` | clé d'un jeton | | même panneau d'impressions, même mémo par `oracle_id` | AC-5 |
| `modifiedCount` | | | cartes **et** jetons dont l'impression a changé | AC-5 |
| Remplissage | `sheetFill` | | recalculé à chaque action avec les jetons **cochés** (faces d'après `dfc`) | AC-7 |
| `openPreview` | `Retour` puis réouverture | | la section écrite est relue : ses jetons sont cochés avec leurs quantités | AC-3 |

## Critères d'acceptation

- [x] AC-1 `writeTokenSection` : `'1 Sol Ring (C21) 263'` + `['1 Treasure (TAFR) 15']` → `'1 Sol Ring (C21) 263\n\n// Jetons\n1 Treasure (TAFR) 15\n'` ; texte se terminant déjà par `\n` → une seule ligne vide ; texte vide → `'// Jetons\n1 Treasure (TAFR) 15\n'` ; section existante au milieu (`// Jetons\n2 Treasure\n// Sideboard\n1 Bolt`) → remplacée, `// Sideboard…` intact ; section en fin → remplacée ; `[]` → en-tête seul ; `\r\n` conservés ; `tokenLine(2, 'Treasure', 'tafr', '15') == '2 Treasure (TAFR) 15'`.
- [x] AC-2 Ouverture sans section : cartes affichées puis `tokensLoading` ; `TokenResolver.resolve(parts, excludeOracleIds: {oracles des cartes})` ; jetons → `tokens` cochés ×1, `kind`, `code`, `dfc` ; `cards` sans eux ; texte **inchangé** ; `tokenCount == 1`.
- [x] AC-3 Ouverture avec `// Jetons\n2 Treasure (TAFR) 15` : Treasure (résolu par le `CardResolver`) → `tokens[0]` coché ×2 ; un jeton détecté autre (Soldier) → proposé **décoché** ; exclusions incluent l'oracle de Treasure ; `cards` = les cartes seules.
- [x] AC-4 `toggleToken` décoche → texte = cartes + `\n// Jetons\n` + lignes cochées ; tout décoché → en-tête seul ; `setTokenQty(key, 3)` → `3 Treasure (TAFR) 15` ; `setTokenQty(key, 0)` ignoré ; `setAllTokens(false)` / `(true)`.
- [x] AC-5 `openCard(jeton)` charge les impressions de son oracle ; `selectVariant` → clé, code, vignette mis à jour, `modified`, `modifiedCount == 1`, panneau ouvert sur la nouvelle clé, ligne de section `1 Treasure (TXLN) 7`.
- [x] AC-6 `TokenResolver` lève `ScryfallNetworkError` → phase `preview`, `tokens == []`, `tokensLoading == false`, cartes intactes.
- [x] AC-7 A3 (18 places), `4 Bolt` + 1 jeton coché → `sheetFill.free == 13` ; décoché → `14`.

### Temps 2 — UI (maquette `refs/jetons/`)

- [x] AC-8 Cubit : `openBackPicker(front)` ouvre le panneau du dos et ferme celui des impressions ; `openCard` ferme le panneau du dos ; `closeBackPicker` ; `backChoices(front)` = jetons cochés sauf le recto et les double face, avec `selected` (dos courant) et `busyWith` (recto dont il est déjà le dos) ; `setPairQty(pairing, qty)` déplace la quantité des deux jetons d'une paire ensemble ; `toggleTile(pairing)` coche / décoche ses jetons.
- [x] AC-9 Résumé : `— 68 lignes, 71 cartes · 6 jetons` ; sans jeton coché : inchangé.
- [x] AC-10 Section, mode Recto-verso (A1) : copy du contrat (titre, `6 jetons · 3 cartes recto-verso`, segments, liens, tuiles `Treasure` / `Soldier` / `TAFR 15 · TMKC 3` / `Changer le dos`, `Ajouter un dos` sur l'emblème et le donjon, `Emblème`, `Donjon`, `Déjà recto-verso` sur The Ring, compteur `2`) ; aucune section sans jeton ; `Détection…` + 2 squelettes pendant la résolution.
- [x] AC-11 Section, mode Simple face (C) : sous-titre `6 jetons`, aucune vignette verso, aucun lien.
- [x] AC-12 Gestes : segment → `setTokenDuplex` ; `Tout cocher` / `Tout décocher` → `setAllTokens` ; case → `toggleTile` ; `+` / `−` → `setPairQty` ; `Changer le dos` / `Ajouter un dos` → `openBackPicker` ; image → `openCard`.
- [x] AC-13 Panneau « Choisir le dos » (B) : copy du contrat ; `Aucun — simple face` → `setTokenBack(front, null)` ; tuile → `setTokenBack(front, key)` ; `x` → `closeBackPicker` ; le recto ouvert et The Ring absents de la bande ; mention `au dos de …` sur un dos déjà pris.

## Cible de convergence

- `domain/token_section.dart` : `tokenLine`, `writeTokenSection`.
- `presentation/cubit/forge_state.dart` : `PreviewToken {card, kind, enabled}`, `PreviewState.tokens / tokensLoading / tokenCount`, `openCard` et `modifiedCount` sur cartes + jetons.
- `presentation/cubit/forge_cubit.dart` : `tokenResolver` (port), `detector`, `_loadTokens`, `_writeTokens`, `_fillFromPreview`, actions.
- `lib/app/composition_root.dart` : un seul `ScryfallTokenResolver` partagé.
- Tests : `test/support/forge_fakes.dart` (`MockTokenResolver`).

## Spécification technique

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| 1 | domain | `token_section.dart` | créer |
| 2–7 | présentation | `cubit/forge_state.dart`, `cubit/forge_cubit.dart` | étendre |
| 2 | app | `composition_root.dart` | câbler |

## Précédents réutilisés

| Mécanisme | Précédent | Réutilisé |
|-----------|-----------|-----------|
| Réécriture du texte octet pour octet | `decklist_rewriter.dart` | même découpe des lignes |
| Panneau d'impressions, mémo par oracle | `forge_cubit.dart:openCard/_loadPrintings` | étendu aux jetons |
| Conseil de remplissage | `forge_cubit.dart:_previewFill` | remplacé par `_fillFromPreview` |

## Scénarios BDD de cadrage

```gherkin
Feature: Jetons à l'Aperçu

  Scenario: AC-2 - Les jetons détectés arrivent après les cartes, cochés
    Given une decklist sans section « // Jetons » dont une carte crée un Trésor
    When j'ouvre l'Aperçu
    Then les cartes s'affichent, puis le Trésor apparaît coché ×1
    And la decklist n'est pas modifiée

  Scenario: AC-4 - Décocher un jeton écrit la section dans la decklist
    Given l'Aperçu ouvert avec un Trésor et un Soldat cochés
    When je décoche le Soldat
    Then la decklist se termine par « // Jetons » puis « 1 Treasure (TAFR) 15 »
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `token_section.dart` | domaine | `token_section_test.dart` | ajout, remplacement, vide, CRLF |
| `forge_cubit.dart` | présentation | `forge_cubit_test.dart` | AC-2 … AC-7 |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-09-09 | deux maquettes (Jetons, puis complément recto-verso) | **un seul export** couvre les deux prompts (`refs/jetons/`) ; les états « aucun jeton » et « détection » restent ceux du prompt, non dessinés | Référence design, AC-10 |
| 2026-09-09 | une tuile par jeton (prompt Jetons) | une tuile **par carte à produire** : une paire = une tuile avec vignette verso ; la case et le compteur agissent sur les deux jetons | AC-8, AC-10, AC-12 |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| UI (widgets, copy « · 4 jetons », squelettes) | état complet et testé | temps 2, à réception de la maquette | 2026-09-09 (maquette reçue) |
| Survol du verso (A2) non testé en widget | état visuel pur | capture visuelle en QA | |

## Validation finale / preuves

- [x] `dart format .`
- [x] `flutter analyze`
- [x] `flutter test`
- [x] Design canonique figé (temps 2) — `refs/jetons/`
- [x] QA exécutée (temps 1 et temps 2)

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-09-09 | GO temps 1 (logique) | aucun — 7/7 ACs, 302 tests verts (+13), analyze clean, build macOS vert ; temps 2 (UI) en attente de la maquette | `2bf140e` |
| 2026-09-09 | GO temps 2 (UI) | aucun — 13/13 ACs, 340 tests verts (+11), analyze clean, build macOS vert, captures conformes aux planches A1 / B / C (clair et sombre) | `6443b39` |

### Preuves collées (temps 1)

```
$ dart format lib test
Formatted 139 files (0 changed) in 0.29 seconds.
$ flutter analyze
No issues found! (ran in 3.9s)
$ flutter test --timeout 30s
00:05 +302: All tests passed!
$ flutter build macos --debug
✓ Built build/macos/Build/Products/Debug/proxyforge.app
```

Fusionné dans `main` le 2026-09-09 (invisible à l'écran : aucun widget) ; la
spec reste **active** jusqu'au temps 2.

### Preuves collées (temps 2)

```
$ dart format lib test
Formatted 145 files (0 changed) in 0.38 seconds.
$ flutter analyze
No issues found! (ran in 3.4s)
$ flutter test --timeout 30s
00:06 +340: All tests passed!
$ flutter build macos --debug
✓ Built build/macos/Build/Products/Debug/proxyforge.app
```

Vérification visuelle (test widget jetable, Inter + Menlo + MaterialIcons,
vignettes Scryfall réelles, 960 × 680) : `A1-light`, `A1-dark`, `B-light`,
`C-light`, `L-detection-light` comparées au rendu de la maquette servie
(`refs/jetons/maquette`) — en-tête, segmenté h 28, tuile paire avec vignette
verso, compteur, étiquettes, panneau « Choisir le dos » (tuile « Aucun »
pointillée, dos sélectionné, mention « au dos de Treasure ») conformes.
Correction relevée à la capture : le cadre pointillé était couvert par le fond
de la tuile (peint au premier plan depuis). Non capturé : le survol du verso
(A2), état visuel pur.

## Hors scope

Recherche de jeton dans l'app ; quantité par carte créatrice ; image de dos
par jeton.
