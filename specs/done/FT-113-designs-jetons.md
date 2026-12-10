---
id: FT-113
title: "Designs perso pour les jetons"
status: done
priority: medium
assigned_to: "Matéo"
assigned_agent: "Claude"
depends_on: [FT-077, FT-099]
evolves: "FT-021, FT-022, FT-023, FT-077, FT-099, FT-103"
created: 2026-12-10
updated: 2026-12-10
started: 2026-12-10
completed: 2026-12-10
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-113 — Designs perso pour les jetons

## Contexte

Mes designs (FT-077) permet de remplacer l'image d'une carte du deck par une
image à soi : tuile « Importer » dans la bande des impressions, cadrage
63:88, bibliothèque gardée d'un deck à l'autre, suffixe `[perso: <nom>]`
dans la decklist. Les jetons en sont exclus par un invariant explicite de
FT-077 (« Les jetons (section Jetons) n'ont ni tuile Importer ni
designs ») : `parseLine` ignore le suffixe dans la section `// Jetons`,
`bindDesigns` ne lie que les lignes du corps, le panneau et la feuille
mobile masquent la tuile Importer pour un jeton.

Matéo veut pouvoir faire la même chose pour un jeton (Treasure, Soldier…).

## Décisions de Matéo (2026-12-10)

1. **Image perso d'un jeton existant** sur Scryfall, comme FT-077. Pas de
   jeton inventé (pas de jeton sans impression Scryfall).
2. **Desktop, web et mobile**, comme les designs de cartes.
3. **Pas de nouvelle maquette** : l'écran des cartes (tuile Importer,
   designs proposés, cadrage, Mes designs, image manquante) s'applique tel
   quel au panneau d'un jeton. Ce qui n'est pas dessiné est une
   interprétation de l'agent, notée § Arbitrages.
