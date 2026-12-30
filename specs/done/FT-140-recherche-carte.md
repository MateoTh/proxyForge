---
id: FT-140
title: "Ajouter une carte au deck par une recherche, depuis l'accueil"
status: done
priority: medium
assigned_to: "Matéo"
assigned_agent: "claude"
depends_on: [EN-006, FT-105, FT-108, FT-112, FT-114, FT-116, FT-118, FT-119, FT-130, FT-134]
evolves: "FT-105 / FT-107 (bloc Decklist de l'accueil), FT-108 (accueil du téléphone)"
created: 2026-12-30
updated: 2026-12-30
started: 2026-12-30
completed: 2026-12-30
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-140 : Ajouter une carte par une recherche

> **Spec figée le 2026-12-30.** Matéo a validé les huit recommandations
> (« je valide toutes tes questions ») : partout ci-dessous, **R** est la
> décision retenue.
>
> Branche `ft/recherche-carte`, worktree `../proxyforge-recherche-carte`,
> depuis `main` 663272d. Pas de fusion, de push, de tag ni de mise en ligne
> sans le mot de Matéo.
>
> `specs/active/` de `main` contient encore EN-009, FT-130, FT-131 et FT-132,
> déjà fusionnées mais pas rangées (clôture réservée à Matéo). FT-140 est la
> seule spec de ce chantier.

## Contexte

Pour ajouter une carte, il faut aujourd'hui connaître son nom exact et le taper
dans la zone de texte. Matéo veut taper le début du nom, choisir la carte et la
voir arriver dans la decklist.

Le script de référence (`proxyforge.py`) lit un fichier et n'a pas de saisie :
aucun écart de comportement, la recherche n'écrit que du texte que l'analyseur
lit déjà.

## Objectif

Un champ « Chercher une carte » dans le bloc « Decklist » de l'accueil, sur
desktop, web et téléphone, pour les cinq jeux. Choisir une carte ajoute
`1 Nom`, ou un exemplaire à la ligne existante, avec « Annuler ».

## Décisions de Matéo (2026-12-30, ne pas rouvrir)

1. La recherche est dans l'accueil, pas dans le choix des arts.
2. La decklist en texte reste la seule vérité : la recherche y ajoute une
   ligne `1 Nom`, ou un exemplaire à la ligne existante.
3. Pas de choix d'impression ni d'art ici.
4. Desktop, web et téléphone.
5. Hors périmètre : jetons, recherche dans le choix des arts.

## Ce que les essais du 2026-12-30 ont montré

Appels réels, puis les mêmes depuis un navigateur ouvert sur
`https://mateoth.github.io`.

| Jeu | Source (desktop, téléphone) | Début du nom | Source web | Navigateur |
|---|---|---|---|---|
| Magic | Scryfall `/cards/search` | oui, `name:/^…/` | la même | autorisé, images comprises |
| Pokémon | TCGdex `/v2/<langue>/cards` | oui, `name=pika*` | la même | autorisé, images comprises |
| Yu-Gi-Oh! | YGOPRODeck `fname=` | non : partout dans le nom, à trier chez nous | **Yugipedia** | autorisé ; YGOPRODeck y répond mais refuse ses images |
| Lorcana | index LorcanaJSON gardé | sur place | dreamborn.ink | autorisé ; LorcanaJSON refusé |
| Riftbound | catalogue embarqué | sur place | le même | sans réseau |

**Aucun nouvel hôte** : tous sont déjà accordés dans `AGENTS.md`. Sur le web,
Yu-Gi-Oh! ne passe pas par YGOPRODeck, contrairement à ce que dit la demande.

Quatre pièges trouvés :

1. **Une ligne ajoutée « à la fin » peut devenir un jeton.** Après
   `// Jetons`, toute ligne est un jeton. La carte doit aller avant.
2. **Scryfall limite `/cards/search` à 2 requêtes par seconde** (429, puis
   30 s de blocage). L'app espace ses appels de 120 ms, pas de 500.
3. **Certains noms ne se relisent pas** : `1 Unown [K]` est relu `Unown`, car
   l'analyseur retire les crochets de fin (29 noms Pokémon, dont 25 Unown).
4. **46 noms Pokémon sur 4 550 n'ont aucune image** : l'app ne sait pas les
   imprimer, ils finiraient en « introuvable ».

## Questions à Matéo — toutes tranchées le 2026-12-30 (option R)

### Q1 — Début du nom, ou partout dans le nom

| Option | Effet |
|---|---|
| **(a) R — le début du nom** (maquette) | « light » trouve Lightning Bolt ; « bolt » ne le trouve pas. Même règle pour les cinq jeux et partout. |
| (b) Partout dans le nom, les débuts d'abord | « bolt » trouve Lightning Bolt. **Impossible pour Yu-Gi-Oh! sur le web** : la recherche de texte de Yugipedia ne rend rien, seul le début du titre marche. |

Casse, accents et apostrophes sont ignorés : « evoli » trouve « Évoli »,
« lim-dul » trouve « Lim-Dûl ».

- **Magic** : chaque lettre devient sa famille d'accents dans la demande
  (`l[iîï]m-d[uùûü]l`, essayé : 6 cartes).
- **Pokémon** : tri chez nous (Q2). TCGdex distingue les accents :
  « poke » n'y rend rien, « poké » rend 143 impressions.
- **Yu-Gi-Oh!** : YGOPRODeck rend tout, on garde les débuts. « dark » : 431
  cartes reçues, 228 gardées, 98 Ko.
