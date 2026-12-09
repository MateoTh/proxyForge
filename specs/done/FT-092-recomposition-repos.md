---
id: FT-092
title: "Recomposition Forge, lot 1 — socle et écran Repos desktop"
status: done
priority: high
assigned_to: "Matéo"
assigned_agent: "Claude"
depends_on: [FT-091]
evolves: "FT-002"
created: 2026-12-09
updated: 2026-12-09
started: 2026-12-09
completed: 2026-12-09
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-092 : Recomposition Forge, lot 1 — socle et écran Repos desktop

## Contexte

FT-091 a posé l'identité Forge (couleurs, polices, rayons, orange réservé)
sans toucher à la mise en page. Le 2026-12-09, Matéo a livré une maquette
unique, `refs/maquette/` : huit pages, tous les écrans redessinés dans la
charte. La demande : « implémente cette nouvelle ».

L'analyse d'écart (six lectures, une par page) montre une cinquantaine
d'écrans à recomposer. Le chantier est découpé en lots, un par spec :

| Lot | Contenu | Spec |
|-----|---------|------|
| 1 | Socle partagé + Repos desktop (R1, R2, X1) | **FT-092 (cette spec)** |
| 2 | Retrait de la sortie ZIP (page 0, « Décisions ») | à ouvrir |
| 3 | En cours desktop (E3, E4, X3) | à ouvrir |
| 4 | Terminé desktop (T1 à T3) | à ouvrir |
| 5 | Artworks et jetons desktop (pages 3 et 4) | à ouvrir |
| 6 | Réglages desktop (page 5) | à ouvrir |
| 7 | Mobile (page 6) | à ouvrir |
| 8 | Web (page 7) | à ouvrir |

Trois règles de lecture de la maquette valent pour tous les lots. Proposées par l'agent, **validées par Matéo le 2026-12-09**.

1. Un état que la maquette ne dessine pas garde son comportement, habillé par
   la charte (`refs/maquette/README.md`).
2. Quand la maquette contredit une décision déjà livrée et tracée dans une
   spec close, la décision livrée tient jusqu'à arbitrage.
3. Une fonction nouvelle portée par la maquette (cartes inventées, impression
   directe sur mobile…) fait l'objet de sa propre spec, après la recomposition.

## Objectif

L'écran Repos desktop (macOS, Windows) est celui de la maquette, page 2,
écrans R1, R2 et X1 : deux colonnes, la decklist en héros à gauche, la planche
vide à droite. Le socle qui sert aux lots suivants est posé : échelle
typographique, boutons d'écran, planche.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-092-recomposition-repos.md` | Source de vérité exécutable |
| 2 | Demande produit | Matéo, 2026-12-09 : « retire des refs les résidus de l'ancienne maquette et implémente cette nouvelle » | Intention |
| 3 | UX / maquette | `refs/maquette/forge-2-desktop-flux.dc.html` (R1, R2, X1), `forge-1-charte.dc.html` (TY, K, F, tokens), `forge-0-index.dc.html` (Décisions) | Le source HTML fait foi |
| 4 | Specs closes | FT-002, FT-031 à FT-034, FT-043, FT-091 | Comportements livrés |

## Référence design canonique

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| Repos, decklist vide | desktop 960 × 680 | page 2, **R1** | Mise en page, copy, composants |
| Repos, decklist collée, une ligne non reconnue | desktop 960 × 680 | page 2, **R2** | idem |
| Repos, aucune carte reconnue | desktop 960 × 680 | page 2, **X1** | idem |
| Planche (motif) | — | page 1, **F** : Massicot, Presse, Silhouette | Dessin des cellules, traits, mires, barre CMJN |
| Échelle typographique, boutons | — | page 1, **TY**, **K** et bloc « Tokens » | Tailles 12 / 14 / 20 / 44 / 96, contrôles 32, actions d'écran 40 |

Hors référence dans ce lot : X2 (« Utiliser mon image », dépend des cartes
inventées, FT-078 non livré), X3 (lot 3), le web et le mobile.

## Contrat UI / copy / responsive

### Mise en page (fenêtre 960 × 680, barre de marque de 38 comprise)

Zone de contenu sous la barre : marges 22 (haut), 28 (côtés), 20 (bas) ; deux
colonnes séparées de 36.

**Colonne gauche, largeur 452**, éléments empilés avec 12 d'écart, dans cet
ordre :

| # | Bloc | Dimensions | Détail |
|---|------|------------|--------|
| 1 | Zone de dépôt | hauteur 64, pleine largeur | une ligne : icône 20 `fg3`, « Déposez une decklist .txt ici » (14, `.txt` en mono 12), bouton secondaire 32 « Choisir un fichier… » à droite ; fond `sf`, tirets 1 px `fg3` ; marges internes 16 à gauche, 10 à droite, écart 14 |
| 2 | Séparateur | — | filet `bd`, « ou coller la decklist » 12 `fg3`, filet `bd` ; écart 12 |
| 3 | Champ decklist | prend toute la hauteur restante | mono 14, interligne 1,7, marges internes 14 / 16, fond `sf` |
| 4 | Ligne de message (R2, X1) | voir § Messages | absente en R1 |
| 5 | Rangée Échelle | hauteur 32 | « Échelle » 14 `fg3`, segmenté ×2 · ×3 · ×4, espace, bouton secondaire 32 « Réglages… » (icône engrenage 16) |
| 6 | Pied | filet haut `bd`, 14 au-dessus des boutons | deux boutons d'écran de 40, de même largeur, séparés de 10 : « Changer les artworks » (secondaire, icône image), « Forger » (principal, icône marteau) |

