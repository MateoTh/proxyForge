---
id: FT-139
title: "Cartes à deux côtés, carte par carte : une exception au réglage du deck, choisie dans le panneau du choix des arts"
status: done
priority: medium
assigned_to: "Matéo"
assigned_agent: "claude"
depends_on: [FT-064, FT-077, FT-121, FT-122, FT-124, FT-126, FT-132, FT-134]
evolves: "FT-132 R4 (réglage « Cartes à deux côtés » du deck), FT-134 (ligne « Exemplaires » du panneau)"
created: 2026-12-22
updated: 2026-12-23
started: 2026-12-22
completed: 2026-12-23
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-139 : Cartes à deux côtés, carte par carte

> **Spec figée le 2026-12-22.** Matéo a validé les sept recommandations
> (« Je valide tout ») : partout ci-dessous, **R** est la décision retenue.
>
> Branche `ft/deux-cotes-par-carte`, worktree `../proxyforge-deux-cotes`,
> depuis `main` 60960d9. Pas de fusion, de push, de tag ni de mise en ligne
> sans le mot de Matéo.
>
> `specs/active/` de `main` contient encore EN-009, FT-130, FT-131, FT-132,
> FT-135 et FT-137, déjà fusionnées mais pas rangées (clôture réservée à
> Matéo). FT-139 est la seule spec de ce chantier.

## Contexte

Le réglage « Cartes à deux côtés » (Les deux, Avant, Arrière), livré par
FT-132 R4, vaut pour tout le deck. Matéo veut faire exception pour une
carte : n'imprimer que l'avant de Valki quand le deck imprime les deux
côtés, ou l'inverse.

**Ce qui existe** :

- `TwoSidedPrint { front, back, both }` et `PrintSettings.twoSided`.
- La table de Q3 de FT-132, appliquée par `PrintPlanner.plan` :

| Choix | Recto-verso activé | Recto-verso désactivé |
|-------|--------------------|-----------------------|
| Avant | L'avant au recto ; au verso, le dos des cartes choisi (rien sinon) | L'avant seul, un emplacement |
| Arrière | L'arrière au recto ; au verso, le dos des cartes choisi (rien sinon) | L'arrière seul, un emplacement |
| Les deux | Avant au recto, arrière au verso | Les deux faces côte à côte, deux emplacements |

- Le deck est **un texte** : tout ce qui est propre à une carte (impression,
  langue `[fr]`, design `[perso: nom]`) est écrit sur sa ligne et relu par
  l'analyseur. Il n'y a pas d'autre sauvegarde du deck.

**Écart avec la demande, à lire** : la demande dit « si une face n'est pas
imprimée, elle n'est pas agrandie (comme Q3.2 de FT-132) ». Q3.2 dit
l'inverse : « Le pipeline ne change pas : les deux faces sont toujours
récupérées et upscalées », et l'app fait cela aujourd'hui. C'est l'objet de
Q7.

## Objectif

Dans le panneau d'une carte à deux côtés, un menu « Côtés à imprimer » fait
exception au réglage du deck pour l'exemplaire ouvert. La grille le montre,
le PDF et les comptes le suivent, et le deck le garde, export compris.

## Décisions de Matéo (2026-12-22, ne pas rouvrir)

1. Le choix se fait dans le panneau du choix des arts, pour une carte à deux
   côtés seulement.
2. ~~Il vaut pour tous les exemplaires de la carte.~~ **Remplacée par Matéo
   le 2026-12-22, après essai** : le choix vaut pour **l'exemplaire ouvert
   seul**, et la decklist sépare sa ligne de celle des autres (voir Q8 et le
   journal de pivot).
3. Quatre valeurs : « Selon le réglage » (défaut), « Les deux », « Avant »,
   « Arrière ». Le réglage du deck reste la règle.
4. Une carte qui fait exception porte un repère sur sa tuile : « Avant
   seul », « Arrière seul », « Deux côtés ».
5. Le choix est gardé avec le deck, export compris.
6. Hors périmètre : jetons à deux côtés, un art différent par côté, Réglages.

## Questions à Matéo — toutes tranchées le 2026-12-22 (option R)

### Q1 — Où l'exception est enregistrée, export et import

| Option | Effet |
|--------|-------|
| **(a) R — sur la ligne de la carte**, en suffixe : `2 Valki, God of Lies (KHM) 114 [côtés: avant]` | Comme `[fr]` et `[perso: nom]`. L'exception suit le deck partout : retour à la saisie, « Copier la decklist », fichier `.txt`, `decklist.txt` du ZIP. |
| (b) Dans le manifeste du ZIP | Le choix se perd dès qu'on revient à la saisie ou qu'on copie la decklist : il n'y a pas d'autre sauvegarde du deck que son texte. |