- **Ordre** : le nom exact d'abord ; puis, pour Magic, les plus jouées
  (classement EDHREC de Scryfall) ; ailleurs, l'ordre alphabétique.

### Q2 — Pokémon : une ligne par nom, et la vignette

**R : une ligne par nom**, à partir de la liste complète de TCGdex.

| Option | Effet |
|---|---|
| **(a) R — la liste complète, une fois par session** | 2,4 Mo, 1,3 s à la première recherche ; ensuite plus aucun appel, réponse immédiate. Règle les doublons, les accents et le français (Q3). |
| (b) Une demande par saisie | 20 à 45 Ko à chaque pause. Les accents doivent être tapés justes ; le français demande un appel de plus par carte. |

- **Vignette** : celle de l'impression papier la plus récente qui a une image,
  la même règle que l'app pour une ligne sans extension. Tu vois donc ce qui
  s'imprimera.
- **Aucune image dans aucune impression** (46 noms) : **R, le nom n'est pas
  proposé**, puisqu'il ne s'imprimerait pas.
- **Pokémon Pocket** : exclu, comme aujourd'hui.
- **Même nom, cartes différentes** : `Charizard ex` existe dans plusieurs
  versions. **R, comme la maquette (RC8)** : l'exemplaire va à la ligne
  `3 Charizard ex OBF 125`, qui passe à 4. Une autre version se choisit dans
  « Changer les artworks » ou s'écrit à la main.

### Q3 — La langue

`Foudre` seul n'est pas trouvé par l'app en Magic (Scryfall, essayé), et
Pokémon ne lit que les noms anglais.

**R : on cherche dans la langue préférée des Réglages et en anglais ; la ligne
s'écrit toujours en anglais.**

- Avec le français : « foud » propose « Foudre », suivi de « Lightning Bolt »
  en gris. La ligne écrite est `1 Lightning Bolt`. Elle s'imprime en français,
  puisque la langue préférée l'est.
- Aucun `[fr]` n'est ajouté : la ligne suit les Réglages.
- Le nom gris n'est pas dessiné dans la maquette ; la validation de Q3 tient
  lieu de référence.

| Jeu | Langues cherchées |
|---|---|
| Magic, Pokémon, Lorcana | la préférée et l'anglais |
| Yu-Gi-Oh! | l'anglais ; le français si rien ne correspond (l'app lit déjà les deux) |
| Riftbound | l'anglais, seule langue du catalogue |

Coût : une deuxième liste pour Pokémon (2,1 Mo) et Lorcana (1,7 Mo, puis
gardée sur le disque hors web), seulement si la langue préférée n'est pas
l'anglais.

Autre option : anglais seul. Plus simple, mais un deck français se cherche en
anglais.

### Q4 — La ligne mise en évidence

**R : un fond dessiné derrière le texte**, plus clair, avec le filet d'accent
de 3 px à gauche. Le texte lui-même n'est pas touché : ni le curseur ni la
sélection ne bougent. La zone défile jusqu'à la ligne.

Si tu tapes dans la zone pendant ce temps, **R : la mise en évidence et le
message disparaissent aussitôt**. « Annuler » ne peut donc jamais effacer ce
que tu viens de taper. Même chose si tu choisis un fichier, colles une decklist
ou changes de jeu. Sinon, les deux durent six secondes ; un nouvel ajout
remplace le précédent.

### Q5 — Lorcana au premier lancement

L'index anglais pèse 1,7 Mo et arrive en 0,7 s sur ma connexion (0,4 Mo sur le
web, où il est redemandé à chaque visite).

**R : il se télécharge quand tu touches le champ, pas au lancement.** La liste
montre « Recherche… » le temps qu'il arrive. Sans connexion et sans index
gardé : « Recherche indisponible », avec « Réessayer ». Une fois gardé, la
recherche marche hors connexion.

Autre option : le télécharger dès que Lorcana est choisi, donc aussi pour ceux
qui ne cherchent jamais.

### Q6 — Le web

Les cinq jeux marchent depuis le navigateur (tableau plus haut). Un seul
compromis, **Yu-Gi-Oh!** : Yugipedia n'a pas de petites images (560 Ko
pièce) et demande une requête par seconde au plus. Cinq vignettes prendraient
cinq secondes et bloqueraient la frappe suivante.

**R : pas de vignette pour Yu-Gi-Oh! sur le web**, la carte neutre de la
maquette à la place. Desktop et téléphone les montrent.

Limite : sur le web, une ligne écrite par numéro (`3 46986415`, issue d'un
`.ydk`) n'est pas reconnue comme « déjà dans le deck ». La carte s'ajoute sur
une nouvelle ligne.

### Q7 — La cadence

**R : 250 ms après la dernière frappe, dès deux caractères** (maquette), et :

| Source | Écart minimal entre deux recherches | Leur limite |
|---|---|---|
| Scryfall | 500 ms | 2 par seconde |
| YGOPRODeck | 250 ms | 20 par seconde, une heure de blocage |
| Yugipedia | 1 100 ms | 1 par seconde |
| TCGdex, Lorcana | une liste par session et par langue | non publiée |
| Riftbound | aucun appel | |

- Une seule demande en vol ; la réponse d'une saisie dépassée est ignorée.
- Une saisie déjà cherchée ne repart pas. Si la réponse à « lig » était
  complète, « ligh » se trie sur place.
- **Une tentative, 8 s au plus**, au lieu de trois de 30 s : mieux vaut
  « Réessayer » vite. Après un 429, aucune recherche pendant 30 s.

