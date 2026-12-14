---
id: FT-121
title: "Exporter un deck complet en ZIP (decklist + designs perso) et le réimporter d'un geste"
status: done
priority: high
assigned_to: "Matéo"
assigned_agent: "claude"
depends_on: [FT-077, FT-113, EN-005, EN-006]
evolves: "FT-077"
created: 2026-12-11
updated: 2026-12-14
started: 2026-12-11
completed: 2026-12-13
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-121 : Exporter un deck complet en ZIP et le réimporter d'un geste

> **Domaine figé (P2), validé par Matéo le 2026-12-11** (« Oui, valide
> tout ») : format, lecture / écriture, validation, plan d'import. La partie
> écran est **figée le 2026-12-11** sur la maquette Claude Design rendue par
> Matéo (`refs/export-deck/maquette/`), avec trois arbitrages de Matéo
> (menu « Exporter » comme dessiné, export refusé avec « Retirer le design »
> seulement, date de création au lieu de « utilisé dans N decks »).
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
| 3 | UX / maquette | `refs/export-deck/maquette/` (figée le 2026-12-11) + `refs/maquette/` (charte Forge) | Selon le contrat UI ci-dessous |
| 4 | Refs temporaires | `refs/export-deck/PROMPT-CLAUDE-DESIGN-export-deck.md` (supprimé à la clôture, 2026-12-14 ; dans l'historique git) | Support de chantier |

## Référence design canonique (si UI)

Export Claude Design du 2026-12-11 (`~/Downloads/proxyforge-export-deck.zip`),
rangé dans `refs/export-deck/maquette/` : `proxyforge-export-deck.html`
(écrans E1a à E8, sombre et clair), `proxyforge-export-deck.md` (sa
spécification d'interface) et `agrandir-img/` (copies identiques à celles de
`refs/maquette/`). Charte : `refs/maquette/forge-1-charte.dc.html`, inchangée.
Ce qui fait foi : le `.md` et le source HTML (copy, dimensions), corrigés par
le contrat ci-dessous ; la note « non contrôlée par capture d'écran » de la
maquette rend la position exacte des menus et dialogues indicative.

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| Menu « Exporter » | desktop 960 × 680 (Aperçu E1a, Terminé E1b), web 1280 (Terminé E1c) | E1a–E1c, E8 | structure, copy, états |
| Export en cours / fait | desktop, web | E2a–E2c | copy, états |
| Export refusé | desktop (le web reprend) | E7d, **sans** « Importer l'image… » | copy, bandeau |
| Dépôt d'un fichier | desktop et web : carte Decklist de l'accueil | E4a (cible = carte entière), E3a/E3b pour la copy | copy, survol |
| Téléphone (web 375) | web étroit | E4b, E4c — **non fait dans FT-121** | sous 720 px le web affiche les écrans mobiles (`WebLayoutSwitch`), hors chantier ; voir Registre des dettes |
| Lecture du ZIP | desktop, web | E5a, E5d, E4c | copy, barre 3 px |
| Arrivée dans l'Aperçu | desktop, web | E5b, E5c | bandeau vert |
| Conflit de noms | desktop (le web reprend) | E6a–E6d, sous-ligne « créé le … » | structure, copy, validation |
| Erreurs d'import | desktop E7a, web E7b | E7a–E7c | copy |

**Écart assumé avec la maquette (E3a) :** depuis FT-107, l'accueil desktop
est la même carte « Decklist » que le web (`WebHomeView`). Le dépôt suit
donc le traitement web (E4a) sur les deux plateformes : en-tête « ou
déposez un .txt ou un deck .zip », la carte entière comme cible.

## Contrat UI / copy / responsive (si UI)

Vouvoiement, apostrophes typographiques comme le reste de l'app. `N` suit
le deck (`1 design perso`, `3 designs perso` ; `1 carte`, `24 cartes`).

### Menu « Exporter » (E1, E2, E8)

| Élément | Copy figée | Notes |
|---------|------------|-------|
| Bouton | « Exporter » + chevron | remplace « Copier la decklist » au même endroit : pied de l'Aperçu desktop (h 40), ligne de la decklist de Terminé desktop et web (h 32). États : repos, survol, ouvert (inversé encre / papier), en cours, désactivé (aucun deck). Pas sur mobile. |
| Infobulle | « Copier la decklist, l’enregistrer en .txt ou exporter le deck complet (.zip). » | |
| Entrée 1 | « Copier la decklist » / « Dans le presse-papiers, avec vos choix d’artworks. » | même effet qu'aujourd'hui, y compris « Copié » |
| Entrée 2 | desktop « Enregistrer la decklist (.txt)… », web « Télécharger la decklist (.txt) » / « Le texte seul, sans les images. » | **nouveau** sur les deux : desktop, fenêtre d'enregistrement ; web, téléchargement. (Le bouton web « Télécharger en .txt » de la maquette Forge n'a jamais été codé.) Pas de message après coup. |
| Entrée 3 | desktop « Exporter le deck (.zip)… », web « Exporter le deck (.zip) » / « La decklist et les images de vos N designs perso, en un seul fichier à déposer dans proxyforge. » ; sans design perso : « La decklist, en un seul fichier à déposer dans proxyforge. » | largeur du menu 340, titre en 700 + ligne d'explication |
| En cours | « Export en cours… » + indicateur, bouton désactivé | |
| Fait, desktop | « Deck exporté : <nom>.zip · N cartes · N designs perso · 4,2 Mo » + `revealLabel` (« Révéler dans le Finder » / « Révéler dans l’Explorateur ») | segment « designs perso » omis s'il n'y en a pas ; fenêtre d'enregistrement annulée : rien |
| Fait, web | « Deck téléchargé : <nom>.zip · N cartes · N designs perso · 4,2 Mo » | |
| Nom du fichier | `<nom de base>.zip` / `.txt`, même nom de base que le PDF | `decklist.zip` pour une decklist collée (nom de base existant) ; un deck importé garde le nom de son ZIP |