Avec (a) :

1. **Écriture** : `[côtés: avant]`, `[côtés: arrière]`, `[côtés: les deux]`.
   « Selon le réglage » n'écrit rien (et retire le suffixe). Toujours en
   français, comme `[perso: …]` et `// Jetons`.
2. **Lecture** : casse, accents et espaces libres ; l'anglais est aussi lu
   (`[sides: front]`, `back`, `both`). Une valeur inconnue est gardée dans
   le texte, sans effet.
3. **Retouche minimale** : pour une carte à un exemplaire, seul ce suffixe
   change ; `(SET) numéro` n'est pas ajouté. Pour plusieurs exemplaires, Q8.
   Les autres lignes restent octet pour octet (règle de FT-134 Q4).
4. **Chaque ligne vaut pour ses propres exemplaires** (texte écrit à la main
   compris).
5. **ZIP (FT-121)** : `decklist.txt` porte le suffixe, le format reste en
   version 1. Une version plus ancienne de l'app lit le ZIP et ignore le
   suffixe : la carte y suit le réglage de celui qui imprime.
6. **Le réglage du deck, lui, ne voyage pas dans le ZIP** (il est dans les
   Réglages de chacun). « Avant » reste donc « Avant » chez toi, mais une
   carte sans exception suit **ton** réglage, pas celui du client.
7. **Autres sites** : comme `[perso: …]`, le suffixe peut gêner un import
   ailleurs (non vérifié).

### Q2 — Un design perso à verso

Dans l'app, un design n'a de verso **que** si sa carte a deux côtés :
l'import ne le propose que pour elle, et le verso d'un design posé sur une
carte à une face serait ignoré à l'impression.

**R : le menu dépend de la carte, pas du design.** Valki a le menu avec son
impression, avec un design à verso, et avec un design sans verso (l'arrière
est alors celui de l'impression). « Avant » imprime le recto du design,
« Arrière » son verso ou celui de l'impression. Changer d'art ne change pas
l'exception.

### Q3 — Les autres jeux

Vérifié dans le code : **seul Magic** a des cartes à deux côtés
(`transform`, `modal_dfc`, `reversible_card`). Pokémon, Lorcana, Yu-Gi-Oh! et
Riftbound ne donnent qu'une face par carte.

**R : le menu n'apparaît donc que sur Magic**, sans condition sur le jeu dans
le code : c'est la carte qui décide. Dans les autres jeux, un suffixe
`[côtés: …]` est ignoré et gardé dans le texte.

### Q4 — La ligne pleine, avec « Pleine illustration »

Largeurs mesurées dans l'app (P5 ; la spec validée portait des largeurs
calculées, 1 336 et 1 056 px, trop justes de 28 et 18 px), en français,
« 12 impressions », aucun filtre actif :

| Ligne à trois filtres | Largeur demandée |
|---|---|
| Menu complet (libellé, 236 px, portée) | 1 364 px |
| Menu court (pictogramme, « Réglage (les deux) », 196 px) | 1 074 px |
| Forme la plus courte (pictogramme et « Réglage ») | 988 px |
| Forme la plus courte, sans le mot « Exemplaires » | 903 px |
| Idem, « Retirer du deck » réduit à sa corbeille | 795 px |

La forme la plus courte de la maquette **ne suffit donc pas à 960 px** : il
manque 28 px. **R : à trois filtres, le mot « Exemplaires » cède aussi.**

| Largeur | Un ou deux filtres (DC14) | Trois filtres |
|---|---|---|
| Menu complet | dès 1 200 px | dès 1 370 px |
| Menu court | sous 1 200 px | de 1 080 à 1 369 px |
| Forme la plus courte : « Réglage », « Les deux », « Avant », « Arrière » | jamais | sous 1 080 px |
| « Exemplaires » sans son mot | sous 900 px | sous 1 000 px |
| « Retirer du deck » en corbeille seule | sous 760 px | sous 910 px |

- Le menu ouvert garde toujours ses quatre intitulés complets, sur 236 px.
- Sans le menu (carte à un côté), les seuils de FT-134 ne changent pas.
- Avec un filtre actif (« 4 impressions sur 12 · Tout retirer »), les filtres
  défilent, comme aujourd'hui.

### Q5 — Le téléphone

**R : la place de la maquette** : « Côtés à imprimer » sur sa propre ligne,
juste sous « Exemplaires », avant les filtres, dans la partie fixe de la
feuille ; la portée dessous.