**Colonne droite** : la planche et sa légende, centrées dans la colonne,
séparées de 10.

À 960 × 680 : champ decklist de 384 de haut en R1, 352 quand la ligne de
message est présente.

### Bordure du champ

| État | Bordure |
|------|---------|
| vide | 1 px `bd` |
| rempli | 1 px `fg1` |
| aucune carte reconnue (X1) | 1 px `er` |
| focus | 2 px, de la couleur de l'état (`fg1`, ou `er` en X1) — FT-091, non redessiné |

Texte saisi : `fg1`. Texte d'exemple (champ vide) : `fg3`, quatre lignes ; une
ligne trop longue passe à la ligne, elle n'est jamais coupée.

### Segmenté Échelle

Hauteur 32, bordure 1 px `bd`, séparateurs 1 px `bd`, cases à marges 12.
Choisi : fond `fg1`, texte `bg`, 14 / 700, **sans coche**. Autres : texte
`fg3`, 14 / 400.

### Boutons d'écran (40)

Hauteur 40, marges 20, texte 14 / 700, icône 16, écart 8, rayon 0.

| Variante | Actif | Désactivé |
|----------|-------|-----------|
| principal | fond `pr`, texte `onAccent` | fond `sf2`, texte `fg3`, sans bordure, **opacité 1** |
| secondaire | fond transparent, texte `fg1`, bordure 1 px `bd` | fond `sf2`, texte `fg3`, sans bordure |

Les boutons de 32 de cet écran (« Choisir un fichier… », « Réglages… »)
passent en 14 / 700, fond transparent, bordure 1 px `bd`. « Réglages… » garde
son état actif de FT-091 (bordure 2 px `fg1`) quand le panneau est ouvert.

### Planche (`SheetView`)

La planche montre la feuille des réglages en cours (`PrintPlanner.grid` sur
le papier, le fond perdu et la découpe) : c'est la règle 3 de la charte, « une
planche seulement là où elle montre quelque chose de vrai ».

- **Taille** : la feuille, dans son sens, tient dans une boîte de 416 de large
  et 450 de haut, proportions gardées. En A4 portrait : 318 × 450 (maquette :
  318 × 449,7).
- **Fond** `paper`, liseré intérieur 1 px `pln`. Encre : `ink` ; tirets : `ink`
  à 38 %.
- **Cellules** : une par emplacement de carte, contour en tirets 1 px rentré
  de 2 px.
- **Par découpe** (page 1, F) :

  | Découpe | Cadre en tirets | Traits de coupe (`ink`, 1 px, 5 mm de long, à 1,5 mm de la grille) | Repères |
  |---------|-----------------|------------------|---------|
  | Massicot | un par bloc de grille (un seul sans coupe en deux, FT-016), à 1 mm des tuiles | à chaque bord de colonne en haut et en bas, à chaque bord de rangée à gauche et à droite | deux mires de 6 mm, centrées dans les marges gauche et droite, à mi-hauteur |
  | Presse | aucun autour de la grille | à chaque bord de carte, dans les marges | deux mires, comme Massicot |
  | Silhouette | aucun | aucun | les repères machine réels de FT-081 (`SilhouetteLayout.registrationFills`), par (demi-)feuille : carré plein en haut à gauche, équerres en bas à gauche et en haut à droite |

- **Barre CMJN** : douze carrés de 4 mm, centrés en largeur, à 4 mm du bas
  (si la marge basse ne la contient pas — Presse — elle passe entre les deux
  bandes de cartes ; sans place libre, elle n'est pas dessinée : elle ne
  recouvre jamais une carte) :
  `#00A0DC`, `#E2007A`, `#FFE600`, `#111111`, `#7FCFEE`, `#F07FBC`, `#FFF27F`,
  `#888888`, `#2B3990`, `#ED1C24`, `#00A651`, `#BBBBBB`.
- **Champ vide** (R1) : la planche est vide, sans cellule pleine. La cellule
  centrale orange de la maquette est retirée (Matéo, 2026-12-09).
- **Étiquette** (R2) : quand au moins une carte est reconnue, au centre de la
  planche, « 23 cartes reconnues » en Big Shoulders
  Display 800, taille 20, interligne 1, `ink` sur un fond `paper` à marges
  6 / 12.
- **X1** : pas d'étiquette.
- **Légende**, sous la planche : mono 12 `fg3`, « Massicot · A4 · 9 cartes
  63 × 88 mm ».
