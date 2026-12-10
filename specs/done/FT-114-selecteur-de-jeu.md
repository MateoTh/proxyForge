---
id: FT-114
title: "Choisir son jeu à l'accueil — sélecteur Magic / Pokémon, accent et textes par jeu, decklist d'un autre jeu, dos officiel Pokémon"
status: done
priority: high
assigned_to: "Thiebault Matéo"
assigned_agent: "claude"
depends_on: [EN-006, FT-112]
evolves: "FT-112"
created: 2026-12-10
updated: 2026-12-10
started: 2026-12-10
completed: 2026-12-10
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-114 : Choisir son jeu à l'accueil

## Contexte

FT-112 a branché Pokémon (TCGdex) derrière la notion de jeu d'EN-006. Le jeu
ne se choisit pour l'instant qu'au lancement
(`--dart-define=PROXYFORGE_GAME=pokemon`) et ne change plus ensuite.
FT-114 donne le choix à l'utilisateur, comme Cardmarket : le nom du jeu dans
le titre de l'accueil devient un sélecteur, et toute l'app suit ce choix.

Maquette Claude Design :
`refs/multi-jeux/maquette/proxyforge-choix-du-jeu.{html,md}`. Elle compte
20 écrans en clair et en sombre : A1–A5 pour le sélecteur, K1–K15 pour
l'app en Pokémon.

Décisions de Matéo du 2026-12-10, à la cadrage de FT-112 :
- **une couleur d'accent par jeu**, comme la maquette : c'est un écart assumé
  à la charte Forge, où l'orange était le seul accent ;
- **le dos « Officiel » Pokémon est embarqué**, comme le dos Magic.

## Objectif

- Le jeu se change à l'accueil, en un geste, sur desktop, web et mobile.
- Le choix est retenu d'un lancement à l'autre.
- Le titre, l'accent, l'aide du champ, l'exemple, la planche d'exemple, la
  source, les messages et la mention légale suivent le jeu.