- La portée dit « Vaut pour cette carte. » (DC9), et « Vaut pour cet
  exemplaire. » s'il y en a plusieurs (Q8).
- **Écran court** (moins de 700 px de haut, par exemple 360 × 640) : la
  partie fixe laisserait une centaine de pixels aux arts (estimation).
  **R : la ligne y passe en tête de la partie qui défile**, au-dessus de
  « Langue ».

### Q6 — Les comptes

**R : aucun calcul nouveau.** Le pied (« 22 cartes · 3 planches · 5
emplacements libres »), le conseil de remplissage et Terminé viennent du plan
réel ; il suit l'exception, et le pied change dès que tu choisis une valeur.

- **Cartes** : les exemplaires physiques. Une exception ne change jamais ce
  nombre.
- **Planches et places libres** : sans recto-verso, une carte prend deux
  emplacements en « Les deux », un seul en « Avant » ou « Arrière ».

Exemple tiré du planificateur : 2 Valki, 1 Delver of Secrets, 15 cartes à une
face, A4, aucun dos choisi.

| Recto-verso | Réglage du deck | Valki | Cartes | Planches | Places libres |
|---|---|---|---|---|---|
| activé | Les deux | selon le réglage | 18 | 2 | 0 |
| activé | Les deux | Avant | 18 | 2 | 0 |
| désactivé | Les deux | selon le réglage | 18 | 3 | 6 |
| désactivé | Les deux | Avant ou Arrière | 18 | 3 | 8 |
| désactivé | Avant | selon le réglage | 18 | 2 | 0 |
| désactivé | Avant | Les deux | 18 | 3 | 7 |

Avec le recto-verso, une exception peut faire passer le deck d'un PDF à deux
(recto-verso et recto, FT-054), ou l'inverse. FT-136 (places libres par
sorte de feuille, non fusionnée) lit le même plan et suivra.

### Q7 — La face non imprimée

Aujourd'hui, les deux faces sont toujours téléchargées et agrandies, même
quand le réglage du deck n'en imprime qu'une.

| Option | Effet |
|--------|-------|
| **(a) R — ni téléchargée ni agrandie**, pour l'exception **et** pour le réglage du deck | Une image de moins à agrandir par carte concernée. L'écran En cours compte une image de moins. L'Aperçu montre toujours le verso (il utilise les vignettes). Revient sur Q3.2 de FT-132. |
| (b) Comme aujourd'hui | Rien ne change dans le pipeline ; on agrandit une face qui ne sert pas. |
| (c) Seulement pour l'exception | Deux cartes imprimées pareil seraient traitées différemment. Déconseillé. |

Avec (a), si tu changes d'avis après un premier tirage, la face manquante est
récupérée et agrandie au tirage suivant ; les autres restent en cache.

### Q8 — Par exemplaire (retour de Matéo, 2026-12-22)

> « quand je dis arrière seul à une carte avec plusieurs exemplaires, tous les
> exemplaires passent en arrière seul, il ne devrait y en avoir qu'un et donc
> modifier la decklist textuelle »

Le choix suit donc la règle des arts par exemplaire (FT-065, FT-122) :

| Geste | Effet |
|---|---|
| « Arrière » sur le 1ᵉʳ exemplaire de `2 Valki, God of Lies (KHM) 114` | `1 Valki, God of Lies (KHM) 114 [côtés: arrière]` puis `1 Valki, God of Lies (KHM) 114` |
| Retour à « Selon le réglage » | une seule ligne, `2 Valki, God of Lies (KHM) 114` |
| Changer l'art, la langue ou le design d'un exemplaire | il garde ses côtés |
| « Aux N » sur une impression ou un design | l'art pour tous ; chacun garde ses côtés |
| « Appliquer aux N exemplaires » | l'exemplaire ouvert pour tous, **côtés compris** |
| « + » / « − » | l'exemplaire ajouté est comme le dernier ; le dernier part |

Les lignes sont dans l'ordre des exemplaires. Une ligne écrite sans
impression (`2 Valki, God of Lies`) la reçoit quand elle est séparée, comme
pour un changement d'art. « Déjà appliqués » ne montre pas deux fois le même
art pour des côtés différents.

Choix de Claude, à confirmer par Matéo à l'essai : « Appliquer aux N
exemplaires » emporte les côtés ; et le repère d'un éventail mélangé, décrit
au contrat « Tuile ».

## Hiérarchie des sources

