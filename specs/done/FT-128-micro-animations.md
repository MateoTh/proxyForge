---
id: FT-128
title: "Quatorze micro-animations (MA1 à MA14) et « moins de mouvement », en quatre lots"
status: done
priority: medium
assigned_to: "Matéo"
assigned_agent: "claude"
depends_on: [FT-091, FT-096, FT-097, FT-105, FT-107, FT-114, FT-122, FT-123, FT-125, FT-126]
evolves: "FT-122 AC-11 et FT-126 (contour de 300 ms après « Appliquer aux N » → vague MA1), FT-122 (remontée de la grille à l'ouverture → MA2)"
created: 2026-12-14
updated: 2026-12-20
started: 2026-12-14
completed: 2026-12-20
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-128 : Quatorze micro-animations

> **Spec validée par Matéo le 2026-12-14**, avec les propositions P1 à
> P15, les règles R1 à R12 de la relecture adversariale et ses réponses
> aux questions Q1 à Q5 (voir « Décisions »). Téléphone de mesure des
> performances : **inconnu**, à donner par Matéo avant la QA de L1.
>
> Branche `ft/micro-animations` (worktree `../proxyforge-micro-animations`,
> depuis `main` 3f5459d). Une seule spec pour quatre lots (L0 à L3), livrés
> l'un après l'autre : chaque lot a sa boucle tests rouges → code → QA →
> enregistrements → essai de Matéo. Pas de fusion dans `main`, pas de
> push, pas de tag sans le mot de Matéo.

## Contexte

L'app n'a presque pas d'animations : six fichiers de `lib/` en
utilisent une en propre (`mobile_tabs`, `forge_icons` (logo de chargement),
`card_tile`, `forge_switch`, `skeleton`, `zoom_button`), plus le contour de
300 ms de `card_fan` (minuterie, pas d'animation) et le défilement de
200 ms qui fait remonter la grille à l'ouverture d'un exemplaire
(`CardFan._reveal`). Aucune ne tient compte du réglage système « moins de
mouvement ». Les changements d'étape et de jeu sont secs, sauf le fondu de
thème que `MaterialApp` fait déjà par défaut (200 ms, linéaire). S'y
ajoutent les animations propres à Flutter (dialogues, menus, barre
indéterminée, interrupteurs), inchangées.

Matéo a fait dessiner quatorze micro-animations par Claude Design (page 16
du projet « Maquette ProxyForge design system », version corrigée du
2026-12-14) et les a validées telles quelles. MA1 à MA4, MA8 et MA11
s'appuient sur la refonte du choix des arts (FT-122 à FT-126, fusionnée
dans `main`, bcc841b).

Écart avec le script Python : aucun (le script n'a pas d'interface).

## Décisions de Matéo (à ne pas rouvrir)