- Une decklist d'un autre jeu est reconnue comme telle, et l'app propose de
  basculer au lieu de répondre « aucune carte reconnue ».

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-114-selecteur-de-jeu.md` | Source de vérité exécutable |
| 2 | Demande produit | Matéo, 2026-12-10 (« comme Cardmarket ») | Intention |
| 3 | UX / maquette | `refs/multi-jeux/maquette/proxyforge-choix-du-jeu.html` et `.md` | Figée ci-dessous, avec ses écarts |
| 4 | Refs temporaires | `refs/multi-jeux/CADRAGE-POKEMON.md` | Support |

## Référence design canonique

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| Sélecteur fermé / ouvert (2 et 6 jeux) | desktop et web large | A1, A2, A3 | Contrat visuel du sélecteur et de sa liste |
| Sélecteur ouvert | 960 × 680 | A4 | Idem |
| Sélecteur ouvert | téléphone 375 | A5 | Idem, liste de 240 de large |
| Accueil vide en Pokémon | desktop 1280 × 800, web large, téléphone | K1, K2, K3 | Titre, accent, aide du champ, planche d'exemple |
| Decklist Magic collée, menu ouvert | desktop | K4 | Le texte reste en place |
| Après le passage à Pokémon : texte gardé, avertissement | desktop | K5 | Avertissement dans la carte Decklist |
| Liste Pokémon collée en Magic | desktop | K6 | Suggestion « Passer à Pokémon » |
| Aperçu en Pokémon (grille, autres artworks, design perso) | desktop | K7, K8, K9 | Pas de section Jetons ; « Revenir à TCGdex » |
| TCGdex injoignable, Aucune carte reconnue | desktop | K10, K11 | Textes par jeu |
| App mobile, Magic et Pokémon | téléphone | K12, K13 | Voir l'écart E1 |
| Premier lancement | desktop, téléphone | K14, K15 | Bulle « Nouveau : Pokémon » |

### Écarts à la maquette

- **E1 — mobile.** La maquette place « Jetons thermiques » sous les boutons de
  l'accueil du deck (K12, K13). Dans l'app, l'entrée est sur l'écran
  d'Accueil mobile (FT-070), à côté de « Proxies d'un deck ». Elle y reste
  **visible quel que soit le jeu** : c'est l'impression des jetons Magic,
  indépendante du deck (arbitrage 2). K12 et K13 ne valent donc que pour le
  titre et l'accent.
- **E2 — barre.** « Version Windows » n'apparaît que sur le web : déjà le cas
  (FT-110).

## Contrat UI / copy / responsive

### Sélecteur (A1–A5)

- Dans le titre, le nom du jeu est le sélecteur : il est souligné et suivi
  d'un chevron.
- Le titre tient sur trois lignes : « Vos proxies / *Jeu* ⌄, / prêts à
  imprimer. ». La troisième ligne prend la couleur du texte d'accent.
- Un clic, Entrée ou Espace ouvre la liste sous le mot ; Échap ou un clic à
  côté la referme.
- La liste a une ligne de 44 px par jeu : une pastille 12 × 12 de la couleur
  du jeu, puis le nom en Archivo 700 16 px. Le jeu courant est inversé (fond
  `fg1`, texte `bg`) et coché.
- Elle mesure 260 px de large (240 sur téléphone) et tient 6 jeux. Seuls les
  jeux disponibles y figurent.
- Sémantique : bouton, libellé « Jeu : Magic. Changer de jeu ».

### Ce qui change avec le jeu (maquette § 6)

| Élément | Magic | Pokémon |
|---|---|---|
| Titre de l'accueil | Vos proxies Magic, prêts à imprimer. | Vos proxies Pokémon, prêts à imprimer. |
| Accent sombre : accent, texte d'accent, traits | `#FF8C1A`, `#FF9A33`, `#FF8C1A` | `#5AA9FF`, `#5AA9FF`, `#5AA9FF` |
| Accent clair : accent, texte d'accent et traits | `#FF8C1A`, `#A8480A` | `#3B7BFF`, `#1F55C8` |
| Texte sur l'accent | `#140A02` | `#140A02` |
| Aide du champ : exemples | `1 Kambal, Profiteering Mayor (OTJ) 211` · `4 Lightning Bolt (2ED) 162` | `3 Charizard ex OBF 125` · `4 Arven SVI 166` |
| Aide du champ : format | Une carte par ligne : quantité, nom, (SET) et numéro. | Une carte par ligne : quantité, nom, extension, numéro. L'export de Pokémon TCG Live se colle tel quel. |
| « Essayer avec un exemple » | deck de démo Magic actuel | maquette § 7 (Charizard ex, Pidgeot ex, Arven, Rare Candy, Basic Fire Energy) |
| Planche d'exemple de l'accueil | 9 cartes Magic | 9 cartes Pokémon, de l'exemple |
| Ligne d'étapes | … seul Scryfall est contacté. | … seul TCGdex est contacté. |
| Mention légale | actuelle | Images et données : TCGdex. Pokémon est une marque de The Pokémon Company, Nintendo, Creatures Inc. et GAME FREAK inc. ; proxyforge n'y est pas affilié. (Les versions longue et courte gardent l'amorce de la version Magic.) |
| Étape 2 de la forge | Résolution Scryfall | Résolution TCGdex |
| Erreur réseau | Scryfall injoignable (EN-006) | TCGdex injoignable |
| « Aucune carte reconnue » | … par exemple 4 Lightning Bolt (2ED) 162. | … par exemple 3 Charizard ex OBF 125. |
| Liste des introuvables | Introuvables sur Scryfall | Introuvables sur TCGdex |
| Retour depuis un design perso | Revenir à Scryfall | Revenir à TCGdex |
| Section Jetons de l'Aperçu, compteur du résumé | présents | absents, sans place réservée |
| Dos « Officiel » (Réglages) | dos Magic | dos Pokémon (arbitrage 3) |
| Ligne de cache des Réglages | Images Scryfall | Images des cartes (les deux jeux partagent le cache) |

**Ne changent pas :** le logo (orange `#FF8C1A`), les couleurs d'état, la
typographie, la mise en page, les Réglages (hors dos), les formats de
découpe, la répartition, la langue, les designs perso et l'export de la
decklist.

### Decklist d'un autre jeu (K4–K6)

- **Le texte est gardé** quand on change de jeu, jamais effacé, et relu dans
  le format du nouveau jeu.
- **K5.** Le jeu courant ne reconnaît aucune ligne, mais un autre jeu en
  reconnaît au moins une avec extension et numéro. Un avertissement apparaît
  dans la carte Decklist : « Aucune carte reconnue en Pokémon : ces lignes
  sont au format Magic. », avec « Revenir à Magic » et « Vider le champ ».
  « Changer les artworks » et « Forger » restent désactivés.
- **K6.** Un autre jeu reconnaît plus de lignes avec extension et numéro que
  le jeu courant : suggestion « Cette decklist est au format Pokémon. », avec
  « Passer à Pokémon ». C'est le cas d'une liste Pokémon collée en Magic, que
  Magic lit comme des noms seuls.
