---
id: FT-121
title: "Exporter un deck complet en ZIP (decklist + designs perso) et le réimporter d'un geste"
status: approved
priority: high
assigned_to: "Matéo"
assigned_agent: "claude"
depends_on: [FT-077, FT-113, EN-005, EN-006]
evolves: "FT-077"
created: 2026-12-11
updated: 2026-12-11
started: 2026-12-11
completed:
sdd_pipeline: proxyforge-sdd
phase: P5
---

# FT-121 : Exporter un deck complet en ZIP et le réimporter d'un geste

> **Domaine figé (P2), validé par Matéo le 2026-12-11** (« Oui, valide
> tout ») : format, lecture / écriture, validation, plan d'import. La partie
> écran (AC-8) attend la maquette Claude Design (prompt :
> `refs/export-deck/PROMPT-CLAUDE-DESIGN-export-deck.md`) et sera figée par
> un second commit `[SPEC]`.
>
> **Exception accordée par Matéo (2026-12-11)** à « une seule spec dans
> `active/` » : FT-083, FT-117 (reporté) et FT-120 y sont encore ; FT-121
> vit sur sa branche `ft/export-deck`.

## Contexte

Matéo imprime des decks pour des clients. Le client choisit ses artworks sur
le site et envoie la decklist générée (« Copier la decklist »). Cela marche,
sauf pour les **designs perso** (FT-077, FT-113) : le client doit envoyer en
plus les images bien nommées, et Matéo recrée chaque design à la main avant
d'imprimer.

Voulu (mots de Matéo, 2026-12-11) : le site génère un ZIP contenant la
decklist et toutes les images des designs perso ; Matéo le dépose dans
l'outil et retrouve directement le deck tel que le client l'a construit.

Ce n'est **pas** l'ancienne sortie ZIP d'images (retirée en FT-095), qui ne
revient pas.

Pas d'écart avec `proxyforge.py` : le script n'a ni designs perso ni import.

## Arbitrages de Matéo (2026-12-11)

| # | Question | Décision |
|---|----------|----------|
| 1 | Plateformes | Export sur **web + desktop** ; import sur **desktop + web**. Mobile plus tard. |
| 2 | Contenu du ZIP | **Minimal** : decklist réécrite + images cadrées 63:88 (recto, verso perso, jetons) + manifeste. Ni images d'origine, ni réglages d'impression. |
| 3 | Mes designs à l'import | Ajout **permanent** ; conflit de nom → **dialogue** Renommer / Remplacer / Garder le mien. |
| 4 | Après l'import | **Aperçu direct** (jeu du ZIP sélectionné, résolution lancée). |
| 5 | Dépendance | `archive` ^4.2.0 accordée (déjà transitive via `image`, Dart pur, compatible web). |
| 6 | Mention « usage personnel, pas pour la revente » (`presentation/game_copy.dart`) | **Hors chantier** : non modifiée, sujet à part dans le coffre. |

## Objectif

1. Depuis l'Aperçu ou Terminé (web, desktop), produire un fichier `.zip`
   autoportant : decklist + images des designs perso utilisés + manifeste.
2. Déposer ce fichier sur l'accueil (desktop, web) : vérifier, ajouter les
   designs à Mes designs (dialogue en cas de conflit), basculer sur le jeu
   du ZIP, ouvrir l'Aperçu avec la decklist.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-121-export-deck.md` | Source de vérité exécutable |
| 2 | Demande produit | Matéo, 2026-12-11 (tableau ci-dessus) | Intention |
| 3 | UX / maquette | `refs/export-deck/` (à recevoir) + `refs/maquette/` (charte Forge) | Uniquement une fois figée ci-dessous |
| 4 | Refs temporaires | `refs/export-deck/PROMPT-CLAUDE-DESIGN-export-deck.md` | Support de chantier |

## Référence design canonique (si UI)

**En attente** de l'export Claude Design (écrans E1 à E8 du prompt). Aucun
code d'interface avant qu'elle soit rangée dans `refs/export-deck/` et figée
ici.

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| Bouton d'export (Aperçu, Terminé) | desktop 960 × 680, web 1280 | à venir (E1, E2) | — |
| Dépôt d'un ZIP | desktop, web 1280 / 375 | à venir (E3–E5) | — |
| Dialogue de conflit | desktop, web | à venir (E6) | — |
| Erreurs | desktop, web | à venir (E7) | — |