1. Décisions de Matéo, puis ses réponses à Q1 à Q7.
2. Maquette `refs/deux-cotes-par-carte/` (DC1 à DC14 et sa note).
3. FT-132 (table de Q3), FT-134 (ligne « Exemplaires »), FT-122 à FT-126.
4. `refs/maquette/` (charte Forge) pour le reste.
5. `refs/proxyforge/proxyforge.py` : le script imprime toujours toutes les
   faces. L'écart existe depuis FT-132 ; ce chantier l'étend à une carte.

## Référence design canonique

| Flux / écran | Largeur | Référence | Usage |
|---|---|---|---|
| Panneau, menu fermé et ouvert | 1 280 | DC1, DC1c, DC2, DC3, DC7 | tailles, copy, états |
| Panneau, fenêtre étroite | 960 | DC12, DC13 | menu court |
| Ligne des filtres | 1 280, 960, 880, 740 | DC14 | ordre et dégradation |
| Carte à un côté | 1 280 | DC4 | absence du menu |
| Grille | 1 280 | DC5, DC6, DC8 | repère |
| Téléphone, web étroit | 390 | DC9, DC10, DC11 | feuille, menu, grille |

La forme la plus courte (Q4) et l'écran court (Q5) ne sont pas dessinés ; la
validation de Q4 et Q5 tient lieu de référence.

## Contrat UI / copy / responsive

### Panneau (desktop, web large)

| Élément | Contrat |
|---|---|
| Place | Ligne des filtres : nombre d'impressions, filet 1 × 20 `bd`, **« Côtés à imprimer »**, filet, « Exemplaires », « Retirer du deck ». La hauteur du panneau ne change pas. |
| Menu fermé | 28 de haut, filet `bd`, texte 14/400 `fg1`, chevron. 236 px (complet) ou 196 px (court, pictogramme de retournement devant). |
| Exception choisie | Texte en gras, filet `fg1`. |
| Libellé, portée | « Côtés à imprimer » 14 `fg3` ; portée 12 `fg3` après le menu. Formes courtes : tous deux dans l'infobulle et le nom accessible. |
| Menu ouvert | Sous le champ, à 4 px, 236 px, filet `fg1`, quatre lignes de 36 ; valeur choisie inversée et cochée. Échap ou un clic dehors le ferme. |
| Largeurs | Q4. |
| Carte à un côté, jeton | Pas de menu, pas de filet de plus. |
| Section « MPC Autofill » (FT-138) | Jamais de menu dedans ; non touchée. |

### Tuile (toutes plateformes)

| Élément | Contrat |
|---|---|
| Repère | À la place du pictogramme seul, à 6 px du coin : 22 de haut, fond `paper`, pictogramme 13, mot 12/700 `ink`. |
| Clic | Le repère retourne la carte comme le pictogramme (FT-064) ; retournée, ses couleurs s'inversent. |
| Éventail, tous pareils | Le mot sur l'exemplaire du dessus ; les autres gardent le pictogramme. |
| Éventail mélangé (Q8) | Le mot sur chaque exemplaire qui fait exception, coupé par le suivant s'il le recouvre (dessin de la maquette, E2). La légende les compte : « KHM 114 · 1 arrière ». |
| Même valeur que le réglage | Pas de repère ; l'exception reste enregistrée et le repère revient si le réglage change. Le menu, lui, montre la valeur choisie. |
| Point « modifiée » | Une exception n'allume pas le point (DC5). |

### Téléphone, web étroit

| Élément | Contrat |
|---|---|
| Ligne | Q5 : libellé 14 `fg3`, menu de 36 de haut sur la largeur restante ; portée 12 dessous ; filet `bd` en dessous. |
| Menu ouvert | Comme le desktop, à la largeur du champ (236 au moins), lignes de 36. |

### Copy (AppStrings)

| Où | Français | Anglais |
|---|---|---|
| Libellé | Côtés à imprimer | Sides to print |
| Défaut | Selon le réglage (les deux) · (avant) · (arrière) | Per setting (both) · (front) · (back) |
| Défaut, court | Réglage (les deux) · (avant) · (arrière) | Setting (both) · (front) · (back) |
| Défaut, le plus court | Réglage | Setting |
| Valeurs | Les deux · Avant · Arrière | Both · Front · Back |
| Portée, desktop | pour cette carte · pour cet exemplaire | for this card · for this copy |
| Portée, téléphone | Vaut pour cette carte. · Vaut pour cet exemplaire. | Applies to this card. · Applies to this copy. |
| Légende d'un éventail mélangé | {n} avant · {n} arrière · {n} deux côtés | {n} front · {n} back · {n} both sides |
| Repère | Avant seul · Arrière seul · Deux côtés | Front only · Back only · Both sides |