### Q8 — La place dans l'en-tête (écart de la maquette)

La maquette garde « ou déposez un .txt » sur le web large (RC10). **Mesuré dans
l'app, ça ne tient pas** : le bloc fait 600 px à toutes les largeurs, et la
mention réelle est plus longue, « ou déposez un .txt ou un deck .zip ». Il
resterait environ 120 px pour le champ.

**R : la mention disparaît partout quand le champ est là**, comme à 960 px dans
la maquette. Le champ fait alors 344 px. Le dépôt marche toujours, et le bloc
l'annonce dès qu'un fichier le survole. La mention passe dans l'infobulle de
« Choisir un fichier… ».

Autre option : la garder et réduire le champ à environ 120 px.

## Hiérarchie des sources

1. Cette spec, une fois figée.
2. Décisions de Matéo, puis ses réponses à Q1 à Q8.
3. Maquette `refs/recherche-carte/` (RC1 à RC13 et sa note).
4. `refs/maquette/` (charte Forge) et l'accueil réel (`qa/avant/`).

## Référence design canonique

| Flux / écran | Largeur | Référence | Usage |
|---|---|---|---|
| Bloc Decklist, repos et saisie | 960, 1 280 | RC1, RC1b, RC2, RC3, RC3c | place, tailles, états |
| Après l'ajout | 960 | RC4, RC5 | ligne, message |
| Rien, panne | 960 | RC6, RC7 | copy, place |
| Autre jeu, jeu sans recherche | 960 | RC8, RC9 | source, absence |
| Web large | 1 280 | RC10 | liste (en-tête : Q8) |
| Téléphone, web étroit | 375 | RC11, RC12, RC13 | champ, liste, message |

## Le téléphone : maquette et accueil réel comparés

Captures de l'app à 375 × 844 et 360 × 640 (`qa/avant/telephone-app-*`).

| # | Maquette (RC11 à RC13) | Accueil réel | Retenu |
|---|---|---|---|
| T1 | Barre « logo proxyforge » | Dans l'app : flèche et « Proxies d'un deck ». Le logo n'existe que sur le web étroit | L'app |
| T2 | Lien « Essayer un exemple » | Dans l'app : « Coller ». L'exemple n'existe que sur le web | L'app |
| T3 | Pas de ligne d'état | « 3 lignes, 6 cartes reconnues · Effacer » dès qu'il y a du texte | L'app ; la liste la recouvre |
| T4 | Zone de texte de 96 px au repos (RC13), 118 ailleurs | 118 partout | 118 |
| T5 | Planche portrait figée | La vraie planche, selon les Réglages | L'app |
| T6 | Champ ajouté en haut du bloc | Bloc de 206 px à 262 du haut ; il gagne 53 px | La maquette |
| T7 | Clavier ouvert, le titre a disparu | La page défile ; rien ne l'amène en haut | La maquette : le bloc vient à 8 px sous la barre |
| T8 | Cinq lignes de 52 px | Sur 360 × 640, le clavier n'en laisse voir que deux ou trois (estimation) | La liste s'arrête au-dessus du clavier et défile |

## Contrat UI / copy / responsive

### Champ

| Élément | Contrat |
|---|---|
| Desktop, web large | En-tête du bloc (42), entre « Decklist » et « Choisir un fichier… », 28 de haut, toute la largeur libre (Q8). |
| Téléphone, web étroit | Première ligne du bloc : 40 de haut, marge 6, filet `bd` dessous. |
| Aspect | Fond `bg`, filet `bd` (`fg1` avec le curseur), rayon 0. Loupe 14 `fg3`. Croix quand il y a du texte. |
| Jeu sans recherche | Pas de champ ; l'en-tête d'aujourd'hui, mention comprise. |
| Accessibilité | « Chercher une carte à ajouter » ; ligne en cours et nombre de résultats annoncés. |

### Liste

| Élément | Contrat |
|---|---|
| Place | Sous le champ, sur la largeur du bloc, filet `fg1`, ombre Forge ; par-dessus, sans rien déplacer. |
| Lignes | 5 au plus. 44 (desktop) ou 52 (téléphone). Vignette 26 × 36, nom 14/400, début saisi en gras. |
| Hauteur | Jamais hors de la fenêtre ni sous le clavier : elle se réduit et défile. À 1 280 × 720, l'en-tête finit à 480 : quatre lignes visibles, pas cinq. |
| Ligne en cours | Inversée ; la première par défaut. La souris la change aussi. |
| Déjà présente | « dans le deck · 4 », mono 12. |
| Recherche en cours | « Recherche… » et trois lignes grises. Les résultats précédents ne restent pas. |
| Pied | 32 : touches à gauche (desktop, web large), source à droite. |
| Fermeture | Échap (le texte reste), clic dehors, champ vidé. |

### Après l'ajout

| Élément | Contrat |
|---|---|
| Champ | Vidé, garde le curseur ; la liste se ferme. |
| Ligne | Q4 : fond `sf2`, filet 3 `pr`. |
| Message | `UndoBanner` tel quel, 6 s. Desktop : centré sur le bloc, à 72 du bas. Téléphone : au-dessus du clavier. |

### Copy (AppStrings)