## Contrat UI / copy / responsive (si UI)

À écrire depuis la maquette. Déjà fixé par les arbitrages : emplacement à
côté de « Copier la decklist » ; « Choisir un fichier… » accepte `.txt` et
`.zip` ; arrivée dans l'Aperçu avec un avis d'import.

## Format du ZIP (version 1)

```
<nom>.zip
├── manifest.json
├── decklist.txt
└── designs/
    ├── <n>-front.png
    └── <n>-back.png       (verso perso seulement ; n = rang du design, 1, 2…)
```

`manifest.json` (UTF-8) :

```json
{
  "format": "proxyforge-deck",
  "version": 1,
  "app": "0.1.5",
  "game": "magic",
  "createdAt": "2026-12-11T14:00:00Z",
  "decklist": "decklist.txt",
  "designs": [
    {
      "name": "Sol Ring doré",
      "identity": "<oracle_id ou identité du jeu>",
      "cardName": "Sol Ring",
      "front": "designs/1-front.png",
      "back": null,
      "width": 744,
      "height": 1039
    }
  ]
}
```

Règles de format :

- `format` vaut toujours `proxyforge-deck` : c'est ce qui distingue un deck
  proxyforge de n'importe quel ZIP.
- `version` est un **entier**, incrémenté seulement quand une version
  antérieure de l'app **ne pourrait pas** lire correctement le fichier. Un
  ajout de champ facultatif ne change pas la version ; le lecteur **ignore
  les champs inconnus** et les fichiers non référencés. Version supérieure à
  celle que l'app sait lire → erreur « format trop récent ».
- `game` : le `GameId.name` (`magic`, `pokemon`, `lorcana`, `yugioh`,
  `riftbound`). Inconnu de l'app → erreur « jeu non pris en charge ».
- `decklist.txt` : exactement le texte que copie « Copier la decklist » au
  moment de l'export (`state.input.text`, la decklist réécrite au fil de
  l'Aperçu, suffixes `[perso: nom]` compris), UTF-8.
- `designs` : seulement les designs **utilisés** par la decklist (recto
  d'une ligne, dos d'une paire FT-113), chacun une fois. Images = les PNG
  cadrés de Mes designs, tels quels. Les chemins de fichiers du ZIP sont
  générés par l'export (`designs/<n>-front.png`, n = rang), jamais un nom choisi par
  l'utilisateur.
- `app`, `createdAt` : informatifs, jamais utilisés pour décider.
- Deck sans design perso : `designs: []`, ZIP = manifeste + decklist.

## Lecture d'un ZIP reçu : donnée non fiable

Tout est validé **en mémoire** avant la moindre écriture. Le premier défaut
arrête la lecture avec une erreur typée ; rien n'est écrit.

| Contrôle | Limite / règle | Erreur |
|----------|----------------|--------|
| Taille du fichier | ≤ 200 Mo | `tooLarge` |
| Archive lisible | ZIP valide (répertoire central, CRC) | `notZip` |
| Nombre d'entrées | ≤ 500 | `tooManyFiles` |
| Noms d'entrées | refus de toute entrée absolue (`/…`, `C:…`), avec `..`, `\`, caractère nul ou de contrôle, y compris hors manifeste | `unsafePath` |
| Taille décompressée | ≤ 25 Mo par image, ≤ 1 Mo pour manifeste et decklist, ≤ 400 Mo au total ; taille réelle contrôlée **pendant** la décompression (pas seulement la taille déclarée) | `tooLarge` |
| Manifeste | présent, JSON objet, `format == proxyforge-deck`, `version` entier | `notProxyforge` |
| Version | `version ≤ 1` | `tooRecent(version)` |
| Jeu | `GameId` connu | `unknownGame(nom)` |
| Decklist | fichier présent, UTF-8 valide | `notProxyforge` |
| Designs | champs requis présents et typés ; nom non vide, sans `[` ni `]`, ≤ 80 caractères ; noms uniques sans casse | `invalidManifest` |
| Lien decklist ↔ manifeste | chaque `[perso: nom]` de la decklist a son design dans le manifeste | `missingDesign(noms)` |
| Fichiers d'images | présents dans le ZIP | `missingImage(nom du design)` |
| Images | PNG ou JPEG reconnus à l'en-tête, ≤ 6000 px de côté, décodables ; ratio 63:88 à ±1 % | `badImage(nom du design)` |

