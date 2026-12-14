---
id: FT-127
title: "Web : la planche d'exemple de l'accueil en Yu-Gi-Oh! montre ses huit cartes (vignettes 300 px de Yugipedia)"
status: approved
priority: medium
assigned_to: "Matéo"
assigned_agent: "Claude"
depends_on: [FT-118]
evolves: "FT-118 (AC-10)"
created: 2026-12-14
updated: 2026-12-14
started: 2026-12-14
completed:
sdd_pipeline: proxyforge-sdd
phase: P3
---

# FT-127 — Web : la planche d'exemple de l'accueil en Yu-Gi-Oh!

## Contexte

Signalé par Matéo le 2026-12-14, capture à l'appui : sur le site en ligne,
en Yu-Gi-Oh!, l'aperçu de planche de l'accueil n'affiche que des cases
neutres, alors que les autres jeux montrent leurs cartes d'exemple. Il le
perçoit comme une panne.

Ce n'en est pas une. C'est un choix de FT-118 (`specs/done/FT-118-yugioh.md`,
AC-10, « Présentation ») : `yugiohPresentationFor(web: true)` rend
`showcase: []`. Le motif écrit dans la spec : Yugipedia refuse les vignettes
(`thumbsize-blocked` dans l'API). Huit originaux d'environ un mégaoctet à
l'ouverture de l'accueil avaient donc été jugés de trop.

Desktop et mobile ne sont pas concernés : ils lisent les vignettes de
YGOPRODeck dans le magasin des images gardées.

### Relevés du 2026-12-14

Faits par `curl` et dans un navigateur, depuis l'origine
`https://mateoth.github.io`. Rien n'est gardé dans le dépôt.

| Image | Balise image | Requête de l'app (CORS) | Poids des huit |
|-------|--------------|-------------------------|----------------|
| YGOPRODeck `cards_small` | oui | **non** : pas d'en-tête `access-control-allow-origin` | — (environ 26 Ko chacune) |
| Yugipedia, original | oui | oui (`*`) | **6,66 Mo** (0,56 à 1,5 Mo chacun) |
| Yugipedia, `img.yugipedia.com/thumb/<a>/<ab>/<F>/300px-<F>` | oui | oui (`*`) | **2,36 Mo** (276 à 319 Ko chacune) |
| Yugipedia, `thumb/…/200px-…` | — | — | trois sur huit en 404 |
| Yugipedia, une autre largeur (173 px), `Special:FilePath?width=`, `thumb.php` | — | 404 ou 403 | — |

- Le web charge ses images par une requête soumise à CORS
  (`NetworkImage`, ou `KeptImage` à travers `http`). La balise image ne
  suffit donc pas. Pour YGOPRODeck, la question est réglée de toute façon :
  leur règle interdit le lien direct vers les images (FT-118).
- Yugipedia ne fabrique **aucune** vignette à la demande. Celles de 300 px
  existent parce que les pages de cartes du wiki les affichent à cette
  taille. Les huit étaient en cache chez Cloudflare (`cf-cache-status: HIT`,
  `age` de 3 à 6 jours).
- `img.yugipedia.com` envoie aujourd'hui `cache-control: max-age=3600`.
  Le relevé du 2026-12-10 notait qu'il n'en envoyait aucun.
- Dans le navigateur, sans cache et en parallèle : 317 ms pour les huit
  originaux, 356 ms pour les huit vignettes. L'écart est dans le poids, pas
  dans le temps, sur une bonne connexion.
- Pour comparer, le poids des planches des autres jeux sur le web :
  - Pokémon : 0,29 Mo ;
  - Lorcana : 0,39 Mo ;
  - Riftbound : 0,64 Mo ;
  - Magic : 0,65 Mo.

  L'app elle-même pèse 1,4 Mo (`main.dart.js`) et 2,95 Mo (`canvaskit.wasm`).
- La page `Yugipedia:API` demande un User-Agent identifié, une requête par
  seconde et un cache de 30 jours. Elle ne dit rien des liens vers les
  images, et aucune règle publique de Yugipedia trouvée n'en parle.

## Décision de Matéo (2026-12-14)

Quatre pistes lui ont été présentées :

- A : embarquer huit vignettes dans le site ;
- B : charger les originaux en différé ;
- C : les vignettes 300 px de Yugipedia ;
- D : rendre l'état vide lisible.

Il retient **C, les vignettes 300 px**.

## Objectif

Sur le web, en Yu-Gi-Oh!, la planche d'exemple de l'accueil montre les huit
cartes du deck d'exemple, comme les autres jeux. Rien n'est hébergé par le
site et aucun hôte n'est ajouté.

## Périmètre

- **Dedans** :
  - la liste de la planche d'exemple de Yu-Gi-Oh! sur le web
    (`lib/features/forge/presentation/games/yugioh.dart`) ;
  - ses tests ;
  - une fumée réseau hors de la suite, qui vérifie que les huit vignettes
    existent toujours.
- **Dehors** :
  - desktop et mobile (la planche reste celle de YGOPRODeck, lue dans le
    magasin) ;
  - les quatre autres jeux ;
  - la mise en page de l'accueil ;
  - l'Aperçu et le panneau des impressions (chantier `ft/choix-des-arts`) ;
  - le reste du flux Yu-Gi-Oh! sur le web ;
  - le cadenceur ;
  - la mention légale.

## Journal de pivot sur FT-118

FT-118 est close et n'est pas réécrite. Cette spec remplace une phrase de
son AC-10 (« Présentation ») : « la planche d'exemple est vide (places
neutres d'EN-007) ». Elle devient : « la planche d'exemple montre les huit
cartes du deck d'exemple, en vignettes 300 px de `img.yugipedia.com`, lues
par le cache de la visite ».

Le reste de l'AC-10 ne change pas. En particulier :

- l'impression et la vue grande carte prennent toujours l'image d'origine ;
- toute image de `img.yugipedia.com` passe toujours par le cache de la
  visite, jamais par son URL ;
- les vignettes des cartes du deck restent l'original, car leurs 300 px
  n'existent pas toujours.

## Hôtes

Aucun nouvel hôte. `img.yugipedia.com` est déjà validé par FT-118 pour le
web. Les vignettes sont sous `/thumb/`, sur le même hôte et avec la même
cadence.

## Référence design canonique

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| Accueil web, planche d'exemple | large et étroit | `refs/maquette/forge-7-web.dc.html` (accueil), `refs/web-accueil/` | Mise en page **inchangée** : seul le contenu des cases change. |

## Contrat UI

- Les cases, leur nombre, leur grille 59 × 86 mm, le slug et le fond ne
  changent pas.
- Chaque case montre la vignette de sa carte, dans l'ordre du deck
  d'exemple. La neuvième reprend la première (`i % 8`), comme le veut
  `web_sheet.dart` pour toute planche plus courte que la page.
- **En attendant l'image, ou si elle est refusée**, la case reste la place
  dessinée existante, avec le nom de la carte. Il n'y a aucun texte nouveau.
  C'est ce que font déjà les autres jeux pendant le chargement. Avant FT-127,
  les cases de Yu-Gi-Oh! n'avaient pas de nom.
- Copy : aucune nouvelle. La mention « Images et données : Yugipedia. » du
  web (FT-118) couvre déjà la source.

## Variantes de domaine

| Entité | Valeur | Comportement décidé | Preuve |
|--------|--------|---------------------|--------|
| Plateforme | web | huit vignettes `img.yugipedia.com/thumb/…/300px-…` | AC-1 |
| Plateforme | desktop, mobile | inchangé : `images.ygoprodeck.com/images/cards_small/<passcode>.jpg`, lu dans le magasin | AC-4 |
| Réponse de l'hôte | 2xx | vignette affichée, gardée pour la visite | AC-2 |
| Réponse de l'hôte | 4xx (vignette purgée) | place dessinée avec le nom ; pas de nouvel essai dans la visite (règle de `YugipediaImages`) | AC-3 |
| Réponse de l'hôte | 5xx, réseau | trois essais (règle existante), puis place dessinée | AC-3 |

## Critères d'acceptation

- [ ] **AC-1 — La liste web.** `yugiohPresentationFor(web: true).showcase`
  compte les huit cartes de `yugiohShowcase`, mêmes noms, même ordre. Leurs
  images sont les vignettes 300 px suivantes :

  | Carte | Fichier |
  |-------|---------|
  | Elfnote Lucina | `4/43/ElfnoteLucina-MAMS-EN-UR-1E.png` |
  | Ash Blossom & Joyous Spring | `6/66/AshBlossomJoyousSpring-LAVD-EN-C-1E.png` |
  | Ghost Ogre & Snow Rabbit | `0/0f/GhostOgreSnowRabbit-RA05-EN-UR-1E.png` |
  | Effect Veiler | `e/eb/EffectVeiler-LAVD-EN-C-1E.png` |
  | Mulcharmy Fuwalos | `1/1f/MulcharmyFuwalos-LAVD-EN-C-1E.png` |
  | Droll & Lock Bird | `b/b0/DrollLockBird-LAVD-EN-C-1E.png` |
  | Accesscode Talker | `2/23/AccesscodeTalker-LAVD-EN-UR-1E.png` |
  | S:P Little Knight | `e/e6/SPLittleKnight-MAMO-EN-UR-1E.png` |

  Chaque URL a la forme
  `https://img.yugipedia.com/thumb/<a>/<ab>/<F>/300px-<F>`. Ces fichiers
  sont les images principales relevées par l'API le 2026-12-14.
- [ ] **AC-2 — Par le cache de la visite.** Sur la racine web :
  - `webThumbnail` rend un `KeptImage` pour ces URL ;
  - l'accueil en Yu-Gi-Oh! affiche les huit vignettes en ne demandant que
    ces huit URL, une fois chacune, et rien à `yugipedia.com/api.php` ;
  - revenir à Yu-Gi-Oh! dans la même visite ne redemande rien.

  Les vignettes passent par le cadenceur partagé : les huit sont là en
  environ 9 s, une par une.
- [ ] **AC-3 — Vignette refusée.** Une vignette en 404 laisse la place
  dessinée avec le nom de sa carte. Les autres cases s'affichent, et rien
  ne casse.
- [ ] **AC-4 — Rien d'autre ne bouge.**
  - `yugiohPresentationFor(web: false)` rend toujours `yugiohShowcase`
    (YGOPRODeck).
  - Les planches de Magic, Pokémon, Lorcana et Riftbound sont inchangées.
  - Les tests existants de ces jeux passent sans retouche. La seule
    exception est l'attente de FT-118 « la planche web est vide », que
    cette spec remplace.
- [ ] **AC-5 — QA visuelle.**
  - Captures de l'accueil web en Yu-Gi-Oh! (build local) en sombre et en
    clair, large et étroit.
  - Une capture de chacun des quatre autres jeux sur le web.
  - `flutter analyze` et `flutter test` collés.
  - Puis essai réel par Matéo.

## Limite connue (à juger par Matéo)

Le cadenceur est partagé entre l'API et les images de Yugipedia, à une
requête toutes les 1 100 ms. Si l'on colle un deck pendant que la planche
d'exemple se remplit, la première requête d'API attend que les vignettes
déjà demandées soient passées : jusqu'à environ 9 s de plus, une seule fois
par visite (ensuite elles sont gardées).

L'autre voie serait de charger ces huit vignettes en parallèle, hors du
cadenceur (environ 0,4 s). Elle s'écarte de la règle de FT-118, qui veut la
même cadence pour les images « par prudence ». Elle n'est pas retenue par
défaut.

## Spécification technique

| AC | Couche | Fichier | Action |
|----|--------|---------|--------|
| 1 | presentation | `lib/features/forge/presentation/games/yugioh.dart` | `yugiohWebShowcase` (huit vignettes 300 px) ; `yugiohPresentationFor(web: true)` la rend |
| 1, 4 | test | `test/features/forge/presentation/yugioh/yugioh_presentation_test.dart` | l'attente « vide » devient AC-1 ; desktop inchangé |
| 2, 3 | test | `test/app/yugioh_web_wiring_test.dart` ou un test de l'accueil web | requêtes comptées sur un client injecté, 404 → place dessinée |
| — | fumée | `tool/smoke/ft127_yugipedia_showcase_test.dart` | les huit URL répondent 200 et `image/png` ; hors de `flutter test` |

## Précédents réutilisés

| Mécanisme | Précédent | Réutilisation |
|-----------|-----------|---------------|
| Planche d'exemple par plateforme | `lorcanaShowcaseFor({required bool web})` | même forme |
| Vignettes gardées du web | `thumbnailHosts[YugipediaImages.host]`, `KeptImage` (FT-118) | tel quel |
| Place dessinée pendant le chargement ou en erreur | `WebSheet` (`frameBuilder`, `errorBuilder`) | tel quel |

## Scénarios BDD de cadrage

```gherkin
Feature: Planche d'exemple de Yu-Gi-Oh! sur le web

  Scenario: AC-1 - Les huit vignettes de Yugipedia
    Given la présentation web de Yu-Gi-Oh!
    Then la planche d'exemple compte les huit cartes du deck d'exemple
    And chaque image est une vignette 300 px de img.yugipedia.com

  Scenario: AC-2 - Lues par le cache de la visite
    Given la racine web, Yu-Gi-Oh! choisi, decklist vide
    When l'accueil affiche la planche d'exemple
    Then seules les huit vignettes sont demandées, une fois chacune
    And l'API de Yugipedia n'est pas appelée
    When on passe à Magic puis revient à Yu-Gi-Oh!
    Then aucune vignette n'est redemandée

  Scenario: AC-3 - Vignette purgée
    Given la vignette d'Effect Veiler répond 404
    When l'accueil affiche la planche d'exemple
    Then la case d'Effect Veiler montre la place dessinée « Effect Veiler »
    And les sept autres cases montrent leur vignette

  Scenario: AC-4 - Desktop et mobile inchangés
    Given la présentation hors web de Yu-Gi-Oh!
    Then la planche d'exemple reste celle de YGOPRODeck
```

## Journal

| Date | Fait | Concerne |
|------|------|----------|
| 2026-12-14 | Matéo valide la spec, avec le chargement par le cadenceur partagé (limite connue acceptée). | APPROVED |
| 2026-12-14 | Spec rédigée d'après les relevés du jour et le choix de Matéo (piste C). En attente de sa validation. | Cette spec |