- Texte qu'aucun jeu ne reconnaît : comportement actuel (« Aucune carte
  reconnue » après Forger).

### Premier lancement (K14, K15)

Magic est présélectionné. Une bulle s'affiche une seule fois sous le
sélecteur : « Nouveau : Pokémon — proxyforge sait maintenant forger d'autres
jeux. Changez de jeu ici, quand vous voulez. », avec le bouton « Compris ».

### Copy interdite

| Libellé à proscrire | Pourquoi | Libellé retenu |
|---------------------|----------|----------------|
| « Scryfall » ou « Magic » en dur dans un texte qui vaut pour tous les jeux | faux en Pokémon | le nom de la source ou du jeu courant |
| un jeu « bientôt » dans la liste | maquette § 1 | seuls les jeux disponibles |

## Invariants de cohérence

- Desktop, web large, web étroit et mobile lisent le même jeu courant dans le
  Cubit.
- Changer de jeu pendant une forge est impossible : le sélecteur ne vit que
  sur l'accueil, au Repos et en Erreur.
- Changer de jeu ferme l'Aperçu et oublie les résolutions de l'autre jeu. Le
  texte, les réglages et les designs restent.

## Persistance

| Flux | Stockage | Succès | Échec | Notes |
|------|----------|--------|-------|-------|
| Jeu choisi | `ForgeSettings.game` (`settings.json` ; web : stockage du navigateur) | relu au lancement | réglages illisibles → Magic | absent → Magic (anciens réglages) |
| Bulle vue | `ForgeSettings.gameIntroSeen` | une seule fois | idem | — |

## Critères d'acceptation

- [x] **AC-1 — Bascule.** Le Cubit tient le `GameCatalog` et le jeu courant.
  `selectGame(GameId)` change le parser, la source, le format, les jetons et
  les langues, et le pipeline forge avec le jeu courant (`ForgeRequest.game`).
  `--dart-define=PROXYFORGE_GAME` et `startGame()` sont retirés.
- [x] **AC-2 — Persistance.** Le jeu choisi et la bulle vue sont gardés dans
  `ForgeSettings` et relus au lancement (desktop, mobile et web). Des
  réglages sans ces champs donnent Magic et la bulle non vue.
- [x] **AC-3 — Sélecteur (A1–A5).** Le titre est en trois lignes, le
  sélecteur suit le contrat ci-dessus, et le clavier comme la sémantique
  fonctionnent. Desktop, web large et étroit, mobile.
- [x] **AC-4 — Accent par jeu.** `ForgeColors` prend l'accent du jeu courant
  (tableau ci-dessus, clair et sombre) : bouton principal, progression,
  contour de la carte ouverte ou en cours, fin du titre, traits de l'accueil.
  Le logo et les couleurs d'état ne changent pas.
- [x] **AC-5 — Textes par jeu.** Tout le tableau « Ce qui change avec le
  jeu », hors dos et exemples. Aucun « Scryfall » ni « Magic » en dur ne
  reste dans un texte affiché en Pokémon (garde de test).
- [x] **AC-6 — Exemples.** « Essayer avec un exemple » charge le deck du jeu
  courant, et la planche d'exemple de l'accueil montre ses cartes.
- [x] **AC-7 — Decklist d'un autre jeu (K5, K6).** Une détection pure
  (domaine) compte, pour chaque jeu du catalogue, les lignes reconnues avec
  extension et numéro. Elle donne l'avertissement de K5 ou la suggestion de
  K6. Les boutons sont désactivés dans le cas de K5.
- [x] **AC-8 — Ce que Pokémon n'a pas.** En Pokémon, ni section Jetons dans
  l'Aperçu ni compteur de jetons dans le résumé. L'entrée « Jetons
  thermiques » de l'Accueil mobile ne change pas (E1).
- [x] **AC-9 — Dos officiel par jeu.** Le préréglage « Classique » des
  Réglages devient « Officiel ». C'est le dos du jeu courant : Magic en
  Magic, Pokémon (asset embarqué) en Pokémon.
- [x] **AC-10 — Premier lancement (K14, K15).** La bulle s'affiche une seule
  fois, et « Compris » la ferme pour de bon.