Les entrées non référencées (`__MACOSX/`, `.DS_Store`, …) sont **ignorées**
(un client peut avoir rouvert et recompressé le ZIP), mais le contrôle des
noms dangereux s'applique à **toutes** les entrées. Les noms d'entrées ne
servent **jamais** de chemin d'écriture : les images importées passent par
`DesignStore`, qui génère ses propres ids.

Les images acceptées sont **décodées puis réencodées en PNG** par l'app
(comme `cropDesignPng`) : seuls les pixels passent, pas les métadonnées.

## Import : plan puis application

1. **Lire** (`decodeDeckArchive`) → `DeckArchive` (jeu, decklist, designs
   avec leurs octets) ou une erreur.
2. **Planifier** (`planDeckImport`, pur) contre la bibliothèque actuelle :
   pour chaque design du ZIP,
   - nom absent de Mes designs (sans casse) → **ajouter** ;
   - nom présent, même identité **et** mêmes pixels → **réutiliser** (aucun
     dialogue) ;
   - sinon → **conflit** (dialogue E6).
3. **Résoudre** chaque conflit (choix de Matéo) :
   - **Renommer** : nouveau nom non vide, sans crochets, libre dans Mes
     designs et parmi les autres designs importés ; proposé « Nom 2 »,
     « Nom 3 »… (convention de `DesignLibrary.uniqueName`) ; la decklist est réécrite (`[perso: ancien]` →
     `[perso: nouveau]`, `rewriteDesignName` de `decklist_rewriter.dart`) ;
   - **Remplacer** : mon design garde son nom, prend l'identité, la carte et
     les images du ZIP ;
   - **Garder le mien** : seulement si mon design est sur la même identité ;
     rien n'est écrit pour ce design.
   - **Annuler** : rien n'est écrit, l'accueil reste tel quel.
4. **Appliquer** (`applyDeckImport`) : écrit les designs (ajouts,
   remplacements), puis renvoie le jeu et la decklist finale. L'app bascule
   sur le jeu, charge la decklist et lance la résolution (Aperçu).

Écriture partielle : si une écriture échoue au milieu (disque plein,
quota du navigateur), les designs déjà ajoutés par cet import sont retirés
et l'erreur est montrée. *(À confirmer en P5 : `DesignStore` n'a pas de
transaction ; on compense par suppression.)*

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| `GameId` | jeu du manifeste | les 5 jeux | écrit / lu par `name` ; le ZIP fait basculer le jeu courant | AC-2, AC-6 |
| `GameId` | jeu du manifeste | inconnu (jeu futur, faute de frappe) | refus `unknownGame` | AC-5 |
| Design | `backPath` | `null` / verso perso | `back: null` / `designs/<id>-back.png` | AC-3 |
| Ligne de decklist | recto `[perso:]` / dos d'une paire `[perso:]` (FT-113) / section `// Jetons` | | les trois exportés et réimportés | AC-3 |
| Ligne de decklist | `[perso: nom]` sans design lié (manquant chez l'exportateur) | | gardée telle quelle dans la decklist, pas dans le manifeste → **refus `missingDesign` à l'import** ; à l'export, refus `missingDesigns(noms)` (on ne produit pas un ZIP inimportable) | AC-5 |
| Image | PNG / JPEG / autre | | PNG, JPEG acceptés ; autre refusé | AC-5 |
| Conflit | renommer / remplacer / garder le mien / annuler | | voir « Import » | AC-7 |
| Version | `< 1`, `1`, `> 1`, absente | | `1` lue ; `> 1` → `tooRecent` ; absente ou `< 1` → `notProxyforge` | AC-5 |

## Persistance / offline

| Flux | Stockage | Succès | Échec | Notes |
|------|----------|--------|-------|-------|
| Import desktop | `FileDesignStore` (dossier support) | designs ajoutés, index à jour | rien écrit (validation) ; compensation si écriture partielle | |
| Import web | `WebDesignStore` (`/support/designs/`, persisté navigateur) | idem | idem, quota navigateur compris | |
| Export desktop | fichier choisi par l'utilisateur (fenêtre d'enregistrement) | ZIP écrit | erreur montrée | |
| Export web | téléchargement navigateur | ZIP téléchargé | erreur montrée | même mécanisme que « Télécharger en .txt » |