- **Fenêtre étroite** : sous 200 de large disponible pour la colonne droite,
  la planche et sa légende ne sont pas affichées ; la colonne gauche prend la
  largeur restante.
- **Fenêtre basse** : quand le champ aurait moins de 120 de haut, il garde
  120 et la colonne gauche défile.
- Les traits de coupe de la planche sont posés aux bords des cartes (tuile
  moins le fond perdu) ; ils ne suivent pas le réglage « Traits de coupe » :
  la planche vide est un motif, pas un aperçu du PDF.

### Messages sous le champ

Un seul à la fois, dans cet ordre de priorité.

| Cas | Rendu |
|-----|-------|
| Aucune carte reconnue (X1) : champ non vide, aucune ligne reconnue | icône alerte 16 `er`, puis texte 14 sur plusieurs lignes : « **Aucune carte reconnue.** Une carte par ligne : quantité, nom, (SET) et numéro — par exemple `4 Lightning Bolt (2ED) 162`. » (début en 700, exemple en mono 12) |
| Une ligne non reconnue (R2) | hauteur 20 : icône alerte 16 `wa`, « Ligne 20 non reconnue : » 14, puis le texte de la ligne en mono 12 `fg3`, sur une seule ligne (points de suspension si elle dépasse) |
| Plusieurs lignes non reconnues | hauteur 20 : icône alerte 16 `wa`, « 3 lignes non reconnues : » 14, puis leurs numéros en mono 12 `fg3`, « 12, 20, 31 » ; au-delà de cinq : les cinq premiers puis « … » |
| Moteur d'upscale indisponible (non dessiné, gardé) | hauteur 20 : icône alerte 16 `wa`, « Moteur d’upscale indisponible » 14, « · », lien souligné « Continuer sans upscale » |

Le message « moteur indisponible » passe après les trois autres ; il est
masqué dès que l'upscale est désactivé.

### Copy figée

| Élément | Texte |
|---------|-------|
| Zone de dépôt | « Déposez une decklist .txt ici » · « Choisir un fichier… » |
| Séparateur | « ou coller la decklist » |
| Exemple du champ | « 1 Kambal, Profiteering Mayor (OTJ) 211 » / « 4 Lightning Bolt (2ED) 162 » / « … » / « Une carte par ligne : quantité, nom, (SET) et numéro. » |
| Rangée | « Échelle » · « ×2 » « ×3 » « ×4 » · « Réglages… » |
| Pied | « Changer les artworks » · « Forger » |
| Étiquette de planche | « 1 carte reconnue » / « N cartes reconnues » |
| Légende de planche | « {Découpe} · {papier} · {N} cartes 63 × 88 mm » ; « 1 carte » au singulier |

### Copy interdite

| Libellé à proscrire | Pourquoi | Libellé retenu |
|---------------------|----------|----------------|
| « Aperçu des cartes » sur le bouton de Repos desktop | la maquette nomme l'action, pas l'écran | « Changer les artworks » (l'écran ouvert s'appelle toujours « Aperçu des cartes ») |
| « Modèle » et son menu | page 0 : un seul modèle, plus de sélecteur | — |
| « Moteur d’upscale intégré » sur Repos | page 0 : plus d'état « moteur détecté » sur Repos | — (l'information reste dans Réglages › Installation) |

## Invariants de cohérence

1. Tailles de texte de l'écran Repos desktop : 12, 14 ou 20 seulement
   (`ForgeSize`), aucune demi-taille.
2. L'orange n'apparaît que sur « Forger » actif ; la planche n'en porte pas.
3. La sélection (segmenté) se fait à l'encre, jamais en orange.
4. « Changer les artworks » et « Forger » sont actifs ensemble ou désactivés
   ensemble.
5. La planche décrit toujours les réglages en cours : changer la découpe, le
   papier ou le fond perdu la redessine et met sa légende à jour.
6. Le web et le mobile ne changent pas dans ce lot.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| `CutLayout` | découpe | `guillotine` | cadre unique, traits aux bords de colonnes et de rangées, mires | `sheet_view_test.dart` |
| `CutLayout` | découpe | `press` | pas de cadre, traits à chaque bord de carte, mires | idem |
| `CutLayout` | découpe | `silhouette` | ni cadre ni trait, repères machine de FT-081 | idem |
| `PaperSize` | papier | `a4`, `a3`, `letter`, `tabloid` | la grille vient de `PrintPlanner.grid` ; la boîte 416 × 450 fait le reste | `sheet_view_test.dart`, `forge_formats_test.dart` |
| `EngineStatus` | moteur | `EngineDetecting` | aucun message | `repos_test.dart` |
| `EngineStatus` | moteur | `EngineReady` | aucun message (retiré) | idem |
| `EngineStatus` | moteur | `EngineUnavailable` | message « indisponible · Continuer sans upscale », sauf si l'upscale est désactivé | idem |
| `ForgePhase` | phase | `idle` | écran Repos recomposé | idem |
| `ForgePhase` | phase | `failed` | même colonne gauche ; la carte d'erreur (`ErrorCard`, inchangée) prend la place de la ligne de message ; pied : « Forger » seul, pleine largeur ; planche à droite | idem |
| `ForgePhase` | phase | `preview`, `running`, `done` | inchangés (lots 3 à 5) | suite existante |
| Decklist | lignes | aucune reconnue | X1, boutons désactivés | `repos_test.dart` |
| Decklist | lignes | jetons (`// Jetons`) | comptés comme des cartes dans « N cartes reconnues » (somme des quantités de toutes les lignes reconnues, comme `webCountLine`) | `forge_formats_test.dart` |

