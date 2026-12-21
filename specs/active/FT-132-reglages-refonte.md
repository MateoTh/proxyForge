---
id: FT-132
title: "Refonte des Réglages : une liste de groupes puis le détail, et trois fonctions nouvelles (détail des traits aux cartes, cartes à deux côtés, disposition Perso)"
status: approved
priority: high
assigned_to: "Matéo"
assigned_agent: "claude"
depends_on: [FT-057, FT-059, FT-063, FT-079, FT-081, FT-100, FT-103, FT-106, FT-130]
evolves: "FT-100 (panneau Réglages desktop à trois onglets), FT-103 (Réglages du téléphone en lignes et feuilles), FT-106 (onglet Ce navigateur du web), FT-059 (forme des traits aux cartes), FT-013 / FT-052 (traits de coin)"
created: 2026-12-21
updated: 2026-12-21
started: 2026-12-21
completed:
sdd_pipeline: proxyforge-sdd
phase: P6
---

# FT-132 : Refonte des Réglages

> **Spec validée par Matéo le 2026-12-21** (« Je valide tout ») : les
> recommandations des questions Q1 à Q8 sont retenues telles quelles (en gras
> dans chaque question ci-dessous, qui reste comme trace des options).
>
> Branche `ft/reglages-refonte` (worktree `../proxyforge-reglages`, depuis
> `main` d196367). Cinq lots, R0 à R4, chacun avec sa boucle tests rouges →
> code → QA → captures montrées à Matéo à côté de la maquette. **R3 et R4
> attendent la fusion de FT-131 dans `main`** (Q5). Pas de fusion dans
> `main`, pas de push, pas de tag, pas de mise en ligne sans le mot de
> Matéo.
>
> **Toujours ouvert** : la spec de FT-130 est fusionnée dans `main` mais
> encore dans `specs/active/` ; cette branche porte donc deux specs actives
> (FT-130 et FT-132). À Matéo de dire si FT-130 passe dans `specs/done/`.

## Contexte

L'écran Réglages est devenu confus (constat de Matéo, 2026-12-21). Sur
`main` d196367 :

- **desktop et web large** (`settings_panel.dart`, 1 415 lignes) : panneau
  de 480 px à trois onglets, **Deck** (Papier, Découpe, Fond perdu,
  Recto-verso, Traits de coupe, Traits aux cartes, Dos de carte, Langue des
  cartes, planche de calibrage), **Rendu** (Upscale de l'illustration,
  Couleur d'impression, paire Avant / Après, planche couleur) et
  **Installation** (Langue de l'app, dossier, moteur, case « continuer sans
  upscale », cache, À propos) ; sur le web, **Ce navigateur** remplace
  Installation et reçoit la planche de calibrage (FT-106) ;
- **téléphone et web étroit** (`mobile_settings_screen.dart`, 603 lignes) :
  une liste en quatre groupes (Impression, Cartes, Fichiers, Application),
  chaque ligne ouvre une feuille de choix ; couleur en préréglages seuls
  (FT-103), ni curseurs ni paire ;
- les réglages sont dans `PrintSettings` / `ForgeSettings`, enregistrés en
  JSON par `SettingsCodec` (version 1), sur disque et dans le navigateur ;
- les traits aux cartes (FT-013, FT-052, FT-059) ont des valeurs fixes :
  droits de **2,5 mm**, arrondis = arc au rayon du jeu + amorces de
  **1,5 mm**, filet noir de **0,25 pt** (≈ 0,09 mm) doublé d'un liseré blanc
  de 0,25 pt, **hors** du format fini ; ils sont grisés et ignorés quand les
  traits de coupe sont sur « Aucun » (FT-059) et en Silhouette (FT-081) ;
- une carte à deux faces de jeu (Scryfall `transform`, `modal_dfc`,
  `double_faced_token`, `reversible_card`) s'imprime toujours en entier :
  le verso au dos en recto-verso, les deux faces côte à côte sinon
  (`PrintPlanner._duplex` / `_simplex`).

Matéo a fait dessiner une refonte par Claude Design ; il retient
l'organisation B (une liste de groupes, puis le détail).

## Décisions de Matéo (2026-12-21, à ne pas rouvrir)

| # | Décision |
|---|----------|
| D1 | **Organisation B** : une liste de groupes, puis le détail. Deux familles, « Cette impression » et « Application ». |
| D2 | **Un seul chantier** : la réorganisation et les trois fonctions nouvelles ensemble. |
| D3 | **Un seul réglage pour les traits aux coins** : « Traits aux cartes » (Aucun, Droits, Arrondis) s'ouvre sur Placement, Longueur, Épaisseur, Couleur. Pas de ligne « Repères aux angles ». |
| D4 | **Traits de coupe** : Recto ou Aucun, jamais au verso (FT-081). |
| D5 | Le menu **Papier** reste en tête du groupe Impression ; la **paire Avant / Après** de la couleur reste. |

Les trois fonctions nouvelles : **détail des traits aux cartes** (placement,
longueur, épaisseur, couleur), **cartes à deux côtés** (imprimer l'avant,
l'arrière ou les deux), **disposition « Perso »** (quatrième disposition de
coupe, avec un lien vers un éditeur).

## Questions pour Matéo — tranchées le 2026-12-21 (recommandations retenues)

Chaque question a une recommandation (en gras), **retenue par Matéo**. « L'app prime » : là où la
maquette s'écarte de ce que fait l'app, on garde l'app (consigne du
2026-12-21), sauf avis contraire de Matéo.

### Q1 — L'entrée « Perso »

L'éditeur de dispositions n'a pas de maquette (la note le met hors
périmètre) : aucun écran d'éditeur n'est possible aujourd'hui
(`design-freeze`). Sans éditeur, « Perso » n'a rien à proposer : le menu
« Serré 3 × 3 » de RB3 suppose des dispositions déjà créées.

| Option | Effet |
|--------|-------|
| **(a) Masquée** | Le segmenté garde trois choix (Massicot, Presse, Silhouette). RB3 n'est pas implémenté. « Perso » arrive avec une FT à part, quand la maquette de l'éditeur existe (modèle de disposition, éditeur, menu, lien). Le reste de FT-132 avance. |
| (b) Chantier bloqué | Toute FT-132 attend la maquette de l'éditeur (`refs/reglages-refonte/BLOCKED.md`). |
| (c) Visible mais grisée | Non dessiné dans la maquette (aucun état « bientôt »), donc interdit par `design-freeze`. Écartée. |

**Recommandation : (a).** Le reste du chantier ne dépend pas de « Perso ».

### Q2 — Les valeurs du détail des traits aux cartes

La maquette donne des exemples (Dehors, Dedans, Les deux ; Noir, Gris,
Blanc ; 5 mm ; 0,25 mm). Proposition : **les valeurs par défaut redonnent
le PDF d'aujourd'hui**, pour qu'un utilisateur qui ne touche à rien ne voie
aucun changement.