Aucun réseau : export et import se font hors ligne. La résolution des cartes
après l'import (Scryfall, TCGdex, …) suit le flux normal.

## Critères d'acceptation

- [ ] AC-1 : `encodeDeckArchive` produit un ZIP v1 conforme (manifeste,
  decklist identique au texte de « Copier la decklist », une image par face
  perso utilisée, aucun design non utilisé).
- [ ] AC-2 : Aller-retour domaine : un deck exporté depuis le stockage
  **web** (`WebDesignStore`) et importé dans le stockage **desktop**
  (`FileDesignStore`) donne la même decklist et les mêmes pixels pour chaque
  image, dans les cinq jeux.
- [ ] AC-3 : Couvre la carte simple, la double face recto + verso perso, le
  dos perso d'une paire de jetons (FT-113) et un jeton sous `// Jetons`.
- [ ] AC-4 : Un deck sans design perso s'exporte (manifeste + decklist) et
  s'importe.
- [ ] AC-5 : Chaque contrôle du tableau « donnée non fiable » rejette son cas
  avec l'erreur typée, et **aucune écriture** n'a lieu (store espion).
- [ ] AC-6 : Le plan d'import classe ajout / réutilisation / conflit ; jeu
  du ZIP renvoyé.
- [ ] AC-7 : Les quatre résolutions de conflit (renommer avec réécriture de
  la decklist, remplacer, garder le mien, annuler) donnent l'état attendu ;
  « garder le mien » refusé sur une autre identité.
- [ ] AC-8 (UI, après maquette) : bouton d'export (web, desktop), dépôt et
  « Choisir un fichier… » d'un `.zip` (desktop, web), dialogue de conflit,
  erreurs, arrivée dans l'Aperçu avec avis — conformes au contrat UI.
- [ ] AC-9 : Essai réel par Matéo : deck avec designs perso exporté depuis
  le site web, importé dans l'app desktop macOS → même decklist, mêmes
  images, impression OK.

## Spécification technique

### Fichiers impactés (domaine, prévision)

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| 1–5 | domain | `lib/features/forge/domain/deck_archive/deck_archive.dart` | Nouveau : modèle `DeckArchive`, `DeckArchiveError`, limites |
| 1 | data (pur, sans `dart:io`) | `lib/features/forge/data/deck_archive_codec.dart` | Nouveau : `encodeDeckArchive` / `decodeDeckArchive` (paquet `archive`) |
| 1, 6–7 | domain | `lib/features/forge/domain/deck_archive/deck_import.dart` | Nouveau : `collectDeckArchive` (export), `planDeckImport`, `proposedName`, `resolutionErrors`, `applyDeckImport` (compensation par retrait des ajouts) |
| 7 | domain port | `lib/features/forge/domain/ports/design_store.dart` | Étendu : ajout d'un design depuis des octets PNG déjà cadrés (`addImported`) et remplacement depuis octets |
| 7 | data | `lib/features/forge/data/design_codec.dart`, `file_design_store.dart`, `web/web_design_store.dart` | `readImage`, `addPng`, `replaceWithPng` (PNG déjà vérifiés et réencodés par le codec) ; `writeFile` en `.part` puis renommé sur disque |
| — | build | `pubspec.yaml` | `archive: ^4.2.0` en dépendance directe (accordé) |
| 8 | presentation | à définir après la maquette | — |

## Précédents réutilisés