## Persistance / offline

`N/A` : aucun réglage ajouté. `ForgeSettings.model` reste persisté et choisi
par le cubit (`_defaultModel`).

## Critères d'acceptation

- [x] AC-1 : en phase Repos sur desktop, à 960 × 680, la colonne gauche fait
  452 de large à 28 du bord gauche ; la zone de dépôt fait 64 de haut ; le
  champ decklist prend la hauteur restante (384) ; « Changer les artworks » et
  « Forger » font 40 de haut et la même largeur ; la planche est à droite de
  la colonne gauche.
- [x] AC-2 : la copy de l'écran est celle du § Copy figée ; « Aperçu des
  cartes », « Modèle » et « Moteur d’upscale intégré » n'y figurent plus.
- [x] AC-3 : champ vide, les deux boutons sont désactivés ; avec au moins une
  carte reconnue et le moteur prêt, ils sont actifs ; « Changer les artworks »
  ouvre l'Aperçu, « Forger » lance la forge.
- [x] AC-4 : avec une decklist dont une ligne n'est pas reconnue, le message
  « Ligne N non reconnue : » suivi du texte de la ligne s'affiche sous le
  champ ; avec plusieurs, « K lignes non reconnues : » suivi de leurs numéros.
- [x] AC-5 : avec un texte dont aucune ligne n'est reconnue, le champ est
  bordé en `er`, le message « Aucune carte reconnue. … » s'affiche et les deux
  boutons sont désactivés.
- [x] AC-6 : la planche suit les réglages d'impression (grille de
  `PrintPlanner.grid`, boîte 416 × 450) et sa légende suit le § Copy figée ;
  aucune cellule n'est pleine ; avec N cartes reconnues, la planche porte
  l'étiquette « N cartes reconnues » ; champ vide ou en X1, pas d'étiquette.
- [x] AC-7 : `SheetView` dessine cellules, cadre, traits de coupe, mires ou
  repères de coin et barre CMJN selon la découpe, comme au § Planche.
- [x] AC-8 : moteur indisponible et upscale non désactivé, le message
  « Moteur d’upscale indisponible · Continuer sans upscale » s'affiche et le
  lien désactive l'upscale ; moteur prêt ou en détection, rien ne s'affiche.
- [x] AC-9 : en phase Erreur sur desktop, la carte d'erreur s'affiche entre
  le champ et la rangée Échelle, « Forger » est seul au pied, et la planche
  reste à droite.
- [x] AC-10 : `ForgeSize` expose l'échelle 12 / 14 / 20 / 44 / 96 ; les
  fichiers de l'écran Repos n'utilisent pas d'autre taille de texte
  (garde-fou sur les sources).
- [x] AC-11 : les écrans web et mobile, l'Aperçu, En cours et Terminé ne
  changent pas (suite existante verte, hors tests de Repos resynchronisés).

## Cible de convergence

### Architecture cible

- `theme/forge_text.dart` : `ForgeSize` (caption 12, body 14, title 20,
  screen 44, hero 96) et interligne de texte 1,45 pour les écrans recomposés.
- `widgets/sheet_view.dart` : `SheetView` (planche vide, étiquette
  facultative) et son peintre ; cœur pur : `sheetBoxSize` et
  `SheetDrawing.of(grid, layout)` (cellules,
  cadres, traits, mires, repères, barre CMJN, en millimètres). Réutilisée par
  les lots 3, 4, 7 et 8.
- `widgets/forge_buttons.dart` : variante « écran » (40) des boutons
  principal et secondaire ; variante « plate » du bouton de 32.
- `widgets/repos_view.dart` : `ReposView`, l'écran Repos desktop (phases
  `idle` et `failed`).
- `widgets/inline_notice.dart` : `InlineNotice`, la ligne de message à icône.
- `formats.dart` : `DecklistDraft` et `decklistDraft(text)` (cartes
  reconnues, lignes non reconnues), `recognizedCardsLabel`,
  `unrecognizedNotice`, `sheetLegend`, `noCardRecognizedHelp`.
- `forge_page.dart` : les phases `idle` et `failed` hors web délèguent à
  `ReposView` ; le web garde son chemin actuel.

### Reliquats / dépréciations

- `SettingsRow` (menu « Modèle ») et `EngineIndicator` : supprimés.
- `ForgeCubit.setModel` : supprimé (plus aucun appelant).
- `bundledEngineLabel` : supprimé (Réglages › Installation affiche
  `bundledEnginePath`, inchangé).