### Copy interdite

« Recto » et « Verso » pour ces valeurs (ce sont les côtés de la feuille) ;
le nom des faces (« Valki », « Tibalt »).

## Écarts à la maquette

| # | Maquette | Spec | Pourquoi |
|---|---|---|---|
| E1 | Sous 760 px, plus de compteur « Exemplaires » | Le compteur reste, seul « Retirer du deck » se réduit | C'est ce que FT-134 a livré, et la ligne tient à 740 px |
| E2 | Le mot est dessiné sur tous les exemplaires d'un éventail, coupé par le suivant | Le mot sur celui du dessus seulement | La note de la maquette le dit |
| E3 | Pied « 1 carte modifiée », résumé « 34 cartes », filtres sans « Pleine illustration » | L'app actuelle | FT-134, FT-124 |
| E4 | Rien sur le badge « cadre non reconnu », voisin du pictogramme | Il se décale à droite du repère | Il serait recouvert |
| E5 | Rien sur un éventail à dix exemplaires et plus | Si la place manque avec « ×11 », le mot se termine par « … » | Tuile de 136 px au moins |

## Invariants

- Une exception ne vaut que pour les exemplaires de sa ligne ; le total de la
  carte ne change jamais.
- Changer d'art, de langue ou de design garde les côtés de l'exemplaire ;
  « Retirer du deck » les emporte, « Annuler » les rend.
- Le pied de l'Aperçu et le PDF viennent du même calcul.
- Sans exception, le texte, le plan et le PDF sont ceux d'avant FT-139 (hors
  Q7).

## Variantes de domaine

| Entité | Valeur | Comportement |
|---|---|---|
| Exception | absente | suit `PrintSettings.twoSided` |
| | `front`, `back`, `both` | table de Q3 de FT-132, à la place du réglage |
| `Duplex` | `off`, `longEdge`, `shortEdge` | croisé avec l'exception, même table |
| Layout Scryfall | `transform`, `modal_dfc`, `reversible_card` | menu et repère |
| | `double_faced_token` | hors périmètre : suit le réglage du deck (FT-132) |
| | `split`, `adventure`, `flip`, `aftermath`, `meld`, `normal`… | une face : pas de menu, suffixe ignoré et gardé |
| Section `// Jetons`, ligne paire | — | suffixe ignoré et gardé |
| Design perso | avec ou sans verso | Q2 |
| Jeu | Magic | lu et appliqué |
| | Pokémon, Lorcana, Yu-Gi-Oh!, Riftbound | Q3 |
| Suffixe | valeur inconnue | ignoré et gardé |
| | plusieurs sur une ligne | le dernier gagne (comme `[fr]`) |

## Persistance / offline

| Flux | Stockage | Notes |
|---|---|---|
| Choix dans le menu | le texte du deck | aucun réseau |
| « Copier la decklist », `.txt`, `<nom>.decklist.txt` du tirage | le texte | suffixe compris |
| Export ZIP | `decklist.txt` | format 1 inchangé |

## Critères d'acceptation

- [x] AC-1 : le suffixe est lu (français, anglais, accents et casse libres) et
  ignoré dans les cas de la table des variantes ; le nom, l'impression, la
  langue et le design de la ligne sont lus comme avant.
- [x] AC-2 : choisir une valeur ne touche que l'exemplaire ouvert et sépare
  sa ligne (Q8) ; « Selon le réglage » retire le suffixe et réunit les lignes
  égales ; les autres lignes et les fins de ligne restent octet pour octet.
- [x] AC-3 : changer d'art, de langue, de design ou de nombre d'exemplaires
  garde les côtés de chaque exemplaire (Q8) ; « Retirer du deck » puis
  « Annuler » les rend.
- [x] AC-4 : le plan applique l'exception de chaque ligne avant le réglage du deck, avec et
  sans recto-verso, avec et sans dos choisi ; sans exception, plan identique.
- [x] AC-5 : le pied et le conseil de remplissage suivent aussitôt (table de
  Q6).
- [x] AC-6 : la decklist écrite avec le PDF et le ZIP portent l'exception ;
  un ZIP exporté puis importé la retrouve.
- [x] AC-7 : une face non imprimée n'est ni téléchargée ni agrandie (Q7).
- [x] AC-8 : menu du panneau : DC1, DC2, DC3, DC7 ; absent pour DC4 et un
  jeton.
- [x] AC-9 : formes selon la largeur et le nombre de filtres (Q4) ; rien ne
  déborde à 1 280, 960, 880, 800 et 740 px, en français et en anglais.