4. **Recto-verso : un design par face** d'une paire :
   `2 Treasure (TAFR) 15 [perso: Or] // Soldier (TMKC) 3 [perso: Garde]`.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/done/FT-113-designs-jetons.md` | Source de vérité exécutable |
| 2 | Décisions de Matéo | ci-dessus | Intention |
| 3 | Maquette Forge | `refs/maquette/forge-3-desktop-artworks.dc.html` (M1 à M5), `forge-4-desktop-jetons.dc.html` (J1 à J5), `forge-6-mobile.dc.html` (MB10, MB11) | Plans des cartes appliqués aux jetons (décision 3) |
| 4 | Comportements livrés | FT-077, FT-099, FT-021 à FT-025, FT-103 | Règle 2 : tiennent sauf écart noté ici |

## Référence design canonique

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| Panneau d'un jeton (bande) | desktop, web large | `forge-3` M1 (tuile Importer, designs, séparateur), M2 (design appliqué, « Revenir à Scryfall ») | Mêmes widgets que pour une carte, sans compteur « Appliquer à » |
| Cadrage, Mes designs | desktop, web | `forge-3` M3 et le cadrage FT-099 | Inchangés |
| Tuile de jeton | desktop, web, mobile | `forge-4` J1, J2, J4 + `forge-3` M4 (puce Perso), M5 (image manquante) | Légende du jeton : la ligne de code prend la puce de la carte |
| Barre « image manquante » | desktop | `forge-3` M5 | Elle vise aussi un jeton |
| Feuille d'impressions mobile | mobile | `forge-6` MB10 (Importer), MB11 (jetons) | Mêmes tuiles que pour une carte |

## Contrat UI / copy / responsive

Aucune copy nouvelle : tous les libellés existent (`persoLabel`,
`missingDesignTitle`, `missingDesignBarText`, `keepPrintingLabel`,
`dropOnTileLabel`, `designsPrintingsMeta`, `revertLabel`…).

| Flux / écran | Comportement figé |
|--------------|-------------------|
| Panneau d'un jeton (desktop, web) | Bande : « Importer », les designs du jeton (même `identity`), séparateur, impressions Scryfall — comme une carte. Méta « N designs · M impressions ». **Compteur « Appliquer à n sur N »** dès deux exemplaires (même widget que la carte, FT-065) ; pas de sélecteur de langue, pas de « Tout regrouper », pas de `×n` sur les impressions portées (inchangé). « Revenir à Scryfall » quand le jeton porte un design. Dépôt d'image sur le panneau : cadrage pour le jeton. |
| Feuille mobile d'un jeton | Même bande que la carte (tuile Importer qui ouvre MB10, designs, Scryfall) ; rangée « Appliquer à [− n +] sur N » dès deux exemplaires (MB8, sans « Tout regrouper ») ; « Revenir à Scryfall » si design. |
| Tuile de jeton, une face | Puce `Perso` (inv) posée sur l'image, en bas à gauche (à côté du badge double face) quand la face affichée porte un design ; ligne de code : le **nom du design** à la place du code ; image manquante → le code reste, en `wa`. Compteur, nature et point « modifié » inchangés. |
| Tuile de jeton, paire | Une ligne par face, l'une sous l'autre (chacune s'ellipse) : nom du design pour une face perso, code en `wa` pour une image manquante, code sinon. Sans design ni image manquante : le texte FT-099 inchangé. |
| Image d'une face à image manquante | Comme la carte (M5) : pas de vignette, icône `imageOff` `wa` centrée ; tirets `wa` autour de la grande image si la face affichée en grand manque. |
| Dépôt sur une tuile de jeton (desktop) | Voile « Déposer pour <nom> » de la carte ; au dépôt le jeton (face affichée) s'ouvre et le cadrage vise le jeton. |
| Barre « image manquante » (desktop) | La première carte, sinon le premier jeton, dont l'image manque ; « Importer l'image… » ouvre ce jeton et le sélecteur ; « Garder CODE » retire le suffixe du jeton. |
| Pied (desktop, web) | « · N image(s) manquante(s) » compte cartes **et** jetons. |
| Mes designs | Un design de jeton y figure comme un design de carte (nom du jeton en sous-titre) ; « utilisé ×n » compte aussi les jetons. |
| Grille | Pas d'indicateur « designs disponibles » (A6) sur la tuile de jeton (arbitrage 4). |

### Copy interdite

| Libellé à proscrire | Pourquoi | Libellé retenu |
|---------------------|----------|----------------|
| Token perso, Custom token | anglicisme, FT-077 | Perso · <nom> |

## Invariants de cohérence

- Sans design de jeton, l'Aperçu et la forge se comportent exactement comme
  avant (tests FT-021 à FT-025, FT-099, FT-103 verts).
- Un design n'est jamais appliqué sans clic : charger une decklist sans
  `[perso: …]` dans la section Jetons ne change aucune ligne.
- Les jetons restent en anglais : `[fr]` reste ignoré dans la section
  Jetons, un design n'y change rien.
- Un design de carte n'est jamais proposé pour un jeton (et inversement) :
  la bande filtre par `identity` (l'`oracle_id`), qui diffère.
- FT-077 « Les jetons n'ont ni tuile Importer ni designs » est **levé**
  (journal de pivot).

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| Ligne de la section Jetons | `[perso: X]` en fin de ligne simple | `2 Treasure (TAFR) 15 [perso: Or]` | capté (`DeckEntry.design`) | AC-1 |
| Ligne paire (toute section) | suffixes entre le numéro du recto et `//` | `… 15 [perso: Or] // Soldier (TMKC) 3` | reconnue comme paire ; design du recto = dernier `[perso:]` de ce groupe ; autres tags ignorés | AC-1 |
| Ligne paire | suffixes en fin de ligne | `… // Soldier (TMKC) 3 [perso: Garde]` | design du **dos** (`CardRef.design`) | AC-1 |
| Ligne paire | aucun suffixe | | inchangée (FT-023) | AC-1 |
| Ligne paire du corps (hors Jetons) | `[perso:]` | | même lecture que dans la section Jetons (avant : ignoré) | AC-1 |
| Section Jetons | `[fr]` | | ignoré (inchangé) | AC-1 |
| Liaison (`bindDesigns`) | ligne de la section Jetons, nom connu, même `identity` | | re-clée `perso-<id>`, carte habillée du design | AC-2 |
| Liaison | dos d'une paire, nom connu, même `identity` | | `CardRef` re-clé `perso-<id>` ; carte habillée ajoutée | AC-2 |
| Liaison | nom inconnu, ou design d'une autre carte | recto ou dos | image manquante (faces Scryfall, `MissingDesign`) | AC-2 |
| Liaison | jeton détecté sans section (`Forger` direct) | | aucun design (il n'y a pas de ligne) | AC-2 |
| Jeton double face (DFC) | verso perso | | comme une carte DFC (FT-077) | AC-2 |
| Export (`printedDecklist`) | jeton à design | | `2 Treasure (TAFR) 15 [perso: Or]` ; paire `… 15 [perso: Or] // Soldier (TMKC) 3 [perso: Garde]` | AC-3 |
| Réécriture (`rewriteDesignName`) | renommer / supprimer un design | suffixe du recto d'une paire (au milieu) | réécrit / retiré comme un suffixe de fin | AC-3 |
| Section écrite par l'Aperçu (`_pairingLine`) | jeton à design, image manquante | | suffixe `[perso: <nom>]` après le code du jeton (recto avant `//`, dos en fin) | AC-4 |
| Appliquer un design (Aperçu) | jeton ouvert, compteur à N (tous) | | la clé devient `perso-<id>` ; les dos choisis (pins FT-024) suivent | AC-4 |
| Appliquer un design | compteur à n < N | `3 Treasure (TAFR) 15`, n = 2 | le jeton se **répartit** : un jeton `perso-<id>` de n exemplaires placé avant le jeton d'origine, qui garde N − n et ses pins ; deux lignes dans la section (`2 Treasure (TAFR) 15 [perso: Or]` puis `1 Treasure (TAFR) 15`), deux tuiles | AC-9 |
| Revenir à Scryfall / choisir une impression | compteur à n < N | | même répartition vers l'impression visée ; si un jeton a déjà cette clé, il reçoit les n exemplaires (fusion) | AC-9 |
| Compteur | jeton à 1 exemplaire | | pas de compteur (comme une carte) | AC-9 |
| Compteur | ouverture d'un autre jeton, action faite | | remis à N (comme une carte, FT-065) | AC-9 |
| Appliquer un design | un autre jeton porte déjà ce design (deux impressions du même jeton) | | les deux fusionnent : quantités additionnées, un seul jeton `perso-<id>` (coché si l'un l'était) | AC-4 |
| Appliquer un design | jeton décoché | | appliqué à l'écran ; écrit dans la section quand il est coché (comme une impression, FT-022) | AC-4 |
| « Revenir à Scryfall » | jeton à design | | impression de la ligne, suffixe retiré | AC-4 |
| « Garder CODE » | jeton à image manquante | | suffixe retiré, impression gardée | AC-5 |
| Choisir une impression | jeton à design | | le design part (comme une carte) | AC-4 |
| Renommer / remplacer / supprimer dans Mes designs | jeton du deck ouvert | | suit, comme une carte | AC-6 |
| Annuler (toast) | design appliqué / importé sur un jeton | | revient au jeton et au texte d'avant | AC-4 |
| Modifiées | jeton à design | | compte dans « N cartes modifiées » (clé ≠ originale) | AC-4 |
| Impression thermique (mobile, FT-104) | | | hors scope : la série thermique garde ses images | — |

## Persistance / offline

Inchangée (FT-077) : les designs de jetons vivent dans le même index
`designs/index.json` (desktop, mobile) ou le stockage web, avec l'`identity`
du jeton. Rien de nouveau sur le disque.

## Critères d'acceptation

- [x] AC-1 Parseur : `[perso: X]` capté dans la section Jetons (ligne
      simple) ; ligne paire avec suffixes au recto et/ou au dos reconnue,
      design du recto (`DeckEntry.design`) et du dos (`CardRef.design`)
      captés ; `[fr]` toujours ignoré en section Jetons ; une paire sans
      suffixe inchangée ; `CardRef.key` = `perso-<id>` quand le dos est lié.
- [x] AC-2 Liaison : `bindDesigns` lie les lignes de la section Jetons et
      les dos de paire (re-clé, carte habillée, faces du design) ; nom
      inconnu ou autre `identity` → image manquante signalée ; la forge
      (`ForgeOrchestrator`) imprime les faces du design pour un jeton et un
      dos de paire.
- [x] AC-3 Decklist : `printedDecklist` écrit le design du jeton et des deux
      moitiés d'une paire ; `rewriteDesignName` renomme / retire aussi le
      suffixe du recto d'une paire.
- [x] AC-4 Cubit : la decklist ouverte avec `[perso: X]` dans la section
      Jetons montre le jeton habillé (clé `perso-<id>`, `design`) ; importer
      / choisir un design pour un jeton ouvert l'applique (section réécrite
      avec le suffixe, pins suivis, toast Annuler) ; « Revenir à Scryfall »
      et choisir une impression retirent le design ; les designs proposés
      pour un jeton sont ceux de son `identity`.