- `DropZone` : la variante en colonne (124) disparaît, remplacée par la
  ligne de 64. La variante compacte (56) et le champ à l'ancienne métrique
  (mono 12,5, hauteur fixe) ne servent plus qu'à la phase Erreur du **web** :
  ils partent avec le lot 8.

## Spécification technique

### Fichiers impactés

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| 10 | présentation | `lib/features/forge/presentation/theme/forge_text.dart` | `ForgeSize` |
| 6, 7 | présentation | `lib/features/forge/presentation/widgets/sheet_view.dart` | nouveau |
| 1, 3 | présentation | `lib/features/forge/presentation/widgets/forge_buttons.dart` | variantes écran et plate |
| 4, 5, 8 | présentation | `lib/features/forge/presentation/widgets/inline_notice.dart` | nouveau |
| 1 à 9 | présentation | `lib/features/forge/presentation/widgets/repos_view.dart` | nouveau |
| 1, 2, 5 | présentation | `lib/features/forge/presentation/widgets/drop_zone.dart` | zone en ligne 64 ; `DecklistField` : hauteur libre, métrique Forge (mono 14 / 1,7), quatre lignes d'exemple, bordure d'erreur ; ancienne métrique gardée pour le web |
| 2, 8 | présentation | `lib/features/forge/presentation/widgets/settings_row.dart`, `engine_indicator.dart` | supprimés |
| 4, 5, 6 | présentation | `lib/features/forge/presentation/formats.dart` | brouillon de decklist et libellés |
| 1, 9 | présentation | `lib/features/forge/presentation/forge_page.dart` | délégation à `ReposView` |
| 2 | présentation | `lib/features/forge/presentation/cubit/forge_cubit.dart` | `setModel` supprimé |
| — | doc | `agents/architecture/overview.md`, `README.md` | resynchronisés à la clôture |

## Précédents réutilisés

| Mécanisme | Précédent (fichier:lignes) | Réutilisé tel quel / étendu / aucun |
|-----------|----------------------------|--------------------------------------|
| Parser la decklist dans la vue, à chaque saisie | `web/web_home_view.dart:51-63` (`_parser.parse(text)`, `canGo = state.canForge && recognized`) | étendu : fonction pure `decklistDraft` |
| Compter les cartes reconnues | `web/web_formats.dart:164-171` (`webCountLine`) | même calcul (somme des quantités) |
| Grille d'une feuille | `domain/print_planner.dart:67` (`PrintPlanner.grid`), `PageGrid.tile` | tel quel |
| Libellé de découpe | `formats.dart:140` (`cutLayoutLabel`) | tel quel |
| Tirets au pinceau | `widgets/drop_zone.dart` (`_DashedBorderPainter`) | étendu (couleur, pas) |
| Garde-fou sur les sources | `test/features/forge/presentation/theme/forge_tokens_guard_test.dart` | même méthode (lecture des fichiers `lib/`) |
| Bordure de champ à l'état | FT-091, `theme/forge_theme.dart` (`WidgetStateInputBorder`) | le champ decklist garde ses bordures propres |

## Scénarios BDD de cadrage

### Couche présentation — fonctions pures

```gherkin
Feature: Brouillon de decklist et libellés de Repos

  Scenario: AC-4 - une ligne non reconnue
    Given le texte « 1 Kambal, Profiteering Mayor (OTJ) 211 », « 4 Lightning Bolt (2ED) 162 » puis « SB: 1 Deadly Dispute »
    When je calcule le brouillon
    Then il compte 5 cartes reconnues
    And une ligne non reconnue, la 3, « SB: 1 Deadly Dispute »
    And le message est « Ligne 3 non reconnue : » suivi de « SB: 1 Deadly Dispute »

  Scenario: AC-4 - plusieurs lignes non reconnues
    Given un texte dont les lignes 2, 4, 5, 6, 7 et 9 ne sont pas reconnues
    When je calcule le message
    Then il vaut « 6 lignes non reconnues : » suivi de « 2, 4, 5, 6, 7… »

  Scenario: AC-5 - aucune carte reconnue
    Given le texte « https://moxfield.com/decks/kambal-aristocrates »
    When je calcule le brouillon
    Then il compte 0 carte et se déclare « sans carte reconnue »

  Scenario: AC-5 - le champ vide n'est pas une erreur
    Given un texte vide ou fait d'espaces
    When je calcule le brouillon
    Then il est vide, sans carte ni ligne non reconnue

  Scenario: AC-6 - étiquette et légende
    Then « 1 carte reconnue » pour 1 et « 23 cartes reconnues » pour 23
    And la légende vaut « Massicot · A4 · 9 cartes 63 × 88 mm » en Massicot A4 sans fond perdu
    And elle suit `PrintPlanner.grid` pour Presse, Silhouette et l'A3
```

### Couche présentation — planche