| Où | Français | Anglais |
|---|---|---|
| Champ | Chercher une carte | Search a card |
| En cours | Recherche… | Searching… |
| Présente | dans le deck · {n} | in deck · {n} |
| Touches | parcourir · ajouter · fermer (Entrée, Échap) | browse · add · close (Enter, Esc) |
| Ajout | {carte} ajoutée | {card} added |
| Exemplaire en plus | {carte} : {n} exemplaires | {card}: {n} copies |
| Rien | Aucune carte ne correspond | No card matches |
| Rien, détail | Aucune carte {jeu} ne commence par « {texte} ». Vérifiez l'orthographe ; le nom peut être en anglais. | No {game} card starts with “{text}”. Check the spelling. |
| Panne | Recherche indisponible | Search unavailable |
| Panne, détail | Vérifiez la connexion. Vous pouvez toujours taper ou coller la carte dans la liste. | Check your connection. You can still type or paste the card in the list. |
| Bouton | Réessayer | Retry |

### Copy interdite

« Suggestions », « Résultats », « API », le nom d'une extension ou un numéro
dans la liste.

## Écarts à la maquette

| # | Maquette | Spec | Pourquoi |
|---|---|---|---|
| E1 | La ligne arrive « à la fin de la decklist » | À la fin des cartes, **avant** `// Jetons` | Sinon la carte devient un jeton |
| E2 | Mention « ou déposez un .txt » gardée sur le web large | Q8 | Elle ne tient pas |
| E3 | Titre de 56 px, liste entière à 680 px de haut | Titre de 84 ; liste réduite à la place | L'app réelle |
| E4 | Nom de la carte en gras dans le message, icône au téléphone | `UndoBanner` tel quel | Pas de nouveau composant |
| E5 | RC9 prend Riftbound en exemple | Les cinq jeux ont la recherche | Écart signalé par la demande |
| E6 | RC6 : « le nom peut être en anglais » | Gardé | Vrai avec Q3 |
| E7 | T1 à T5 | L'app | Tableau du téléphone |

## Invariants

- La recherche ne touche qu'une ligne : les autres restent octet pour octet,
  fins de ligne comprises.
- Une carte proposée, une fois écrite, est relue par l'analyseur du jeu avec
  exactement le nom écrit. Sinon elle n'est pas proposée (`Unown [K]`).
- « Annuler » redonne le texte d'avant l'ajout, octet pour octet.
- Une panne de la recherche ne bloque ni la zone de texte, ni le fichier, ni
  les boutons.
- Rien ne part sur le réseau tant que le champ n'est pas touché.

## Variantes de domaine

| Entité | Valeur | Comportement décidé (R) | Preuve |
|---|---|---|---|
| `GameId` | magic, pokemon, lorcana, yugioh, riftbound | Une recherche chacun | AC-1 à AC-5 |
| `GameId` | onePiece | Exclu : jeu reporté (FT-117) | — |
| Recherche du jeu | absente | Pas de champ | AC-12 |
| État | repos, en cours, résultats, rien, panne | RC1, RC2, RC3, RC6, RC7 | AC-7, AC-11 |
| `CardLanguage` préférée | anglais | Une recherche | AC-6 |
| | autre, servie par le jeu | La préférée et l'anglais | AC-6 |
| | autre, non servie par le jeu | L'anglais seul | AC-6 |
| Ligne existante | aucune | Nouvelle ligne `1 Nom` | AC-8 |
| | une | Quantité + 1 ; une ligne sans quantité passe à 2 | AC-9 |
| | plusieurs | La première ; « dans le deck » compte tout | AC-9 |
| | dans `// Jetons`, ou ligne paire | Ignorée | AC-9 |
| Carte Magic à deux faces | `A // B` | Nom complet écrit ; reconnue aussi sous `A` | AC-1, AC-9 |
| Cartes Magic sans papier, jetons, séries d'art | | Exclues (`game:paper -is:extra`) | AC-1 |
| Yu-Gi-Oh! | Token, Skill Card | Exclus | AC-3 |
| Riftbound | jeton | Exclu | AC-5 |
| `DecklistInput` | rien, collée, fichier | Un fichier garde son nom | AC-8 |
| `ForgePhase` | idle | Champ actif | AC-7 |
| | failed | Champ actif ; un ajout referme l'erreur, comme une frappe | AC-8 |

## Persistance / offline

| Flux | Stockage | Hors connexion |
|---|---|---|
| Lorcana (desktop, téléphone) | L'index existant sur disque | Marche dès le premier téléchargement |
| Riftbound | Catalogue embarqué | Marche toujours |
| Pokémon, Magic, Yu-Gi-Oh! | Mémoire de la session | « Recherche indisponible » |
| Vignettes Yu-Gi-Oh! (desktop, téléphone) | `KeptImageStore` existant | Règle « une seule fois » gardée |
| Texte cherché | Jamais enregistré | — |

## Aperçu de la carte en cours (RC14) — figé le 2026-12-30

Matéo, à l'essai sur macOS : la recherche fonctionne ; il voudrait voir la
carte en grand, texte lisible, au survol ou quand les flèches la choisissent,
pour être sûr de la bonne carte avant de valider. **Matéo a validé RC14 et ce
contrat** (« Oui, code-le » : desktop et web large, cinq jeux).

Référence : `refs/recherche-carte/apercu/` (RC14 à 1 280, RC14b à 960).