| Date | Décision |
|------|----------|
| 2026-12-14 | Les quatorze animations sont **validées telles quelles**. |
| 2026-12-14 | **MA1** : la vague **remplace** le contour de 300 ms joué après « Appliquer aux N exemplaires » (pivot de FT-122 AC-11 et de FT-126, voir « Journal de pivot »). |
| 2026-12-14 | **MA2** : la grille remonte avec le panneau pour garder la carte ouverte visible. Comportement nouveau, assumé. |
| 2026-12-14 | **MA5** validée, et elle reste conforme à deux décisions antérieures : **pas de cellule orange sur la planche**, **pas de contour orange pendant l'upscale**. |
| 2026-12-14 | **MA3 sur téléphone** : le sens du chevron de la refonte fait foi (vers le bas dépliée, vers la droite repliée). Le chevron pivote d'un **quart de tour**, et non du demi-tour haut / bas de la page 16. Écart validé. |
| 2026-12-14 | **Découpage** : L0 socle, L1 choix des arts (MA1 à MA4, MA11), L2 retours de l'app (MA5 à MA9), L3 caractère (MA10, MA12 à MA14), dans cet ordre. |
| 2026-12-14 | **« Moins de mouvement »** : lu du système, **pas de réglage dans l'app** (rien n'est dessiné). Web, iOS et Android : par Flutter. **macOS et Windows** : lu par quelques lignes natives dans les runners, sans dépendance. |
| 2026-12-14 | **MA5** s'applique à la grille réelle de l'écran En cours (pas d'écran « planche de 9 » ni de « Planche 2 sur 3 ») ; les images qui arrivent ensemble (cache, paquets de l'upscale) apparaissent ensemble, **sans file d'attente artificielle** ; téléphone et web : téléchargement seulement (pas d'upscale). |
| 2026-12-14 | **MA7** : les compteurs défilent seulement après un import, un collage ou « Essayer un exemple », **jamais pendant la frappe** ; le tremblement se joue une fois sur l'avis, quand une nouvelle ligne fautive apparaît ; le texte final est dans l'arbre dès la première image. |
| 2026-12-14 | **MA13** : glissement entre les phases de l'écran ; barre et pied fixes ; **pas d'indicateur « 01 · Accueil »** (ce serait une mise en page nouvelle). |
| 2026-12-14 | **MA14** : l'app suit toujours le thème du système, **pas de choix Clair / Sombre** dans Réglages ; le fondu de thème existant est réglé (courbe commune, 200 ms ; 100 ms en « moins de mouvement »). Le même fondu sert au changement de jeu (MA10), à 250 ms. |
| 2026-12-14 | **Q1, MA6** : « moins d'une seconde, pas de problème » : la séquence de la maquette est **gardée** (planches, puis coche, puis boutons vers 840 ms) ; les boutons restent cliquables dès la première image (AC-12). |
| 2026-12-14 | **Q2** : filet de 2 px à gauche dans la couleur de l'avis (`wa`), en « moins de mouvement » seulement. **Q3** : le bandeau du téléphone garde sa largeur actuelle. **Q4** : contour de dépôt en accent (pivot FT-121 E3b), zone = la carte decklist, `.zip` sans apparition de texte. **Q5** : traits de l'accueil et ombres passent dans `ForgeColors` en L3 pour suivre le fondu de thème. |
| 2026-12-14 | **Performances** mesurées en mode profile (DevTools, temps d'image) sur Chrome et sur un téléphone ; pas de `integration_test` ajouté au `pubspec.yaml`. Téléphone « modeste » : **inconnu**, à donner par Matéo. |

## Objectif

Jouer les quatorze animations de `refs/micro-animations/` sur desktop,
web et téléphone, en sombre et en clair, avec leur version « moins de
mouvement », sans changer aucune mise en page, sans retarder aucune
action, et sans nouvelle dépendance.

## Hiérarchie des sources

| Rang | Source | Référence |
|------|--------|-----------|
| 1 | Spec active | ce fichier |
| 2 | Demande produit | carte « Micro-animations : lot de quatorze » du coffre, décisions ci-dessus |
| 3 | UX / maquette | `refs/micro-animations/proxyforge-micro-animations.md` (**fait foi** pour durées, courbes, « moins de mouvement », lignes « Thème clair » et « Téléphone ») ; la page `.html` pour le geste (démonstrations, pas les durées) |
| 4 | Mises en page | `refs/maquette/` (Forge), `refs/choix-des-arts/` (page 15) : inchangées |
| 5 | Specs précédentes | FT-096 (En cours), FT-097 (Terminé), FT-105 / FT-107 (accueils), FT-114 (jeux), FT-122 à FT-126 (choix des arts) |

## Référence design canonique

| Animation | Référence | Écran de l'app |
|-----------|-----------|----------------|
| MA1 à MA4, MA11 | page 16, « Le choix des arts » | Aperçu : éventail, panneau du bas (desktop, web large), feuille du bas (téléphone, web étroit) |
| MA5 | « La forge en cours » | En cours : grille des images (desktop, web, téléphone) |
| MA6 | « Terminé » | Terminé |
| MA7 | « Analyse de la decklist » | Accueil : ligne « N lignes, N cartes reconnues » et avis « Ligne N non reconnue » |
| MA8 | « Toast avec décompte » | bandeau « Annuler » (`UndoBanner`) |
| MA9 | « Dépôt d'un fichier » | Accueil desktop et web : carte decklist |
| MA10 | « Changement de jeu » | Accueil : accent, titre, traits (`WebStrokes`) |
| MA12 | « Bouton principal » | bouton principal (`Forger` et ses pareils) |
| MA13 | « Changement d'étape » | changement de phase (Accueil, En cours, Terminé, Aperçu) |
| MA14 | « Changement de thème » | toute l'app, au changement de thème du système |
| « moins de mouvement », thème clair, téléphone | sections du même nom de la page 16 et lignes du `.md` | |

## Contrat d'animation

### Règles communes (tenues dans les tests)

| Règle | Contrat |
|-------|---------|
| Courbe | `Cubic(0.2, 0.8, 0.2, 1)` (`ForgeMotion.curve`), sauf mention contraire (filet de MA8 linéaire, respiration de MA9) |
| Durées | celles du `.md`, en constantes de `ForgeMotion` ; aucune autre durée en dur dans les widgets animés |
| Action jamais retardée | le Cubit reçoit l'action au geste ; l'état final est dans l'arbre dès la première image ; aucun bouton n'est désactivé pendant une animation. **Exception** : ce qui **sort** (écran sortant de MA13, bandeau sortant de MA8, « Aux N » qui s'efface, feuille qui se ferme) ignore le pointeur dès le début de sa sortie |
| Second clic | un geste pendant une animation est traité tout de suite ; l'animation en cours repart de l'état affiché vers la nouvelle cible (pas de file) |
| Propriétés | translations, échelles, opacités, couleurs ; exceptions du tableau du `.md` seulement ; jamais de rotation d'un contenu, de flou, de rebond (aucune courbe qui dépasse 1) |
| Éventail | pas d'animation d'ouverture |
| Mise en page | aucune taille, marge ni position de repos ne change ; à la fin de chaque animation l'écran est identique au pixel à celui d'avant FT-128 (sauf MA2 : la grille remontée, décision de Matéo) |
| Thème clair, téléphone | à l'identique, sauf les lignes « Thème clair » et « Téléphone » du `.md` |

### « Moins de mouvement »

| Plateforme | Source | Lecture |
|------------|--------|---------|
| Web | `prefers-reduced-motion` | `MediaQuery.reduceMotionOf` / `disableAnimationsOf` (Flutter met les deux) |
| iOS | Réglages › Accessibilité › Mouvement › Réduire les animations | `MediaQuery.reduceMotionOf` |
| Android | Options d'accessibilité › Supprimer les animations | `MediaQuery.disableAnimationsOf` |
| macOS | Réglages › Accessibilité › Écran › Réduire les animations | **natif** : `NSWorkspace.shared.accessibilityDisplayShouldReduceMotion`, suivi par `accessibilityDisplayOptionsDidChangeNotification` |
| Windows | Paramètres › Accessibilité › Effets visuels › Effets d'animation | **natif** : `SystemParametersInfo(SPI_GETCLIENTAREAANIMATION)` (faux → moins de mouvement), relu sur `WM_SETTINGCHANGE` |

- Moins de mouvement = l'un **ou** l'autre drapeau, ou le natif.
- Changement à chaud : pris en compte à la prochaine animation, sans
  redémarrer.
- Natif indisponible (canal absent, erreur) : mouvement normal, sans
  message.
- **Android « Supprimer les animations »** raccourcit lui-même les
  `AnimationController` (facteur 0,05) : la progression de MA5 et le filet
  de 6 s de MA8 utilisent `AnimationBehavior.preserve`, pour garder leur
  durée réelle.
- Version réduite de chaque animation : celle du `.md`, mot pour mot.

### Lot L0 — socle

| Élément | Contrat |
|---------|---------|
| `ForgeMotion` | constantes (courbe, durées des quatorze, fondu réduit 100 ms) ; `ForgeMotion.reducedOf(context)` |
| `MotionScope` | `InheritedWidget` posé dans `MaterialApp.builder` (desktop, web, téléphone) ; l'état réduit est calculé par `ProxyforgeApp` (R2) |
| Natif | canal `proxyforge/motion` (`MethodChannel`) : `reduced` → booléen ; macOS pousse `changed` ; Windows répond à la demande et pousse sur `WM_SETTINGCHANGE` ; iOS, Android, web : pas de canal |
| Tests | `test/support/motion.dart` : `setReducedMotion(tester)`, échantillonnage au pas de temps (`valueAt`) ; un faux du canal |

### Lot L1 — le choix des arts

| Anim. | Normal | Moins de mouvement | Téléphone / clair |
|-------|--------|--------------------|-------------------|
| MA1 | changement d'art d'un exemplaire : fondu 150 ms de l'ancienne image vers la nouvelle ; « Appliquer aux N » : vague de gauche à droite, 60 ms entre deux exemplaires, vague plafonnée à 600 ms (décalage = min(60, 450 / (N − 1)) ms) ; **plus de contour de 300 ms** | toutes les images ensemble, fondu 100 ms | téléphone : depuis la feuille (la grille derrière) ; clair : identique |
| MA2 | contour d'accent de l'exemplaire à t = 0 ; panneau qui monte et grille qui remonte de t = 50 à 250 ms, juste assez pour que la carte ouverte reste visible (le contenu du panneau est dans l'arbre et actif dès t = 0) ; fermeture 200 ms | panneau en fondu 100 ms ; grille directement à sa place remontée | téléphone : feuille en 250 ms, grille dans le même temps ; fermeture 250 ms |
| MA3 | chevron demi-tour 200 ms, vignettes s'effacent 100 ms, puis largeur → 36 px 200 ms, titre vertical 100 ms ; voisines suivent | chevron change de sens, largeur directe ; contenus en fondu 100 ms | téléphone : hauteur → ligne de titre (**36 px dans l'app**, 44 dans la page 16 : P9), chevron **quart de tour** (bas ↔ droite), mêmes durées |
| MA4 | exemplaire levé redescend (10 px) pendant que le suivant monte, 200 ms ; bande d'arts glisse de 14 px dans le sens de la navigation, opacité 0,3 → 1, 250 ms | levée et contour passent sans transition ; bande en fondu 100 ms sans glisser | téléphone : flèches et bande dans la feuille |
| MA11 | survol d'une vignette de la bande d'arts (impression ou design perso, là où vit « Aux N » : P11) : levée 3 px + ombre courte 150 ms ; « Aux N » en fondu 150 ms | pas de levée ni d'ombre ; « Aux N » en fondu 100 ms | clair : ombre `rgba(20,17,13,.18)` au lieu de `rgba(0,0,0,.55)` ; tactile : opacité 1 → 0,85 en 100 ms à l'appui, retour 150 ms, ni levée ni ombre, pas de « Aux N » |

### Lot L2 — les retours de l'app

| Anim. | Normal | Moins de mouvement | Téléphone / clair |
|-------|--------|--------------------|-------------------|
| MA5 | vignette de la grille En cours : apparition 200 ms, opacité 0 → 1 et échelle 0,94 → 1, quand son image arrive ; les images arrivées ensemble apparaissent ensemble ; barre continue ; **aucun contour orange** pendant l'upscale (inchangé), **aucune cellule orange** | fondu 100 ms sans échelle ; barre continue | clair : barre dans l'accent |
| MA6 | Terminé : les planches arrivent à leur place (250 ms chacune, cascade 120 ms ; pas de pile : P10), puis coche tracée 350 ms, puis boutons 250 ms | planches ensemble, à leur place (P10), fondu 100 ms ; coche entière ; boutons en fondu | |
| MA7 | après un collage ou un import de fichier (P13) : les **chiffres** de « N lignes, N cartes reconnues » roulent jusqu'à leur valeur (translation verticale des chiffres ; mots, pluriel et sémantique finaux dès la première image) en `min(1 s, 400 ms + 20 ms × valeur)` (R7), fin amortie ; nouvelle ligne fautive : l'avis tremble une fois, 300 ms, ±5 px (desktop et téléphone ; pas d'avis sur le web) | valeur directe en fondu 100 ms ; pas de tremblement : l'avis garde sa couleur (`wa`) et reçoit un filet de 2 px à gauche (Q2) | « Essayer un exemple » : sans objet, la ligne est remplacée par « Exemple chargé » |
| MA8 | `UndoBanner` : entrée et sortie 200 ms (monte) ; filet d'accent qui se vide en 6 s, linéaire | fondu 100 ms sans monter ; filet toujours sur 6 s | clair : toast inversé (déjà le cas : `tip` / `tipFg`), filet dans l'accent ; téléphone : au-dessus de la zone de geste ; largeur actuelle gardée (Q3) |
| MA9 | fichier qui survole la fenêtre : le calque de dépôt existant (`_DropHover`, « Déposez le fichier… ») apparaît, son contour respire dans l'accent (0,6 s aller, 0,6 s retour) ; au dépôt, le texte apparaît en 200 ms (P4, P12) | contour d'accent et calque fixes, apparition et disparition en fondu 100 ms | téléphone : sans objet |

### Lot L3 — le caractère

| Anim. | Normal | Moins de mouvement | Téléphone / clair |
|-------|--------|--------------------|-------------------|
| MA10 | changement de jeu : accent en fondu 250 ms ; traits de l'accueil effacés 300 ms puis redessinés de bas en haut 300 ms, 200 ms de chevauchement (400 ms au total) | accent en fondu 100 ms ; traits changent de couleur en fondu, sans se redessiner | clair : texte et traits de `#A8480A` (Magic) à `#1F55C8` (Pokémon), bouton de `#FF8C1A` à `#3B7BFF` (valeurs de la charte de chaque jeu) |
| MA12 | bouton principal : échelle 0,96 en 80 ms à l'appui, retour 200 ms amorti sans dépassement | pas d'enfoncement : s'éclaircit le temps de l'appui, fondu 100 ms | téléphone : à l'appui |
| MA13 | changement de phase : contenu sortant glisse de 16 px et s'efface en 200 ms ; entrant glisse de 16 px et apparaît en 200 ms, décalé de 100 ms ; « Retour » en sens inverse ; barre et pied fixes | fondu enchaîné 100 ms sans glissement | téléphone : à l'identique, barre du haut fixe |
| MA14 | changement de thème du système : couleurs en fondu 200 ms, courbe commune ; aucune forme ne bouge | 100 ms | clair ↔ sombre : 200 ms dans les deux sens |

## Points que la maquette ne tranche pas (propositions, à valider avec la spec)

| # | Question | Proposition |
|---|----------|-------------|
| P1 | MA5 : une vignette grisée (0,38, en attente d'upscale) qui devient prête | fondu d'opacité 0,38 → 1 en 200 ms, sans échelle (l'image est déjà là) ; réduit : 100 ms |
| P2 | MA5 : « barre continue » | la barre **glisse** vers chaque nouvelle valeur au sein d'une étape (200 ms, courbe commune) ; au changement d'étape (fraction remise à 0 ou nulle, `forge_cubit.dart` l. 924, 936) : sans transition ; indéterminée : inchangée ; même chose en « moins de mouvement » (c'est une information) |
| P3 | MA6 : une seule planche, ou plus de trois | la cascade porte sur les planches affichées, dans l'ordre ; au-delà de trois, l'écart se resserre pour que la dernière parte au plus tard à 240 ms (plafond, comme MA1) ; une planche : pas de cascade |
| P4 | MA9 : « le texte apparaît » au dépôt | c'est le texte de la decklist importée qui apparaît dans le champ (200 ms) ; import en échec : pas d'apparition, le message d'erreur actuel |
| P5 | MA2 : carte ouverte déjà visible au-dessus du panneau | la grille ne bouge pas (« juste assez » = 0) ; le panneau monte seul |
| P6 | MA13 : sens du glissement | **en avant** (Accueil → En cours → Terminé, Accueil → Aperçu, Aperçu → En cours) : le contenu part vers la gauche et l'entrant vient de la droite ; **en arrière** (« Retour », « Annuler » d'une forge, « Nouvelle decklist ») : l'inverse ; Accueil ↔ Accueil en erreur (même écran) : pas de transition |
| P7 | MA7 : « planches », troisième compteur de la démo | absent de l'app (la ligne ne compte que lignes et cartes) : pas ajouté |
| P8 | MA10 : traits du téléphone | l'accueil du téléphone a aussi des `WebStrokes` : même animation |
| P9 | MA3 téléphone : « hauteur de la ligne de titre (44 px) » | la ligne de titre fait **36 px** dans l'app (`PrintingsSheet._categoryHead`) ; on garde 36 (aucune mise en page ne change) |
| P10 | MA6 : « les planches arrivent en pile » | l'app range les planches en `Wrap` (desktop) et en rangée qui défile (téléphone), pas en pile ; chaque planche arrive **à sa place** (fondu, et glissement vers le haut dont la distance n'est pas dessinée : **16 px proposé**, repris de MA13), 250 ms, en cascade ; pas de pile (ce serait une mise en page nouvelle) |
| P11 | MA11 : « survol d'une tuile » et « Aux N » | dans l'app, « Aux N » apparaît au survol d'une **vignette de la bande d'arts** (`PrintingTile`, `BandDesignTile`), pas d'un exemplaire de l'éventail ; MA11 s'y applique. L'éventail garde son survol actuel (loupe) ; la levée de 2 px de `CardTile` (déjà là, hors des quatorze) ne change pas |
| P12 | MA9 : copy du calque | la page dit « Déposez pour importer », l'app dit déjà « Déposez le fichier… » : **on garde la copy de l'app** ; seuls le contour (accent au lieu de l'encre) et le mouvement changent |
| P13 | MA7 : distinguer frappe et collage | frappe, collage et « Essayer un exemple » passent tous par `pasteText` ; on joue le roulement quand le texte change **de plus d'une ligne d'un coup** (collage, « Coller » du téléphone) ou par fichier, jamais pour une frappe ordinaire ; l'exemple remplace la ligne par « Exemple chargé », donc pas de roulement. Web : pas d'avis « Ligne N non reconnue » aujourd'hui, donc pas de tremblement sur le web |
| P14 | MA8 : fin du décompte | « Annuler » reste possible 6 s, puis la sortie (200 ms) commence : le bandeau quitte l'arbre à 6,2 s. Deux tests existants (« gone after 6 s ») attendent 200 ms de plus : adaptation annoncée, pas d'affaiblissement |
| P15 | MA13 téléphone : « la barre du haut ne bouge pas » | chaque écran du téléphone a sa propre barre et son pied : le glissement porte sur le **corps** de l'écran seulement ; barre et pied restent en place pendant la transition |

## Relecture adversariale du 2026-12-14 : règles ajoutées

| # | Règle |
|---|-------|
| R1 | **Durées réelles partout** : sous `disableAnimations` (Android, web, et les douze fichiers de test qui le posent), Flutter réduit tout `AnimationController` en `AnimationBehavior.normal` à 5 % de sa durée, y compris ceux des `Animated…` implicites. Les quatorze utilisent donc des contrôleurs en `AnimationBehavior.preserve` (pas d'`Animated…` implicite pour elles) et choisissent elles-mêmes leur version réduite ; une version réduite dure ses 100 ms. La version réduite est testée deux fois : `reduceMotion` et `disableAnimations`. |
| R2 | **Où lire le réglage** : `ProxyforgeApp` lit les drapeaux de `PlatformDispatcher.accessibilityFeatures` et le canal natif (il est au-dessus de `MaterialApp`, sans `MediaQuery`), en déduit `themeAnimationStyle`, et pose `MotionScope` dans `builder:` (dialogues et feuilles compris). Sans `MotionScope` (tests qui montent un `MaterialApp` nu), `ForgeMotion.reducedOf` retombe sur `MediaQuery`, sans erreur. |
| R3 | **MA10 et MA14 partagent l'unique `AnimatedTheme`** (l'accent du jeu est dans le thème) : 250 ms si le jeu change, 200 ms si la luminosité change, 250 ms si les deux changent ensemble ; 100 ms en réduit. |
| R4 | **MA13** : l'écran sortant garde l'état qu'il avait au départ (figé), ignore le pointeur, et n'est pas visible des `find` (`ExcludeSemantics`, clé distincte) ; aucun `state.preview!` relu par un écran qui sort. |
| R5 | **MA1** : se déclenche sur un **jeton explicite** (« Appliquer aux N », clic d'un art pour l'exemplaire ouvert), pas sur tout changement d'image : le recto / verso d'une double face et le changement de langue gardent leur comportement actuel. L'ancienne image reste affichée jusqu'au décodage de la nouvelle, puis le fondu part (pas de squelette entre les deux). La vague suit l'ordre des exemplaires de la carte, à travers tous les `CardFan` de ses rangées. Tests : images en mémoire, sans réseau. |
| R6 | **MA3** : déplié et replié sont deux widgets (`CategoryTitle`, `CollapsedCategory`). Repli : chevron et vignettes partent ensemble (chevron 200 ms, vignettes 100 ms), puis largeur 200 ms à partir de 100 ms, titre vertical et fond `sf2` en fondu 100 ms à la fin ; dépliage : séquence inverse. Le chevron passe de la ligne de titre au haut de la bande en suivant la largeur. |
| R7 | **MA7** : la durée du roulement est fixée pour être testable : `min(1 s, 400 ms + 20 ms × valeur)` (proposition : la page dit seulement « 1 s au plus »). |
| R8 | **MA11** : « tactile » = type de pointeur de l'événement (`PointerDeviceKind.touch`), pas la plateforme ; la levée de 3 px et l'ombre ne doivent pas être rognées par la bande (marge haute déjà présente à vérifier en P1 du lot ; sinon écart soumis à Matéo) ; « Aux N » qui s'efface ignore le pointeur. |
| R9 | **MA2 téléphone** : la remontée de la grille demande un `revealLimit` sur le téléphone (aucun aujourd'hui). Le voile n'est pas animé (rien n'est dessiné) et ignore le pointeur dès le début de la fermeture. |
| R10 | **Web** : que Flutter pose bien les deux drapeaux sur `prefers-reduced-motion` (lu dans le moteur web 3.50) se vérifie sur Chrome en L0 ; sinon `matchMedia` via `dart:js_interop` (sans dépendance). |
| R11 | Les durées des animations existantes hors des quatorze (`ZoomButton` 80, `ForgeSwitch` 120, `CardTile` 150, onglets 150, squelette, logo) **ne changent pas**. `SkeletonBox` et le logo tournent en boucle : pas de `pumpAndSettle` sur un écran qui les montre. |
| R12 | MA12 s'applique à `ForgePrimaryButton` et `MobilePrimaryButton` ; le `FilledButton` direct de `design_dialogs.dart` (l. 1260) **n'est pas** un bouton principal de la maquette : inchangé. |

## Questions nouvelles pour Matéo (levées par la relecture)

| # | Question | Recommandation |
|---|----------|----------------|
| Q1 (tranchée : séquence gardée) | **MA6** : dans la séquence planches → coche → boutons, les boutons n'apparaissent que vers 840 ms. Cliquables mais invisibles près d'une seconde, c'est retarder l'action. | ~~Boutons dès t = 0~~ — Matéo garde la séquence de la maquette. |
| Q2 | **MA7 réduit** : « couleur d'erreur et filet à gauche » ajoute un filet qui n'existe pas (l'avis est en `wa`, sans filet). | Filet de 2 px à gauche dans la couleur de l'avis (`wa`), **en « moins de mouvement » seulement** ; pas de changement de couleur. |
| Q3 | **MA8 téléphone** : « largeur moins 16 px de chaque côté » étirerait le bandeau, aujourd'hui centré à sa largeur propre. | Garder la largeur actuelle (pas de mise en page nouvelle). |
| Q4 | **MA9** : le contour en accent renverse FT-121 E3b (« filet de 2 à l'encre, pas d'accent ») ; la zone de dépôt est la carte decklist, pas toute la fenêtre ; un `.zip` de deck n'a pas de « texte qui apparaît ». | Accent, comme la maquette validée (pivot FT-121 noté) ; zone inchangée (la carte) ; `.zip` : le deck se charge comme aujourd'hui, sans apparition de texte. |
| Q5 | **MA14** : `ThemeData.lerp` bascule la luminosité à mi-fondu ; une vingtaine d'endroits lisent `Theme.of(context).brightness` (traits, ombres…), qui sauteraient au milieu du fondu. | En L3, passer dans `ForgeColors` (qui se fond bien) les couleurs visibles pendant un changement de thème : traits de l'accueil et ombres ; le reste, s'il en reste, noté en écart. |

## Invariants de cohérence

- Aucune taille de repos ne change ; **aucune copy nouvelle** (la copy des
  démonstrations, « Déposez pour importer », « Planche 2 sur 3 »,
  « lignes reconnues / cartes trouvées / planches », n'est pas reprise :
  P7, P12).
- Règle de l'orange (FT-091 AC-5 / AC-6, `forge_accent_rule_test`) :
  l'accent ne sert qu'à l'action principale, à ce qui est en cours et à la
  progression. Les accents animés de la page 16 y entrent : contour de
  l'exemplaire ouvert (MA2, MA4, déjà là), filet de décompte de MA8
  (progression), contour de dépôt de MA9 (en cours), barre de MA5.
- Le contour orange de la grille En cours reste réservé au
  **téléchargement** (FT-096) ; aucune animation n'en ajoute.
- Les animations en boucle (respiration de MA9, logo de chargement) ne
  tournent que tant que leur cause dure ; elles s'arrêtent quand l'écran
  part (pas de minuterie qui survit au widget).

## Critères d'acceptation

### L0 — socle

- [x] AC-1 `ForgeMotion` : courbe `Cubic(0.2, 0.8, 0.2, 1)` ; les durées du
      `.md` ; aucune courbe des quatorze ne dépasse 1.
- [x] AC-2 Moins de mouvement : vrai si `reduceMotion`, `disableAnimations`
      ou le natif ; faux sinon ; changement à chaud pris en compte ; canal
      absent ou en erreur → faux, sans exception ; sans `MotionScope` →
      `MediaQuery` (R2) ; web vérifié sur Chrome (R10).
- [ ] AC-3 Natif macOS et Windows : le canal `proxyforge/motion` répond
      `reduced` ; macOS et Windows poussent `changed` (essai réel, pas de
      test automatique du code natif).
- [x] AC-4 Durées réelles : sous `disableAnimations`, les quatorze gardent
      leurs durées (version réduite 100 ms, filet de MA8 6 s, barre de MA5)
      (R1).

### L1 — le choix des arts

- [x] AC-5 MA1 : fondu 150 ms d'un exemplaire, après décodage de la
      nouvelle image ; « Aux N » : vague 60 ms, plafond 600 ms (N = 4, 11,
      30, rangées multiples) ; plus de contour de 300 ms ; recto / verso et
      langue inchangés (R5) ; réduit : tous ensemble en 100 ms.
- [x] AC-6 MA2 : contour à t = 0, panneau et grille de 50 à 250 ms
      (desktop), feuille 250 ms (téléphone, R9) ; carte ouverte entièrement
      visible à la fin ; réduit : fondu 100 ms, grille directe ; P5.
- [x] AC-7 MA3 : séquence et durées desktop, dans les deux sens (R6) ;
      téléphone : hauteur → 36 (P9) et quart de tour ; réduit.
- [x] AC-8 MA4 : levée 10 px, 200 ms ; bande 14 px, 0,3 → 1, 250 ms, dans
      le sens de la flèche ; réduit.
- [x] AC-9 MA11 : levée 3 px, ombre, 150 ms ; ombre claire ; tactile 0,85 ;
      réduit.
- [ ] AC-10 Règles communes L1 : second clic pendant chaque animation
      traité tout de suite ; état final dans l'arbre dès la première image ;
      pas d'animation d'ouverture de l'éventail.

### L2 — les retours de l'app

- [x] AC-11 MA5 : apparition 200 ms, 0,94 → 1 ; images arrivées ensemble
      animées ensemble ; P1, P2 ; pas de contour ni de cellule orange
      pendant l'upscale ; réduit.
- [x] AC-12 MA6 : planches 250 ms, cascade 120 ms, coche tracée 350 ms
      (dessin final identique au glyphe actuel), boutons 250 ms après la coche (Q1) ;
      boutons cliquables dès la première image ; P3, P10 ; réduit.
- [x] AC-13 MA7 : roulement des chiffres en `min(1 s, 400 ms + 20 ms × valeur)`
      après collage ou fichier ; pas pendant la frappe ; texte final dans l'arbre tout de suite ; « Forger »
      actif tout de suite ; tremblement une fois ; réduit (filet, pas de
      tremblement).
- [x] AC-14 MA8 : entrée et sortie 200 ms ; filet linéaire 6 s ; réduit ;
      clair inversé ; nouvelle action pendant le décompte → filet plein et
      6 s de nouveau ; « Annuler » cliqué → sortie de 200 ms, bandeau sans
      pointeur dès le clic ; téléphone : largeur actuelle (Q3).
- [x] AC-15 MA9 : respiration 1,2 s par cycle tant que le fichier survole,
      arrêtée à la sortie ; apparition du texte 200 ms ; P4 ; réduit.

### L3 — le caractère

- [x] AC-16 MA10 : accent 250 ms ; traits effacés 300 ms puis redessinés
      300 ms, chevauchement 200 ms ; valeurs claires ; P8 ; réduit.
- [x] AC-17 MA12 : 0,96 en 80 ms, retour 200 ms sans dépassement ; réduit
      (éclaircissement 100 ms).
- [x] AC-18 MA13 : 16 px, sortie 200 ms, entrée 200 ms décalée de 100 ms ;
      sens P6 ; barre et pied fixes ; écran sortant figé et sans pointeur
      (R4) ; un second « Forger » pendant la transition ne lance rien de
      plus ; réduit (fondu enchaîné 100 ms).
- [x] AC-19 MA14 : fondu de thème 200 ms, courbe commune ; 100 ms réduit ;
      changement de jeu 250 ms, les deux ensemble 250 ms (R3) ; traits et
      ombres sans saut à mi-fondu (Q5).

### Transverses

- [ ] AC-20 Moins de mouvement : la version réduite de **chacune** des
      quatorze est testée.
- [ ] AC-21 Aucun test existant affaibli ; les adaptations (attente de fin
      d'animation) sont listées au commit `[TEST]` ou `[NEW]`.
- [ ] AC-22 Performances : mesures en mode profile, Chrome (desktop) et un
      téléphone, MA1 sur un éventail de trente, MA10, MA14 ; 90e centile des
      temps d'image ≤ 16 ms, ou l'écart noté et soumis à Matéo.
- [ ] AC-23 Enregistrements par lot : sombre et clair, desktop
      (1280 × 720), web, téléphone (390 × 844), normal et réduit.
- [ ] AC-24 Essai réel par Matéo, lot par lot.
- [ ] AC-25 Pureté : `domain/` sans Flutter ; aucune dépendance nouvelle
      dans `pubspec.yaml`.

## Cible de convergence

```
presentation/theme/forge_motion.dart     ForgeMotion (courbe, durées),
                                         MotionScope, reducedOf
presentation/motion/                     briques réutilisées : fondu
                                         d'image, apparition, glissement de
                                         phase, tremblement, compteur
app/motion_channel.dart                  canal natif proxyforge/motion
macos/Runner/…, windows/runner/…         lecture du réglage système
```

Animations implicites (`AnimatedOpacity`, `AnimatedSlide`,
`AnimatedScale`, `TweenAnimationBuilder`) partout où la cible change avec
l'état ; `AnimationController` seulement pour les séquences (MA3, MA6,
MA10) et les boucles (MA9).

## Fichiers impactés (prévision)

`P` = `lib/features/forge/presentation/`.

| Lot | Fichier | Action |
|-----|---------|--------|
| L0 | `P/theme/forge_motion.dart` (nouveau) | `ForgeMotion`, `MotionScope` |
| L0 | `lib/app/motion_channel.dart` (nouveau), `lib/app/app.dart`, `lib/main.dart` | canal natif (`SystemMotion`, desktop macOS / Windows seulement), `MotionScope` dans `builder:` (R2) ; `themeAnimationStyle` (R3) **reporté en L3** avec MA10 et MA14 |
| L0 | `macos/Runner/MainFlutterWindow.swift`, `windows/runner/flutter_window.cpp` | lecture du réglage système, `changed` |
| L0 | `test/support/motion.dart` (nouveau) | outils de test |
| L1 | `P/widgets/card_fan.dart` | MA1 (fondu d'image, vague ; retrait de `flash`), MA2 (fin de `_reveal`), MA4 (levée) |
| L1 | `P/widgets/preview_grid.dart`, `P/widgets/token_section.dart`, `P/mobile/screens/mobile_preview_screen.dart`, `P/mobile/widgets/mobile_token_section.dart` | jeton de vague au lieu de `flashToken` |
| L1 | `P/forge_page.dart` (panneau `Positioned`, réserve de la grille) | MA2 desktop |
| L1 | `P/widgets/printings_panel.dart`, `P/widgets/art_category.dart`, `P/widgets/horizontal_strip.dart` | MA2 (montée), MA3, MA4 (bande) |
| L1 | `P/mobile/widgets/printings_sheet.dart`, `P/mobile/screens/mobile_preview_screen.dart` | MA2 (feuille, `revealLimit` du téléphone, voile sans pointeur à la fermeture), MA3 (hauteur, quart de tour), MA4 |
| L1 | `P/widgets/printing_tile.dart`, `P/widgets/design_tiles.dart` | MA11 |
| L2 | `P/widgets/running_view.dart`, `P/mobile/screens/mobile_running_screen.dart` | MA5 |
| L2 | `P/widgets/done_view.dart`, `P/mobile/screens/mobile_done_screen.dart` | MA6 |
| L2 | `P/web/web_home_view.dart`, `P/widgets/decklist_notice.dart`, `P/mobile/screens/mobile_home_screen.dart` | MA7, MA9 |
| L2 | `P/widgets/undo_banner.dart` | MA8 |
| L3 | `P/web/web_strokes.dart`, `P/widgets/game_title.dart`, `lib/app/app.dart`, `P/theme/forge_colors.dart`, `P/theme/forge_shadow.dart` | MA10, MA14 (Q5) |
| L2 | `P/widgets/done_view.dart`, `P/mobile/screens/mobile_done_screen.dart` | coche dessinée (`CustomPainter`) à la place du glyphe, rendu final identique à vérifier par capture |
| L3 | `P/widgets/forge_buttons.dart`, `P/mobile/widgets/mobile_buttons.dart` | MA12 (`ForgePrimaryButton`, `MobilePrimaryButton`) |
| L3 | `P/forge_page.dart`, `P/mobile/mobile_forge_page.dart` et les écrans du téléphone | MA13 |

Rien dans `domain/` ; `ForgeCubit` ne change pas, sauf si un test rouge
le demande (jeton de vague distinct de `PreviewUndo`).

## Précédents réutilisés

| Mécanisme | Précédent | Usage |
|-----------|-----------|-------|
| Apparition au survol | `ZoomButton` (`AnimatedScale` 80 ms) | MA12 |
| Remontée de la grille | `CardFan._reveal` (200 ms) | remplacé par MA2 |
| Contour après « Aux N » | `CardFan.flashToken`, `CardFan.flash` | remplacé par MA1 |
| Faux réglages d'accessibilité | `FakeAccessibilityFeatures` (13 appels, 12 fichiers) | tests « moins de mouvement » |
| Captures de QA | `tool/qa/ft1xx_*_captures_test.dart` | enregistrements image par image |

## Scénarios BDD de cadrage

```gherkin
Scénario: MA1 — la vague après « Appliquer aux N »
  Étant donné « 4 Lightning Bolt » dans l'Aperçu, l'exemplaire 1 ouvert
  Quand je clique « Appliquer aux 4 exemplaires » sur 2ED 162
  Alors la decklist et les quatre exemplaires changent tout de suite dans l'état
  Et l'exemplaire 1 commence son fondu à 0 ms, le 4ᵉ à 180 ms
  Et chaque fondu dure 150 ms
  Et aucun contour n'apparaît

Scénario: MA1 — moins de mouvement
  Étant donné le système qui demande moins de mouvement
  Quand j'applique un art aux 11 exemplaires
  Alors les 11 images changent ensemble en 100 ms

Scénario: MA7 — un second clic n'attend pas
  Étant donné une decklist collée dont les compteurs défilent
  Quand je clique « Forger » à 100 ms
  Alors la forge démarre tout de suite

Scénario: MA8 — le filet garde ses 6 s quand Android coupe les animations
  Étant donné « Supprimer les animations » actif
  Quand le bandeau « Annuler » apparaît
  Alors le filet est à moitié vide à 3 s et le bandeau part à 6 s
```

Les autres scénarios suivent un à un les AC-5 à AC-19 (normal, réduit,
second geste) et sont écrits au commit `[TEST]` de chaque lot.

## Tests requis

| Lot | Fichier de test | Cas |
|-----|-----------------|-----|
| L0 | `test/features/forge/presentation/theme/forge_motion_test.dart`, `test/app/motion_channel_test.dart` | AC-1 à AC-4 |
| L1 | `test/features/forge/presentation/motion/choix_des_arts_motion_test.dart`, `mobile/mobile_choix_des_arts_motion_test.dart` | AC-5 à AC-10, AC-20 |
| L2 | `test/features/forge/presentation/motion/retours_motion_test.dart` | AC-11 à AC-15, AC-20 |
| L3 | `test/features/forge/presentation/motion/caractere_motion_test.dart` | AC-16 à AC-20 |
| tous | `tool/qa/ft128_l<n>_frames_test.dart` (hors suite) | AC-23 |

Tests existants touchés (annoncés au commit) : `copies_view_test`
(« outlined for 300 ms », remplacé par la vague, pivot) ; `copies_view_test`
et `forge_page_test` (« gone after 6 s » : + 200 ms, P14) ; tout test qui
attend la vue suivante juste après un changement de phase (MA13) ou la
feuille ouverte (MA2) reçoit une attente de fin d'animation, sans perdre
d'assertion. Douze fichiers de test posent déjà
`FakeAccessibilityFeatures(disableAnimations: true)` : ils passeront en
« moins de mouvement », à durées réelles (R1 : fondus de 100 ms).

Enregistrements : les tests `tool/qa/ft128_*` rendent l'écran image par
image (60 i/s, horloge des tests, donc durées exactes) et `ffmpeg` (déjà
installé) en fait des MP4 courts ; plus des enregistrements de l'app réelle
(`xcrun simctl io … recordVideo` pour l'iPhone, enregistrement d'écran de
macOS, Chrome pour le web).

Méthode : `tester.pump(Duration)` au pas de temps (jamais
`pumpAndSettle` sur un écran qui porte une boucle : MA9 pendant le
survol, logo de chargement, `SkeletonBox`, barre indéterminée), lecture des valeurs
(`Opacity`, `Transform`, `FractionalTranslation`, couleur) aux instants
clés (début, milieu, fin, fin + 1 image).

## Matrice AC → tests → preuves

| AC | Tests | Preuves |
|----|-------|---------|
| 1–4 | L0 | P6 L0 ; essai macOS / Windows |
| 5–10 | L1 | P6 L1 ; enregistrements |
| 11–15 | L2 | P6 L2 ; enregistrements |
| 16–19 | L3 | P6 L3 ; enregistrements |
| 20–21 | tous | suite complète collée |
| 22 | — | relevés DevTools collés |
| 23 | `tool/qa/ft128_*` | `refs/micro-animations/qa/` |
| 24 | — | mot de Matéo |
| 25 | pureté, `git diff pubspec.yaml` | P6 |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts annoncés |
|------|---------------------|-------------------|------------------|
| 2026-12-14 | FT-122 AC-11 et FT-126 : tous les exemplaires cernés de 2 px accent pendant 300 ms après « Appliquer aux N » | vague MA1 (fondu 150 ms, 60 ms d'écart, plafond 600 ms), sans contour (Matéo) ; vaut aussi pour les **jetons en éventail** (FT-125, `token_section`, `mobile_token_section`) qui partagent `CardFan` | `CardFan.flash`, `flashToken`, `ForgeKeys.copyFlash` : remplacés ; `copies_view_test` (FT-122 AC-11, contour présent puis absent à 300 ms) **remplacé** par le test de la vague, annoncé au commit `[TEST]` de L1 |
| 2026-12-14 | FT-122 : la grille défile après l'ouverture d'un exemplaire (`_reveal`, 200 ms, `easeOut`) | MA2 : la grille remonte **pendant** la montée du panneau, juste assez (Matéo) | `_reveal` remplacé en L1 |
| 2026-12-14 | FT-121 E3b : calque de dépôt avec un filet de 2 **à l'encre**, pas d'accent | MA9 : contour d'accent qui respire (Q4) | `_DropHover` ; tests de FT-121 sur la couleur du filet adaptés et annoncés |
| 2026-12-14 | FT-091 AC-6 : liste A figée des fichiers qui lisent l'accent | MA8 : le filet de décompte du bandeau « Annuler » est dans l'accent (page 16) | `undo_banner.dart` ajouté à la liste A de `forge_tokens_guard_test`, avec son commentaire |
| 2026-12-14 | page 16, MA3 téléphone : demi-tour haut / bas | quart de tour bas / droite (sens de la refonte, Matéo) | — |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|-------|------------------------|----------------|----------|
| Code natif macOS / Windows non testé automatiquement | essai réel (AC-3) | — | |
| Code natif Windows (`windows/runner/flutter_window.cpp`, `WM_SETTINGCHANGE`) **ni compilé ni lancé sur le Mac** : seul le workflow « Windows release » le compile, après un push que seul Matéo autorise | relecture ; repli « mouvement normal » si le canal manque | compilation au premier push autorisé, puis essai Windows de Matéo | |

## Réalisation

### L0 (2026-12-14)

- `ForgeMotion` (`P/theme/forge_motion.dart`) : courbe, durées des
  quatorze, `reducedFrom`, `reducedOf` (scope, puis `MediaQuery`, puis
  normal), `pick` (100 ms au plus en réduit), `controller`
  (`AnimationBehavior.preserve`, R1).
- `MotionScope` posé par `ProxyforgeApp` dans `MaterialApp.builder` :
  drapeaux de Flutter lus dans le `MediaQuery` du builder, plus
  `systemReducedMotion` (paramètre nouveau, `null` par défaut).
- `SystemMotion` (`lib/app/motion_channel.dart`) : canal
  `proxyforge/motion`, appelé seulement sur macOS et Windows desktop
  (`readsRunner`) ; branché dans `main.dart` sur la racine desktop.
- Runners : macOS (`MainFlutterWindow.swift`,
  `accessibilityDisplayShouldReduceMotion`, notification
  `accessibilityDisplayOptionsDidChangeNotification`) ; Windows
  (`flutter_window.cpp`, `SPI_GETCLIENTAREAANIMATION`, `WM_SETTINGCHANGE`).
- R10 vérifié dans le source du moteur web 3.50
  (`platform_dispatcher.dart`, `_updateReducedMotion`) :
  `prefers-reduced-motion` est lu au lancement puis à chaque changement,
  et pose `reduceMotion` **et** `disableAnimations` ; pas de
  `dart:js_interop` nécessaire. Essai Chrome réel : avec les
  enregistrements de L1.
- Écart : `themeAnimationStyle` (R3) passe en L3, où MA10 et MA14 le
  testent ; L0 ne change aucun comportement visible.

### L1 (2026-12-14)

Briques (`P/motion/`) : `MotionValue` (nombre qui glisse, repart de la
valeur affichée), `FadeInOnMount` (fondu au montage, lisible par
l'accessibilité dès la première image), `FadingArt` (MA1), `TileHover`
(MA11), `PanelPresence` (MA2), `CopyShift` (MA4) ; toutes sur
`ForgeMotion.controller` (durée réelle, R1).

- **MA1** : « l'art » d'un exemplaire = son impression (`set-number`) ou
  son design ; un changement de langue ou de face ne se fond pas (R5).
  Tout changement d'art se fond (clic d'un art, « Aux N », « Annuler »).
  La vague part à la même image pour tous les exemplaires, chacun avec son
  retard **dans** l'animation (intervalle en tête) : ainsi chaque
  exemplaire part à l'heure exacte, quelle que soit la cadence. Écart :
  `min(60, 450 / (N − 1))` ms. L'ancienne image reste dessous jusqu'au
  décodage de la nouvelle ; elle est retirée dès que le fondu atteint 1.
- **MA4** : levée et contour en 200 ms d'un exemplaire à l'autre ; à
  l'ouverture, le contour apparaît en 50 ms (le « contour 50 ms avant »
  de MA2) et la levée en 200 ms.
- **MA2** : panneau et feuille dans l'arbre dès l'ouverture (premier
  affichage déjà ouvert : sans animation, ce qui garde les tests
  existants) ; la grille remonte avec `animateTo` sur
  `Interval(0,2 ; 1)` de 250 ms ; d'un exemplaire à l'autre, 200 ms sans
  attente. Le panneau « Au dos de » (jetons recto-verso) n'est pas dans la
  maquette : inchangé.
- **MA11** : « Aux N » **apparaît** en fondu ; il disparaît sans fondu
  quand la souris quitte la vignette (la page 16 ne dessine que
  l'apparition ; R8 sans objet). Ombre `ForgeShadow.hoverOf` (dans
  `theme/`, garde-fou AC-8 de FT-091). Aussi sur les designs perso
  (`BandDesignTile`).
- **MA3** (agent, 93fbd55) : `CategoryFolds` ; desktop : largeur rognée
  exactement `W − (W − 36) × courbe` ; « Impressions » (liste à la demande,
  en dernier) : vignettes effacées, puis la ligne de titre seule se replie
  comme les autres ; téléphone : hauteur jusqu'à la ligne de 36 px, quart
  de tour ; la grille des impressions du téléphone se fond sans réduction
  de hauteur. Pendant l'animation, titre et bande coexistent : leurs clés
  sont alors deux fois dans l'arbre (une seule au repos).
- **Flutter** : une animation n'est déclarée « terminée » qu'à l'image qui
  suit sa durée exacte ; ce qui doit disparaître à la fin réagit à la
  valeur (1 ou 0), pas au statut.
- Enregistrements : `tool/qa/ft128_l1_frames_test.dart` (vraie page,
  60 i/s, horloge des tests) et `tool/qa/ft128_encode.sh` (`ffmpeg`).

### L2 (2026-12-14)

- **MA5** (`running_motion.dart`) : chaque vignette s'anime quand elle
  passe du tireté (ou de la carte en cours) à l'image ; les images d'un
  même état partent à la même image (pas de file). Barre : glisse en
  200 ms dans une étape ; saute au changement d'étape, quand la fraction
  **recule** (fin du téléchargement à 1, l'upscale repart de la part déjà
  prête), vaut 0 ou devient nulle. Rien d'orange ajouté.
- **MA6** (`done_motion.dart`) : un contrôleur pour tout l'écran ; écart
  `240 / (N − 1)` ms au-delà de trois planches ; boutons à 840 ms avec
  trois planches, cliquables dès la première image. **Coche** : l'icône
  actuelle (`check_circle_outline`) est **révélée de gauche à droite**
  (`ClipRect`) plutôt que redessinée : le vrai glyphe pendant toute
  l'animation, identique à la fin. La séquence ne se rejoue que pour un
  **nouveau résultat** (identité de l'objet) : revenir sur un Terminé déjà
  vu l'affiche directement.
- **MA7** (`home_motion.dart`) : durée `min(1 s, 400 ms + 20 ms × le plus
  grand des deux nombres)` ; les chiffres partent de la valeur affichée
  (0 si la ligne n'était pas là). Collage = un ajout d'un coup qui contient
  un saut de ligne et autre chose que des espaces, ou un fichier ; jamais
  une frappe, Entrée, une suppression, l'exemple du jeu. Le texte final
  est dans l'arbre (chiffres transparents), les bandes qui roulent sont
  posées dessus, hors de la sémantique. Tremblement quand le nombre de
  lignes non reconnues augmente : 0, −5, +5, −4, +3, 0 px sur 300 ms
  (forme de la page 16). Réduit : filet de 2 px en `wa` à 6 px à gauche de
  l'avis, hors de sa boîte (aucune taille ne change).
- **MA8** (`toast_presence.dart`, `undo_banner.dart`) : montée de **80 px**
  avec fondu (course de la page 16) ; filet d'accent de **3 px** en bas,
  qui se vide de droite à gauche. Le bandeau prend le clic **là où il est
  dessiné**, même pendant la montée. `onDismiss` reste à 6 s et le bandeau
  quitte l'arbre à 6,2 s (P14) : les deux tests « gone after 6 s »
  passent **sans changement**.
- **MA9** : respiration de l'**opacité** du contour (0,3 ↔ 1, 0,6 s
  chaque sens, ease-in-out de la page 16), contour en accent `pr` de 2 px
  (pivot FT-121 E3b) ; le calque apparaît sans transition en mouvement
  normal (la page n'en donne pas), en fondu de 100 ms en réduit ; le texte
  déposé apparaît en 200 ms ; rien pour un `.zip` ni un échec de lecture.
- Tests existants adaptés : `forge_tokens_guard_test` (liste A :
  `undo_banner.dart`, filet de MA8 en accent ; voir le journal de pivot) ;
  `mobile_sheet_copies_test` « Annuler sits above the button » (mesure
  après la montée de 200 ms, assertion inchangée). Aucun test de FT-121 ne
  lisait la couleur du filet de dépôt.

### L3 (2026-12-14)

- **MA10 / MA14** (`theme_motion.dart`, `ThemeFade`) : posé dans
  `MaterialApp.builder` sous `MotionScope`, au-dessus du navigateur (les
  dialogues suivent) ; `MaterialApp` en `themeAnimationStyle:
  AnimationStyle.noAnimation` (son `AnimatedTheme` tombe à 5 ms sous
  « supprimer les animations », contraire à R1). Durées R3 : 250 ms (jeu),
  200 ms (luminosité), 250 ms (les deux), 100 ms en réduit. Q5 :
  `ForgeColors` gagne `strokes`, `shadow`, `hoverShadow` (valeurs au repos
  identiques), `ForgeShadow.ofColors` / `hoverOfColors` ; les quinze
  lecteurs d'ombre lisent `ForgeColors`. `WebStrokes` s'anime seul au
  changement de jeu (aussi sur le téléphone, P8) : anciens traits effacés
  par le bas de 0 à 300 ms, nouveaux redessinés de bas en haut de 100 à
  400 ms. Valeurs claires de la page 16 = couleurs des jeux de l'app.
  Écart restant : la pastille de chaque jeu du menu (`game_title.dart`) lit
  encore la luminosité (couleur d'un autre jeu, hors thème).
- **MA12** (`press_motion.dart`) : appui lu par un `Listener` (hors de
  l'arène des gestes : le clic part au relâchement comme avant) ; appui
  très court : l'enfoncement va jusqu'à 0,96 puis revient ; réduit : fond
  mêlé à 20 % de `paper`, fondu 100 ms. `FilledButton` de
  `design_dialogs.dart` inchangé (R12).
- **MA13** (`phase_motion.dart`) : sens par rang de phase (accueil 0,
  Aperçu 1, En cours 2, Terminé 3) ; l'écran sortant est gardé (état,
  défilement), sans pointeur, sans focus, hors de la sémantique, et
  **ignoré des `find` usuels** (élément qui ne parcourt pas ses enfants,
  comme `Offstage`) tout en restant dessiné : les tests existants ne sont
  pas réécrits. Desktop : barre fixe ; Aperçu : en-tête et pied fixes, le
  corps glisse ; ses panneaux s'effacent avec lui. Téléphone (P15) : barre
  du haut et pied fixes, le corps glisse. Contenu de la page sous une clé
  stable (`PhaseMotion.hostKey`).
- Test existant adapté : `grand_ecran_test` « AC-6 - En cours à 1920 »
  (mesure après les 300 ms du glissement ; assertions inchangées).

- **MA12, correctif** (e6deeb8) : en moins de mouvement, le voile d'appui
  et l'encre de `FilledButton` assombrissaient le bouton (vu sur les
  vidéos) ; ils sont coupés en moins de mouvement seulement.
- **MA10, remarque** : à mi-fondu, l'accent passe par une teinte délavée
  (grise en sombre, violet terne en clair, environ deux images), car le
  fondu mélange les couleurs composante par composante, comme le fait la
  transition CSS de la page 16. Laissé tel quel ; un fondu dans un autre
  espace de couleur serait un écart à la maquette.

**Écarts MA13 — décision de Matéo du 2026-12-14** (« Oui, fais ça ») : **E2 en fondu** (fait : `PhaseFade`, traits du fond effacés en 200 ms avec l'écran qui sort, apparus de 100 à 300 ms avec l'écran qui entre, 100 ms en réduit) ; **E1, E3, E4, E5 gardés tels quels**.

| # | Écart | Fait aujourd'hui | Variante |
|---|-------|------------------|----------|
| E1 | En-tête de l'Aperçu (desktop) | traité comme une barre : fixe | il glisse avec le corps |
| E2 | Traits du fond à l'entrée et à la sortie de l'Aperçu (desktop) | apparaissent / disparaissent sans transition, comme avant ; **vu sur les vidéos de L3** : à la sortie de l'Aperçu, ils se voient d'un coup à travers l'Aperçu qui s'efface (par-dessus les cartes et « Forger ») | **recommandé** : fondu des traits synchronisé avec MA13 (sortie 200 ms, entrée décalée de 100 ms) |
| E3 | Échec d'une forge (En cours → accueil en erreur) | compté « en arrière » | « en avant » |
| E4 | Nouvelle phase pendant une transition | l'écran courant sort en repartant d'une opacité de 1 | reprendre là où il en était |
| E5 | Réglages du téléphone | pas de MA13 (ce n'est pas une phase), comme avant | — |

## Validation finale / preuves

### Preuves L3 (2026-12-14, HEAD e6deeb8)

```
$ flutter analyze           → 0 error, 0 warning (infos de dépréciation seules)
$ flutter test              → 01:37 +2949 -1 (AC-7 Kill, instable, sans lien)
$ flutter test test/features/forge/presentation/motion/press_motion_test.dart test/features/forge/presentation/theme → +107: All tests passed! (+31 −6 sans le correctif e6deeb8)
$ flutter build macos --debug → ✓ Built ; app lancée 10 s, aucune erreur
$ flutter test tool/qa/ft128_l3_frames_test.dart → 8 variantes refilmées après e6deeb8
```

Vidéos : `refs/micro-animations/qa/l3/` (8 MP4) — changement de jeu
(MA10), bascule de luminosité (MA14), appui sur « Forger » (MA12), Accueil
→ Aperçu → Accueil → Aperçu → En cours (MA13).

### Preuves L2 (2026-12-14, HEAD 231a16b)

```
$ flutter analyze           → 0 error, 0 warning (infos de dépréciation seules)
$ flutter test              → 04:17 +2875: All tests passed! (avant le correctif du filet)
$ flutter test test/features/forge/presentation/motion/undo_motion_test.dart → +7: All tests passed! (rouge sans le correctif)
$ flutter test tool/qa/ft128_l2_frames_test.dart → 8 variantes filmées
```

Vidéos : `refs/micro-animations/qa/l2/` (8 MP4) — collage (MA7, roulement
puis tremblement ou filet), survol d'un fichier (MA9, desktop), En cours
(MA5), Terminé (MA6), bandeau « Annuler » (MA8). Hors FT-128, vu au
passage : sur Terminé à 1280 × 720, une bande diagonale du fond passe sur
« Nouvelle decklist » (les traits ne sont pas touchés par FT-128).

### Preuves L1 (2026-12-14, HEAD 93fbd55)

```
$ flutter analyze           → 199 issues found (infos seules ; 0 error, 0 warning)
$ flutter test test/features/forge/presentation/motion → 00:03 +48: All tests passed!
$ flutter test              → 01:22 +2806 -1 (AC-7 Kill de process_upscale_runner, déjà rouge sur main, sans lien)
$ flutter test tool/qa/ft128_l1_frames_test.dart → 01:21 +8: All tests passed!
```

Vidéos (60 i/s, horloge des tests, vraie page) :
`refs/micro-animations/qa/l1/` — 1280x720 et 390x844, sombre et clair,
normal et `-moins-de-mouvement` (8 MP4, 165 à 421 Ko). Scénario : ouvrir,
survoler, « Appliquer aux 4 », exemplaire suivant, replier
« Impressions », fermer.

- [ ] `dart format .`
- [ ] `flutter analyze`
- [ ] `flutter test`
- [ ] Design canonique figé : `refs/micro-animations/`
- [ ] QA exécutée, lot par lot

### Tableau des verdicts QA

| Date | Lot | Verdict | Points bloquants | HEAD attesté |
|------|-----|---------|------------------|--------------|
| 2026-12-14 | L0 | **en attente de l'essai réel** (AC-3) : AC-1, AC-2, AC-4 verts | AC-3 : bascule du réglage sur macOS par Matéo ; Windows non compilé (workflow après push autorisé) | 68b1553 |
| 2026-12-14 | L1 | **en attente de l'essai réel** : AC-5 à AC-9 verts (48 tests d'animation, chaque « moins de mouvement » sous les deux drapeaux) ; AC-10 vert en test pour MA1, MA2, MA3, à confirmer à la main | essai réel desktop, web et téléphone par Matéo ; mesure de fluidité : téléphone de mesure inconnu | 93fbd55 |
| 2026-12-14 | L2 | **en attente de l'essai réel** : AC-11 à AC-15 verts (tests d'animation de MA5 à MA9, chaque « moins de mouvement » sous les deux drapeaux) ; filet de MA8 à 0 px de haut vu sur les vidéos, corrigé (231a16b) et désormais mesuré par le test | essai réel desktop, web et téléphone par Matéo ; mesure de fluidité : téléphone inconnu | 231a16b |
| 2026-12-14 | L3 | **en attente de Matéo** : AC-16 à AC-19 verts en test ; écarts E1 à E5 de MA13 à trancher (E2 recommandé : fondu des traits) ; MA12 réduit corrigé après les vidéos (e6deeb8) | décision E1–E5 ; essai réel desktop, web, téléphone ; Windows non compilé ; fluidité non mesurée | e6deeb8 |
| 2026-12-14 | L3 | **en attente de l'essai réel** : écarts tranchés par Matéo (E2 fait, E1, E3–E5 gardés) ; suite +2955, analyze 0 erreur 0 avertissement | essai réel desktop, web, téléphone ; Windows non compilé ; fluidité non mesurée | (ce commit) |
| 2026-12-14 | L0–L3 | **GO de Matéo** (« validé, on envoie ») après son essai de l'app macOS (build debug de e9d431f) ; mis en ligne en v0.1.8 | web, téléphone et Windows non essayés par Matéo ; fluidité non mesurée | 0d2fa06 |
| 2026-12-20 | L0–L3 | **Clos (P7)** sur le mot de Matéo : spec rangée dans `specs/done` ; enregistrements `refs/micro-animations/qa/` gardés (aucune décision de purge) | restent : essais web, téléphone et Windows ; fluidité non mesurée | d5085b1 |

Preuves L0 (2026-12-14, `68b1553`) :

```
$ dart format .
Formatted 674 files (0 changed)
$ flutter analyze
193 issues found.   # 0 error, 0 warning ; main (3f5459d) : 191 info
$ flutter test
01:33 +2759: All tests passed!
$ flutter test test/features/forge/presentation/theme/forge_motion_test.dart test/app/motion_channel_test.dart test/app_smoke_test.dart
00:01 +28: All tests passed!
$ flutter build macos --debug
✓ Built build/macos/Build/Products/Debug/proxyforge.app   # lancée 8 s, sans erreur
```

Le test `process_upscale_runner` AC-7 (Kill), rouge sur `main` aux
dernières QA, passe dans ce run (non touché par L0 : à surveiller).
L0 ne change rien de visible : pas d'enregistrement pour ce lot.

## Hors scope

- Toute animation hors des quatorze ; tout réglage « animations » dans
  l'app ; un choix Clair / Sombre ; l'indicateur d'étapes « 01 · Accueil » ;
  le compteur « planches » de MA7 ; l'écran « planche de 9 » de MA5.
- Les écrans sans animation dessinée (Réglages, dialogues, jetons
  thermiques) gardent leur comportement, sauf MA12 et MA14 qui valent
  partout.

## Artefacts temporaires

- `refs/micro-animations/qa/` : enregistrements, gardés jusqu'à la
  clôture puis purgés ou gardés sur décision de Matéo.
- `plans/micro-animations/` : gitignored.
