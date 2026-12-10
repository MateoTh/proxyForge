---
id: EN-007
title: "Socle des nouveaux jeux — quatre jeux déclarés, un fichier de présentation par jeu, détection de decklist par signature, dos officiel optionnel"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [EN-006, FT-112, FT-114]
created: 2026-12-10
updated: 2026-12-10
started: 2026-12-10
completed: 2026-12-10
sdd_pipeline: proxyforge-sdd
phase: P7
---

# EN-007 : Socle des nouveaux jeux

## Contexte

Matéo veut quatre jeux de plus : **Lorcana, One Piece, Yu-Gi-Oh! et
Riftbound**. Les cadrages sont dans `refs/multi-jeux/CADRAGE-*.md` (e4a6eaa).
Chaque jeu sera livré par sa propre FT, écrite par un agent dans son propre
worktree :

| FT | Jeu | Branche |
|----|-----|---------|
| FT-116 | Lorcana | `ft/lorcana` |
| FT-117 | One Piece | `ft/one-piece` |
| FT-118 | Yu-Gi-Oh! | `ft/yugioh` |
| FT-119 | Riftbound | `ft/riftbound` |

Aujourd'hui, ajouter un jeu oblige à modifier les mêmes fichiers partagés :
l'enum `GameId`, `game_copy.dart`, `forge_colors.dart`, `web_formats.dart`,
`print_settings.dart`, `card_format.dart`. Quatre agents en parallèle s'y
marcheraient dessus. Et la détection « decklist d'un autre jeu » (FT-114) ne
compte que les lignes avec extension et numéro : elle ne reconnaîtrait ni
Lorcana (`4 Elsa - Snow Queen`) ni Riftbound (`3 Vi, Destructive` sous des
en-têtes).

Ce socle prépare le terrain **sans rien changer de visible** : aucun des
quatre jeux n'est inscrit au catalogue, donc aucun n'apparaît dans le
sélecteur.

## Arbitrages de Matéo (2026-12-10)

1. **Images** : source officielle sur desktop et mobile ; sur le web, une
   source tierce que le navigateur peut charger.
2. **One Piece** : anglais sans filigrane par défaut ; français et japonais
   officiels proposés, filigrane « SAMPLE » signalé.
3. **Lorcana** : LorcanaJSON et images Ravensburger sur desktop et mobile ;
   dreamborn.ink sur le web.
4. **Périmètre** : les quatre jeux, ce socle d'abord.

Le proxy d'images `wsrv.nl` n'est pas retenu.

## Maquette de référence

Aucun écran nouveau. Les teintes viennent de
`refs/multi-jeux/maquette/proxyforge-choix-du-jeu.md` § 5 (« teinte réservée,
jeu à venir »).

## Règles

### Jeux déclarés, jeux inscrits

- `GameId` gagne `lorcana`, `onePiece`, `yugioh`, `riftbound`, dans cet
  ordre après `magic` et `pokemon` : c'est l'ordre du sélecteur.
- Un jeu n'existe pour l'utilisateur que s'il est **inscrit** au
  `GameCatalog` d'une racine de composition. Le socle n'en inscrit aucun.
- Un jeu enregistré dans les réglages mais absent du catalogue retombe sur
  Magic (règle de FT-114, inchangée).

### Un fichier de présentation par jeu

Tout ce que la présentation sait d'un jeu tient dans **un fichier par jeu**,
`lib/features/forge/presentation/games/<jeu>.dart` :

- ses textes (`GameCopy` : nom, source, aide du champ, ligne type, mention
  légale, deck d'exemple) ;
- sa planche d'exemple (cartes et URL d'images).

Ses teintes d'accent sont dans `theme/game_accents.dart`, déjà remplies pour
les six jeux : le garde-fou des couleurs n'admet de littéraux que sous
`theme/`.

`gameCopy`, `showcaseFor` et `ForgeColors.forGame` lisent un registre unique,
`gamePresentation(GameId)`. L'agent d'un jeu ne modifie que **son** fichier.
Le socle crée les quatre fichiers avec le nom, les teintes de la maquette et
des textes provisoires ; exemple et planche d'exemple sont vides.