| Réglage | Valeurs proposées | Défaut | Aujourd'hui |
|---------|-------------------|--------|-------------|
| Placement | **Dehors** (filet hors du format fini, rien sur la carte), **Dedans** (filet sur la carte, contre le bord), **Les deux** (filet à cheval sur le bord) | Dehors | Dehors (FT-052) |
| Longueur | **1 à 6 mm, pas de 0,5 mm** (− / +). Droits : longueur du trait depuis le coin. Arrondis : longueur de l'amorce qui prolonge l'arc | 2,5 mm | 2,5 mm (droits), 1,5 mm (amorces des arrondis) |
| Épaisseur | **0,05 à 0,5 mm, pas de 0,05 mm** (− / +), liseré compris dans le calcul comme aujourd'hui (liseré = épaisseur du filet) | 0,1 mm | 0,09 mm (0,25 pt) |
| Couleur | **Noir** (filet noir + liseré blanc : lisible sur bordure claire et sombre, c'est le rendu d'aujourd'hui), **Gris** (gris 50 %, sans liseré), **Blanc** (filet blanc + liseré noir) | Noir | Noir + liseré blanc |

Points à trancher :

1. **Longueur des arrondis.** Recommandé : une seule valeur ; un
   utilisateur déjà enregistré sur « Arrondis » est relu à **1,5 mm**, tous
   les autres à 2,5 mm — son PDF ne change pas. Alternative : 2,5 mm pour
   tout le monde (les amorces des arrondis s'allongent de 1 mm).
2. **Épaisseur par défaut.** Recommandé : **0,1 mm** (chiffre rond ; le
   filet s'épaissit de 0,01 mm, invisible à l'œil). Alternative : 0,09 mm
   pour un PDF identique à l'octet près.
3. **Gris et Blanc** : sens proposé ci-dessus (Gris sans liseré, Blanc avec
   liseré noir). À valider.
4. **Résumé de la ligne « Détail »** : « Dehors · 2,5 mm · 0,1 mm · noir »
   (ordre de la maquette ; anglais « Outside · 2.5 mm · 0.1 mm · black »).
5. **Fermé à l'ouverture** (supposition c de la maquette) : le détail est
   replié à chaque ouverture des Réglages. Recommandé : oui.

### Q3 — Cartes à deux côtés

**Valeur par défaut recommandée : « Les deux »** (supposition d de la
maquette) : c'est le comportement d'aujourd'hui, aucun PDF ne change pour
qui ne touche à rien.

Ce qui s'imprime pour une carte à deux faces de jeu (proposition) :

| Choix | Recto-verso activé | Recto-verso désactivé |
|-------|--------------------|-----------------------|
| **Avant** | La face avant au recto ; au verso, le **dos des cartes** choisi, comme une carte à une face (rien si aucun dos n'est choisi) | La face avant seule, un emplacement |
| **Arrière** | La face arrière au recto ; au verso, le dos des cartes choisi (rien sinon) | La face arrière seule, un emplacement |
| **Les deux** | Avant au recto, arrière au verso (aujourd'hui) | Les deux faces côte à côte, deux emplacements (aujourd'hui) |

Points à trancher :

1. **Périmètre** recommandé : les cartes dont la source donne deux faces
   imprimables (Magic : `transform`, `modal_dfc`, `double_faced_token`,
   `reversible_card` ; les autres jeux n'en ont pas aujourd'hui) et les
   designs perso qui ont un verso. **Pas** les paires de jetons recto-verso
   écrites par l'utilisateur dans `// Jetons` (FT-023) : ce sont deux jetons
   différents qu'il a choisi d'associer.
2. **Le pipeline ne change pas** : les deux faces sont toujours récupérées
   et upscalées (l'Aperçu montre le verso, FT-064). Ne pas upscaler la face
   non imprimée ferait gagner du temps mais touche le pipeline et le cache :
   recommandé **hors périmètre** (carte à part si Matéo le veut).
3. **Le compte de cartes** (Terminé, résumé de planche) reste celui des
   exemplaires physiques, comme aujourd'hui.
4. Le réglage ne se grise **jamais** : il vaut avec et sans recto-verso.

### Q4 — Les écarts d'écran étroit

1. **Papier et Disposition** figurent au premier niveau (RB8, RB10) **et**
   dans le détail Impression (RB9). Options : **(a) aux deux endroits, même
   valeur** (le détail en a besoin : Fond perdu et les traits dépendent de
   la disposition, « Selon la disposition · … ») ; (b) au premier niveau
   seulement ; (c) dans le détail seulement. **Recommandation : (a)**, comme
   la maquette.
2. **« Fichiers et moteur » sur téléphone** : l'app mobile n'a pas de
   moteur. **Recommandation : le groupe s'appelle « Fichiers »** (titre
   actuel du groupe mobile) et contient le dossier de sortie et le cache.
   Sur le web étroit, « Ce navigateur » comme sur le web large.

### Q5 — Lots et ordre avec FT-131

FT-131 (fond perdu prolongé, `ft/fond-perdu`, en P5, non fusionnée) modifie
`print_planner.dart`, `pdf_document.dart` et `test/l10n/settings_scenes.dart`.
Le détail des traits aux cartes et les cartes à deux côtés touchent les deux
premiers. La réorganisation de l'écran ne touche que les widgets.

| Lot | Contenu | Écrans | Dépend de |
|-----|---------|--------|-----------|
| **R0 — Modèle** | Champs nouveaux de `PrintSettings` (placement, longueur, épaisseur, couleur des traits aux cartes ; cartes à deux côtés), codec, relecture des anciens réglages | — | — |
| **R1 — Desktop et web large** | Tiroir 720 px, liste 232 px, détail ; les quatre groupes « Cette impression » et les groupes « Application », avec les réglages existants | RB1, RB1c, RB4, RB5 (sans « Cartes à deux côtés »), RB6, RB7, RB12, RB13, RB11, RB15 | R0 |
| **R2 — Téléphone et web étroit** | Premier niveau (Papier, Disposition, groupes), détail en second écran avec retour, libellés au-dessus des contrôles | RB8, RB9, RB10, RB14 (sans « Cartes à deux côtés ») | R1 |
| **R3 — Détail des traits aux cartes** | Ligne « Détail » et son tiroir sur les trois plateformes ; tracé dans le plan et le PDF | RB2, RB16 | R2, **FT-131 fusionnée dans `main`** |
| **R4 — Cartes à deux côtés** | Le réglage sur les trois plateformes ; plan des planches | RB5, RB14, RB15 (ligne complète) | R2, **FT-131 fusionnée dans `main`** |

**Recommandation** : R0 à R2 tout de suite (aucun fichier commun avec
FT-131) ; R3 et R4 après la fusion de FT-131 dans `main`, branche rebasée
dessus. Chaque lot a sa boucle tests rouges → code → QA → captures montrées
à Matéo à côté de la maquette. Si FT-131 n'est pas fusionnée à la fin de R2,
R3 et R4 attendent (pas de travail sur deux versions du planificateur).

### Q6 — Écarts entre la maquette et l'app, non listés le 2026-12-21

Relevés à la lecture du code ; recommandation « l'app prime » sauf mention.

| # | Maquette | App aujourd'hui | Recommandation |
|---|----------|-----------------|----------------|
| E1 | RB7 : en Silhouette, Fond perdu et Traits aux cartes sont actifs | Silhouette : fond perdu fixe (0,625 mm depuis FT-131) et aucun trait aux cartes (ils brouilleraient le capteur, FT-081) | **Grisés en Silhouette**, avec la note de la disposition |
| E2 | Traits aux cartes indépendants des traits de coupe (RB7 : coupe sur « Aucun », traits aux cartes sur « Droits ») | Traits aux cartes grisés et ignorés si les traits de coupe sont sur « Aucun » (FT-059) | **Indépendants** (D3 en fait un réglage à part) ; à la relecture d'anciens réglages avec traits de coupe sur « Aucun », traits aux cartes mis sur « Aucun » pour garder le même PDF |
| E3 | RB4 : pas de « Planche couleur » | Bouton « Planche couleur » et sa phrase sous la paire (FT-060) | **Gardée**, en fin de groupe Couleur, après la note du pilote |
| E4 | RB15 : web sans planche de calibrage | Web : planche de calibrage dans « Ce navigateur » (FT-106) | **Gardée sur le web**, à la même place que sur desktop (bloc « Alignement du recto-verso ») ; alternative : la retirer du web comme la maquette |
| E5 | « Cartes et illustration » partout, résumé « Anglais · 100 % » | Pas d'upscale sur le web ni sur le téléphone | Web et téléphone : **groupe « Cartes »**, Langue des cartes seule, résumé = la langue |
| E6 | Couleur dessinée sur desktop seulement (RB4) | Téléphone : préréglages seuls, ni curseurs ni paire (décision FT-103) | **Téléphone inchangé** : Neutre, Lumineux, Vif, en segmenté pleine largeur |
| E7 | « Dernier calibrage : 12 décembre » | L'app ne retient pas de date ; la phrase dit l'état de la dernière planche demandée | **Phrase actuelle**, sans date |
| E8 | RB6 : dossier, moteur, cache | Aussi la case « Continuer sans upscale » (FT-043) | **Gardée**, sous le moteur |
| E9 | « Dos intégrés / Image choisie », tuiles Officiel, PROXY, Not for sale, Image… | Tuiles Aucun, Officiel, Classique uni, Proxy, image perso ; dos grisés sans recto-verso | Segmenté de la maquette ; **tuile « Aucun » et noms de l'app gardés** ; bloc grisé sans recto-verso |
| E10 | Groupe « Langue » | FT-130 proscrit « Langue » seul (se confond avec « Langue des cartes ») | Groupe **« Langue de l’app »** |
| E11 | « Part d'agrandissement », « Moteur d'agrandissement » | Glossaire FT-130 : « upscale » (« Upscale de l’illustration », « Moteur d’upscale ») | **Vocabulaire de l'app** (« Upscale de l’illustration », « Moteur d’upscale ») ; alternative : la copy de la maquette |
| E12 | À propos : pas de détail dessiné ; Ce navigateur : pas de détail dessiné | Version, copyright, crédits moteur, source, licences ; Images, réglages conservés, « Sur le web » | **Contenu actuel**, mis en page avec les règles de la maquette (titres, notes, boutons existants) |
| E13 | Segment choisi sans coche | `ForgeSegmented` met une coche devant le segment choisi (charte Forge) | **Coche gardée** (aucun nouveau composant) |

### Q7 — Les écrans que la maquette ne dessine pas

La maquette dessine 16 écrans ; il en faut davantage (chaque groupe sur
chaque plateforme). Proposition : **les dériver** des écrans dessinés et des
règles de la note (« Mesures »), sans composant nouveau, et les montrer à
Matéo à côté de leur modèle avant QA :

| Écran à dériver | Dérivé de |
|-----------------|-----------|
| Téléphone et web étroit : Cartes, Couleur, Langue de l'app, Fichiers (ou Ce navigateur), À propos | RB12, RB4, RB13, RB6 + règles d'écran étroit (libellé au-dessus, contrôle pleine largeur, retour en barre du haut) |
| Desktop et web large : À propos, Ce navigateur | RB6 (même gabarit de détail) |
| Clair de chaque écran | RB1c (seul écran dessiné en clair) |

Alternative : demander à Claude Design les écrans manquants avant P2.

### Q8 — Copy nouvelle (français / anglais)

| Français (maquette) | Anglais proposé | Remplace |
|---------------------|-----------------|----------|
| Cette impression | This print | — |
| Application | App | (titre mobile FT-130, déjà « App ») |
| Disposition de coupe | Cutting layout | « Découpe » / “Cutting” |
| Selon la disposition · Massicot | Depends on layout · Paper trimmer | — |
| Les petits traits aux coins de chaque carte. | The small marks at each card’s corners. | — |
| Détail / Détail des traits aux cartes | Details / Corner mark details | — |
| Placement · Dehors, Dedans, Les deux | Position · Outside, Inside, Both | — |
| Longueur / Épaisseur / Couleur · Noir, Gris, Blanc | Length / Thickness / Color · Black, Gray, White | — |
| Recto-verso et dos | Double-sided and backs | — |
| Alignement du recto-verso | Double-sided alignment | — |
| Dos des cartes · Dos intégrés, Image choisie | Card backs · Built-in backs, Chosen image | « Dos de carte » |
| Cartes à deux côtés · Avant, Arrière, Les deux | Two-sided cards · Front, Back, Both | — |
| Pour les cartes qui ont deux faces de jeu, comme Valki. Sans recto-verso, les deux faces sont imprimées côte à côte. | For cards with two playable faces, like Valki. Without double-sided printing, both faces are printed side by side. | — |
| Cartes et illustration | Cards and illustration | — |
| Couleur | Color | « Couleur d’impression » / “Print color” |
| N’ajoutez pas de correction de couleur dans le pilote de l’imprimante : les deux s’additionneraient. | Don’t add color correction in the printer driver: the two would add up. | (note existante à vérifier) |
| Fichiers et moteur | Files and engine | — |
| Repères d’angle lus par la machine : les traits de coupe sont désactivés. | Corner marks read by the machine: cut marks are turned off. | note Silhouette actuelle |
| Cartes bord à bord : une coupe sépare deux cartes. | Cards edge to edge: one cut separates two cards. | note Massicot actuelle |

Les notes propres aux dispositions (Massicot, Presse, Silhouette) existent
déjà dans l'app (`cutLayoutTooltip`, `settingsPrintNote`,
`silhouetteTemplatesNote`) : **recommandé de garder les phrases de l'app**
là où la maquette en propose une autre, sauf avis de Matéo. Le glossaire
FT-130 s'applique (« corner marks », « cut marks », « bleed »…).

## Objectif

Réorganiser l'écran Réglages selon la maquette (organisation B), sur
desktop, web et téléphone, et y loger le détail des traits aux cartes et les
cartes à deux côtés, sans perdre aucun réglage enregistré ni aucune fonction
existante ; « Perso » selon Q1.

## Hiérarchie des sources

| Rang | Source | Référence | Notes d'usage |
|------|--------|-----------|---------------|
| 1 | Spec active | `specs/active/FT-132-reglages-refonte.md` | Source de vérité exécutable |
| 2 | Demande et décisions de Matéo | D1 à D5 (2026-12-21) ; réponses à Q1 à Q8 | Intention |
| 3 | Maquette | `refs/reglages-refonte/` (HTML, note, captures RB1 à RB16) | Canonique pour l'écran Réglages ; l'app prime sur les écarts listés |
| 4 | Charte Forge | `refs/maquette/` | Composants, couleurs, typographie |
| 5 | Script de référence | `refs/proxyforge/proxyforge.py` | Pas de réglages d'impression dans le script : aucun écart de fidélité |

## Référence design canonique

`refs/reglages-refonte/proxyforge-reglages-refonte.html` (export Claude
Design du 2026-12-21, deuxième version) et sa note
`proxyforge-reglages-refonte.md`. Captures : `refs/reglages-refonte/captures/`.
App d'aujourd'hui, pour comparaison : `refs/reglages-refonte/avant/` ;
**`refs/reglages-refonte/avant/index.html`** montre chaque écran RB à côté
de son équivalent actuel (servir `refs/`, voir le README du dossier).

| Flux / écran | Breakpoint | Référence retenue | Usage autorisé |
|--------------|------------|-------------------|----------------|
| Impression, à l'ouverture | desktop 960 × 680, sombre / clair | RB1 / RB1c | Pixel près (mesures de la note) |
| Détail des traits aux cartes déplié / grisé | desktop | RB2 / RB16 | idem |
| Disposition Perso | desktop | RB3 | **Selon Q1** (recommandé : non implémenté) |
| Couleur | desktop | RB4 | idem, + planche couleur (E3) |
| Recto-verso et dos | desktop | RB5 | idem, écarts E7, E9 |
| Fichiers et moteur | desktop | RB6 | idem, + case E8 |
| Silhouette | desktop | RB7 | idem, écart E1 |
| Cartes et illustration | desktop | RB12 | idem, copy E11 |
| Langue de l'app | desktop | RB13 | idem, titre E10 |
| Premier niveau | téléphone 390 × 844 | RB8 | idem, Q4 |
| Détail Impression | téléphone | RB9 | idem |
| Recto-verso et dos | téléphone | RB14 | idem |
| Premier niveau | web étroit (< 720 px) | RB10 | idem |
| Impression | web large (≥ 720 px) | RB11 | idem |
| Recto-verso et dos | web large | RB15 | idem, écart E4 |

## Contrat UI / copy / responsive

Mesures relevées dans la page de la maquette (cadre desktop 960 × 680,
téléphone 390 × 844, web large 1280 × 800). Composants : ceux de l'app
(`ForgeSegmented`, menus, `ForgeSlider`, boutons Forge, cases de dos,
compteur − / + des jetons rendu partageable), aucun nouveau (E13 : le
segment choisi garde sa coche).

### Grand écran (desktop, web ≥ 720 px) — RB1 à RB7, RB11 à RB13, RB15, RB16

| Bloc | Mesures et règles |
|------|-------------------|
| Tiroir | 720 px de large, collé à droite, pleine hauteur, fond `sf`, filet gauche `bd`, ombre Forge ; voile `scrim` sur le reste (inchangé) |
| En-tête | 56 px, « Réglages » `title` (20) gras `fg1`, marge gauche 24 ; croix 32 à droite ; filet bas `bd` |
| Liste des groupes | 232 px à gauche, filet droit `bd`, défile seule |
| Légende de famille | « Cette impression » / « Application », Martian Mono 12 `fg3`, 37 px de haut, marge gauche 20, texte en bas |
| Ligne de groupe | 50 px + filet haut `bd` de 1 ; marges 20 / 16 ; titre 14 gras `fg1`, résumé 12 `fg3` dessous ; chevron 16 `fg3` à droite ; **ligne courante inversée** : fond `fg1`, texte `bg`, sans chevron ; survol `hl` |
| Détail | Marges 18 / 24, défile seul ; titre du groupe `title` (20) gras `fg1`, puis 12 ; lignes espacées de 8 |
| Ligne de réglage | 32 px : libellé 14 `fg3` à gauche, contrôle à droite (12 d'écart) |
| Réglage à libellé dessus | « Disposition de coupe » : libellé 14 `fg3`, 6, segmenté pleine largeur à segments égaux |
| Bloc rattaché | Marge gauche 5, filet gauche 2 `fg3`, retrait 14, marges 2 en haut et en bas, éléments espacés de 5 ; légende Martian Mono 12 `fg3` |
| Note | 12 `fg3`, interligne 1,5 |
| Grisé | Opacité 0,45, inerte (comme aujourd'hui) |

### Écran étroit (téléphone, web < 720 px) — RB8 à RB10, RB14

| Bloc | Mesures et règles |
|------|-------------------|
| Barre du haut | Barre mobile existante (56) ; premier niveau : « ‹ Réglages » (retour vers l'écran d'avant) ; détail : « ‹ <groupe> » (retour au premier niveau) |
| Premier niveau | Marges 16 ; « Papier » libellé 14 `fg3` puis menu pleine largeur ; « Disposition de coupe » libellé puis segmenté pleine largeur ; filet ; légendes de famille et lignes de groupe de **56 px** (titre 14 gras, résumé 12, chevron) |
| Détail | Second écran, mêmes contenus que le grand écran ; **libellé au-dessus de son contrôle**, contrôle pleine largeur (segmentés à segments égaux) |
| Cases de dos | Rangée qui défile à l'horizontale si elle dépasse |

### Groupes, contenu et résumés

| Famille | Groupe (fr / en) | Résumé de la ligne | Contenu du détail, dans l'ordre |
|---------|------------------|--------------------|---------------------------------|
| Cette impression | Impression / Print | `A4 · Massicot · 1 mm` (Silhouette : `A4 · Silhouette`, fond perdu fixe) | Papier (menu, libellé `A4 · 210 × 297 mm`, largeur 220 sur grand écran) ; Disposition de coupe (Massicot, Presse, Silhouette — « Perso » masquée, Q1) ; ligne de grille mono 12 `fg3` ; bloc « Selon la disposition · <nom> » : Fond perdu, Traits de coupe, Traits aux cartes, note « Les petits traits aux coins de chaque carte. », [R3 : ligne Détail], note de la disposition (phrase de l'app, `cutLayoutTooltip`), en Silhouette + note de grisé et gabarits |
| | Recto-verso et dos / Double-sided and backs | `Bord long · Officiel` ; `Désactivé` sans recto-verso | Recto-verso (segmenté) et la note du retournement (`duplexNote`, déplacée ici) ; bloc « Alignement du recto-verso » : bouton Planche de calibrage et sa phrase (desktop, web, téléphone, E4, E7) ; bloc « Dos des cartes » : segmenté « Dos intégrés / Image choisie » puis les cases (Aucune, dos du jeu, Personnalisée…) et le nom du fichier choisi, grisé sans recto-verso avec sa note (E9) ; [R4 : Cartes à deux côtés et sa note] |
| | Cartes et illustration / Cards and illustration (desktop) — Cartes / Cards (web, téléphone, E5) | `Anglais · 100 %` (desktop) ; `Anglais` (web, téléphone) | Langue des cartes (menu) et sa note (`mobileLanguageSheetNote`) ; desktop : Upscale de l’illustration (titre + %, curseur, « Texte seul » / « Toute la carte », notes existantes, grisé si l'upscale est coupé) |
| | Couleur / Color | nom du préréglage | Préréglages (desktop : Neutre, Lumineux, Vif, Personnalisé ; téléphone : les trois premiers, E6) ; desktop, bloc « Personnalisé » : Tons moyens, Vibrance ; desktop : paire Avant / Après ; note (`colorNote`) ; desktop et web : Planche couleur et sa phrase (E3) |
| Application | Langue de l’app / App language (E10) | nom de la langue, dans sa langue | Langue de l’app (segmenté Français / English) |
| | Fichiers et moteur / Files and engine (desktop) — Fichiers / Files (téléphone, Q4) — Ce navigateur / This browser (web) | desktop et téléphone : `1,3 Go de cache` / `1.3 GB cache` ; web : `14 Mo d’images` / `14 MB of images` ; `—` si inconnu | Desktop : Dossier de sortie (champ + Modifier…), Moteur d’upscale (état, modèle, case « continuer sans upscale », E8), Cache des images (chemin, taille, Vider le cache). Téléphone : Dossier de sortie (valeur), Images des cartes (taille, Vider le cache). Web : Images, Réglages, Sur le web (contenu actuel) |
| | À propos / About | version de l'app (`appVersion`) | Contenu actuel : nom, version et build, copyright, desktop : crédits et source du moteur ; bouton Licences (E12) |

Ouverture : grand écran sur **Impression** ; écran étroit sur le premier
niveau. Le groupe affiché n'est pas retenu d'une ouverture à l'autre.
L'ouverture de **Couleur** charge la carte d'exemple de la paire (rôle de
l'ancien onglet Rendu, `loadRenderSample`).

Pied du premier niveau sur téléphone : la ligne « Upscale indisponible sur
mobile… » reste (app).

### Copy nouvelle (français / anglais)

| Clé (proposée) | Français | Anglais |
|----------------|----------|---------|
| familyPrint | Cette impression | This print |
| familyApp | Application | App |
| cutLayoutRowLabel (changé) | Disposition de coupe | Cutting layout |
| dependsOnLayout | Selon la disposition · Massicot | Depends on layout · Paper trimmer |
| cardMarksNote | Les petits traits aux coins de chaque carte. | The small marks at each card’s corners. |
| silhouetteGreyNote | Repères d’angle lus par la machine : fond perdu et traits sont désactivés. | Corner marks read by the machine: bleed and marks are turned off. |
| duplexGroupTitle | Recto-verso et dos | Double-sided and backs |
| duplexAlignLegend | Alignement du recto-verso | Double-sided alignment |
| backRowTitle (changé) | Dos des cartes | Card backs |
| backSourceLabel | Dos intégrés · Image choisie | Built-in backs · Chosen image |
| cardsIllustrationTitle | Cartes et illustration | Cards and illustration |
| colorGroupTitle (changé) | Couleur | Color |
| customLegend | Personnalisé | Custom |
| filesEngineTitle | Fichiers et moteur | Files and engine |
| cacheSummary | 1,3 Go de cache | 1.3 GB cache |
| webImagesSummary | 14 Mo d’images | 14 MB of images |
| cardMarkDetailRow (R3) | Détail | Details |
| cardMarkDetailLegend (R3) | Détail des traits aux cartes | Corner mark details |
| cardMarkPlacement (R3) | Placement · Dehors, Dedans, Les deux | Position · Outside, Inside, Both |
| cardMarkLength / Width (R3) | Longueur / Épaisseur | Length / Thickness |
| cardMarkColor (R3) | Couleur · Noir, Gris, Blanc | Color · Black, Gray, White |
| cardMarkSummary (R3) | Dehors · 2,5 mm · 0,1 mm · noir | Outside · 2.5 mm · 0.1 mm · black |
| twoSidedRow (R4) | Cartes à deux côtés · Avant, Arrière, Les deux | Two-sided cards · Front, Back, Both |
| twoSidedNote (R4) | Pour les cartes qui ont deux faces de jeu, comme Valki. Sans recto-verso, les deux faces sont imprimées côte à côte. | For cards with two playable faces, like Valki. Without double-sided printing, both faces are printed side by side. |

Titres repris tels quels : « Impression », « Papier », « Fond perdu »,
« Traits de coupe », « Traits aux cartes », « Recto-verso », « Langue des
cartes », « Upscale de l’illustration », « Langue de l’app », « Dossier de
sortie », « Moteur d’upscale », « Cache des images », « Ce navigateur »,
« À propos » (E11 : vocabulaire « upscale » de l'app).

### Copy interdite

| Libellé à proscrire | Pourquoi | Libellé retenu |
|---------------------|----------|----------------|
| « Repères aux angles » | D3 : un seul réglage | « Traits aux cartes » + « Détail » |
| « Forme des traits » | correction 4 de la maquette | « Traits aux cartes » |
| « Langue » seul | FT-130 | « Langue de l’app » |
| « Part d’agrandissement », « Moteur d’agrandissement » | E11 | « Upscale de l’illustration », « Moteur d’upscale » |
| Traits de coupe « Verso » / « Recto et verso » | D4, FT-081 | Recto, Aucun |
| « Perso » dans la disposition | Q1 | (masquée) |
| Une date de calibrage | E7 | phrase de l'état de la planche |
| « Deck », « Rendu », « Installation » (onglets) | organisation B | les groupes ci-dessus |

## Invariants de cohérence

- Un réglage a **une seule valeur**, quel que soit l'endroit où il est
  affiché (Papier et Disposition au premier niveau et dans le détail).
- Le résumé d'une ligne de groupe suit la valeur en direct.
- Rien ne change dans le PDF d'un utilisateur qui ne touche à rien (défauts
  et relecture, voir Persistance), sauf l'épaisseur par défaut si Q2.2
  retient 0,1 mm.
- Les traits de coupe ne sont jamais au verso (D4).
- Les clés de test existantes (`ForgeKeys`, `MobileKeys`) des réglages
  conservés restent valables ou sont renommées dans le même lot.

## Variantes de domaine

| Entité | Champ / enum | Valeur | Comportement décidé | Preuve (test) |
|--------|--------------|--------|---------------------|---------------|
| `CutLayout` | `guillotine`, `press` | — | Fond perdu, traits de coupe, traits aux cartes actifs | R1, R3 |
| `CutLayout` | `silhouette` | — | Fond perdu, traits de coupe, traits aux cartes grisés et ignorés (E1) | R1 |
| `CutLayout` | `custom` (« Perso ») | — | **Pas créé** dans FT-132 (Q1) | — |
| `CardMarks` | `none` | — | Détail grisé (RB16), aucun trait | R3 |
| `CardMarks` | `straight` / `rounded` | — | Détail actif ; tracé selon placement, longueur, épaisseur, couleur | R3 |
| `CardMarkPlacement` (nouveau) | `outside`, `inside`, `both` | défaut `outside` | Q2 | R0, R3 |
| `CardMarkColor` (nouveau) | `black`, `gray`, `white` | défaut `black` | Q2 | R0, R3 |
| `PrintSettings.cardMarkLength` (nouveau, mm) | 1 → 6, pas 0,5 | défaut 2,5 (1,5 relu pour « Arrondis », Q2.1) | borné et arrondi au pas | R0 |
| `PrintSettings.cardMarkWidth` (nouveau, mm) | 0,05 → 0,5, pas 0,05 | défaut 0,1 (Q2.2) | borné et arrondi au pas | R0 |
| `TwoSidedPrint` (nouveau, champ `twoSided`) | `front`, `back`, `both` | défaut `both` | Q3 | R0, R4 |
| `Duplex` | `off` / `longEdge` / `shortEdge` | — | croisé avec `TwoSidedPrint` (table Q3) | R4 |
| Plateforme | desktop / web large / web étroit / téléphone | — | Groupes selon Q4 à Q6 | R1, R2 |

## Persistance

Même fichier, même `SettingsCodec` (desktop : JSON sur disque ; web :
`WebSettingsStore`). **Version inchangée (1)** : les clés nouvelles
s'ajoutent sous `print`, un champ absent ou inconnu reprend la valeur
initiale (règle existante du codec).

| Cas | Lecture |
|-----|---------|
| Fichier d'avant FT-132 | Clés nouvelles absentes → défauts ; si `cutMarks` = `none`, `cardMarks` relu à `none` (E2) ; si `cardMarks` = `rounded`, longueur relue à 1,5 mm (Q2.1) |
| Fichier FT-132 | Valeurs lues, nombres bornés et arrondis au pas |
| Fichier FT-132 relu par une version d'avant | Clés nouvelles ignorées ; ce qui existait est relu tel quel |
| Valeur inconnue (enum) | Défaut |

## Critères d'acceptation

### R0 — Modèle

- [x] AC-1 : `PrintSettings` porte `cardMarkPlacement` (`outside`, `inside`,
  `both` ; défaut `outside`), `cardMarkLength` (1 → 6 mm, pas 0,5 ; défaut
  2,5), `cardMarkWidth` (0,05 → 0,5 mm, pas 0,05 ; défaut 0,1),
  `cardMarkColor` (`black`, `gray`, `white` ; défaut `black`) et `twoSided`
  (`front`, `back`, `both` ; défaut `both`) ; les setters bornent et
  arrondissent au pas.
- [x] AC-2 : le codec écrit ces cinq valeurs sous `print` et les relit à
  l'identique ; version 1 inchangée.
- [x] AC-3 : un fichier d'avant FT-132 (sans `cardMarkLength`) est relu sans
  perte : défauts pour les clés absentes ; `cardMarks` relu à `none` si
  `cutMarks` vaut `none` (E2) ; longueur relue à 1,5 mm si `cardMarks` vaut
  `rounded` (Q2.1), 2,5 sinon. Valeur inconnue → défaut ; nombre hors bornes
  → borné et arrondi.

### R1 — Desktop et web large

- [x] AC-4 : les Réglages s'ouvrent en tiroir de 720 px : en-tête, liste des
  groupes (232 px) à gauche, détail d'**Impression** à droite ; cliquer une
  ligne affiche son groupe et l'inverse dans la liste (RB1, RB1c, RB11).
- [x] AC-5 : chaque groupe a le contenu et l'ordre du contrat (table
  « Groupes, contenu et résumés ») ; chaque réglage d'avant FT-132 y est, en
  un seul endroit ; les onglets Deck, Rendu, Installation et Ce navigateur
  n'existent plus.
- [x] AC-6 : en Silhouette, Fond perdu, Traits de coupe et Traits aux cartes
  sont grisés et inertes, avec la note de grisé (RB7, E1) ; jusqu'à R3, Traits
  aux cartes reste grisé quand les traits de coupe sont sur « Aucun »
  (FT-059). *Depuis R3, ce second point est remplacé par AC-15 (E2).*
- [x] AC-7 : ouvrir **Couleur** charge la carte d'exemple (paire Avant /
  Après) ; la paire, les curseurs du personnalisé et la planche couleur y
  sont (RB4, E3).
- [x] AC-8 : web large : groupe « Cartes » sans upscale, « Ce navigateur »
  à la place de « Fichiers et moteur », planche de calibrage dans
  « Recto-verso et dos » (RB11, RB15, E4, E5).
- [x] AC-9 : le résumé de chaque ligne suit la valeur en direct (contrat).

### R2 — Téléphone et web étroit

- [x] AC-10 : premier niveau : Papier, Disposition de coupe, légendes de
  famille, lignes de groupe de 56 px avec résumé et chevron, puis la ligne
  « Upscale indisponible… » sur téléphone (RB8, RB10).
- [x] AC-11 : une ligne ouvre le détail en second écran titré du nom du
  groupe ; le retour de la barre ramène au premier niveau ; au premier
  niveau, il quitte les Réglages comme aujourd'hui (RB9, RB14).
- [x] AC-12 : dans le détail, libellé au-dessus du contrôle pleine largeur ;
  téléphone : Couleur à trois préréglages (E6), « Fichiers » (dossier,
  images des cartes, vider), « À propos » (version, licences) ; web étroit :
  « Ce navigateur » ; Papier et Disposition aussi dans le détail Impression,
  même valeur (Q4).

### R3 — Détail des traits aux cartes (après la fusion de FT-131)

- [x] AC-13 : ligne « Détail » et son résumé sous « Traits aux cartes »,
  repliée à chaque ouverture ; dépliée (bloc « Détail des traits aux
  cartes »), elle montre Placement, Longueur, Épaisseur, Couleur (RB2) ;
  grisée avec « Aucun » (RB16) et en Silhouette ; sur grand et petit écran.
- [x] AC-14 : le PDF trace les traits aux cartes (droits et arrondis) avec
  ces quatre valeurs ; aux défauts, le tracé est celui d'avant FT-132, sauf
  l'épaisseur (0,1 mm au lieu de 0,09 mm, Q2.2).
- [x] AC-15 : les traits aux cartes ne dépendent plus des traits de coupe
  (E2) : grisés seulement en Silhouette, tracés même sans traits de coupe.

### R4 — Cartes à deux côtés (après la fusion de FT-131)

- [x] AC-16 : « Cartes à deux côtés » (Avant, Arrière, Les deux) en fin de
  « Recto-verso et dos », avec sa note, jamais grisé (RB5, RB14, RB15).
- [x] AC-17 : le plan des planches applique la table de Q3, avec et sans
  recto-verso, aux cartes à deux faces de la source et aux designs perso à
  verso ; les paires de jetons de `// Jetons` ne changent pas.

### Transverses

- [x] AC-18 : tout texte nouveau existe en français et en anglais
  (`AppStrings`) ; les tests de copy de FT-130 passent.
- [x] AC-19 : à chaque lot, captures de l'app à côté de l'écran de maquette,
  sombre et clair, desktop, téléphone et web, montrées à Matéo.
- [x] AC-20 : `flutter analyze` sans erreur ni avertissement ; suite verte
  (hors échecs connus aussi rouges sur `main`).

## Cible de convergence

### Architecture cible

- `SettingsPanel` (desktop / web large) et `MobileSettingsScreen` (étroit)
  partagent la **description des groupes** (titre, résumé, contenu selon la
  plateforme) ; chaque écran garde sa mise en page.
- Le contenu de chaque groupe est un widget par groupe, réutilisé dans le
  tiroir et dans le second écran étroit.
- Le tracé des traits aux cartes lit ses paramètres dans le plan
  (`PrintPage`), pas en constantes du PDF.

### Reliquats / dépréciations

- `SettingsTab` (Deck, Rendu, Installation) et l'onglet Ce navigateur en
  segmenté : supprimés.
- Feuilles de choix du téléphone pour les réglages devenus segmentés :
  supprimées si plus aucun appelant.
- `PrintPlanner.cornerMarkLength`, `roundedTailLength` et les épaisseurs en
  dur de `pdf_document.dart` : remplacés par les réglages.

## Spécification technique

### Fichiers impactés (prévision)

| Lot | Couche | Fichier | Action |
|-----|--------|---------|--------|
| R0 | domaine | `domain/models/print_settings.dart` | champs et enums nouveaux |
| R0 | domaine | `domain/settings_codec.dart` | clés nouvelles, relecture |
| R1 | présentation | `presentation/widgets/settings_panel.dart` | réécrit en liste + détail |
| R1 | présentation | `presentation/widgets/settings_groups.dart` (nouveau) | groupes, résumés et contenus partagés grand écran / étroit |
| R1 | présentation | `presentation/cubit/forge_state.dart` | `SettingsTab` supprimé |
| R1 | présentation | `presentation/forge_page.dart` | largeur du tiroir |
| R1, R2 | l10n | `lib/l10n/**` | copy nouvelle FR / EN |
| R2 | présentation | `presentation/mobile/screens/mobile_settings_screen.dart` | premier niveau + détail |
| R2 | présentation | `presentation/mobile/mobile_forge_page.dart` | navigation vers le détail |
| R3 | domaine | `domain/print_planner.dart`, `domain/models/print_plan.dart` (ou équivalent) | traits paramétrés |
| R3 | données | `data/pdf/pdf_document.dart` | épaisseur, couleur, placement |
| R4 | domaine | `domain/print_planner.dart` | faces imprimées selon le choix |

## Précédents réutilisés

| Mécanisme | Précédent | Réutilisé tel quel / étendu / aucun |
|-----------|-----------|--------------------------------------|
| Grisé 0,45 inerte | `settings_panel.dart` `_greyed` | tel quel |
| Segmentés | `ForgeSegmented` | tel quel |
| Compteur − / + | `token_section.dart` `_Stepper` | rendu partageable |
| Relecture tolérante | `SettingsCodec.decode` | étendu |
| Captures de l'app | `tool/qa/ft100_*`, `ft103_*`, `ft106_*` | repris dans des outils `tool/qa/ft132_*` |

## Scénarios BDD de cadrage

### Couche domaine (R0)

```gherkin
Feature: Réglages d'impression FT-132

  Scenario: AC-1 - Défauts des valeurs nouvelles
    Given des réglages d'impression neufs
    Then les traits aux cartes sont dehors, longs de 2,5 mm, épais de 0,1 mm, noirs
    And les cartes à deux côtés valent « Les deux »

  Scenario: AC-1 - Bornes et pas
    When je règle la longueur à 7,3 mm puis à 0,2 mm puis à 3,2 mm
    Then elle vaut 6, puis 1, puis 3 mm
    When je règle l'épaisseur à 0,62 mm puis à 0,01 mm puis à 0,13 mm
    Then elle vaut 0,5, puis 0,05, puis 0,15 mm

  Scenario: AC-2 - Aller-retour du codec
    Given des réglages avec placement « Les deux », 4 mm, 0,3 mm, gris, « Arrière »
    When je les encode puis les décode
    Then je retrouve exactement les mêmes réglages

  Scenario: AC-3 - Fichier d'avant FT-132, traits de coupe sur « Aucun »
    Given un fichier sans clé cardMarkLength, cutMarks « none », cardMarks « straight »
    When je le décode
    Then cardMarks vaut « none » et la longueur 2,5 mm

  Scenario: AC-3 - Fichier d'avant FT-132, traits arrondis
    Given un fichier sans clé cardMarkLength, cutMarks « front », cardMarks « rounded »
    When je le décode
    Then cardMarks vaut « rounded » et la longueur 1,5 mm

  Scenario: AC-3 - Valeurs inconnues ou hors bornes
    Given un fichier FT-132 avec placement « diagonal », longueur 40, épaisseur -1
    When je le décode
    Then placement vaut « outside », longueur 6 mm, épaisseur 0,05 mm
```

### Couche présentation (R1, R2)

```gherkin
Feature: Réglages en liste puis détail (grand écran)

  Scenario: AC-4 - Ouverture sur Impression
    Given les Réglages ouverts sur desktop
    Then le tiroir fait 720 px, la liste 232 px
    And la ligne « Impression » est inversée et le détail titré « Impression »

  Scenario: AC-4 - Changer de groupe
    When je clique « Recto-verso et dos »
    Then le détail montre « Recto-verso », « Alignement du recto-verso », « Dos des cartes »
    And la ligne « Recto-verso et dos » est inversée

  Scenario: AC-5 - Plus d'onglets
    Then aucun onglet « Deck », « Rendu » ni « Installation » n'est affiché

  Scenario: AC-6 - Silhouette
    Given la disposition Silhouette
    Then Fond perdu, Traits de coupe et Traits aux cartes sont grisés et inertes
    And la note « Repères d’angle lus par la machine… » est affichée

  Scenario: AC-7 - Couleur charge la carte d'exemple
    When je clique « Couleur »
    Then la carte d'exemple est demandée une fois
    And la paire Avant / Après et la planche couleur sont affichées

  Scenario: AC-8 - Web large
    Given les Réglages du web large
    Then le groupe s'appelle « Cartes » et n'a pas d'upscale
    And « Ce navigateur » remplace « Fichiers et moteur »
    And la planche de calibrage est dans « Recto-verso et dos »

  Scenario: AC-9 - Résumé en direct
    When je choisis A3 dans le menu Papier
    Then le résumé de la ligne Impression commence par « A3 »

Feature: Réglages en liste puis détail (écran étroit)

  Scenario: AC-10 - Premier niveau
    Given les Réglages du téléphone
    Then Papier et Disposition de coupe sont en tête, puis les deux familles de groupes

  Scenario: AC-11 - Détail et retour
    When je touche « Recto-verso et dos »
    Then la barre affiche « Recto-verso et dos »
    When je touche le retour
    Then le premier niveau revient, et un second retour quitte les Réglages

  Scenario: AC-12 - Téléphone
    When j'ouvre « Couleur »
    Then seuls Neutre, Lumineux et Vif sont proposés
    When j'ouvre « À propos »
    Then la version et le bouton Licences sont affichés
```

R3 et R4 : scénarios écrits au début de leur lot (après la fusion de
FT-131), sur le modèle de la table de Q3 et des valeurs de Q2.

## Tests requis

| Fichier lib impacté | Couche de test | Fichier de test | Cas minimum |
|---------------------|----------------|-----------------|-------------|
| `domain/models/print_settings.dart` | unitaire | `test/features/forge/domain/print_settings_ft132_test.dart` | AC-1 |
| `domain/settings_codec.dart` | unitaire | `test/features/forge/domain/settings_codec_ft132_test.dart` | AC-2, AC-3 |
| `presentation/widgets/settings_panel.dart`, `settings_groups.dart` | widget | `test/features/forge/presentation/settings_groups_test.dart` (nouveau) ; `settings_view_test.dart`, `forge_page_render_test.dart`, `forge_page_illustration_test.dart`, `display_language_setting_test.dart`, `web/web_forge_test.dart` adaptés | AC-4 à AC-9 |
| `presentation/mobile/screens/mobile_settings_screen.dart` | widget | `test/features/forge/presentation/mobile/mobile_settings_test.dart` adapté | AC-10 à AC-12 |
| `lib/l10n/**` | unitaire | `test/l10n/*` (scènes Réglages refaites) | AC-18 |
| captures | outil hors suite | `tool/qa/ft132_reglages_captures_test.dart` | AC-19 |

## Matrice AC → BDD → unitaires → code → preuves

| AC | Contrat UI | Scénarios BDD | Tests unitaires | Code | Preuves |
|----|------------|---------------|-----------------|------|---------|
| AC-1 | — | Défauts, bornes | `print_settings_ft132_test` | `print_settings.dart` | R0 |
| AC-2, AC-3 | Persistance | Codec | `settings_codec_ft132_test` | `settings_codec.dart` | R0 |
| AC-4 à AC-9 | Grand écran, groupes | Grand écran | `settings_groups_test` + adaptés | `settings_panel.dart`, `settings_groups.dart`, `forge_page.dart` | R1, captures |
| AC-10 à AC-12 | Écran étroit | Écran étroit | `mobile_settings_test` | `mobile_settings_screen.dart`, `mobile_forge_page.dart` | R2, captures |
| AC-13 à AC-15 | Détail | R3 | `print_planner_ft132_test`, `pdf_card_marks_ft132_test`, `settings_card_marks_test` + adaptés | `print_plan.dart`, `print_planner.dart`, `pdf_document.dart`, `settings_groups.dart`, `forge_cubit.dart` | R3, captures |
| AC-16, AC-17 | Recto-verso et dos | R4 | `print_planner_two_sided_test`, `settings_card_marks_test` | `print_planner.dart`, `settings_groups.dart`, `forge_cubit.dart` | R4, captures |
| AC-18 | Copy | — | `test/l10n` | `lib/l10n` | chaque lot |
| AC-19 | toute la table | — | — | `tool/qa/ft132_*` | chaque lot |
| AC-20 | — | — | suite | — | chaque lot |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-12-21 | Traits aux cartes liés aux traits de coupe (FT-059) | Indépendants (E2, validé par Matéo) : relecture en R0 (`cutMarks` « Aucun » ⇒ `cardMarks` « Aucun »), levée du lien dans le plan et l'écran en R3 | AC-3, AC-6, AC-15 |
| 2026-12-21 | Panneau desktop de 480 px à trois onglets (FT-100), web à onglet Ce navigateur (FT-106), téléphone en lignes et feuilles (FT-103) | Organisation B (liste puis détail), tiroir de 720 px, second écran sur étroit | AC-4 à AC-12 |
| 2026-12-21 | Planche de calibrage du web dans Ce navigateur (FT-106) | Dans Recto-verso et dos comme sur desktop (E4) | AC-8 |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| « Perso » sans éditeur (si Q1 = a) | — | FT à part quand la maquette de l'éditeur existe | |

## Validation finale / preuves

- [x] `dart format .` : `Formatted 783 files (0 changed)`.
- [x] `flutter analyze` : 0 erreur, 0 avertissement ; `227 issues found`,
  toutes des infos antérieures et hors FT-132 (223 `deprecated_member_use`
  sur l'import de `material.dart`, 4 `prefer_initializing_formals` dans les
  passerelles Lorcana).
- [x] `flutter test` : `+3463 -1`. Le seul rouge, `process_upscale_runner_test
  AC-7 - Kill` (délai de 30 s dépassé), est instable et sans lien : fichier
  et code non touchés par FT-132 (`git diff main...HEAD` vide), et rouge
  aussi sur `main` 9e5a787 dans un worktree propre (1 vert puis 2 rouges sur
  trois lancements), déjà relevé en QA de FT-131 et FT-133.
- [x] Design canonique figé (`refs/reglages-refonte/`) ; écrans comparés dans
  `refs/reglages-refonte/apres/index.html` (46 images, sombre et clair,
  desktop, téléphone, web large et étroit).
- [x] QA exécutée (2026-12-21).

### QA du 2026-12-21

- **Regard de Matéo (AC-19)** : captures R1 à R4 à côté de la maquette,
  réponse « Looks right, run QA ».
- **Matrice** : les huit fichiers de test et les fichiers de production cités
  existent ; un test par critère au moins.
- **Preuves ajoutées en QA** : repli du détail après un autre groupe et après
  réouverture des Réglages (AC-13) ; design perso à verso dans la table de Q3
  (AC-17) ; scènes FR / EN du détail déplié, desktop, téléphone 390 et 360,
  web étroit 390 et 360 (AC-18).
- **Vrais PDF (AC-14, AC-15, AC-17)** : `tool/qa/ft132_pdf_traits_test.dart`
  tire huit PDF par le planificateur et l'écrivain de l'app
  (`refs/reglages-refonte/pdf/`), `tool/qa/ft132_pdf_traits.sh` les rend en
  images (Quick Look). Vu au zoom : défaut, filet noir contre le bord côté
  chute et liseré blanc au-delà (l'axe du fond perdu en miroir FT-131 marque
  le bord) ; « Les deux » gris 0,3 mm centré sur le bord, sans liseré ;
  « Dedans » blanc 0,5 mm sur la carte, liseré noir au-delà, 6 mm de long ;
  arrondis : arc et amorces ; sans traits de coupe, plus de traits de marge
  mais les traits aux cartes restent ; « Les deux » 3 emplacements, « Avant »
  et « Arrière » 2, avec la face choisie.
- **Relecture d'un vrai fichier (AC-2, AC-3)** :
  `tool/qa/ft132_relecture_reglages_test.dart` sur le `settings.json` de
  l'app installée de Matéo, écrit avant FT-132 (lecture seule, fichier non
  modifié) : toutes les valeurs retrouvées (A3, 1 mm, bord long, Recto,
  Silhouette, Droits, Éclatant, x2, illustration 60 %, français), clés
  nouvelles aux défauts, réécrit puis relu à l'identique, version 1.
- **Design-freeze** : aucun écran hors maquette ; dérivés listés en Q7 ;
  écarts tranchés en Q6 (l'app prime).
- **Non fait** : essai de l'app réelle par Matéo (macOS, téléphone, web) et
  impression papier d'une planche.

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| 2026-12-21 | GO | Aucun (AC-7 Kill instable, rouge aussi sur `main`) | code ad24eb0, tests et outils de QA du commit `[QA]` qui suit |

## Réalisation

### R0 — modèle et relecture (bcdd100)

- `PrintSettings` : `cardMarkPlacement`, `cardMarkLength`, `cardMarkWidth`,
  `cardMarkColor`, `twoSided`, bornes et pas de Q2, arrondi au pas.
- `SettingsCodec` (version 1 inchangée) : cinq clés nouvelles ; un fichier
  sans `cardMarkLength` est un fichier d'avant FT-132 : `cutMarks` « Aucun »
  ⇒ `cardMarks` « Aucun » (E2), longueur 1,5 mm pour « Arrondis », sinon
  2,5 ; valeur absente, inconnue ou hors bornes ⇒ valeur initiale ou bornée.

### R1 — grand écran (45e0976, captures 7490d81)

- `widgets/settings_groups.dart` (nouveau) : groupes, titres et résumés par
  plateforme (`SettingsHost`), ligne de groupe, légende de famille, ligne de
  réglage (grand écran / étroit), bloc rattaché, contenus des sept groupes,
  partagés avec l'écran étroit.
- `widgets/settings_panel.dart` réécrit : tiroir 720, liste 232, détail ;
  ouverture sur Impression ; « Couleur » charge la carte d'exemple
  (`onColorGroup`, ancien `onRenderTab`).
- Retirés : `SettingsTab`, `settingsTabLabel`, `ForgeKeys.settingsTab`,
  `settingsTabDot` (le résumé de ligne remplace la pastille d'onglet).
- Copy : « Disposition de coupe », « Dos des cartes », « Couleur » ;
  `illustrationOffNote` nomme « Fichiers et moteur » au lieu de l'onglet
  Installation (copy interdite).
- Tests adaptés à l'organisation B (settings_view, forge_page, rendu,
  illustration, langue, web, scènes l10n) ; formats de papier ajoutés aux
  noms neutres du contrôle de traduction.

### R2 — téléphone et web étroit (59b7513, captures ac449b6)

- `mobile/screens/mobile_settings_screen.dart` réécrit : premier niveau
  (Papier, Disposition, familles, lignes de 56, ligne d'upscale sur
  téléphone seulement), détail en second écran avec le contenu partagé
  (`narrow`), retour en deux temps ; « À propos » et ses licences ajoutés
  au téléphone.
- Les lignes et feuilles de FT-103 (`MobileKeys.row*`, options de feuille)
  ne sont plus montées ; leurs tests sont réécrits sur les groupes.

Branche remise à jour sur `main` (FT-131, FT-133) avant R3 : rebase, outil
de captures corrigé (couleur de bordure retirée par FT-131), d35f8db.

### R3 — détail des traits aux cartes (0ce724a, captures 00fe732)

- `CornerMarkStyle` (placement, épaisseur, couleur) porté par `PrintPage` ;
  le planificateur trace les traits droits et les amorces des arrondis à
  `cardMarkLength`, en Silhouette rien, sans lien avec les traits de coupe
  (E2), planche de calibrage comprise.
- `pdf_document.dart` : filet d'épaisseur w ; « Noir » liseré blanc,
  « Blanc » liseré noir, de même épaisseur ; « Gris » 50 % sans liseré ;
  « Dehors » filet contre le bord côté chute, « Dedans » le miroir,
  « Les deux » centré, liseré des deux côtés. Arcs : mêmes règles sur le
  rayon.
- Écran : `CardMarkDetail` (ligne « Détail » repliée à chaque ouverture,
  bloc rattaché déplié), `SettingsStepper` (cases de 30, valeur mono 12,
  borne atteinte = signe atténué et inerte) ; grisé avec « Aucun » et en
  Silhouette ; « Traits aux cartes » n'est plus grisé sans traits de coupe.
- Cubit : `setCardMarkPlacement`, `setCardMarkLength`, `setCardMarkWidth`,
  `setCardMarkColor` (bornes et pas du modèle).
- Tests mis au contrat : épaisseur 0,1 mm (0,283 pt, liseré 0,567 pt),
  empreinte du PDF neutre relevée à nouveau (même longueur), arrondis
  enregistrés relus à 1,5 mm, traits gardés sans traits de coupe.

### R4 — cartes à deux côtés (6ba7f12, captures 00fe732)

- Planificateur : pour une carte à deux faces de la source ou un design
  perso à verso (même branche), « Avant » / « Arrière » ne gardent que la
  face choisie, traitée comme une carte à une face (dos choisi au verso,
  planche simple face sans dos, un emplacement sans recto-verso) ; « Les
  deux » inchangé ; les paires de `// Jetons` (FT-023) ne passent pas par
  ce réglage. Le pipeline ne change pas (Q3.2), le compte de cartes reste
  celui des exemplaires (Q3.3).
- Écran : ligne « Cartes à deux côtés » et sa note après le bloc « Dos des
  cartes », jamais grisée ; `setTwoSided`.

Suite : +3457 verte ; `flutter analyze` sans erreur ni avertissement. Les
cases des critères restent à cocher en QA, après le regard de Matéo sur les
captures (AC-19).

## Hors scope

- L'éditeur de dispositions et tout ce qui touche « Perso » au-delà de Q1.
- L'Aperçu, le choix des arts (note de la maquette).
- Ne pas upscaler la face non imprimée d'une carte à deux côtés (Q3.2).
- Une date de dernier calibrage (E7).
- La couleur sur téléphone au-delà des préréglages (E6).

## Artefacts temporaires

- `refs/reglages-refonte/avant/` : captures de l'app avant le chantier,
  pour la comparaison ; à purger en P7.
- `refs/reglages-refonte/captures/` : captures de la maquette, gardées avec
  elle.