### Export refusé (E7d)

Bandeau d'erreur dans l'Aperçu : « Export impossible. Le design « Sol Ring
doré » n’est plus dans Mes designs : réimportez son image ou retirez-le de la
carte, puis exportez à nouveau. » ; plusieurs : « Les designs « A » et « B »
ne sont plus dans Mes designs : … ». Une seule action, **« Retirer le
design »** (« Retirer les designs » s'il y en a plusieurs) : retire les
suffixes `[perso: …]` concernés de la decklist (`rewriteDesignName`, `to:
null`). « Importer l’image… » n'est **pas** fait (arbitrage de Matéo) : le
geste habituel de l'Aperçu (déposer l'image sur la tuile) suffit.

### Dépôt et lecture (E3–E5)

| Élément | Copy figée | Notes |
|---------|------------|-------|
| En-tête de la carte Decklist | « ou déposez un .txt ou un deck .zip » (Yu-Gi-Oh! : « ou déposez un .ydk ou un deck .zip ») | desktop et web |
| Aide du champ, téléphone | « Une carte par ligne, ou un deck .zip. » | web étroit ; pas de glisser-déposer |
| Survol avec un fichier | « Déposez le fichier pour l’ouvrir » / « .txt : une decklist · .zip : un deck complet, avec ses designs perso » | fond `sf2`, filet 2 px couleur texte, pas d'accent |
| « Choisir un fichier… » | accepte `.txt`, `.ydk` et `.zip` | |
| Lecture | « Lecture de <fichier>.zip… » / « Vérification des images · N designs perso » + « Annuler » | barre 3 px en accent en bas de la carte ; « Annuler » abandonne sans rien écrire |
| Arrivée (E5b) | « Deck importé : N designs perso ajoutés à Mes designs. » + « Voir Mes designs » + fermer | bandeau vert au-dessus du pied de l'Aperçu ; avec remplacements : « … ajoutés à Mes designs, N remplacés. » ; rien d'ajouté ni de remplacé : « Deck importé. » |
| Bascule de jeu (E5c) | « Deck importé. Jeu : Pokémon (vous étiez sur Magic). N design perso ajouté à Mes designs. » | accent du nouveau jeu |

