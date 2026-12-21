---
id: FT-132
title: "Refonte des Réglages : une liste de groupes puis le détail, et trois fonctions nouvelles (détail des traits aux cartes, cartes à deux côtés, disposition Perso)"
status: draft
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
phase: P1
---

# FT-132 : Refonte des Réglages

> **Brouillon (P1) du 2026-12-21, à faire trancher par Matéo.** Les
> décisions D1 à D5 ci-dessous sont figées ; les questions Q1 à Q8 attendent
> sa réponse. Rien n'est testé ni codé avant la spec validée.
>
> Branche `ft/reglages-refonte` (worktree `../proxyforge-reglages`, depuis
> `main` d196367). Pas de fusion dans `main`, pas de push, pas de tag, pas de
> mise en ligne sans le mot de Matéo.
>
> **À signaler** : la spec de FT-130 (langue d'affichage) est fusionnée dans
> `main` mais encore dans `specs/active/` (elle attend l'essai Windows et la
> mise en ligne). FT-131 (fond perdu, branche `ft/fond-perdu`) a aussi sa
> spec dans `specs/active/` de sa branche. Cette branche porte donc deux
> specs actives (FT-130 et FT-132) : à Matéo de dire si FT-130 passe dans
> `specs/done/` avant que celle-ci soit validée.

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

## Questions pour Matéo

Chaque question a une recommandation (en gras). « L'app prime » : là où la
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

À compléter après les réponses (P2). Principes repris de la note :

| Sujet | Règle |
|-------|-------|
| Grand écran (desktop, web ≥ 720 px) | Tiroir de 720 px à droite ; liste des groupes à gauche (232 px) ; ligne de 50 px, titre + résumé ; ligne courante inversée (encre sur papier) ; Impression affiché à l'ouverture |
| Écran étroit (téléphone, web < 720 px) | Premier écran : Papier, Disposition (Q4), puis une ligne de 56 px par groupe avec chevron ; détail en second écran, retour dans la barre du haut ; libellé au-dessus du contrôle pleine largeur |
| Bloc rattaché | Décalage de 5 px, filet vertical de 2 px, retrait de 14 px, légende Martian Mono 12 px : « Selon la disposition · <nom> », « Alignement du recto-verso », « Dos des cartes », « Personnalisé », « Détail des traits aux cartes » |
| Réglage interdit par la disposition | Visible, grisé (opacité 0,45, inerte, comme aujourd'hui), la note dit pourquoi |
| Composants | Aucun nouveau : `ForgeSegmented`, menu Papier, `ForgeSlider`, boutons Forge, tuiles de dos, compteur − / + des jetons (`_Stepper` de `token_section.dart`, rendu partageable), lignes de liste existantes |
| Langues | Tout texte nouveau en français et en anglais (`AppStrings`), glossaire FT-130 |

### Ordre des groupes (proposition, selon Q4 à Q6)

| Famille | Groupe | Résumé de la ligne | Contenu, dans l'ordre |
|---------|--------|--------------------|-----------------------|
| Cette impression | Impression | `A4 · Massicot · 1 mm` | Papier ; Disposition de coupe (+ résumé de planche) ; bloc « Selon la disposition » : Fond perdu, Traits de coupe, Traits aux cartes, Détail (R3), note de la disposition |
| | Recto-verso et dos | `Bord long · <dos>` | Recto-verso ; bloc « Alignement du recto-verso » (planche de calibrage, E4) ; bloc « Dos des cartes » ; Cartes à deux côtés (R4) |
| | Cartes et illustration (Cartes sur web et téléphone, E5) | `Anglais · 100 %` (`Anglais` sur web et téléphone) | Langue des cartes ; Upscale de l'illustration (desktop) |
| | Couleur | nom du préréglage | Préréglage ; bloc « Personnalisé » (desktop) ; paire Avant / Après (desktop) ; note du pilote ; planche couleur (E3) |
| Application | Langue de l'app (E10) | nom de la langue | Langue de l'app |
| | Fichiers et moteur (desktop) / Fichiers (téléphone, Q4) / Ce navigateur (web) | taille du cache | Dossier, moteur + case (E8), cache — ou contenu actuel de Ce navigateur |
| | À propos | version de l'app | Contenu actuel (E12) |

### Copy interdite

| Libellé à proscrire | Pourquoi | Libellé retenu |
|---------------------|----------|----------------|
| « Repères aux angles » | D3 : un seul réglage | « Traits aux cartes » + « Détail » |
| « Forme des traits » | correction 4 de la maquette | « Traits aux cartes » |
| « Langue » seul | FT-130 | « Langue de l’app » |
| Traits de coupe « Verso » / « Recto et verso » | D4, FT-081 | Recto, Aucun |
| Une date de calibrage inventée | E7 | phrase de l'état de la planche |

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
| `CutLayout` | `custom` (« Perso ») | — | Selon Q1 ; recommandé : **pas créé** dans FT-132 | — |
| `CardMarks` | `none` | — | Détail grisé (RB16), aucun trait | R3 |
| `CardMarks` | `straight` / `rounded` | — | Détail actif ; tracé selon placement, longueur, épaisseur, couleur | R3 |
| `CardMarkPlacement` (nouveau) | `outside`, `inside`, `both` | défaut `outside` | Q2 | R0, R3 |
| `CardMarkColor` (nouveau) | `black`, `gray`, `white` | défaut `black` | Q2 | R0, R3 |
| `PrintSettings.cardMarkLengthMm` (nouveau) | 1 → 6, pas 0,5 | défaut 2,5 (1,5 relu pour « Arrondis », Q2.1) | borné et arrondi au pas | R0 |
| `PrintSettings.cardMarkWidthMm` (nouveau) | 0,05 → 0,5, pas 0,05 | défaut 0,1 (Q2.2) | borné et arrondi au pas | R0 |
| `TwoSidedPrint` (nouveau) | `front`, `back`, `both` | défaut `both` | Q3 | R0, R4 |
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

## Critères d'acceptation (proposés, figés en P2)

### R0 — Modèle

- [ ] AC-1 : `PrintSettings` porte placement, longueur, épaisseur et couleur
  des traits aux cartes et le choix des cartes à deux côtés, avec les défauts
  de Q2 et Q3.
- [ ] AC-2 : le codec écrit et relit ces champs ; un fichier d'avant FT-132
  est relu sans perte, avec les règles de la table Persistance.

### R1 — Desktop et web large

- [ ] AC-3 : les Réglages s'ouvrent en tiroir de 720 px, liste des groupes à
  gauche, Impression affiché ; un clic sur une ligne affiche son groupe, la
  ligne s'inverse (RB1, RB1c, RB11).
- [ ] AC-4 : chaque groupe contient ses réglages dans l'ordre de la table
  « Ordre des groupes » ; tous les réglages d'aujourd'hui y sont, aucun en
  double hors Q4.
- [ ] AC-5 : blocs rattachés et grisés selon la disposition (RB7, E1, E2).
- [ ] AC-6 : web large : « Ce navigateur », pas d'upscale (RB11, RB15, E4, E5).

### R2 — Téléphone et web étroit

- [ ] AC-7 : premier niveau avec Papier et Disposition, puis les groupes
  (RB8, RB10) ; une ligne ouvre le détail en second écran, retour en barre du
  haut (RB9, RB14).
- [ ] AC-8 : libellé au-dessus du contrôle, pleine largeur ; écrans dérivés
  selon Q7.

### R3 — Détail des traits aux cartes

- [ ] AC-9 : ligne « Détail » sous « Traits aux cartes », avec son résumé,
  repliée à l'ouverture ; dépliée, elle montre Placement, Longueur,
  Épaisseur, Couleur (RB2) ; grisée avec « Aucun » (RB16).
- [ ] AC-10 : le PDF trace les traits aux cartes selon ces quatre valeurs,
  droits et arrondis, sur les trois dispositions concernées ; aux défauts, le
  tracé est celui d'aujourd'hui (Q2).

### R4 — Cartes à deux côtés

- [ ] AC-11 : « Cartes à deux côtés » (Avant, Arrière, Les deux) en fin de
  « Recto-verso et dos », avec sa note (RB5, RB14, RB15).
- [ ] AC-12 : le plan des planches applique la table de Q3, avec et sans
  recto-verso, sur le périmètre retenu.

### Transverses

- [ ] AC-13 : tout texte nouveau existe en français et en anglais ; les
  tests de copy de FT-130 (`no_hardcoded_copy_test`, scènes) passent.
- [ ] AC-14 : captures de chaque écran de l'app à côté de son écran de
  maquette, desktop, téléphone et web, sombre et clair, montrées à Matéo à
  chaque lot.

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

À écrire en P2, une fois Q1 à Q8 tranchées.

## Tests requis

À écrire en P2.

## Matrice AC → BDD → unitaires → code → preuves

À écrire en P2.

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts resynchronisés |
|------|---------------------|-------------------|------------------------|
| 2026-12-21 | Traits aux cartes liés aux traits de coupe (FT-059) | Proposé : indépendants (E2), relecture qui garde le PDF | à confirmer |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| « Perso » sans éditeur (si Q1 = a) | — | FT à part quand la maquette de l'éditeur existe | |

## Validation finale / preuves

- [ ] `dart format .`
- [ ] `flutter analyze`
- [ ] `flutter test`
- [ ] Design canonique figé (`refs/reglages-refonte/`)
- [ ] QA exécutée

### Tableau des verdicts QA

| Date | Verdict | Points bloquants | HEAD attesté |
|------|---------|------------------|--------------|
| | | | |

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