- [x] AC-10 : repère de la tuile : DC5, DC6, DC8, éventail et tuile seule,
  clic pour retourner.
- [x] AC-11 : téléphone et web étroit : DC9, DC10, DC11, écran court.
- [x] AC-12 : textes en français et en anglais (AppStrings), noms
  accessibles compris.
- [x] AC-13 : captures à côté des écrans DC, aux quatre largeurs de DC14.
- [x] AC-14 : PDF d'un deck avec Valki en exception, avec et sans
  recto-verso, montré à Matéo.
- [x] AC-15 : `flutter analyze` sans erreur ni avertissement, suite verte.

## Spécification technique

### Architecture cible

- **Domaine** : `sides_notation.dart` (lecture et écriture du suffixe) ;
  `DeckEntry.sides` ; `CardLine.sides` et `rewriteCardSides` dans
  `decklist_rewriter.dart` ; `CopySpec.sides` : `mergedCopies` sépare les
  exemplaires d'une même impression selon leurs côtés, et le planificateur,
  l'orchestrateur et l'export le lisent.
- **Cubit** : les côtés font partie de l'identité d'un groupe
  (`PreviewCard.key`, `khm-114#back`) et de l'art d'un exemplaire
  (`CopyArt.sides`), comme la langue ; `setCardSides(groupId, value)` déplace
  l'exemplaire ouvert, pied recalculé.
- **Présentation** : un widget `card_sides_menu.dart` partagé par le panneau
  et la feuille ; `DfcBadge` et `FlipBadgeButton` reçoivent un mot
  facultatif.

### Fichiers impactés

| AC | Couche | Fichier |
|---|---|---|
| 1 | domaine | `sides_notation.dart` (nouveau), `models/deck_entry.dart`, `decklist_parser.dart` |
| 2, 3 | domaine | `decklist_rewriter.dart` |
| 4 | domaine | `print_planner.dart`, `deck_copies.dart` |
| 6 | domaine | `decklist_export.dart` |
| 7 | domaine | `forge_orchestrator.dart`, `print_planner.dart` |
| 3, 5 | cubit | `state/preview_card.dart`, `parts/preview_ops.dart`, `parts/art_choice_ops.dart`, `parts/design_ops.dart` |
| 8, 9 | widgets | `card_sides_menu.dart` (nouveau), `printings_panel.dart`, `card_copies_controls.dart` |
| 10 | widgets | `card_tile.dart`, `card_fan.dart`, `mobile_card_tile.dart` |
| 11 | mobile | `printings_sheet.dart` |
| 12 | textes | `flow_strings.dart` et ses versions française et anglaise |

**Croisement avec FT-138** (`ft/mpc-autofill`, en cours) : elle modifie aussi
`deck_entry.dart`, `decklist_parser.dart`, `decklist_rewriter.dart`,
`decklist_export.dart`, `forge_orchestrator.dart`, `preview_card.dart`,
`printings_panel.dart` et `card_tile.dart`. Les suffixes se cumulent sans se
gêner (`[mpc: …] [côtés: avant]`). Le menu passe par l'emplacement en bout de
ligne créé par FT-134, sans toucher à la section MPC. Si FT-138 est fusionnée
avant, remise à jour sur `main` et suite complète avant de demander le GO.

## Précédents réutilisés

| Mécanisme | Précédent |
|---|---|
| Suffixe lu et réécrit | `[fr]` (FT-079), `[perso: …]` (FT-077) |
| Retouche minimale du texte | `stepCardLine`, `removeCardLines` (FT-134) |
| Table avant / arrière / les deux | `PrintPlanner.plan` (FT-132 R4) |
| Contrôle en bout de ligne et seuils | `CardCopiesControls` (FT-134) |
| Menu sous un champ | `LanguageSelector` (FT-080) |
| Pictogramme cliquable | `FlipBadgeButton` (FT-064, FT-122) |

## Lots

| Lot | Contenu | AC |
|---|---|---|
| L1 | Domaine : suffixe, plan, export, face non imprimée ; PDF de Valki | 1, 2, 4, 6, 7, 14 |
| L2 | Panneau et grille, desktop et web large | 3, 5, 8, 9, 10 |
| L3 | Téléphone et web étroit, captures, QA | 11, 12, 13, 15 |

## Scénarios BDD de cadrage