| Élément | Contrat |
|---|---|
| Quand | La carte de la ligne en cours, souris ou flèches. La première ligne l'est dès l'arrivée des résultats : c'est elle qu'Entrée ajoute. |
| Place | À droite de la liste, à 12, bas aligné sur celui d'une liste de cinq cartes (elle ne bouge donc pas quand la liste raccourcit), à 8 au moins des bords, par-dessus la planche. Rien ne se déplace. |
| Taille | 400 × 559, celle de la vue grande carte (A3). Réduite à la place libre : 292 × 408 à 960. Sous 200 de large (web entre 720 et 868), pas d'aperçu. |
| Aspect | `ZoomImage` tel quel (vignette floutée en attendant, vignette nette en cas d'échec), ombre Forge. Aucun texte ajouté. |
| Souris | L'aperçu ne prend aucun clic et n'a pas de bouton. |
| Fermeture | Avec la liste : ajout, Échap, clic dehors, champ vidé. |
| Chargement | L'image grande est demandée après 150 ms sur la même carte : parcourir vite ne télécharge pas tout. |
| Carte à deux faces | Le recto. |
| Sans image | Pas d'aperçu. |
| Téléphone, web étroit | Pas d'aperçu : ni survol ni flèches, et la liste occupe déjà l'écran. |

| Jeu | Image grande |
|---|---|
| Magic | Scryfall `large`, 174 Ko à l'essai |
| Pokémon | TCGdex `high.webp`, 81 Ko à l'essai |
| Yu-Gi-Oh! | YGOPRODeck, 153 Ko à l'essai, gardée par `KeptImageStore` |
| Yu-Gi-Oh! (web) | Yugipedia, 560 Ko : une demande pour l'adresse puis l'image, à une par seconde. Après 600 ms sur la même carte ; moins de 3 s à l'essai, plus long (5 à 9 s) juste après l'ouverture du jeu : la planche charge ses images au même débit. |
| Lorcana, Riftbound | L'image déjà connue de l'app |

Une image grande qui échoue sans vignette (Yu-Gi-Oh! web) ferme l'aperçu.

## Critères d'acceptation

- [x] AC-1 : **Magic** : « light » rend des cartes papier dont le nom commence
      ainsi, accents et casse ignorés, sans jeton.
- [x] AC-2 : **Pokémon** : une ligne par nom, vignette de l'impression que
      l'app imprimerait, ni Pocket ni nom sans image.
- [x] AC-3 : **Yu-Gi-Oh!** : débuts seulement, par YGOPRODeck (desktop,
      téléphone) et Yugipedia (web, sans vignette).
- [x] AC-4 : **Lorcana** : l'index se charge au premier usage du champ, puis
      sert hors connexion.
- [x] AC-5 : **Riftbound** : sur place, sans aucun appel.
- [x] AC-6 : la langue préférée et l'anglais sont cherchés ; la ligne est en
      anglais.
- [x] AC-7 : le champ, la liste, le clavier et la souris suivent RC1 à RC3,
      en français et en anglais, sombre et clair.
- [x] AC-8 : l'ajout écrit `1 Nom` à la fin des cartes, avant `// Jetons`.
- [x] AC-9 : une carte présente gagne un exemplaire, les autres lignes ne
      bougent pas.
- [x] AC-10 : la ligne est mise en évidence et « Annuler » rend le texte
      d'avant ; une frappe retire les deux.
- [x] AC-11 : rien, panne et « Réessayer » suivent RC6 et RC7.
- [x] AC-12 : un jeu sans recherche garde l'en-tête d'aujourd'hui.
- [x] AC-13 : 250 ms, deux caractères, une demande en vol, les écarts de Q7,
      arrêt de 30 s après un 429.
- [x] AC-14 : téléphone : le bloc monte sous la barre, la liste reste
      au-dessus du clavier, à 375 × 844 et 360 × 640.
- [x] AC-16 : la carte de la ligne en cours s'affiche en grand, à la souris et
      aux flèches ; parcourir vite ne télécharge pas les cartes sautées.
- [x] AC-17 : place et taille de RC14 et RC14b ; ni clic pris, ni rien au
      téléphone et sur le web étroit.
- [x] AC-18 : chaque jeu donne son image grande, Yugipedia compris.
- [ ] AC-15 : essai réel des cinq jeux par Matéo, sur desktop, web et
      téléphone.

## Cible de convergence

- `Game` gagne un port facultatif `CardSearch` ; `null` : pas de champ. Le
  Cubit et les écrans ne connaissent aucun catalogue.
- Une suggestion porte le nom écrit, le nom montré, les autres noms ou numéros
  qui la désignent, et une vignette facultative.
- L'ajout au texte est une fonction pure du domaine.

## Fichiers impactés (prévision)

| AC | Couche | Fichier | Action |
|---|---|---|---|
| 1–6 | domaine | `domain/ports/card_search.dart`, `domain/game/game.dart` | créer, étendre |
| 1–3 | domaine | `domain/name_prefix.dart` (casse, accents, début) | créer |
| 8, 9 | domaine | `domain/deck_addition.dart` | créer |
| 1 | données | `data/magic/scryfall_card_search.dart` | créer |
| 2 | données | `data/pokemon/tcgdex_card_search.dart` | créer |
| 3 | données | `data/yugioh/ygoprodeck_card_search.dart`, `yugipedia_card_search.dart` | créer |
| 4 | données | `data/lorcana/lorcana_card_search.dart` | créer |
| 5 | données | `data/riftbound/riftbound_card_search.dart` | créer |
| 7–13 | Cubit | `cubit/parts/search_ops.dart`, `cubit/state/card_search_state.dart` | créer |
| 7, 11 | vue | `widgets/card_search_field.dart`, `widgets/card_search_list.dart` | créer |
| 7, 10, 12 | vue | `web/web_home_view.dart`, `web/web_decklist_field.dart`, `forge_page.dart` | étendre |
| 14 | vue | `mobile/screens/mobile_home_screen.dart` | étendre |
| 7 | textes | `lib/l10n/` (fr, en) | étendre |
| 1–5 | app | les trois `*_composition_root.dart` | brancher |

## Précédents réutilisés

| Mécanisme | Précédent | Usage |
|---|---|---|
| Quantité d'une ligne, au caractère près | `stepCardLine` (`domain/decklist_rewriter.dart`) | étendu : elle vise la dernière ligne, ici la première |
| Insertion autour de `// Jetons` | `writeTokenSection` (`domain/token_section.dart`) | modèle |
| Fichier qui garde son nom | `_inputWithText` (`parts/home_flow.dart`) | tel quel |
| Message « Annuler » | `UndoBanner.message` (`widgets/undo_banner.dart`) | tel quel |
| Champ avec loupe et croix | `TokenSearchField` (`features/token_print`) | modèle ; il cherche à la validation, sans attente |
| Débit | `ScryfallThrottle` (`data/scryfall_throttle.dart`) | tel quel, un par source |
| Vignettes | `thumbnailImage`, `thumbnailHosts` (`widgets/card_tile.dart`) | tel quel |
| Touches, lignes grises | `KeyCap`, `skeleton.dart` | tels quels |

## Scénarios BDD de cadrage

```gherkin
Feature: Recherche dans les catalogues

  Scenario: AC-1 - Magic, début du nom
    Given Scryfall répond Lightning Bolt et Lightning Greaves à « light »
    When je cherche « light »
    Then la demande porte sur le début du nom, papier, sans extras
    And les deux cartes sont proposées dans l'ordre reçu

  Scenario: AC-1 - les accents ne comptent pas
    When je cherche « lim-dul »
    Then « Lim-Dûl's Vault » est proposée

  Scenario: AC-2 - une ligne par nom
    Given quatre impressions de Pikachu, la plus récente sans image
    When je cherche « pika »
    Then une seule ligne Pikachu, avec l'image papier la plus récente

  Scenario: AC-2 - noms écartés
    Given un nom présent seulement dans Pocket et un nom sans aucune image
    Then aucun des deux n'est proposé

  Scenario: AC-3 - YGOPRODeck rend aussi le milieu des noms
    Given « Dark Magic Attack » et « Breaker the Dark Magical Warrior »
    When je cherche « dark mag »
    Then seule « Dark Magic Attack » est proposée

  Scenario: AC-3 - Yugipedia, cartes seulement
    Given « Dark Magic Attack » et « Dark Magic Attack (Duel Links) »
    Then seule la carte du TCG est proposée, sans vignette

  Scenario: AC-4 - premier usage de Lorcana
    Given aucun index gardé
    Then rien n'est téléchargé avant que le champ soit touché
    When je cherche « els » pendant le téléchargement
    Then l'état est « en cours », puis Elsa est proposée

  Scenario: AC-5 - Riftbound hors connexion
    Given aucun réseau
    When je cherche « voli »
    Then « Volibear, Furious » est proposée

  Scenario: AC-6 - nom français, ligne anglaise
    Given la langue préférée est le français
    When je cherche « foud » et j'ajoute « Foudre »
    Then la ligne écrite est « 1 Lightning Bolt »

  Scenario: un nom qui ne se relit pas
    Given TCGdex connaît « Unown [K] »
    Then « Unown [K] » n'est pas proposé
```

```gherkin
Feature: Ajout à la decklist

  Scenario: AC-8 - avant les jetons
    Given une decklist « 1 Sol Ring » suivie d'une section « // Jetons »
    When j'ajoute Lightning Helix
    Then « 1 Lightning Helix » suit « 1 Sol Ring »
    And la section des jetons est inchangée

  Scenario: AC-8 - decklist vide
    When j'ajoute Sol Ring
    Then le texte est « 1 Sol Ring » et Forger devient actif

  Scenario: AC-9 - carte déjà présente
    Given « 4 Lightning Bolt (2ED) 162 » et « 1 Lightning Bolt »
    Then la liste dit « dans le deck · 5 »
    When j'ajoute Lightning Bolt
    Then la première ligne devient « 5 Lightning Bolt (2ED) 162 »

  Scenario: AC-9 - ligne sans quantité, double face
    Given « Delver of Secrets » sans quantité
    When j'ajoute « Delver of Secrets // Insectile Aberration »
    Then la ligne devient « 2 Delver of Secrets »

  Scenario: AC-10 - annuler
    When j'ajoute une carte puis j'annule
    Then le texte est celui d'avant, octet pour octet

  Scenario: AC-10 - frappe pendant le message
    Given une carte vient d'être ajoutée
    When je tape dans la zone de texte
    Then la mise en évidence et le message disparaissent
    And le texte tapé est gardé
```

```gherkin
Feature: Champ et liste de l'accueil

  Scenario: AC-7 - clavier
    Given cinq résultats
    When je presse Bas puis Entrée
    Then la deuxième carte est ajoutée, le champ est vide et garde le curseur

  Scenario: AC-7 - Échap
    When je presse Échap
    Then la liste se ferme et le texte saisi reste

  Scenario: AC-11 - panne puis reprise
    Given la source ne répond pas
    Then la liste dit « Recherche indisponible » et Forger reste utilisable
    When je touche « Réessayer » et la source répond
    Then les cartes s'affichent

  Scenario: AC-12 - jeu sans recherche
    Given un jeu sans CardSearch
    Then l'en-tête a la mention de dépôt et pas de champ

  Scenario: AC-13 - frappe rapide
    When je tape « l », « li », « lig » en moins de 250 ms
    Then une seule demande part, pour « lig »

  Scenario: AC-13 - réponse en retard
    Given la réponse à « lig » arrive après que j'ai tapé « sol »
    Then elle est ignorée

  Scenario: AC-13 - trop de demandes
    Given Scryfall répond 429
    Then aucune recherche ne part pendant 30 s

  Scenario: AC-14 - petit téléphone, clavier ouvert
    Given un écran de 360 × 640 et le clavier ouvert
    Then la liste finit au-dessus du clavier et défile
```

```gherkin
Scénario: la carte en cours se lit en grand (AC-16)
  Étant donné « light » tapé et ses résultats affichés
  Alors la première carte est montrée à côté de la liste
  Quand la flèche du bas ou la souris choisit une autre ligne
  Alors l'aperçu montre cette carte, vignette floutée puis image nette
  Et les cartes passées en moins de 150 ms ne sont pas téléchargées

Scénario: l'aperçu n'est qu'une image (AC-17)
  Quand on clique dessus
  Alors la liste et l'aperçu se ferment, et aucune carte n'est ajoutée

Scénario: Yu-Gi-Oh! sur le web (AC-18)
  Étant donné une carte sans vignette choisie depuis 600 ms
  Alors son image est demandée une seule fois, puis montrée
  Et rien ne s'affiche si elle échoue
```

## Tests requis

| Zone | Fichier de test | Cas minimum |
|---|---|---|
| Port et noms | `test/features/forge/domain/name_prefix_test.dart` | casse, accents, apostrophes |
| Ajout | `test/features/forge/domain/deck_addition_test.dart` | les six scénarios, fins de ligne `\r\n`, texte sans fin de ligne, cinq analyseurs |
| Sources | `test/features/forge/data/<jeu>/*_card_search_test.dart` | réponses enregistrées, vide, panne, 429 |
| Cubit | `test/features/forge/presentation/cubit/card_search_test.dart` | attente, ordre des réponses, annuler |
| Vues | `test/features/forge/presentation/card_search_view_test.dart`, `mobile/…` | états, clavier, hauteurs, FR et EN |

Aucun test n'appelle le réseau : réponses enregistrées sous `test/fixtures/`.

## Matrice AC → BDD → tests → code → preuves

Chemins sous `test/features/forge/` et `lib/features/forge/`. Preuves : à remplir en P5.

| AC | Scénarios | Tests | Code | Preuve |
|---|---|---|---|---|
| AC-1 | début du nom ; accents | `data/magic/scryfall_card_search_test.dart`, `domain/name_prefix_test.dart` | `data/magic/scryfall_card_search.dart`, `domain/name_prefix.dart` | tests verts ; web réel (30/12) : « light » → 5 cartes, une seule demande gardée pour la suite |
| AC-2 | une ligne par nom ; noms écartés | `data/pokemon/tcgdex_card_search_test.dart` | `data/pokemon/tcgdex_card_search.dart` | tests verts ; web réel : « pika » → Pikachu en tête, `1 Pikachu` relue et illustrée |
| AC-3 | YGOPRODeck ; Yugipedia | `data/yugioh/yugioh_card_search_test.dart` | `data/yugioh/ygoprodeck_card_search.dart`, `yugipedia_card_search.dart` | tests verts ; web réel : « dark mag » → 5 cartes par Yugipedia, sans vignette. YGOPRODeck : tests seuls |
| AC-4 | premier usage de Lorcana | `data/lorcana/lorcana_card_search_test.dart`, `presentation/cubit/card_search_test.dart` | `data/lorcana/lorcana_card_search.dart` | tests verts ; web réel : « elsa » → 5 cartes |
| AC-5 | Riftbound hors connexion | `data/riftbound/riftbound_card_search_test.dart` | `data/riftbound/riftbound_card_search.dart` | tests verts ; web réel : « jinx » → 3 cartes |
| AC-6 | nom français, ligne anglaise | les cinq tests de sources, `presentation/cubit/card_search_test.dart`, `presentation/card_search_view_test.dart` | sources, `cubit/parts/search_ops.dart` | tests verts ; iPhone simulé, cartes en français : « contre » → « Contresort  Counterspell », ligne `1 Counterspell` |
| AC-7 | clavier ; Échap | `presentation/card_search_view_test.dart` | `widgets/card_search_field.dart`, `widgets/card_search_list.dart` | tests verts ; `qa/apres/*-liste.png`, `*-recherche.png` ; web réel : ↓, Entrée, Échap, clic |
| AC-8 | avant les jetons ; decklist vide | `domain/deck_addition_test.dart`, `presentation/cubit/card_search_test.dart` | `domain/deck_addition.dart` | tests verts ; web réel et iPhone simulé |
| AC-9 | carte déjà présente ; sans quantité, double face | `domain/deck_addition_test.dart` | `domain/deck_addition.dart` | tests verts ; web réel : `2 Lightning Bolt` |
| AC-10 | annuler ; frappe pendant le message | `presentation/cubit/card_search_test.dart`, `presentation/card_search_view_test.dart` | `cubit/parts/search_ops.dart`, `web/web_decklist_field.dart` | tests verts ; `qa/apres/*-ajoutee.png`, `*-exemplaires.png` ; web réel : « Annuler » |
| AC-11 | panne puis reprise | `presentation/cubit/card_search_test.dart`, `presentation/card_search_view_test.dart` | idem | tests verts ; `qa/apres/*-rien.png`, `*-panne.png` ; « rien » vu en réel, panne en test seulement |
| AC-12 | jeu sans recherche | `presentation/card_search_view_test.dart`, `presentation/mobile/mobile_card_search_test.dart` | `domain/game/game.dart`, `widgets/game_scope.dart` | tests verts |
| AC-13 | frappe rapide ; réponse en retard ; trop de demandes | `data/magic/scryfall_card_search_test.dart`, `presentation/cubit/card_search_test.dart` | `data/card_search_http.dart`, `cubit/parts/search_ops.dart` | tests verts |
| AC-14 | petit téléphone, clavier ouvert | `presentation/mobile/mobile_card_search_test.dart` | `mobile/screens/mobile_home_screen.dart` | tests verts ; `qa/apres/telephone-*-liste.png` ; iPhone 17 Pro simulé, clavier ouvert |
| AC-16 | carte en cours en grand | `presentation/card_search_preview_test.dart` | `widgets/card_search_preview.dart`, `widgets/card_search_field.dart` | tests verts ; web réel (30/12) : « light », ↓↓ → Light Up the Stage, souris → Lightning Bolt, texte lisible |
| AC-17 | aperçu sans clic | `presentation/card_search_preview_test.dart`, `presentation/mobile/mobile_card_search_test.dart` | `widgets/card_search_preview.dart` | tests verts ; `qa/apres/desktop-*-liste.png`, `web-1280x800-liste.png` ; web réel : un clic sur la carte ferme la liste ; captures du téléphone et du web étroit inchangées |
| AC-18 | image demandée à part | les cinq tests de sources, `presentation/cubit/card_search_test.dart` | sources, `domain/ports/card_search.dart` (`LateCardImages`) | tests verts ; web réel, les cinq jeux : Lightning Bolt, Charizard, Elsa, Dark Magician, Jinx. YGOPRODeck (desktop) : tests seuls |
| AC-15 | — | essai de Matéo | — | **à faire par Matéo** |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts |
|---|---|---|---|
| 2026-12-30 | Panne après 8 s en tout | Panne après 8 s **sans rien recevoir** | Une liste de 2 Mo sur une connexion lente aboutit |
| 2026-12-30 | Lorcana : même délai que les autres pour l'index | La recherche se dit indisponible après 8 s, le téléchargement continue | « Réessayer » le trouve déjà là |
| 2026-12-30 | Le texte tapé part tel quel vers YGOPRODeck et Yugipedia | On envoie le début sans le `'s` final, le tri se fait dans l'app | « harpies » trouve « Harpie's » |
| 2026-12-30 | Yugipedia : 50 résultats par demande | 500 (25 Ko, 0,7 s mesurés) | Sinon « dark mag » perd des cartes |
| 2026-12-30 | Vignette de rayon 2 (maquette) | `ForgeRadius.card` (4) | Règle des trois rayons (FT-091) |
| 2026-12-30 | Aperçu sans fond avant la vignette | Fond `sf2` | Vu au web réel (Pokémon) : la planche se voyait à travers |
| 2026-12-30 | La liste seule (RC3) | La carte en cours en grand à côté (RC14), demandée par Matéo à l'essai | AC-16 à AC-18 ; `ZoomImage` gagne l'attente et l'échec |
| 2026-12-30 | — | Au téléphone, « Terminé » sans carte à ajouter ferme le clavier | Vu à l'essai sur iPhone simulé |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|---|---|---|---|
| Essai sous Windows et sur un vrai téléphone | tests, captures, simulateur | Matéo, sur la version en ligne | |
| Yu-Gi-Oh! sur desktop (YGOPRODeck, images comprises) jamais noté comme essayé | tests | Matéo, sur la version en ligne | |
| App macOS compilée mais pas lancée (la version installée était ouverte, mêmes réglages) | tests, captures desktop, web réel | Matéo | 2026-12-30, essai de Matéo |

## Validation finale / preuves

- [x] Q1 à Q8 tranchées, spec figée
- [x] À 95c6e929 : `dart format` 952 fichiers, 0 changé ; `flutter analyze` 0 erreur, 0 avertissement, 275 infos (dépréciations de `material.dart` surtout) ; `flutter test` `+4365: All tests passed!`
- [x] À 212958ab (aperçu, RC14) : `dart format` 954 fichiers, 0 changé ; `flutter analyze` 0 erreur, 0 avertissement, 277 infos ; `flutter test` `+4388: All tests passed!`
- [x] Captures dans `refs/recherche-carte/qa/apres/` (`tool/qa/ft140_recherche_captures_test.dart`), comparées à la maquette
- [ ] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-12-30 | En attente | AC-1 à AC-14 OK ; AC-15, essai de Matéo | 95c6e929 |
| 2026-12-30 | En attente | Matéo, sur macOS : la recherche fonctionne ; aperçu RC14 demandé. AC-16 à AC-18 OK ; AC-15 : aperçu, Windows, web et vrai téléphone à essayer par Matéo | 212958ab |

**Clos le 2026-12-30** sur la décision de Matéo (« fusionne puis mets en
ligne »), après ses essais sur macOS. AC-15 reste en dette pour Windows, le
web et un vrai téléphone.

## Hors scope

- Jetons ; recherche dans le choix des arts ; choix d'une impression.
- One Piece (FT-117, reporté).
- Le débit des appels Scryfall existants (120 ms au lieu de 500) : constat
  séparé, à traiter hors de FT-140.