## Spécification technique (esquisse, détaillée en P4)

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| 1 | domaine | `pipeline/forge_request.dart` (`game`), `forge_orchestrator.dart` | le jeu du run vient de la requête |
| 1 | présentation | `forge_cubit.dart`, `forge_state.dart` (`gameId`) | `selectGame`, catalogue injecté |
| 1, 2 | app | les trois racines, `start_game.dart` (supprimé) | catalogue passé au Cubit |
| 2 | domaine | `forge_settings.dart`, `settings_codec.dart` | `game`, `gameIntroSeen` |
| 3, 10 | présentation | `web/web_home_view.dart`, `mobile/screens/mobile_home_screen.dart`, nouveau `widgets/game_picker.dart` | sélecteur et bulle |
| 4 | présentation | `theme/forge_colors.dart`, `forge_theme.dart`, `app/app.dart` | accent par jeu |
| 5, 6 | présentation | `formats.dart`, `web/web_formats.dart`, `mobile/mobile_formats.dart` | textes par jeu (`GameCopy`) |
| 7 | domaine | nouveau `domain/game/deck_detection.dart` | détection pure |
| 9 | domaine, assets | `print_settings.dart` (`BackPreset`), `assets/backs/pokemon.jpg` | dos par jeu |

## Arbitrages (Matéo, 2026-12-10)

1. **Mention légale** : avec The Pokémon Company (comme Limitless).
2. **Jetons thermiques sur mobile** : toujours visibles (E1).
3. **Dos officiel Pokémon** : l'agent cherche une image et montre sa source
   à Matéo avant tout téléchargement.
4. **Une spec, deux lots** :
   - lot 1 : AC-1 à AC-5 et AC-8 ;
   - lot 2 : AC-6, AC-7, AC-9 et AC-10.

   Une seule QA, à la fin.

## Journal de pivot

| Date | Décision | Impacts |
|------|----------|---------|
| 2026-12-10 | Branche `ft/selecteur-jeu` depuis main (1db31fa) ; brouillon de la spec. | — |
| 2026-12-10 | Matéo tranche les quatre arbitrages. Spec figée. | APPROVED |
| 2026-12-10 | Lot 1 : bascule à chaud, jeu et bulle dans les réglages, accent par jeu, sélecteur, textes par jeu (`GameCopy`, garde-fou : aucun nom de source hors `game_copy.dart`), pas de jetons en Pokémon (fe840c2 → a915a12). « Images Scryfall » des Réglages mobiles devient « Images des cartes ». | AC-1 à AC-5, AC-8 |
| 2026-12-10 | Dos Pokémon : `Cardback.jpg` de Bulbagarden Archives (745 × 1040, 258 Ko, image du jeu publiée en « fair use »), téléchargement approuvé par Matéo ; coins blancs remplis du bleu du cadre (#014A8D). Seul « Classique » devient « Officiel » ; « Classique uni » et « Proxy » ne changent pas (dc1ad4a, e678fc3). | AC-9 |
| 2026-12-10 | Exemple Pokémon de la maquette § 7. Vitrine : images `low` du CDN de TCGdex ; SVE 2 n'a pas d'image, l'énergie Feu y est en OBF 230. Correction trouvée en route : l'accueil lisait la decklist avec le parseur Magic quel que soit le jeu ; il lit maintenant avec celui du jeu (`GameScope.parser`). Hors Magic, la planche de l'accueil prend la première impression par nom (163761c, 859084b). | AC-6 |
| 2026-12-10 | Détection pure `detectDeckGame` ; bandeau entre le champ et le pied, boutons sous le message sur téléphone (187c563, a4b62fe). | AC-7 |
| 2026-12-10 | Bulle posée au-dessus de la page (`OverlayPortal`), 300 de large, resserrée sur un écran étroit. Les réglages enregistrés avant FT-114 n'ont pas `gameIntroSeen` : la bulle s'affiche une fois aux utilisateurs existants aussi (b216b29, 46d1ab9). | AC-10 |

## Validation finale

- [x] `flutter analyze` : rien de nouveau hors dépréciations de `material.dart`.
- [x] `flutter test` : 1952 verts ; seul `process_upscale_runner_test AC-7 Kill` échoue, comme sur main.
- [x] `flutter build web`.
- [x] Essai de Matéo : changer de jeu sur desktop, web et mobile ; vérifier
  l'accent, les textes, la decklist d'un autre jeu et le premier lancement.

### Verdicts QA

| Date | Verdict | Notes |
|------|---------|-------|
| 2026-12-10 | **GO** | Essai de Matéo sur macOS (app lancée depuis le worktree), une seule QA pour les deux lots. |

## Hors scope

- Tout autre jeu que Magic et Pokémon (les teintes réservées de la maquette
  ne sont pas codées).
- Une impression thermique des cartes Pokémon.