```gherkin
Feature: SheetView

  Scenario: AC-6 - la boîte
    Then une feuille A4 portrait tient en 318 × 450 (à 0,5 près)
    And une feuille A4 paysage tient en 416 × 294 (à 0,5 près)

  Scenario Outline: AC-7 - le dessin par découpe
    Given une planche en <découpe>
    When elle est peinte
    Then elle a <cadres> cadre autour de la grille, <traits> traits de coupe, <mires> mires et <repères> rectangles de repère machine
    And douze carrés CMJN, qui ne recouvrent aucune carte

    Examples:
      | découpe                      | cadres | traits | mires | repères |
      | Massicot A4, sans fond perdu | 1      | 16     | 2     | 0       |
      | Presse A4, fond perdu 1 mm   | 0      | 24     | 2     | 0       |
      | Silhouette A4                | 0      | 0      | 0     | 5       |

  Scenario: AC-6 - vide ou étiquetée
    Given une planche sans étiquette
    Then aucune cellule n'est pleine et rien n'est orange
    Given une planche avec l'étiquette « 23 cartes reconnues »
    Then l'étiquette est en Big Shoulders 20, encre sur papier
```

### Couche présentation — écran

```gherkin
Feature: Repos desktop

  Scenario: AC-1 - composition à 960 × 680
    Given l'app desktop au repos, decklist vide
    Then la colonne gauche fait 452 de large, à 28 du bord
    And la zone de dépôt fait 64 de haut
    And le champ decklist fait 384 de haut
    And « Changer les artworks » et « Forger » font 40 de haut et la même largeur
    And la planche est à droite de la colonne, en 318 × 450

  Scenario: AC-2 - copy figée
    Then je lis « Déposez une decklist .txt ici », « Choisir un fichier… », « ou coller la decklist », « Échelle », « Réglages… », « Changer les artworks », « Forger »
    And l'exemple du champ a quatre lignes, dont « Une carte par ligne : quantité, nom, (SET) et numéro. »
    And je ne lis ni « Aperçu des cartes », ni « Modèle », ni « Moteur d’upscale intégré »

  Scenario: AC-3 - les deux actions
    Given une decklist vide
    Then « Changer les artworks » et « Forger » sont désactivés
    When je colle une decklist reconnue, moteur prêt
    Then ils sont actifs
    And « Changer les artworks » ouvre l'Aperçu
    And « Forger » lance la forge

  Scenario: AC-4 - ligne non reconnue
    When je colle le deck de démo et sa ligne « SB: 1 Deadly Dispute »
    Then je lis « Ligne 20 non reconnue : » et « SB: 1 Deadly Dispute »
    And le champ decklist fait 352 de haut
    And la planche porte « 23 cartes reconnues »

  Scenario: AC-5 - aucune carte reconnue
    When je colle « https://moxfield.com/decks/kambal-aristocrates »
    Then le champ est bordé en `er`
    And je lis « Aucune carte reconnue. »
    And les deux boutons sont désactivés
    And la planche n'a pas d'étiquette

  Scenario: AC-6 - la planche suit les réglages
    Given la découpe Presse sur A4
    Then la légende vaut « Presse · A4 · 8 cartes 63 × 88 mm »
    And la planche est en paysage

  Scenario: AC-8 - moteur indisponible
    Given le moteur indisponible et l'upscale actif
    Then je lis « Moteur d’upscale indisponible » et « Continuer sans upscale »
    When je touche « Continuer sans upscale »
    Then l'upscale est désactivé et le message disparaît
    Given le moteur prêt
    Then aucun message de moteur n'est affiché

  Scenario: AC-9 - phase Erreur
    Given une forge en échec « Scryfall injoignable »
    Then la carte d'erreur est entre le champ et la rangée Échelle
    And « Forger » est seul au pied, sans « Changer les artworks »
    And la planche est affichée

  Scenario: AC-1 - fenêtre étroite
    Given une fenêtre de 620 de large
    Then la planche n'est pas affichée et rien ne déborde

  Scenario: AC-1 - fenêtre basse
    Given une fenêtre de 960 × 380
    Then le champ garde 120 de haut et rien ne déborde
```

### Garde-fou