- [x] AC-5 Image manquante : un jeton `[perso: inconnu]` porte
      `missingDesign` ; `missingDesignCount` le compte ; `keepPrinting` sur
      ce jeton retire le suffixe de la section.
- [x] AC-6 Mes designs : `designUsage` compte les exemplaires de jetons ;
      renommer, remplacer l'image et supprimer un design mettent à jour les
      jetons du deck ouvert et leur suffixe.
- [x] AC-7 Écrans : le panneau desktop d'un jeton et la feuille mobile
      montrent la tuile Importer et les designs du jeton (sans compteur
      « Appliquer à ») ; la tuile de jeton montre `Perso` + nom ou
      `Image manquante` (une face et paire) ; la barre image manquante vise
      un jeton ; dépôt d'image sur une tuile de jeton (desktop).
- [x] AC-9 Compteur d'un jeton : `setApplyCount` borne au nombre
      d'exemplaires du jeton ouvert ; design, impression et « Revenir à
      Scryfall » avec n < N répartissent le jeton (nouveau jeton de n
      exemplaires avant l'original, section réécrite en deux lignes, pins
      gardés par l'original) ; vers une clé déjà présente, fusion ; le
      panneau desktop et la feuille mobile montrent le compteur pour un
      jeton de deux exemplaires ou plus, sans « Tout regrouper ».
- [ ] AC-8 Non-régression : suite verte (hors `AC-7 Kill`, instable connu),
      analyse sans nouvel avertissement ; captures de QA du panneau d'un
      jeton et des tuiles (sombre et clair).

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| 1 | domaine | `domain/decklist_parser.dart` | design en section Jetons ; `pairLine` tolère les suffixes du recto ; designs des deux moitiés |
| 1, 2 | domaine | `domain/models/deck_entry.dart` | `CardRef.design`, `CardRef.designId`, `CardRef.key` ; `backAsEntry` porte le design du dos |
| 2 | domaine | `domain/design_binding.dart` | toutes sections, recto et dos |
| 3 | domaine | `domain/decklist_export.dart`, `domain/decklist_rewriter.dart` | suffixe du dos ; `rewriteDesignName` sur toute la ligne |
| 4–6 | présentation | `presentation/cubit/forge_cubit.dart`, `forge_state.dart` | jetons liés à l'ouverture, `_designTarget` accepte un jeton, application / retour / Garder / Mes designs sur les jetons, `_pairingLine` avec suffixes, comptes |
| 7 | présentation | `widgets/printings_panel.dart`, `mobile/widgets/printings_sheet.dart` | `_designable` sans exiger une carte du deck |
| 7 | présentation | `widgets/token_section.dart` | légende Perso / Image manquante, image manquante, dépôt |
| 7 | présentation | `forge_page.dart` | barre et pied : cartes puis jetons ; dépôt sur la tuile de jeton |

## Précédents réutilisés

| Mécanisme | Précédent | Réutilisé tel quel / étendu |
|-----------|-----------|-----------------------------|
| Suffixe `[perso:]`, liaison | `decklist_parser.dart` `designOf`, `design_binding.dart` | étendu aux jetons et aux dos |
| Jeton modifié → section réécrite | `forge_cubit.dart` `_selectVariant` (branche jeton), `_emitTokens` | réutilisé pour appliquer / retirer un design |
| Carte habillée | `PreviewCard.withDesign` / `withoutDesign`, `designCard` | tel quel |
| Bande, tuiles Importer / design | `printings_panel.dart`, `design_tiles.dart` | tel quel |
| Image manquante, puces | `card_tile.dart` (M4, M5) | repris dans la tuile de jeton |
| Dépôt d'image | `DesignDropTarget`, `dropDesignOn` | tel quel |

## Scénarios BDD de cadrage

### Couche domaine

```gherkin
Feature: Designs perso des jetons — decklist

  Scenario: AC-1 - Le suffixe d'un jeton est lu dans la section Jetons
    Given la decklist "// Jetons\n2 Treasure (TAFR) 15 [perso: Or]"
    When elle est lue
    Then la ligne est un jeton Treasure TAFR 15, quantité 2, design "Or"

  Scenario: AC-1 - Une paire porte un design par face
    Given la ligne "2 Treasure (TAFR) 15 [perso: Or] // Soldier (TMKC) 3 [perso: Garde]" en section Jetons
    When elle est lue
    Then le recto est Treasure TAFR 15 avec le design "Or"
    And le dos est Soldier TMKC 3 avec le design "Garde"

  Scenario: AC-1 - Un dos seul peut avoir un design
    Given la ligne "1 Treasure (TAFR) 15 // Soldier (TMKC) 3 [perso: Garde]"
    When elle est lue
    Then le recto n'a pas de design et le dos a le design "Garde"

  Scenario: AC-2 - La forge imprime le design d'un jeton et d'un dos
    Given Mes designs contient "Or" (Treasure) et "Garde" (Soldier)
    And la decklist a la paire "1 Treasure (TAFR) 15 [perso: Or] // Soldier (TMKC) 3 [perso: Garde]"
    When la decklist est forgée
    Then le recto et le dos de la carte de jetons sont les images des designs
    And aucune image Scryfall de ces deux jetons n'est téléchargée

  Scenario: AC-2 - Un design d'une autre carte ne s'applique pas à un jeton
    Given "Bolt alter" est un design de Lightning Bolt
    And la section Jetons a "1 Treasure (TAFR) 15 [perso: Bolt alter]"
    When les designs sont liés
    Then le Treasure garde son image Scryfall et l'image est signalée manquante

  Scenario: AC-3 - L'export garde les designs des jetons
    Given une paire Treasure "Or" // Soldier "Garde" forgée
    When la decklist imprimée est écrite
    Then la section Jetons contient "1 Treasure (TAFR) 15 [perso: Or] // Soldier (TMKC) 3 [perso: Garde]"

  Scenario: AC-3 - Renommer un design réécrit le recto d'une paire
    Given la ligne "1 Treasure (TAFR) 15 [perso: Or] // Soldier (TMKC) 3"
    When le design "Or" est renommé "Trésor"
    Then la ligne devient "1 Treasure (TAFR) 15 [perso: Trésor] // Soldier (TMKC) 3"
```

### Couche présentation

```gherkin
Feature: Designs perso des jetons — Aperçu

  Scenario: AC-4 - Un jeton à design s'ouvre habillé
    Given Mes designs contient "Or" (Treasure)
    And la decklist a "// Jetons\n2 Treasure (TAFR) 15 [perso: Or]"
    When l'Aperçu s'ouvre
    Then le jeton Treasure a la clé "perso-<id>" et le design "Or"

  Scenario: AC-4 - Importer une image pour un jeton
    Given le jeton Treasure est ouvert
    When j'importe une image, la cadre et l'enregistre sous "Or"
    Then le jeton porte le design "Or"
    And la section Jetons s'écrit "2 Treasure (TAFR) 15 [perso: Or]"
    And « Annuler » remet le jeton et le texte d'avant

  Scenario: AC-4 - Le design suit le dos d'une paire
    Given Treasure est au dos de Soldier
    When j'applique le design "Or" au Treasure
    Then la section s'écrit "1 Soldier (TMKC) 3 // Treasure (TAFR) 15 [perso: Or]"

  Scenario: AC-4 - Revenir à Scryfall
    Given le jeton Treasure porte le design "Or"
    When je reviens à Scryfall
    Then le jeton reprend la clé "tafr-15" et la section perd le suffixe

  Scenario: AC-5 - Garder l'impression d'un jeton à image manquante
    Given la section a "1 Treasure (TAFR) 15 [perso: Inconnu]"
    When l'Aperçu s'ouvre
    Then le jeton est signalé « image manquante » et compté
    When je garde TAFR 15
    Then la section s'écrit "1 Treasure (TAFR) 15"

  Scenario: AC-6 - Supprimer un design porté par un jeton
    Given le jeton Treasure porte le design "Or"
    When je supprime "Or" de Mes designs
    Then le jeton revient à TAFR 15 et la section perd le suffixe

  Scenario: AC-7 - La bande d'un jeton propose Importer et ses designs
    Given le jeton Treasure est ouvert et Mes designs contient "Or" (Treasure) et "Bolt alter" (Lightning Bolt)
    Then la bande montre la tuile Importer et le design "Or", pas "Bolt alter"
    And il n'y a pas de compteur « Appliquer à »

  Scenario: AC-7 - La tuile d'un jeton à design
    Given le jeton Treasure porte le design "Or"
    Then sa tuile montre la puce « Perso » et « Or » à la place de « TAFR 15 »
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `decklist_parser.dart`, `deck_entry.dart` | domaine | `test/features/forge/domain/token_designs_test.dart` | AC-1 |
| `design_binding.dart`, `forge_orchestrator.dart` | domaine | idem | AC-2 |
| `decklist_export.dart`, `decklist_rewriter.dart` | domaine | idem | AC-3 |
| `forge_cubit.dart`, `forge_state.dart` | cubit | `test/features/forge/presentation/cubit/forge_cubit_token_designs_test.dart` | AC-4 à AC-6 |
| `printings_panel.dart`, `token_section.dart`, `printings_sheet.dart`, `forge_page.dart` | widget | `test/features/forge/presentation/token_designs_view_test.dart` | AC-7 |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests | Code | Preuves |
|----|------------|---------------|-------|------|---------|
| 1 | — | AC-1 ×3 | `token_designs_test` (7) | parseur, `CardRef` | vert |
| 2 | — | AC-2 ×2 | `token_designs_test` (4) | `bindDesigns`, orchestrateur | vert |
| 3 | — | AC-3 ×2 | `token_designs_test` (3) | export, réécriture | vert |
| 4 | Panneau | AC-4 ×4 | `forge_cubit_token_designs_test` (7) | cubit | vert |
| 5 | Barre M5 | AC-5 | idem (1) | cubit | vert |
| 6 | Mes designs | AC-6 | idem (3) | cubit | vert |
| 7 | Tuile, panneau, feuille | AC-7 ×2 | `token_designs_view_test` (8) | widgets | vert + captures t1–t4 |
| 8 | — | — | suite complète | — | +1831 −1 (Kill) |
| 9 | Panneau, feuille | — | `forge_cubit_token_designs_test` (7), `token_designs_view_test` (2 + 1) | cubit, panneau, feuille | vert + captures t5, t6 |

## Arbitrages (à valider en fin de parcours)

1. ~~Pas de compteur pour un jeton~~ — **refusé par Matéo (2026-12-10)** :
   le compteur « Appliquer à n sur N » existe pour un jeton. Interprétation
   de l'agent : il vaut, comme pour une carte, pour tout ce qu'on choisit
   dans la bande (design, impression, « Revenir à Scryfall ») ; un jeton
   réparti devient deux jetons (deux tuiles, deux lignes), sans « Tout
   regrouper » (on regroupe en remettant la même impression sur n = N).
2. **Jeton décoché** : le design s'applique à l'écran mais n'est écrit dans
   la section qu'une fois le jeton coché — même règle qu'une impression
   choisie (FT-022).
3. **Légende de la tuile de jeton** : la puce `Perso` va **sur l'image**
   (en bas à gauche), le nom du design remplace le code, et une image
   manquante garde son code en `wa` (le « Garder CODE » de la barre le
   reprend). À 960, à côté du compteur, ni la puce `Perso` ni « Image
   manquante » ne tiennent (constaté sur les captures, journal de pivot).
4. **Pas d'indicateur « designs disponibles » (A6) sur la tuile de jeton** :
   la légende est déjà pleine (codes, nature, compteur) ; les designs sont
   proposés dans la bande à l'ouverture.
5. **Ligne paire du corps** (hors section Jetons) : son `[perso:]` est
   désormais lu comme dans la section Jetons (avant : ignoré). Cas rare
   (FT-023 met les paires dans la section).
6. **Suffixes au milieu d'une paire** : une ligne `… 15 [Ramp] // …` était
   lue comme une carte dont le nom contient « // » ; elle est maintenant une
   paire (les tags du recto sont tolérés comme ceux de fin de ligne).

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-12-10 | FT-077 : « Les jetons (section Jetons) n'ont ni tuile Importer ni designs » ; « ligne paire `//` : suffixe ignoré » | Designs pour les jetons, un par face de paire (décisions de Matéo) | tests FT-077 qui affirmaient l'exclusion |
| 2026-12-10 | Légende de la tuile : puces `Perso` / `Image manquante` comme la carte (M4, M5), puis texte `Perso · nom` | Puce `Perso` sur l'image, nom du design à la place du code, code en `wa` si l'image manque, une ligne par face | captures 960 : puce écrasée en carré, « Ima… » coupé, paire repliée ; `token_designs_view_test` resynchronisé (311e41c) |
| 2026-12-10 | Arbitrage 1 : pas de compteur pour un jeton | Compteur « Appliquer à n sur N » pour un jeton, répartition en deux jetons (décision de Matéo à la revue) | AC-9 ajouté ; `_replaceToken` devient une répartition ; panneau et feuille mobile |
| 2026-12-10 | `bindDesigns` lancé si une ligne a un design | … ou si le **dos** d'une paire en a un | trou trouvé en P5 : un dos seul était ignoré par la forge ; test ajouté |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| | | | |

## Validation finale / preuves

- [x] `dart format .` (fichiers du chantier)
- [x] `flutter analyze` — 155 infos (main : 153) ; hors `deprecated_member_use`, 0 des deux côtés ; les 2 de plus = import `material.dart` des deux nouveaux fichiers de test
- [x] `flutter test` — +1839 −1 (`AC-7 Kill`, instable connu, déjà en échec sur main)
- [x] Design canonique figé (maquette Forge, décision 3)
- [x] QA exécutée — captures `refs/maquette/qa/ft113/` (banc `tool/qa/ft113_jetons_designs_captures_test.dart`, 960 × 680, sombre et clair) : t1 bande d'un jeton, t2 jeton perso ouvert, t3 tuiles et barre, t4 paire, t5 compteur d'un jeton (2 sur 3), t6 jeton réparti (deux tuiles). Remarque : un jeton réparti compte pour deux dans la méta « N détectés » (deux tuiles) — laissé tel quel

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-12-10 | GO — 8/8 AC, arbitrages soumis à Matéo | arbitrage 1 refusé (compteur voulu) | `aab04df` |
| 2026-12-10 | GO — 9/9 AC ; arbitrages 2 à 6 validés par Matéo, compteur ajouté (AC-9) | essai réel à faire | `1eb21eb` |
| 2026-12-10 | **GO, clos** — essai réel dans l'app macOS fait par Matéo (« Essai fait, clôture ») | aucun | P7 (ce commit) |

## Hors scope

Jetons inventés (sans impression Scryfall) ; série de jetons thermiques
(FT-104) ; langue des jetons ; indicateur de designs sur la tuile de jeton ;
cartes inventées (FT-078).

## Artefacts temporaires

- `refs/maquette/qa/ft113/` : captures de QA.