| Mécanisme | Précédent | Réutilisé tel quel / étendu / aucun |
|-----------|-----------|--------------------------------------|
| Texte de la decklist exportée | bouton « Copier la decklist » (`presentation/widgets/preview_view.dart` `_copy` : `state.input.text`) | tel quel |
| Renommage d'un suffixe `[perso:]` | `domain/decklist_rewriter.dart` (`rewriteDesignName`) ; comparaison sans casse `DesignLibrary.normalize` | tel quel |
| Index et images de Mes designs | `data/design_codec.dart` (`DesignStoreCore`, `measureImageBytes`, `cropDesignPng`) | étendu (ajout depuis octets) |
| Liaison decklist ↔ designs | `domain/design_binding.dart` (`bindDesigns`) | tel quel, après l'import |
| Dépôt de fichier | `desktop_drop` (accueil desktop), `lib/app/web_drop_resolver.dart` | étendu à `.zip` (après maquette) |

## Scénarios BDD de cadrage (domaine)

```gherkin
Feature: Export / import d'un deck en ZIP

  Scenario: AC-1 - Export d'un deck avec designs perso
    Given un deck Magic avec « Sol Ring doré » sur Sol Ring et une ligne sans design
    When j'exporte le deck
    Then le ZIP contient manifest.json (format proxyforge-deck, version 1, game magic)
    And decklist.txt est le texte de « Copier la decklist »
    And designs/ contient une seule image, celle de « Sol Ring doré »

  Scenario: AC-2 - Aller-retour web vers desktop
    Given un deck exporté depuis le stockage web avec trois designs perso
    When je l'importe dans un stockage desktop vide
    Then la decklist importée est identique octet pour octet
    And chaque design a le même nom, la même carte et les mêmes pixels

  Scenario: AC-3 - Double face et jetons
    Given « Tolvada nuit » avec recto et verso perso, et un jeton perso au dos d'une paire
    When j'exporte puis réimporte
    Then le verso perso et le dos de la paire sont retrouvés

  Scenario: AC-4 - Deck sans design perso
    Given un deck sans aucun [perso:]
    When j'exporte puis réimporte
    Then le ZIP ne contient que manifest.json et decklist.txt
    And l'import renvoie la decklist et le jeu sans toucher à Mes designs

  Scenario Outline: AC-5 - ZIP refusé sans rien écrire
    Given un ZIP <défaut>
    When je le lis
    Then l'erreur est <erreur>
    And Mes designs n'a reçu aucune écriture

    Examples:
      | défaut                                   | erreur          |
      | qui n'est pas un ZIP                     | notZip          |
      | sans manifest.json                       | notProxyforge   |
      | de version 2                             | tooRecent(2)    |
      | de jeu « onepiece »                      | unknownGame     |
      | avec une entrée ../../evil.png           | unsafePath      |
      | avec 501 entrées                         | tooManyFiles    |
      | avec une image de 30 Mo décompressés     | tooLarge        |
      | dont l'image de « Or » manque            | missingImage    |
      | dont l'image de « Or » est un GIF        | badImage        |
      | dont la decklist cite [perso: X] absent  | missingDesign   |

  Scenario: AC-6 - Plan d'import
    Given Mes designs contient « Or » (même carte, même image) et « Argent » (autre image)
    And le ZIP contient « Or », « Argent » et « Bronze »
    When je planifie l'import
    Then « Or » est réutilisé, « Argent » est en conflit, « Bronze » est ajouté

  Scenario: AC-7 - Renommer en conflit
    Given le conflit sur « Argent »
    When je choisis Renommer en « Argent (2) »
    Then Mes designs contient « Argent » (le mien) et « Argent (2) » (celui du ZIP)
    And la decklist importée porte [perso: Argent (2)]
```

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `data/deck_archive_codec.dart` | domaine | `test/features/forge/data/deck_archive_codec_test.dart` | AC-1, AC-4, AC-5 (chaque ligne du tableau) |
| `domain/deck_archive/deck_import_plan.dart` | domaine | `test/features/forge/domain/deck_import_plan_test.dart` | AC-6, AC-7 |
| `data/design_codec.dart` | domaine | `test/features/forge/data/design_codec_test.dart` (existant) | ajout depuis octets, réencodage |
| bout en bout domaine | domaine | `test/features/forge/deck_archive_roundtrip_test.dart` | AC-2, AC-3 (web → desktop, 5 jeux) |