```gherkin
Feature: Échelle typographique

  Scenario: AC-10 - tailles de l'écran Repos
    Given les sources de `repos_view.dart`, `sheet_view.dart` et `inline_notice.dart`
    Then chaque appel `ForgeText.ui`, `ForgeText.mono` ou `ForgeText.display` prend une taille `ForgeSize.*`
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `formats.dart` | unitaire | `test/features/forge/presentation/repos_formats_test.dart` | brouillon, messages, étiquette, légende |
| `widgets/sheet_view.dart` | widget + unitaire | `test/features/forge/presentation/widgets/sheet_view_test.dart` | boîte, cellule centrale, dessin par découpe, étiquette |
| `widgets/repos_view.dart`, `forge_page.dart`, `drop_zone.dart`, `forge_buttons.dart` | widget (page réelle + cubit réel) | `test/features/forge/presentation/repos_test.dart` | AC-1 à AC-6, AC-8, AC-9 |
| sources | garde-fou | `test/features/forge/presentation/theme/forge_scale_guard_test.dart` | AC-10 |
| existant | widget | `test/features/forge/presentation/forge_page_test.dart`, `web_seams_test.dart` | resynchronisés (copy et structure de Repos) |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests | Code | Preuves |
|----|------------|---------------|-------|------|---------|
| 1 | § Mise en page | composition, fenêtre étroite | `repos_test.dart` | `repos_view.dart`, `drop_zone.dart`, `forge_buttons.dart` | captures R1 clair et sombre |
| 2 | § Copy figée | copy figée | `repos_test.dart` | `repos_view.dart`, `drop_zone.dart` | idem |
| 3 | § Boutons d'écran | les deux actions | `repos_test.dart` | `repos_view.dart` | — |
| 4 | § Messages | ligne non reconnue (pures + écran) | `repos_formats_test.dart`, `repos_test.dart` | `formats.dart`, `inline_notice.dart` | capture R2 |
| 5 | § Messages, § Bordure | aucune carte reconnue | idem | idem, `drop_zone.dart` | capture X1 |
| 6 | § Planche | boîte, cellule, étiquette, légende, suit les réglages | `sheet_view_test.dart`, `repos_formats_test.dart`, `repos_test.dart` | `sheet_view.dart`, `formats.dart` | captures R1, R2, Presse |
| 7 | § Planche | dessin par découpe | `sheet_view_test.dart` | `sheet_view.dart` | captures des trois découpes |
| 8 | § Messages | moteur indisponible | `repos_test.dart` | `repos_view.dart` | — |
| 9 | § Variantes | phase Erreur | `repos_test.dart` | `repos_view.dart` | capture |
| 10 | § Invariants | échelle typographique | `forge_scale_guard_test.dart` | `forge_text.dart` | — |
| 11 | § Invariants | — | suite complète | — | sortie de `flutter test` |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-12-09 | Recomposer tous les écrans dans une seule spec FT-092 (annoncée par FT-091) | Huit lots, un par spec ; FT-092 = socle + Repos desktop | § Contexte |
| 2026-12-09 | Parser la decklist dans le cubit et garder le résultat dans l'état (piste de l'analyse d'écart) | Fonction pure appelée par la vue, comme l'accueil web | § Précédents |
| 2026-12-09 | X2 « Introuvable sur Scryfall — Utiliser mon image » sur Repos | Hors lot : dépend des cartes inventées (FT-078, non livré) et d'une résolution Scryfall à la saisie que l'app n'a pas | § Hors scope |
| 2026-12-09 | Maquette : « la cellule centrale est allumée tant que rien n'est forgé » (texte) | Le dessin fait foi : allumée seulement champ vide (R1), éteinte en R2 et X1 | § Planche |
| 2026-12-09 | Maquette : Repos dessiné en Massicot A4 seulement (point ouvert de la page 0) | La planche suit les réglages réels ; cellule « centrale » d'une grille paire = `(n − 1) ÷ 2` ; dessin Presse et Silhouette repris de la page 1, F. **Interprétation de l'agent, à valider** | § Planche, § Variantes |
| 2026-12-09 | Maquette : une seule ligne non reconnue dessinée | Plusieurs lignes : « K lignes non reconnues : » + numéros (cinq au plus). **Interprétation de l'agent, à valider** | § Messages |
| 2026-12-09 | Maquette, règle 7 « aucun texte coupé » | Le texte d'une ligne non reconnue peut dépasser 452 : il est coupé par des points de suspension (donnée de l'utilisateur, pas copy) | § Messages |
| 2026-12-09 | Maquette : plus d'état du moteur sur Repos | Le cas « moteur indisponible » garde un message, sinon « Forger » serait désactivé sans explication (`canForge`) | § Messages, AC-8 |
| 2026-12-09 | Maquette : barre de titre avec logo 14 et « proxyforge » 12 / 700 `fg3` | Non retenu ici : FT-091 AC-7 fige la barre (logo 16, 13 / 700 `fg1`) ; à arbitrer | § Hors scope |
| 2026-12-09 | Écart avec `proxyforge.py` : aucun | Le pipeline n'est pas touché ; la sortie ZIP reste jusqu'au lot 2 | — |
| 2026-12-09 | Maquette (R1, charte « signature d'accueil ») et spec : cellule centrale de la planche vide allumée en orange | **Retirée à la demande de Matéo** (« pourquoi cette case orange ? si c'est voulu, retire-la ») : la planche vide n'a aucune cellule pleine ; `lit`, `litCell` et l'entrée de `sheet_view.dart` en liste A supprimés. Vaut aussi pour l'accueil web (lot 8), sauf avis contraire | § Planche, invariant 2, AC-6, BDD, tests, captures |
| 2026-12-09 | Spec et maquette (page 1, F) : Silhouette avec quatre repères de coin (carré + trois équerres, à 8 mm) | Les **vrais** repères de FT-081 : carré + deux équerres, à 10 mm, par (demi-)feuille — la planche montre ce qui s'imprime (charte, règle 3 ; règle de lecture 2) | § Planche, § Variantes, BDD, `sheet_view_test.dart` |
| 2026-12-09 | Test rouge « Presse A4 : 24 traits » écrit sans fond perdu | 24 traits avec 1 mm de fond perdu, comme la maquette : sans fond perdu, les bords de cartes voisines se confondent (18 traits) | BDD, `sheet_view_test.dart` |
| 2026-12-09 | Barre CMJN toujours à 4 mm du bas | En Presse la marge basse fait 4 mm : la barre recouvrait les cartes ; elle passe entre les deux bandes | § Planche, `sheet_view_test.dart` |
| 2026-12-09 | Maquette : 4ᵉ ligne d'exemple sur une ligne (elle y déborde du champ : 445 px pour 418) | Elle passe à la ligne dans l'app (règle 7 : rien n'est coupé) | § Bordure du champ |
| 2026-12-09 | Listes A et B de FT-091 figées | `sheet_view.dart` ajouté à la liste B (barre CMJN : encres d'imprimeur, comme les supports physiques déjà listés) | `forge_tokens_guard_test.dart` |
| 2026-12-09 | Carte d'erreur sur une ligne (texte, puis boutons) | Dans la colonne de 452, variante empilée (`ErrorCard(stacked:)`) : boutons sous le texte | AC-9 |
| 2026-12-09 | Rangée Échelle et message du moteur à largeur naturelle | Faute de place (fenêtre très étroite), ils rétrécissent au lieu d'être coupés | `repos_view.dart`, `inline_notice.dart` |
| 2026-12-09 | Tirets de la zone de dépôt peints sous le fond (invisibles, déjà avant ce lot) | Peints par-dessus dans la ligne de 64 ; la variante compacte du web reste telle quelle jusqu'au lot 8 | `drop_zone.dart` |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| Le test « Kill » de la suite échoue sur main (FT-091) | même échec sur main | hors chantier | |
| Phase Erreur du web : zone de dépôt compacte et champ à l'ancienne métrique | suite web verte, écran inchangé | lot 8 | |
| Les boutons de 32 des autres écrans restent en 13 / 700 sur fond `sf` | captures des écrans non recomposés | lots 3 à 8 : chaque écran passe aux variantes de la charte | |
| `ForgeText.ui` garde l'interligne 1,4 par défaut | — | passe à 1,45 quand tous les écrans sont recomposés | |

## Validation finale / preuves

- [x] `dart format .`
- [x] `flutter analyze` — aucune erreur, aucun avertissement (130 infos
  `deprecated_member_use` sur l'import Material, antérieures au lot)
- [x] `flutter test` — 1 635 verts ; 1 échec, le test « Kill » de
  `process_upscale_runner_test.dart`, dette connue (échoue aussi sur main,
  par intermittence)
- [x] Design canonique figé (`refs/maquette`, `078e633`)
- [x] QA exécutée

### Preuves

- Captures du moteur Flutter, polices embarquées, 960 × 680, clair et
  sombre : `refs/maquette/qa/ft092/` (`r1`, `r2`, `x1`, `defaut-a3`,
  `presse-a4`, `silhouette-a3`, `moteur-indisponible`, `erreur`, et `r2` en
  800 × 600, la fenêtre par défaut). Harnais :
  `tool/qa/ft092_repos_captures_test.dart`.
- Mesure croisée avec la maquette ouverte dans un navigateur (R1) : planche à
  565 × 122 dans la fenêtre, 318 × 449,7, légende 10 sous la planche ; l'app
  donne 565 × 121,5, 318 × 449,7, légende 10 sous la planche.
- App macOS réelle : construite (`flutter build macos --debug`) et lancée,
  elle démarre sur le nouvel écran sans erreur. **Non vérifié à l'œil** : la
  capture de la fenêtre est refusée à l'agent (droit d'enregistrement
  d'écran). Reste à regarder, de même que Windows.

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-12-09 | GO sur le rendu du moteur Flutter (AC-1 à AC-11) | Aucun. Réserves : fenêtre macOS réelle et Windows non regardées ; les trois règles de lecture et les interprétations du journal restent à valider par Matéo | `06959a6` |

### Clôture (P7, 2026-12-09)

Matéo a vu l'écran dans l'app réelle (capture de la planche Silhouette A3),
a fait retirer la cellule orange (`14cb1df`), puis a validé les trois règles
de lecture du § Contexte et la suite des lots (« oui, enchaîne »). Lot suivant :
FT-095, retrait de la sortie ZIP. Non fusionné dans main : la branche
`ft/maquette-forge` porte les lots à la suite.

## Hors scope

- X2 et X3 ; En cours, Terminé, Aperçu, Jetons, Réglages (lots 2 à 6).
- Web et mobile (lots 7 et 8) : ils gardent « Aperçu des cartes » /
  « Visualiser les cartes » jusqu'à leur lot.
- Retrait de la sortie ZIP (lot 2).
- Barre de titre (logo 14, texte 12) : à arbitrer avec FT-091 AC-7.
- Les trois règles de lecture du § Contexte et les points ouverts de la
  page 0 : à confirmer par Matéo.

## Artefacts temporaires

- `refs/maquette/` : maquette canonique, reste.
- `refs/maquette/qa/ft092/` : captures de preuve.