Une planche d'exemple vide : l'accueil montre des places de carte neutres
(celles d'une image qui n'arrive pas), jamais les cartes d'un autre jeu.

### Teintes (maquette § 5)

| Jeu | Accent sombre | Accent clair | Texte d'accent et traits, clair |
|-----|---------------|--------------|---------------------------------|
| Yu-Gi-Oh! | `#B58CFF` | `#B58CFF` | `#6B3FC4` |
| Lorcana | `#3FD6C6` | `#3FD6C6` | `#0B6F66` |
| One Piece | `#FF5A4D` | `#FF5A4D` | `#B3261E` |
| Riftbound | `#FF7AC0` | `#FF7AC0` | `#B0246E` |

En sombre, texte d'accent et traits prennent l'accent. Le fond teinté
d'accent est dérivé, comme pour Pokémon. Le logo et les couleurs d'état ne
changent pas.

### Formats de carte

`CardFormat` gagne les quatre jeux. Yu-Gi-Oh! fait **59 × 86 mm** ; les trois
autres 63 × 88 mm. Les rayons de coin sont ceux des cadrages, à mesurer sur
les images par la FT de chaque jeu.

### Détection par signature

- `DeckParser` gagne `signatureCount(String text)` : le nombre de lignes qui
  **signent** le format du jeu, celles qu'aucun autre jeu n'écrirait.
  - Magic : `4 Lightning Bolt (2ED) 162` (extension entre parenthèses et
    numéro).
  - Pokémon : `3 Charizard ex OBF 125` (code d'extension et numéro nus).
  - Les nouveaux jeux définissent la leur dans leur FT (identifiant
    `OP01-001`, nom ` - ` version, en-têtes `Legend:`, passcodes…).
- `detectDeckGame` compare les signatures au lieu des « lignes complètes ».
  Les cas K5 et K6 de FT-114 gardent leur sens et leurs textes :
  - K5 : le jeu courant ne reconnaît aucune ligne, un autre jeu a au moins
    une signature ;
  - K6 : un autre jeu a plus de signatures que le jeu courant.
- Une liste « quantité + nom » nue ne signe aucun jeu : pas de suggestion.

### Dos officiel optionnel

Un jeu peut ne pas avoir de dos « Officiel » embarqué (aucune image
approuvée). `BackPreset.assetFor(game)` rend alors `null` et la vignette
« Officiel » n'est pas proposée dans les Réglages pour ce jeu. Si « Officiel »
était choisi en arrivant sur un tel jeu, le dos repasse à « Aucune » pour ce
run, sans toucher au choix enregistré.

Chaque FT de jeu propose une image de dos avec sa source ; Matéo approuve
chaque téléchargement.

### Sélecteur à six jeux

Avec les six jeux inscrits (test avec des jeux factices), le sélecteur tient
sans débordement en 1280 × 800 et en 390 × 844 : six lignes de 44, le titre
se réduit pour les noms longs.

## Critères d'acceptation

- [x] **AC-1 — Jeux déclarés.** `GameId` a six valeurs dans l'ordre du
  sélecteur ; aucune racine n'inscrit les quatre nouvelles ; un jeu
  enregistré non inscrit retombe sur Magic.
- [x] **AC-2 — Registre de présentation.** `gamePresentation(id)` rend les
  textes, la planche d'exemple et les teintes de chaque jeu, depuis un
  fichier par jeu. Magic et Pokémon : rendu et textes identiques à
  aujourd'hui. Le garde-fou « aucun nom de source en dur » autorise
  `presentation/games/`.
- [x] **AC-3 — Teintes.** Les quatre jeux ont les teintes de la maquette, en
  clair et en sombre.
- [x] **AC-4 — Formats.** `CardFormat` des quatre jeux ; Yu-Gi-Oh! en
  59 × 86 mm.
- [x] **AC-5 — Détection par signature.** `signatureCount` pour Magic et
  Pokémon ; `detectDeckGame` s'appuie dessus ; les tests K5 et K6 de FT-114
  passent sans changement de comportement ; un jeu factice à en-têtes est
  reconnu.
- [x] **AC-6 — Dos officiel optionnel.** Sans asset, « Officiel » n'est pas
  proposé et le choix enregistré n'est pas modifié.
- [x] **AC-7 — Sélecteur à six jeux.** Aucun débordement, desktop et
  téléphone.
- [x] **AC-8 — Rien de visible.** Suite complète verte ; l'app se comporte
  comme avant (Magic et Pokémon seuls au sélecteur).

## Spécification technique (esquisse)

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| 1 | domaine | `game/game_id.dart` | quatre valeurs |
| 2, 3 | présentation | `games/{magic,pokemon,lorcana,one_piece,yugioh,riftbound}.dart`, `game_presentation.dart`, `game_copy.dart`, `theme/forge_colors.dart`, `web/web_formats.dart` | registre, déplacement de Magic et Pokémon |
| 4 | domaine | `game/card_format.dart` | quatre formats |
| 5 | domaine, données | `game/deck_parser.dart`, `game/deck_detection.dart`, `decklist_parser.dart`, `data/pokemon/pokemon_decklist_parser.dart` | `signatureCount` |
| 6 | domaine, présentation | `models/print_settings.dart`, stores de dos, Réglages desktop et mobile, Cubit | asset optionnel |
| 7 | test | `game_selector_test.dart` | six jeux factices |

## Hors scope (dans la FT de chaque jeu)

- Sources de données et d'images, parseurs, résolveurs, inscription aux
  racines, images de dos.
- Dépôt de fichiers `.ydk` (FT-118).
- Cartes en paysage sur la planche (FT-119).
- Une nouvelle bulle « Nouveau : … » pour annoncer ces jeux : à décider avec
  Matéo quand le premier arrive.

## Journal de pivot

| Date | Décision | Impacts |
|------|----------|---------|
| 2026-12-10 | Cadrages par quatre agents (e4a6eaa), arbitrages de Matéo, spec figée. Enabler sans écran : pas de maquette. | APPROVED |
| 2026-12-10 | Implémenté (fcd5fbf rouge, puis le code). Les teintes vont dans `theme/game_accents.dart` et non dans le fichier de chaque jeu (garde-fou des couleurs). `GameCopy.magic` et `GameCopy.pokemon` restent dans `game_copy.dart` : ce sont des valeurs par défaut `const`. Un dos Officiel sans asset : le choix est gardé, l'image est retirée, et elle revient avec un jeu qui en a un. Trois tests existants énuméraient `GameId.values` ou prenaient « lorcana » pour un jeu inconnu : adaptés. | AC-1 à AC-8 |
| 2026-12-10 | Lot 2, après la relecture croisée des quatre specs de jeu : le cache écrit du PNG pour tout JPEG ou WebP reconnu à sa signature ; `GameCopy` gagne `imageSource`, `languageNote` et `dropExtension` (88faaa5, a035532). Dos Yu-Gi-Oh! intégré (`assets/backs/yugioh.jpg`, source Yugipedia, approuvé par Matéo). La planche au format du jeu (sept appels de `PrintPlanner.grid` sans format) reste à FT-118, seule à en avoir besoin. | lot 2 |

## Validation finale

- [x] `flutter analyze` : ni erreur ni avertissement.
- [x] `flutter test` : 2050 verts ; seul `process_upscale_runner_test AC-7 Kill` échoue (instable, connu).
- [x] `flutter build web`.

### Verdicts QA

| Date | Verdict | Notes |
|------|---------|-------|
| 2026-12-10 | **GO** | Verdict de Matéo après son essai sur macOS (app lancée depuis `ft/nouveaux-jeux`, 881f579, decklists réelles des fixtures). Non essayés à ce jour : le web, le mobile, une impression sur papier. |