```gherkin
# language: fr
Fonctionnalité: Côtés à imprimer, carte par carte

  # Couche domaine
  Scénario: AC-1 - le suffixe est lu
    Étant donné la ligne « 2 Valki, God of Lies (KHM) 114 [Cotes : AVANT] »
    Quand la decklist est lue
    Alors la carte a l'exception « Avant », l'impression KHM 114 et 2 exemplaires

  Scénario: AC-1 - valeur inconnue
    Étant donné la ligne « 1 Valki, God of Lies (KHM) 114 [côtés: haut] »
    Quand la decklist est lue
    Alors la carte suit le réglage

  Scénario: AC-2 - choisir « Avant » ne change que le suffixe
    Étant donné les lignes « 1 Valki, God of Lies » et « 4 Lightning Bolt »
    Quand je choisis « Avant » pour Valki
    Alors la première ligne devient « 1 Valki, God of Lies [côtés: avant] »
    Et la seconde est identique octet pour octet

  Scénario: AC-2 - revenir au réglage
    Étant donné la ligne « 1 Valki, God of Lies (KHM) 114 [fr] [côtés: avant] »
    Quand je choisis « Selon le réglage »
    Alors la ligne devient « 1 Valki, God of Lies (KHM) 114 [fr] »

  Scénario: AC-2 - un seul exemplaire sur deux
    Étant donné la ligne « 2 Valki, God of Lies (KHM) 114 »
    Quand je choisis « Arrière » pour le premier exemplaire
    Alors la decklist a « 1 Valki, God of Lies (KHM) 114 [côtés: arrière] »
    Et « 1 Valki, God of Lies (KHM) 114 »
    Et une seule Valki est imprimée par son arrière

  Scénario: AC-3 - l'art change, les côtés restent
    Étant donné 2 Valki dont la seconde en « Avant »
    Quand je change l'art du second exemplaire
    Alors sa ligne porte la nouvelle impression et « [côtés: avant] »
    Et l'autre ligne n'a pas de suffixe

  Scénario: AC-4 - exception « Avant », deck « Les deux », recto-verso
    Étant donné un dos de carte choisi
    Quand le plan est calculé
    Alors l'avant de Valki est au recto et le dos choisi à son verso
    Et Delver a son arrière au verso

  Scénario: AC-4 - exception « Les deux », deck « Avant », sans recto-verso
    Quand le plan est calculé
    Alors Valki prend deux emplacements et Delver un seul

  Scénario: AC-6 - aller-retour par le ZIP
    Étant donné un deck avec Valki en « Arrière »
    Quand je l'exporte puis l'importe
    Alors Valki est en « Arrière »

  Scénario: AC-7 - la face non imprimée
    Étant donné Valki en « Avant »
    Quand je lance le tirage
    Alors l'arrière de Valki n'est ni téléchargé ni agrandi

  # Couche présentation
  Scénario: AC-8 - le menu d'une carte à deux côtés
    Étant donné le réglage du deck sur « Les deux »
    Quand j'ouvre Valki
    Alors le menu montre « Selon le réglage (les deux) »

  Scénario: AC-8 - une carte à un côté
    Quand j'ouvre Kambal
    Alors il n'y a pas de menu « Côtés à imprimer »

  Scénario: AC-5 et AC-10 - choisir « Avant »
    Étant donné le recto-verso désactivé
    Quand je choisis « Avant » pour Valki
    Alors sa tuile porte « Avant seul »
    Et le pied compte les emplacements libérés

  Scénario: AC-10 - même valeur que le réglage
    Étant donné Valki en « Avant »
    Quand le réglage du deck passe à « Avant »
    Alors la tuile n'a plus de mot
    Et il revient quand le réglage repasse à « Les deux »

  Scénario: AC-9 - 960 px avec « Pleine illustration »
    Quand j'ouvre une carte à deux côtés qui a des pleines illustrations
    Alors le menu montre le pictogramme et « Réglage »
    Et la ligne ne déborde pas

  Scénario: AC-11 - téléphone
    Quand j'ouvre Valki sur téléphone
    Alors « Côtés à imprimer » est sous la ligne « Exemplaires »
```

## Matrice AC → tests → preuves

| AC | Tests (à écrire en P3) | Preuves |
|---|---|---|
| 1 | `domain/sides_notation_test.dart`, un cas par analyseur | suite |
| 2 | `domain/card_sides_rewriter_test.dart` | suite |
| 3, 5 | `presentation/cubit/card_sides_cubit_test.dart` | suite |
| 4 | `domain/print_planner_card_sides_test.dart` | suite, PDF |
| 6 | `domain/card_sides_export_test.dart` | suite |
| 7 | `domain/orchestrator_card_sides_test.dart` | suite |
| 8, 9, 10 | `presentation/card_sides_view_test.dart` | suite, captures |
| 11 | `presentation/mobile/mobile_card_sides_test.dart` | suite, captures |
| 12 | `test/l10n/` (scènes existantes complétées) | suite |
| 13 | `tool/qa/ft139_deux_cotes_captures_test.dart` | `refs/deux-cotes-par-carte/qa/` |
| 14 | `tool/qa/ft139_pdf_valki_test.dart` | `refs/deux-cotes-par-carte/pdf/` |