### Conflit de noms (E6)

| Élément | Copy figée |
|---------|------------|
| Titre, un conflit | « Ce nom de design existe déjà » |
| Texte, un conflit | « Le deck importé contient un design « X », et Mes designs en a déjà un du même nom, avec une autre image. » |
| Vignettes | « Le mien » / « Mes designs · créé le 04/11/2026 » (**date de création**, arbitrage de Matéo) — « Celui du deck importé » / la carte (« Sol Ring (C17) 223 ») |
| Choix 1 (présélectionné) | « Renommer le design importé » / « Les deux designs restent dans Mes designs. » ; champ prérempli par `proposedName` ; dessous « La decklist importée suivra : [perso: X 2] » |
| Choix 2 | « Remplacer le mien » / « Vos autres decks qui utilisent « X » afficheront la nouvelle image. » |
| Choix 3 | « Garder le mien » / « Le deck importé utilisera votre design ; l’image du ZIP n’est pas ajoutée. » ; autre carte : désactivé, barré, « Impossible : votre design est sur une autre carte (Island). » |
| Validation | vide : « Donnez un nom au design. » ; pris : « « X » existe déjà dans Mes designs. » (champ en erreur, « Importer le deck » désactivé) ; crochet : « Un nom de design ne peut pas contenir [ ni ]. » |
| Plusieurs conflits | titre « N noms de designs existent déjà » ; texte « Ces designs existent déjà dans Mes designs, avec une autre image. À gauche le vôtre, à droite celui du deck importé. » ; ligne « Appliquer à tous » (Renommer, Remplacer, Garder le mien) ; une ligne par design avec segmenté à trois positions ; pied « N conflits · rien n’est écrit avant « Importer le deck ». » |
| Boutons | « Annuler l’import » (secondaire, n'écrit rien) — « Importer le deck » (principal) |

### Erreurs d'import (E7a–E7c)

Desktop : bloc d'erreur sous le champ, nom du fichier dans le titre ; web :
ligne d'erreur dans la carte Decklist. Chaque message finit par « Rien n’a
été modifié. ». Sur le web, « mettez l’app à jour » devient « rechargez la
page pour la mettre à jour ».

| `DeckArchiveError` | Titre | Message |
|--------------------|-------|---------|
| `notZip`, `notProxyforge`, `invalidManifest` | Fichier non reconnu | Ce fichier n’est pas un deck proxyforge. Déposez un .zip exporté depuis proxyforge, ou une decklist .txt. |
| `tooRecent` | Version trop récente | Ce deck vient d’une version plus récente de proxyforge : mettez l’app à jour, puis déposez-le à nouveau. |
| `missingImage`, `badImage`, `missingDesign` | Image manquante | L’image du design « Tolvada nuit » (verso) est absente ou illisible dans le ZIP. Demandez un nouvel export à l’auteur du deck. (« (verso) » seulement pour la 2ᵉ face) |
| `tooLarge`, `tooManyFiles`, `unsafePath` | ZIP refusé | Ce ZIP est trop volumineux ou contient des fichiers inattendus : il n’a pas été ouvert. Demandez un nouvel export à l’auteur du deck. |
| `unknownGame` | Jeu inconnu | Ce deck est pour un jeu que cette version de proxyforge ne connaît pas. Mettez l’app à jour, puis déposez-le à nouveau. |
| écriture dans Mes designs impossible (disque, quota du navigateur) — **ajout**, absent de la maquette | Import impossible | Les designs n’ont pas pu être enregistrés dans Mes designs. Rien n’a été modifié. |

### Copy interdite

| Libellé à proscrire | Pourquoi | Libellé retenu |
|---------------------|----------|----------------|
| « utilisé dans N decks » | l'app ne garde pas la liste des decks | « créé le JJ/MM/AAAA » |
| « Importer l’image… » (export refusé) | arbitrage de Matéo | « Retirer le design » seul |
| tout texte de `DeckArchiveException.detail` | technique | messages du tableau ci-dessus |

## Invariants de cohérence (si UI)

- Aucune écriture dans Mes designs avant « Importer le deck » ou, sans
  conflit, avant la fin de la lecture ; « Annuler » et toute erreur laissent
  l'accueil (texte, jeu) et Mes designs intacts.
- Le décodage (`decodeDeckArchive`) tourne hors du fil de l'interface sur
  desktop (`Isolate.run`) ; sur le web, comme le recadrage des designs, sur
  le fil principal (accepté, EN-005).
- Après l'import, la decklist chargée est `DeckImportResult.decklist` ; elle
  est traitée comme une decklist déposée (nom de base = nom du ZIP).
- L'export lit la decklist que copie « Copier la decklist » et le jeu
  courant ; le menu est désactivé s'il n'y a pas de deck.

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

- [x] AC-1 : `encodeDeckArchive` produit un ZIP v1 conforme (manifeste,
  decklist identique au texte de « Copier la decklist », une image par face
  perso utilisée, aucun design non utilisé).
- [x] AC-2 : Aller-retour domaine : un deck exporté depuis le stockage
  **web** (`WebDesignStore`) et importé dans le stockage **desktop**
  (`FileDesignStore`) donne la même decklist et les mêmes pixels pour chaque
  image, dans les cinq jeux.
- [x] AC-3 : Couvre la carte simple, la double face recto + verso perso, le
  dos perso d'une paire de jetons (FT-113) et un jeton sous `// Jetons`.
- [x] AC-4 : Un deck sans design perso s'exporte (manifeste + decklist) et
  s'importe.
- [x] AC-5 : Chaque contrôle du tableau « donnée non fiable » rejette son cas
  avec l'erreur typée, et **aucune écriture** n'a lieu (store espion).
- [x] AC-6 : Le plan d'import classe ajout / réutilisation / conflit ; jeu
  du ZIP renvoyé.
- [x] AC-7 : Les quatre résolutions de conflit (renommer avec réécriture de
  la decklist, remplacer, garder le mien, annuler) donnent l'état attendu ;
  « garder le mien » refusé sur une autre identité.
- [x] AC-8 : Menu « Exporter » (Aperçu desktop, Terminé desktop et web) :
  trois entrées, « Copier la decklist » inchangée, `.txt` enregistré
  (desktop) ou téléchargé (web), `.zip` enregistré ou téléchargé, états en
  cours / fait / désactivé — conformes au contrat UI.
- [x] AC-9 : Export refusé : bandeau qui nomme les designs absents,
  « Retirer le design » retire leurs suffixes de la decklist.
- [x] AC-10 : Dépôt d'un `.zip` sur la carte Decklist et « Choisir un
  fichier… » (desktop, web) : lecture, puis Aperçu ouvert sur le jeu du
  ZIP avec le bandeau d'import (et la bascule de jeu le cas échéant) ; un
  `.txt` déposé garde son comportement.
- [x] AC-11 : Dialogue de conflit (un, plusieurs, autre carte, validation
  du nom, « Appliquer à tous », « Annuler l'import » sans écriture).
- [x] AC-12 : Les cinq erreurs d'import, avec leurs variantes web, et
  « Rien n'a été modifié. ».
- [x] AC-13 : Essai réel par Matéo : deck avec designs perso exporté depuis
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
| 1, 12 | domain | `domain/deck_archive/deck_archive.dart` | `DeckArchiveException.back` : l'image en défaut est le verso (« (verso) ») |
| 8–12 | presentation | `presentation/cubit/forge_cubit.dart`, `forge_state.dart` | export (collecte, encodage, enregistrement / téléchargement), import (lecture, plan, conflits, application, chargement et Aperçu), bandeaux |
| 8 | presentation | `presentation/widgets/export_menu.dart` (nouveau), `preview_view.dart`, `done_view.dart` | menu « Exporter » à la place de « Copier la decklist » |
| 10 | presentation | `presentation/web/web_home_view.dart`, `presentation/game_copy.dart`, `presentation/web/web_formats.dart` | dépôt d'un `.zip` (octets, pas texte), survol, lecture, erreurs |
| 11 | presentation | `presentation/widgets/deck_conflict_dialog.dart` (nouveau) | dialogue de conflit |
| 8–12 | presentation | `presentation/formats.dart` | copy du contrat |
| 8, 10 | data | `data/file_picker_pickers.dart`, `data/web/web_pickers.dart`, `domain/ports/pickers.dart` | `.zip` accepté ; enregistrement d'un fichier binaire (desktop) ; téléchargement (web) |
| — | test | `test/features/forge/zip_removed_test.dart` | fichiers d'interface FT-121 ajoutés à la liste permise |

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

### Couche présentation

```gherkin
Feature: Menu Exporter, dépôt d'un deck, conflits

  Scenario: AC-8 - Le menu remplace « Copier la decklist »
    Given l'Aperçu desktop d'un deck avec 3 designs perso
    When j'ouvre « Exporter »
    Then je vois « Copier la decklist », « Enregistrer la decklist (.txt)… » et « Exporter le deck (.zip)… »
    And l'explication de la 3ᵉ entrée cite « vos 3 designs perso »
    When je choisis « Exporter le deck (.zip)… » et un emplacement
    Then « Export en cours… » s'affiche puis « Deck exporté : deck-test.zip · … · 3 designs perso · … »

  Scenario: AC-9 - Export refusé
    Given une decklist qui cite [perso: Sol Ring doré] absent de Mes designs
    When je choisis « Exporter le deck (.zip)… »
    Then un bandeau « Export impossible. » nomme « Sol Ring doré » et aucun fichier n'est demandé
    When je clique « Retirer le design »
    Then la decklist ne contient plus [perso: Sol Ring doré]

  Scenario: AC-10 - Déposer un deck .zip
    Given l'accueil en Magic
    When je dépose un deck .zip Pokémon avec 1 design perso nouveau
    Then l'Aperçu s'ouvre en Pokémon avec « Deck importé. Jeu : Pokémon (vous étiez sur Magic). 1 design perso ajouté à Mes designs. »

  Scenario: AC-11 - Conflit, puis annulation
    Given Mes designs contient « Sol Ring doré » avec une autre image
    When je dépose un deck qui contient « Sol Ring doré »
    Then le dialogue « Ce nom de design existe déjà » propose « Sol Ring doré 2 »
    When je clique « Annuler l’import »
    Then Mes designs et l'accueil sont inchangés

  Scenario: AC-12 - ZIP d'une version future
    When je dépose un deck de format version 2
    Then je lis « Version trop récente » et « Rien n’a été modifié. »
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
| 2026-12-11 (UI) | « Copier la decklist » bouton à part ; export à côté | Menu « Exporter » à trois entrées à sa place (maquette, validé par Matéo) ; ajoute l'enregistrement `.txt` sur desktop | contrat UI, AC-8 |
| 2026-12-11 (UI) | « Importer l’image… » dans l'export refusé | Retiré (Matéo) : « Retirer le design » seul | contrat UI, AC-9 |
| 2026-12-11 (UI) | « utilisé dans N decks » | Date de création du design (Matéo) : l'app ne garde pas la liste des decks | contrat UI, AC-11 |
| 2026-12-11 (UI) | Zone de dépôt desktop de la maquette (E3a) | Carte Decklist partagée desktop / web (FT-107), traitement E4a | contrat UI |
| 2026-12-11 (UI, P1) | Web : « Télécharger en .txt » existant rentré dans le menu | Ce bouton n'existe pas dans le code : l'entrée .txt est nouvelle sur le web aussi | contrat UI |
| 2026-12-11 (UI, P1) | Téléphone web (E4b, E4c) dans FT-121 | Hors chantier : sous 720 px, le web est l'interface mobile | dette ci-dessous |
| 2026-12-11 (P3) | Nom proposé « Nom (2) » | « Nom 2 », convention existante de `DesignLibrary.uniqueName` (précédent) | spec, prompt de maquette |
| 2026-12-11 (P3) | Images nommées `designs/<id>-…` | `designs/<n>-…` (rang dans le manifeste) : l'id interne de Mes designs ne sort pas de la machine | spec, tests AC-1 |
| 2026-12-11 (P3) | Garde FT-095 AC-7 : aucun « zip » dans `lib/`, pas d'`archive` dans `pubspec.yaml` | Garde resserrée (`test/features/forge/zip_removed_test.dart`) : « zip » et `package:archive/` permis seulement dans `domain/deck_archive/` et `data/deck_archive_codec.dart` ; la sortie ZIP d'images ne revient toujours pas. Conséquence directe de l'accord de Matéo pour `archive`. Les fichiers d'interface FT-121 (libellés « .zip », dépôt) devront être ajoutés à la liste au P5 de l'UI. | test FT-095, spec |
| 2026-12-11 (P5 UI) | Garde FT-095 : liste de fichiers à étendre aux fichiers d'interface | Règle par ligne : hors des fichiers propres à FT-121 (`domain/deck_archive/`, codec, adaptateurs, port `deck_transfer.dart`, état, copy, menu, dialogue), toute ligne qui parle de ZIP doit parler du deck (`deck`, `archive`, `export`). Vérifié : un fichier sonde « un .zip des images upscalées » fait échouer la garde | test FT-095 |
| 2026-12-11 (P5 UI) | Lecture : « Vérification des images · N designs perso » | « Vérification des images » seul : N n'est connu qu'une fois le ZIP lu, et la lecture n'a pas d'étape intermédiaire visible | contrat UI |
| 2026-12-11 (P5 UI) | Erreur d'import : bloc sous le champ (desktop), ligne dans la carte (web) | Dans la carte Decklist sur les deux, à la place de la ligne d'état : desktop en deux lignes (titre « — fichier », message), web en une (titre en 700, message). La carte est partagée desktop / web (FT-107) | contrat UI |
| 2026-12-11 (P5 UI) | Menu « Exporter » partout | Drapeau `ForgeState.deckTransfer` (codec et enregistrement injectés) : desktop et web ont le menu ; sans eux (mobile, tests à cubit simulé), « Copier la decklist » reste un bouton | cubit, composition roots |
| 2026-12-11 (P5 UI) | Export refusé dans l'Aperçu seulement | Aussi dans Terminé, sous la ligne decklist (même menu, même refus possible) | UI |

## Avancement

| Date | Étape | Preuve |
|------|-------|--------|
| 2026-12-11 | P3/P4 : 47 tests rouges (1b6bd15) | `flutter test` : `+2510 -50`, dont les tests FT-121 et les 2 gardes FT-095 AC-7 (resserrées dans le même commit) |
| 2026-12-11 | P5 domaine : AC-1 à AC-7 verts | voir « Validation finale » ; UI et essai réel restaient |
| 2026-12-11 | P2 UI : maquette rangée et figée (contrat UI, AC-8 à AC-12) | `refs/export-deck/maquette/` |
| 2026-12-11 | P3/P4 UI : 36 tests rouges (fa25a20) — cubit 19, interface 17 | `+0 -19` (cubit), `+1 -17` (interface, le dépôt d'un `.txt` passait déjà) |
| 2026-12-11 | P5 UI : AC-8 à AC-12 verts (commit [NEW] P5 UI) | voir « Validation finale » |
| 2026-12-13 | AC-13 : essai réel web → macOS validé par Matéo | « je valide », 22 h 04 ; non fusionné, non poussé |
| 2026-12-13 | Fusion dans `main` sur le mot de Matéo (« Oui, fusionne ») : merge ff7b057 | sur `main` : format 0, `178 issues found` (infos), `01:00 +2599: All tests passed!` ; non poussé, pas en ligne |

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
| Web étroit (< 720 px, écrans mobiles) : ni menu « Exporter », ni import d'un `.zip` (E4b, E4c) | le web étroit garde « Copier la decklist » et le `.txt` ; le web large et le desktop ont tout | avec le chantier mobile (export / import sur mobile) | |
| | | | |

## Validation finale / preuves

- [x] `dart format .` — domaine, 2026-12-11 : `dart format --set-exit-if-changed lib test` → 0
- [x] `flutter analyze` — domaine, 2026-12-11 : `175 issues found`, toutes `info`, autant que `main` (ff0d64c) ; aucune dans les fichiers FT-121
- [x] `flutter test` — domaine, 2026-12-11 : `00:52 +2561: All tests passed!` (dont 48 FT-121 ; « AC-7 Kill » de `process_upscale_runner_test.dart`, signalé rouge sur main, est passé sur ce run)
- [x] `dart format .` — UI, 2026-12-11 : `dart format --set-exit-if-changed lib test` → 0
- [x] `flutter analyze` — UI, 2026-12-11 : `178 issues found`, toutes `info` ; +3 par rapport à `main` : l'import `material.dart` déprécié des trois nouveaux widgets (`export_menu.dart`, `deck_conflict_dialog.dart`) et du test d'interface, comme dans tous les widgets existants
- [x] `flutter test` — UI, 2026-12-11 : `00:51 +2599: All tests passed!` (dont 36 tests UI FT-121 : cubit 19, interface 17 ; « AC-7 Kill » est passé sur ce run)
- [x] Design canonique figé (f85f69b, `refs/export-deck/maquette/`)
- [x] QA exécutée (automatique)
- [x] Essai réel (AC-13) : validé par Matéo le 2026-12-13, 22 h 04 (« je valide »), version web de la branche (build local, http://localhost:8783) → app macOS de la branche

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-12-11 | GO automatique (format, analyse, suite complète) ; AC-13 à faire par Matéo : deck exporté depuis le web, importé dans l'app macOS → même decklist et mêmes images | aucun | voir le commit [QA] |
| 2026-12-13 | GO de Matéo sur l'essai réel (AC-13, « je valide ») | aucun | 2259f4c |

### Clôture (P7, 2026-12-14)

Spec rangée dans `specs/done/` sur la foi du GO du 2026-12-13 ci-dessus.
Fusionnée dans `main` (ff7b057) et mise en ligne en v0.1.6 (7a063b3, tag
`v0.1.6`). **Non essayés à ce jour** (rien ne les prouve, ils ne sont pas
présentés comme vérifiés) :

- l'export / import sur le site en ligne (https://mateoth.github.io/proxyForge/) :
  l'essai AC-13 a porté sur un build web local de la branche ;
- l'import d'un deck `.zip` dans l'app Windows.

## Hors scope

Mobile (export et import) ; ancienne sortie ZIP d'images (FT-095) ; images
d'origine non cadrées ; réglages d'impression dans le ZIP ; envoi par mail
ou par lien ; recadrage à l'import ; mention légale de l'accueil.

## Artefacts temporaires

- `refs/export-deck/` : prompt de maquette, maquette reçue, preuves de QA.
  Purge P7 (2026-12-14) : prompt supprimé ; la maquette (`maquette/`,
  design canonique) est gardée. Aucune preuve de QA n'y était rangée.
- `plans/export-deck/` : gitignored.