## Points tranchés (Matéo, 2026-12-11, propositions validées)

1. **Jeu différent du jeu courant** : bascule automatique, signalée dans
   l'avis d'import.
2. **`[perso: nom]` sans design** : l'import refuse tout le ZIP
   (`missingDesign`) ; l'export refuse aussi (`missingDesigns`), avec la
   liste des noms, pour ne jamais produire un ZIP inimportable.
3. **Limites** : 200 Mo par ZIP, 500 entrées, 25 Mo décompressés par image,
   1 Mo pour manifeste et decklist, 400 Mo décompressés au total, 6000 px de
   côté.

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-12-11 | Conflit de noms résolu automatiquement (recommandation) | Dialogue Renommer / Remplacer / Garder le mien (Matéo) | spec, prompt de maquette |
| 2026-12-11 (P3) | Nom proposé « Nom (2) » | « Nom 2 », convention existante de `DesignLibrary.uniqueName` (précédent) | spec, prompt de maquette |
| 2026-12-11 (P3) | Images nommées `designs/<id>-…` | `designs/<n>-…` (rang dans le manifeste) : l'id interne de Mes designs ne sort pas de la machine | spec, tests AC-1 |
| 2026-12-11 (P3) | Garde FT-095 AC-7 : aucun « zip » dans `lib/`, pas d'`archive` dans `pubspec.yaml` | Garde resserrée (`test/features/forge/zip_removed_test.dart`) : « zip » et `package:archive/` permis seulement dans `domain/deck_archive/` et `data/deck_archive_codec.dart` ; la sortie ZIP d'images ne revient toujours pas. Conséquence directe de l'accord de Matéo pour `archive`. Les fichiers d'interface FT-121 (libellés « .zip », dépôt) devront être ajoutés à la liste au P5 de l'UI. | test FT-095, spec |

## Avancement

| Date | Étape | Preuve |
|------|-------|--------|
| 2026-12-11 | P3/P4 : 47 tests rouges (1b6bd15) | `flutter test` : `+2510 -50`, dont les tests FT-121 et les 2 gardes FT-095 AC-7 (resserrées dans le même commit) |
| 2026-12-11 | P5 domaine : AC-1 à AC-7 verts | voir « Validation finale » ; UI (AC-8) et essai réel (AC-9) restent |

Remarque P5 : la décompression passe par `ZipDirectory` + `Inflate.stream` vers
une sortie bornée, jamais par `ZipDecoder` (qui décompresse sans limite les
entrées marquées lien symbolique) ni par le décodeur zlib natif (qui
accumule tout avant d'écrire). Un ZIP vide est `notZip`. Le chiffrement et
les compressions autres que « stocké » et « deflate » sont refusés
(`notZip`). Les remplacements sont écrits après tous les ajouts ; en cas
d'échec, seuls les ajouts de l'import sont retirés (un remplacement déjà
écrit reste : `DesignStore` n'a pas de transaction).

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| | | | |

## Validation finale / preuves

- [x] `dart format .` — domaine, 2026-12-11 : `dart format --set-exit-if-changed lib test` → 0
- [x] `flutter analyze` — domaine, 2026-12-11 : `175 issues found`, toutes `info`, autant que `main` (ff0d64c) ; aucune dans les fichiers FT-121
- [x] `flutter test` — domaine, 2026-12-11 : `00:52 +2561: All tests passed!` (dont 48 FT-121 ; « AC-7 Kill » de `process_upscale_runner_test.dart`, signalé rouge sur main, est passé sur ce run)
- [ ] Design canonique figé
- [ ] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| | | | |

## Hors scope

Mobile (export et import) ; ancienne sortie ZIP d'images (FT-095) ; images
d'origine non cadrées ; réglages d'impression dans le ZIP ; envoi par mail
ou par lien ; recadrage à l'import ; mention légale de l'accueil.

## Artefacts temporaires

- `refs/export-deck/` : prompt de maquette, maquette reçue, preuves de QA.
- `plans/export-deck/` : gitignored.