## Journal de pivot

| Date | Décision abandonnée | Nouvelle décision | Impacts |
|---|---|---|---|
| 2026-12-22 | Q3.2 de FT-132 : les deux faces toujours téléchargées et agrandies | Q7 (a) : la face non imprimée n'est ni téléchargée ni agrandie, pour l'exception et pour le réglage du deck | `forge_orchestrator.dart`, `print_planner.dart` |
| 2026-12-22 (retour d'essai) | Décision 2 et Q1.4 : l'exception vaut pour tous les exemplaires, la première ligne qui la porte décide | Q8 : elle vaut pour l'exemplaire ouvert, sur sa propre ligne de decklist | `deck_copies.dart`, `printed_sides.dart`, `decklist_rewriter.dart`, `copy_art.dart`, `preview_card.dart`, cubit, éventail, textes de portée |
| 2026-12-23 | FT-139 avant FT-138 | FT-138 fusionnée la première : la clé d'un groupe réunit impression, langue, art MPC et côtés. « Aux N » d'une image MPC laisse à chaque exemplaire ses côtés ; revenir à une impression retire l'art, pas les côtés | `preview_card.dart`, `copy_art.dart`, `art_choice_ops.dart`, `decklist_rewriter.dart`, `card_sides_mpc_test.dart` |
| 2026-12-22 (Q8) | La liste des cartes résolues à l'ouverture sert à reconstruire l'Aperçu | Une ligne écrite depuis est résolue de nouveau : sinon, changer la langue préférée ferait disparaître une carte séparée d'une ligne sans impression | `preview_ops.dart` |
| 2026-12-22 (P5) | Seuils à trois filtres : 1 350 et 1 060 px (Q4) | 1 370 et 1 080 px, d'après la largeur mesurée dans l'app ; même règle | `card_sides_menu.dart`, tests d'AC-9 |

## Registre des dettes

| Dette | Preuve de substitution | Plan de retour | Levée le |
|---|---|---|---|
| | | | |

## Validation finale / preuves

- [x] `dart format` : fichiers du chantier sans changement
- [x] `flutter analyze` : 0 erreur, 0 avertissement
- [x] `flutter test` : 4 008 tests ; passe complète à 4 006 verts et 2 rouges
  (une scène de test qui ouvrait la carte par son ancienne clé), corrigés puis
  `test/l10n` relancé en entier, vert
- [x] Design canonique figé (`refs/deux-cotes-par-carte/`)
- [x] Après reprise de `main` (FT-138) : 4 258 tests verts, 0 rouge ; captures inchangées
- [x] QA exécutée ; GO de Matéo

| Date | Verdict | Points bloquants | HEAD attesté |
|---|---|---|---|
| 2026-12-23 | **GO** — essai réel de Matéo dans l'app macOS (deux Valki, une sur « Avant » ; PDF A3 recto-verso vérifié), « GO et fusionne » | aucun ; reprise de FT-138 faite après cet essai, vérifiée par les tests et des captures ; impression papier, Windows et téléphone réel non essayés | 8f39f46 |
| 2026-12-22 (Q8) | en attente du GO de Matéo | aucun rouge ; choix par exemplaire pas encore essayé par Matéo ; impression, Windows et téléphone non essayés | 0ae685e |
| 2026-12-22 | retour de Matéo après essai : par exemplaire (Q8) | pas essayé dans l'app lancée (vraies images Scryfall, impression, Windows, téléphone) | b52ee31 |

Preuves : `refs/deux-cotes-par-carte/qa/index.html` (maquette à gauche, app à
droite, captures tirées des vrais widgets) ; `refs/deux-cotes-par-carte/pdf/`
(six PDF de l'écrivain de l'app, résumés dans `planche-valki.png`). L'image de
Delver of Secrets et les arrières sont d'autres cartes de la maquette.

## Hors scope

- Jetons à deux côtés, un art différent par côté, les Réglages (décision 6).
- Le réglage du deck dans le ZIP (Q1.6).
- Les places libres par sorte de feuille (FT-136).

## Artefacts temporaires

- `refs/deux-cotes-par-carte/qa/` et `pdf/` : preuves, gardées (citées plus haut).
