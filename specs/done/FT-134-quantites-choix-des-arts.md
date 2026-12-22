---
id: FT-134
title: "Aperçu : changer le nombre d'exemplaires d'une carte, ou la retirer du deck, depuis le panneau du choix des arts (variante B)"
status: done
priority: medium
assigned_to: "Matéo"
assigned_agent: "claude"
depends_on: [FT-122, FT-123, FT-124, FT-125, FT-126, FT-065, FT-121, FT-130, FT-133]
evolves: "FT-122 / FT-126 (panneau et feuille d'une carte), FT-065 (message « Annuler »), FT-099 / FT-102 (pied de l'Aperçu)"
created: 2026-12-21
updated: 2026-12-22
started: 2026-12-21
completed: 2026-12-22
sdd_pipeline: proxyforge-sdd
phase: P7
---

# FT-134 : Exemplaires et retrait d'une carte dans le choix des arts

> **Spec validée par Matéo le 2026-12-21** (« Je valide tout ») : les
> recommandations de Q1 à Q8 et les écarts E1 à E6 sont retenus tels
> qu'écrits ci-dessous. Q1 : la carte « Places libres » (deux nombres) reste
> à part.
>
> Branche `ft/quantites-choix-des-arts`, worktree `../proxyforge-quantites`,
> coupée de `main` 9e5a787 le 2026-12-21.
>
> **Note sur « une seule spec active »** : sur `main`, `specs/active/`
> contient encore FT-130 et FT-131, pourtant fusionnées. Signalé à Matéo le
> 2026-12-21 ; elles ne sont pas déplacées ici (ce n'est pas à ce chantier
> de le faire).

## Contexte

Aujourd'hui, changer le nombre d'exemplaires d'une carte, ou la retirer du
deck, oblige à revenir à la decklist en texte, la modifier, puis relancer
l'Aperçu. Matéo veut le faire dans l'écran de choix des arts (carte du
Tableau « Ajouter et supprimer des cartes (quantité) directement dans
l'écran de choix des arts », 2026-12-20).

Les jetons ont déjà un compteur par éventail (FT-125) : « + » ajoute un
exemplaire avec l'art du dernier, « − » retire le dernier, jamais sous 1.
C'est le modèle repris ici pour les cartes.

## Décisions de Matéo (2026-12-21, à ne pas rouvrir)

1. **Variante B** de la maquette : la grille ne change pas ; le compteur
   « Exemplaires » et « Retirer du deck » sont dans le panneau de la carte
   ouverte (QB1 à QB9).
2. **Variante A écartée** (compteur sur l'éventail, QA1 à QA9).
3. **Pas de recherche pour ajouter une carte absente du deck** dans cet
   écran : QC1 est ignoré. Ce sera une évolution à part, sur la page
   d'accueil.

## Objectif

Dans le panneau d'une carte (desktop, web large) et dans sa feuille
(téléphone, web étroit) :

1. « + » ajoute un exemplaire, avec l'art du dernier exemplaire de
   l'éventail, à sa suite ; le nouvel exemplaire s'ouvre.
2. « − » retire le dernier exemplaire ; grisé à un exemplaire.
3. « Retirer du deck » retire la carte (toutes ses lignes) ; le message
   « … retirée du deck · Annuler » reste 6 s et « Annuler » la remet.
4. Le résumé du haut, le pied et la decklist en texte suivent chaque
   changement ; Forger, « Copier la decklist », l'export du deck en ZIP et
   le retour à la saisie partent de la decklist réécrite.

## Arbitrages (Q1 à Q8, recommandations validées par Matéo le 2026-12-21)

Suppositions de la maquette et points que le code fait apparaître. Chaque
question porte une recommandation ; la spec est écrite avec elle.

### Q1 — Le pied et les places libres

**Ce que dit la maquette** : le pied remplace « n cartes modifiées » par
« 22 cartes · 3 planches · 5 emplacements libres » (desktop) ; sur
téléphone, le sous-titre devient « 22 cartes · 3 planches » et le pied
« 5 emplacements libres ». Elle suppose neuf cartes par planche et une carte
à deux côtés sur un seul emplacement.

**Ce que fait l'app** : l'Aperçu calcule déjà le remplissage de la dernière
feuille avec le vrai planificateur d'impression (`_fillFromPreview` →
`PrintPlanner.plan(...).fill`, FT-017) : papier, disposition, fond perdu,
recto-verso et jetons cochés compris. Il s'affiche dans la barre des
avertissements (« 8 places libres ») et le panneau « Remplissage ». Une
carte à deux côtés y prend **un** emplacement en recto-verso (réglage par
défaut, bord long) mais **deux** sans recto-verso (chaque face a sa case) :
la supposition de la maquette n'est vraie qu'avec le recto-verso.

**Ta demande « x libres en recto, x libres en recto-verso »** (carte
« Places libres », 2026-12-20) peut se lire de deux façons :

- (i) combien de **cartes à une face** et combien de **cartes à deux
  côtés** on peut encore ajouter sans entamer une feuille. En recto-verso
  les deux nombres sont égaux ; sans recto-verso, une carte à deux côtés
  prend deux cases.
- (ii) combien de places resteraient **avec et sans recto-verso**, pour
  savoir si l'activer fait gagner une feuille.

**Recommandation** :

1. Le pied suit la maquette, et ses trois nombres viennent **du même calcul
   que le conseil de remplissage** (le plan réel, selon tes réglages
   actuels) : « cartes » = exemplaires physiques à imprimer, jetons cochés
   compris ; « planches » = feuilles (une feuille recto-verso compte pour
   une) ; « emplacements libres » = places libres sur la dernière, 0 compris
   (« 0 emplacement libre », QB9). Un seul calcul, donc un seul endroit à
   changer quand FT-132 (R4, « Cartes à deux côtés ») modifiera le plan.
2. La carte « Places libres » (deux nombres) reste **à part** : elle a
   besoin de savoir laquelle des lectures (i) ou (ii) tu veux, et d'une copy
   validée. Elle réutilisera ce calcul. Alternative : l'intégrer ici, avec
   un écart à la maquette (« 5 libres en recto · 2 en recto-verso ») quand
   le deck a des cartes à deux côtés — dis-le si tu préfères.
3. Ce qui suit aujourd'hui « n cartes modifiées » reste derrière le compte :
   desktop « · 1 image manquante » (FT-099) ; téléphone « · 3 restées en
   anglais » (FT-079) ; la variante « couleur d'impression » du pied
   desktop (FT-060) garde ses deux mentions après le compte.
4. Téléphone : le sous-titre passe à « 22 cartes · 3 planches » comme la
   maquette, en gardant « · FR » et l'avancement de la langue (FT-079) ;
   « 21 exemplaires » et « 3 jetons » disparaissent (le compte des planches
   les remplace). Le pied dit « 5 emplacements libres » à la place de
   « Toucher une carte pour changer son illustration ».

« n cartes modifiées » disparaît de l'Aperçu (il ne reste nulle part
ailleurs).

### Q2 — « − » quand un autre exemplaire est ouvert

**Recommandation : oui, comme la maquette et comme les jetons** : « − »
retire toujours le dernier exemplaire de l'éventail. Si l'exemplaire ouvert
est le dernier, le panneau passe au nouveau dernier ; sinon il reste sur le
même. À deux exemplaires, « − » repasse à une carte seule (plus de
« Exemplaire k sur N », ni de « Appliquer aux N exemplaires »).

### Q3 — À un exemplaire

**Recommandation : oui** : « − » grisé (sans action), le retrait passe par
« Retirer du deck ». Cas que la maquette ne montre pas : **la seule carte
du deck** (aucune autre carte, jetons ou non). Recommandation : « Retirer
du deck » grisé, avec l'infobulle « C'est la seule carte du deck » —
sinon l'Aperçu se vide et seul « Annuler » ramène la carte. Alternative :
le laisser actif (Aperçu vide, « Forger » grisé).

### Q4 — La decklist en texte et l'export

**Recommandation : retouche minimale du texte**, pour ne rien changer de
ce que tu as écrit au-delà du nombre :

- « + » / « − » changent **seulement la quantité** d'une ligne : celle qui
  porte l'art du dernier exemplaire (la dernière de ces lignes s'il y en a
  plusieurs). « 4 Lightning Bolt » devient « 5 Lightning Bolt », sans
  `(2ED) 162` ajouté : l'impression n'est pas figée, la langue préférée et
  les images françaises (FT-079, FT-082) continuent de choisir. Une ligne
  sans quantité (1 par défaut, correctifs du 2026-12-10 et 11) reçoit son
  nombre. Suffixes `[perso: …]`, `[fr]` et d'export, nom, espaces et fin de ligne (U+2028 /
  U+2029 compris, FT-133) gardés.
- « − » qui ramène une ligne à 0 la retire (cas d'une carte en plusieurs
  arts : le dernier art n'avait qu'un exemplaire).
- « Retirer du deck » retire **toutes** les lignes de la carte hors
  section `// Jetons` ; les autres lignes restent octet pour octet.
- Ce n'est pas le chemin des changements d'art (FT-065 / FT-122 :
  `rewriteCardLines`, qui regroupe les lignes d'une carte et écrit
  `(SET) numéro`) : un changement d'art continue de le faire.

**Effet** : Forger, « Copier la decklist », « Enregistrer la decklist
(.txt) » et le retour à la saisie montrent le texte réécrit. **Export du
deck en ZIP (FT-121)** : `decklist.txt` est ce texte ; les designs perso
joints sont ceux que le texte cite encore, donc le design d'une carte
retirée n'est plus dans le ZIP (il reste dans Mes designs) ; un exemplaire
ajouté avec un design le cite, le design est joint.

### Q5 — Le message « … retirée du deck · Annuler »

**Il n'existe pas encore** avec ce texte. Le composant existe :
`UndoBanner` (FT-065, habillé FT-091 et FT-128) — fond `tip`, 40 de haut,
« Annuler », 6 s avec le filet qui se vide, partagé desktop et téléphone,
déjà utilisé pour la fusion, les designs, la langue et « Appliquer aux N ».
Il garde la decklist et l'Aperçu d'avant (`PreviewUndo.previousText`,
`previous`).

**Recommandation** : un nouveau cas `PreviewUndoKind.removed` dans
`UndoBanner`, texte « Nadier’s Nightblade retirée du deck » / « Nadier’s
Nightblade removed from the deck ». « Annuler » rétablit exactement la
decklist et l'Aperçu d'avant : la carte à sa place, ses exemplaires et
leurs arts, **le panneau rouvert sur l'exemplaire qui l'était** (la
maquette ne montre pas l'après ; c'est ce que font les autres « Annuler »).
« + » et « − » n'ont pas de message (le compteur se défait lui-même).

### Q6 — Les cinq jeux et les cartes à deux côtés

**Recommandation : même comportement partout** (Magic, Pokémon, Lorcana,
Yu-Gi-Oh!, Riftbound), sans maximum (comme les jetons). Cas particuliers :

- **Carte à deux côtés** (Magic : `transform`, `modal_dfc`,
  `reversible_card`, et un design perso avec verso) : elle compte pour une
  carte ; « + » ajoute un exemplaire complet, ses deux faces ; sa place
  sur les planches suit le plan (Q1). QB4 / QB7.
- **Jetons** : rien ne change. Leur compteur reste sous l'éventail
  (FT-125) ; le panneau d'un jeton n'a ni « Exemplaires » ni « Retirer du
  deck » (la maquette met les jetons hors périmètre). Les paires recto-verso
  (`// Jetons`, FT-023) non plus.
- Les autres jeux n'ont pas de carte à deux côtés aujourd'hui ; leurs
  formats de ligne (quantité `3x`, sans quantité, `.ydk` / `ydke://`
  convertis en texte) passent par le même analyseur que le reste.

### Q7 — Fenêtres étroites (desktop et web large)

La maquette dessine la ligne des filtres à 960 px **sans** la case « Pleine
illustration » (FT-124), que l'app garde. Avec elle, « Exemplaires », le
compteur et « Retirer du deck », la ligne demande environ 870 px au repos (estimation d’après les tailles de la maquette, à mesurer en P5)
et davantage avec des filtres actifs (« 4 impressions sur 12 · Tout
retirer ») : elle déborde à 800 px (taille minimale) et peut déborder à
960 px.

**Recommandation** (dégradation dans cet ordre, selon la place réelle) :
1. le mot « Exemplaires » disparaît (le compteur garde son nom pour les
   lecteurs d'écran) ;
2. « Retirer du deck » ne garde que sa corbeille, avec l'infobulle
   « Retirer du deck ».
Le nombre d'impressions et les filtres ne bougent pas. Alternative :
passer « Exemplaires » et « Retirer du deck » sur une ligne à eux, sous les
filtres (+44 px de panneau).

### Q8 — Les jetons créés par une carte retirée

Quand une carte qui crée des jetons est retirée (ex. Raise the Alarm →
Soldat), ses jetons restent dans la section « Jetons » de l'Aperçu. Mais
si la decklist n'a pas encore de section `// Jetons` (elle s'écrit dès
qu'on touche un jeton, FT-021, et fait alors foi), un Aperçu relancé
depuis la saisie ne les détecte plus.

**Recommandation : ne rien changer aux jetons** dans ce chantier : ils
restent, cochés ou non comme avant ; tu les décoches si tu n'en veux plus.
C'est prévisible et « Annuler » n'a rien d'autre à défaire. Pour que
Forger imprime ce qui est à l'écran, le retrait écrit alors la section
`// Jetons` comme toute action sur les jetons (à confirmer en P3 sur le
chemin de Forger). Alternative :
retirer aussi les jetons détectés dont tous les créateurs ont disparu
(non écrits dans `// Jetons`).

## Hiérarchie des sources

1. Décisions de Matéo (ci-dessus, puis réponses à Q1 à Q8).
2. Maquette `refs/quantites-choix-des-arts/` (écrans QB) pour ce qu'elle
   dessine.
3. `refs/choix-des-arts/` et specs FT-122 à FT-126 pour le panneau, la
   feuille et l'éventail.
4. `refs/maquette/` (charte Forge) pour le reste.
5. `refs/proxyforge/proxyforge.py` : pas concerné (le script n'a pas
   d'Aperçu interactif ; aucun écart de pipeline).

## Référence design canonique

- `refs/quantites-choix-des-arts/proxyforge-quantites.html`, écrans **QB1
  à QB9** (sombre et clair) ; note `proxyforge-quantites.md`, sections
  « Règles communes » et « Variante B ».
- Servir `refs/` : `python3 -I -m http.server 8790 --directory refs`, puis
  `http://localhost:8790/quantites-choix-des-arts/proxyforge-quantites.html`.

## Contrat UI / copy / responsive

### Desktop et web large — panneau d'une carte (QB1 à QB5)

| Élément | Contrat |
|---------|---------|
| Place | Ligne des filtres du panneau (FT-124), à droite, **après** le nombre d'impressions : filet vertical 1 × 20 `bd`, « Exemplaires », compteur, « Retirer du deck ». Espacement 8 (celui de la ligne). |
| « Exemplaires » | Archivo 14/400, `fg3` (gris A89F90 de la maquette ; `fg2` de l'app est aussi clair que `fg1`, voir le journal de pivot). |
| Compteur | Celui des jetons (`_Stepper` de `token_section.dart`, sorti en widget partagé) : cadre 1 px `bd`, cases 22, icônes 12, valeur Martian Mono 12 `fg1`, zones de clic 28 × 36 (FT-029). « − » grisé (`fg3`, sans action) à un exemplaire. |
| « Retirer du deck » | Lien souligné de l'app (style des liens « Tout retirer », « Tout cocher » : 14/700 `fg1`, soulignement décalé de 3), corbeille 16 (`ForgeIcons.trash`) devant, hauteur 28. Q3 : grisé si seule carte du deck. |
| Carte ouverte en entier ou exemplaire | Même ligne dans les deux cas ; N = exemplaires de la carte (tous arts). |
| Jeton ouvert | Ni filet, ni « Exemplaires », ni compteur, ni « Retirer du deck » (Q6). |
| Après « + » (QB3) | L'éventail gagne un exemplaire à sa suite, avec l'art du dernier ; il s'ouvre : « Exemplaire 5 sur 5 », « Appliquer aux 5 exemplaires ». De 1 à 2 : la tuile devient un éventail, l'en-tête gagne « Exemplaire 2 sur 2 » et « Appliquer aux 2 exemplaires ». |
| Après « − » | Q2. |
| Après « Retirer du deck » (QB5) | Le panneau se ferme, la carte quitte la grille (les suivantes remontent, grille en flux FT-125), `UndoBanner` « Nadier’s Nightblade retirée du deck · Annuler » à la place habituelle, 6 s. |
| Fenêtre étroite | Q7. |
| Clavier | Inchangé (← → changent d'exemplaire, Échap ferme). Pas de raccourci pour + / −. |

### Pied et résumé (desktop, web large)

| Élément | Contrat |
|---------|---------|
| Résumé du haut | « deck-test.txt — 20 lignes, 22 cartes » recalculé après chaque changement (lignes et cartes de la decklist réécrite ; QB5 : 19 lignes, 21 cartes). Suffixes actuels (jetons, langue) gardés. |
| Pied, à gauche | Q1 : « 22 cartes · 3 planches · 5 emplacements libres », puis les mentions actuelles. Archivo, taille et couleur actuelles du pied (`body` / 13 web, `fg3`). |

### Téléphone et web étroit — feuille d'une carte (QB6 à QB9)

| Élément | Contrat |
|---------|---------|
| Place | Une ligne « Exemplaires » sous la rangée des exemplaires (« Exemplaire 2 / 4 … ») ; sans rangée (un exemplaire, QB7), juste sous l'en-tête. Avant la ligne des filtres. Marges 8 / 6 / 8 / 16, espacement 10. |
| « Exemplaires » | 14/400 `fg3`, à gauche ; masqué sous 380 de large (360 × 640), pour laisser « Retirer du deck » entier. |
| Compteur | Le compteur partagé `CopiesStepper` en mode tactile, cases de **40** (maquette ; les jetons mobiles restent en 36, le ticket en 44), valeur mono. « − » grisé à un exemplaire. |
| « Retirer du deck » | Lien souligné 14/700 avec corbeille 16, **44** de haut, à droite. |
| Après « + » (QB8) | Nouvel exemplaire ouvert : « Exemplaire 5 / 5 », rangée des exemplaires et « Appliquer aux 5 exemplaires » à jour. |
| Après « Retirer du deck » (QB9) | La feuille se ferme, la carte quitte la grille, `UndoBanner` au-dessus du pied, 6 s. |
| Sous-titre et pied | Q1, point 4. |
| Le reste de la feuille | Inchangé (filtres avec « Pleine illustration », nombre d'impressions, Langue, catégories, « Appliquer aux N exemplaires »). |

### Copy (AppStrings, français et anglais — FT-130)

| Clé (proposée) | Français | Anglais |
|----------------|----------|---------|
| `copiesStepperLabel` | Exemplaires | Copies |
| `removeFromDeckLabel` | Retirer du deck | Remove from deck |
| `removeFromDeckOnlyCard` (Q3) | C'est la seule carte du deck | It's the only card in the deck |
| `undoMessage(removed)` | {nom} retirée du deck | {name} removed from the deck |
| `previewFooterCount` (Q1) | {n} carte(s) · {p} planche(s) · {e} emplacement(s) libre(s) — « 0 emplacement libre », « 1 planche » | {n} card(s) · {p} sheet(s) · {e} free slot(s) |
| `mobilePreviewSubtitle` (Q1) | {n} carte(s) · {p} planche(s)[ · FR] | {n} card(s) · {p} sheet(s)[ · FR] |
| Lecteur d'écran du compteur | « Exemplaires : 4 », « Ajouter un exemplaire », « Retirer un exemplaire » | “Copies: 4”, “Add a copy”, “Remove a copy” |

Le nom de la carte est celui de la tuile (langue de la carte).
« planche » : mot du héros de Terminé (« 3 planches ») ; le conseil de
remplissage garde « feuilles » et « places libres » (FT-017), non touché.

### Copy interdite

« n cartes modifiées » dans l'Aperçu ; « Supprimer » (c'est « Retirer du
deck ») ; aucun texte de QA1 à QA9 ni de QC1 (« Ajouter une carte »).

## Écarts à la maquette (validés par Matéo le 2026-12-21)

| # | Maquette | App / spec | Pourquoi |
|---|----------|------------|----------|
| E1 | Filtres sans « Pleine illustration » | Case gardée (FT-124) | Réglage existant ; Q7 traite la place |
| E2 | Feuille du téléphone sans Langue (Lightning Bolt en anglais) | Langue gardée à sa place (FT-126) | Réglage existant |
| E3 | Pied desktop « Exporter · Retour · Forger » | Boutons actuels de l'app | Hors périmètre de la maquette |
| E4 | Une carte à deux côtés = un emplacement (supposition b) | Selon le plan : un en recto-verso, deux sans | C'est ce qui s'imprime (Q1) |
| E5 | Compteur téléphone 40 | 40, comme la maquette (jetons restent en 36) | Contrôle de la feuille, cible tactile |
| E6 | Rien au-delà de 960 px de large et sous la ligne des filtres | Dégradation Q7 | Taille minimale 800 × 600 |

## Invariants de cohérence

- Le nombre d'exemplaires d'une carte ne change que par son compteur (ou
  la decklist en texte) ; un changement d'art ne le change pas.
- Après chaque action, la decklist en texte, la grille, le résumé, le pied
  et `copySlots` disent le même nombre.
- « + » ne change aucun art existant ; « − » ne retire que le dernier.
- Les lignes des autres cartes et la section `// Jetons` restent octet
  pour octet.
- « Annuler » rétablit exactement le texte et l'Aperçu d'avant.

## Variantes de domaine

| Variante | Arbitrage |
|----------|-----------|
| Carte en un art, une ligne | « + » / « − » : quantité de la ligne |
| Carte en un art, plusieurs lignes (ex. `3 Bolt` et `1 Bolt`) | la dernière ligne de l'art change ; « Retirer » les retire toutes |
| Carte en plusieurs arts (lignes par art, FT-065) | la ligne de l'art du dernier exemplaire ; à 0 elle disparaît |
| Ligne sans quantité (1) | « + » écrit « 2 » devant ; « − » grisé si c'est le seul exemplaire |
| Quantité `3x` (Yu-Gi-Oh!, Riftbound, exports) | le nombre change, le `x` reste |
| Design perso, langue `[fr]`, finition, suffixes d'export | gardés sur la ligne |
| Carte à deux côtés (Magic), design perso avec verso | une carte ; « + » = un exemplaire complet |
| Jeton, paire recto-verso | hors périmètre (FT-125 inchangé) |
| Seule carte du deck | Q3 |
| Séparateurs U+2028 / U+2029 | gardés (FT-133, `decklist_lines.dart`) |

## Persistance / offline

Rien de nouveau : la decklist réécrite est l'état (comme pour un
changement d'art) ; aucun réseau (l'exemplaire ajouté reprend une
impression déjà chargée).

## Critères d'acceptation

- [ ] AC-1 Domaine : changer la quantité d'une ligne et retirer les lignes
      d'une carte (variantes ci-dessus), cinq jeux ; autres lignes octet
      pour octet ; séparateurs gardés.
- [ ] AC-2 « + » : un exemplaire de plus, art du dernier, à sa suite,
      ouvert ; texte, grille, résumé, pied à jour ; de 1 à 2, éventail.
- [ ] AC-3 « − » : retire le dernier (Q2) ; panneau sur le nouveau dernier
      si c'était l'ouvert ; grisé à 1 ; de 2 à 1, carte seule.
- [ ] AC-4 « Retirer du deck » : carte retirée de la grille et du texte,
      panneau fermé, message 6 s ; « Annuler » rétablit tout (Q5) ; seule
      carte du deck (Q3).
- [ ] AC-5 Pied, sous-titre et résumé (Q1), desktop et téléphone, calculés
      comme le conseil de remplissage, 0 compris.
- [ ] AC-6 Panneau desktop : QB1 à QB4 (place, tailles, états) ; jeton
      ouvert sans ces commandes.
- [ ] AC-7 Fenêtres étroites (Q7) : rien ne déborde à 800, 960, 1280 de
      large, filtres actifs ou non.
- [ ] AC-8 Téléphone et web étroit : QB6 à QB9.
- [ ] AC-9 Forger, « Copier la decklist », export ZIP (FT-121) et retour à
      la saisie partent du texte réécrit (Q4).
- [ ] AC-10 Cartes à deux côtés et cinq jeux (Q6) ; jetons inchangés.
- [ ] AC-11 Textes en français et en anglais (AppStrings), aucun texte
      en dur.
- [ ] AC-12 Captures (QA) à côté des écrans QB : desktop 1280 × 720 et
      960 × 680 (QB1 sombre et clair, QB2 à QB5), 800 × 600 (Q7),
      téléphone 390 × 844 (QB6, QB7, QB9) et web étroit (QB8) ; Magic, et
      une capture par autre jeu (QB2).
- [x] AC-13 Essai réel par Matéo : macOS, web, téléphone (simulateur).

## Cible de convergence

### Architecture cible

- Domaine pur : `decklist_rewriter.dart` gagne la retouche de quantité et
  le retrait de lignes (découpage par `decklist_lines.dart`).
- Cubit : `stepCardCopies(String groupId, int delta)` et
  `removeCard(String groupId)` ; le premier réutilise la logique de places
  de `stepTokenGroup` (FT-125) ; le second pose un `PreviewUndo` de type
  `removed`. Résumé et remplissage recalculés (`_withFill`, sans le filtre
  `free > 0` pour le pied).
- Présentation : compteur des jetons sorti en widget partagé (desktop et
  téléphone), ligne « Exemplaires » dans `art_filters_bar.dart` /
  `printings_panel.dart` et `printings_sheet.dart`, pied dans
  `forge_page.dart` et `mobile_preview_screen.dart`.

### Reliquats / dépréciations

- `modifiedLabel` et `mobilePreviewFooter` (ou leur partie « modifiée ») :
  retirés si Q1 est confirmée.

## Spécification technique

### Fichiers impactés (prévision)

| Zone | Fichier | Action |
|------|---------|--------|
| domaine | `lib/features/forge/domain/decklist_rewriter.dart` | retouche de quantité, retrait de lignes |
| état | `lib/features/forge/presentation/cubit/forge_state.dart` | `PreviewUndoKind.removed`, compte pour le pied |
| Cubit | `lib/features/forge/presentation/cubit/forge_cubit.dart` | `stepCardCopies`, `removeCard`, résumé recalculé |
| widgets | `widgets/token_section.dart` → nouveau `widgets/copies_stepper.dart` | compteur partagé (aucun nouveau dessin) |
| widgets | `widgets/art_filters_bar.dart`, `widgets/printings_panel.dart` | ligne « Exemplaires » desktop, Q7 |
| widgets | `widgets/undo_banner.dart` | rien (le texte vient de `undoMessage`) |
| pages | `forge_page.dart`, `widgets/preview_view.dart` | pied, résumé |
| mobile | `mobile/widgets/printings_sheet.dart`, `mobile/screens/mobile_preview_screen.dart`, `mobile/widgets/mobile_token_row.dart` | ligne « Exemplaires », sous-titre, pied |
| textes | `lib/l10n/flow_strings.dart`, `fr/formats_fr.dart`, `fr/mobile_formats_fr.dart`, `fr/flow_strings_fr.dart`, `en/flow_strings_en.dart` | copy |
| clés | `forge_keys.dart`, `mobile/mobile_keys.dart` | clés de test |

**Fichiers communs avec `ft/reglages-refonte`** (FT-132, en cours) :
`forge_page.dart`, `forge_state.dart`, `fr/formats_fr.dart`,
`fr/mobile_formats_fr.dart`. Les zones sont différentes (FT-132 : onglets
des Réglages, `onRenderTab`, libellés de dos et de traits) : pas de
conflit attendu, mais la seconde fusion devra le vérifier.
**Non touchés** : `print_planner.dart`, `print_plan.dart`,
`print_settings.dart`, `settings_panel.dart`, `settings_codec.dart`
(FT-132 R0 à R4).

## Précédents réutilisés

- `stepTokenGroup` (FT-125) : places, art du dernier, exemplaire ouvert.
- `UndoBanner` / `PreviewUndo` (FT-065, FT-091, FT-128) : message 6 s et
  instantané.
- `_Stepper` (FT-029, FT-103), `MobileTokenRow` (FT-104 : `size`).
- `_fillFromPreview` (FT-017) : plan réel pour le pied.
- `decklist_lines.dart` (FT-133) : découpage des lignes.
- Quantité absente = 1 (correctifs du 2026-12-10 / 11).

## Scénarios BDD de cadrage

```gherkin
# language: fr
Fonctionnalité: Exemplaires et retrait d'une carte dans le choix des arts

  Contexte:
    Étant donné la decklist « 4 Lightning Bolt », « 1 Nadier's Nightblade », « 1 Valki, God of Lies »
    Et l'Aperçu affiché

  # Couche domaine
  Scénario: + change seulement la quantité de la ligne
    Quand j'augmente de 1 la ligne « 4 Lightning Bolt »
    Alors la ligne devient « 5 Lightning Bolt »
    Et les autres lignes sont identiques octet pour octet

  Scénario: ligne sans quantité
    Étant donné la ligne « Lightning Bolt »
    Quand j'augmente de 1 cette ligne
    Alors la ligne devient « 2 Lightning Bolt »

  Scénario: les suffixes et le séparateur restent
    Étant donné la ligne « 2x Lightning Bolt (2ED) 162 [perso: Bolt alter] [fr] » terminée par U+2028
    Quand je diminue de 1 cette ligne
    Alors la ligne devient « 1x Lightning Bolt (2ED) 162 [perso: Bolt alter] [fr] » terminée par U+2028

  Scénario: une ligne à 0 disparaît
    Étant donné les lignes « 3 Lightning Bolt (2ED) 162 » et « 1 Lightning Bolt (STA) 42 »
    Quand je diminue de 1 la ligne « 1 Lightning Bolt (STA) 42 »
    Alors il ne reste que « 3 Lightning Bolt (2ED) 162 »

  Scénario: retirer une carte retire toutes ses lignes hors jetons
    Étant donné les lignes « 3 Bolt », « 1 Bolt » et la section « // Jetons »
    Quand je retire la carte Bolt
    Alors aucune ligne Bolt ne reste dans la section principale
    Et la section « // Jetons » est identique octet pour octet

  # Couche présentation
  Scénario: + ajoute un exemplaire ouvert (QB3)
    Étant donné Lightning Bolt ouvert sur l'exemplaire 2 sur 4
    Quand j'appuie sur « + »
    Alors l'éventail a 5 exemplaires, le 5e avec l'art du 4e
    Et le panneau montre « Exemplaire 5 sur 5 » et « Appliquer aux 5 exemplaires »
    Et la decklist contient « 5 Lightning Bolt »
    Et le résumé dit « 23 cartes »

  Scénario: − retire le dernier, l'ouvert reste (Q2)
    Étant donné Lightning Bolt ouvert sur l'exemplaire 2 sur 4
    Quand j'appuie sur « − »
    Alors l'éventail a 3 exemplaires
    Et le panneau montre « Exemplaire 2 sur 3 »

  Scénario: − sur l'exemplaire ouvert s'il est le dernier
    Étant donné Lightning Bolt ouvert sur l'exemplaire 4 sur 4
    Quand j'appuie sur « − »
    Alors le panneau montre « Exemplaire 3 sur 3 »

  Scénario: − grisé à un exemplaire (QB1)
    Étant donné Nadier's Nightblade ouverte
    Alors « − » est grisé
    Et « Retirer du deck » est actif

  Scénario: retirer une carte puis annuler (QB5)
    Étant donné Nadier's Nightblade ouverte
    Quand j'appuie sur « Retirer du deck »
    Alors la carte n'est plus dans la grille ni dans la decklist
    Et le panneau est fermé
    Et le message « Nadier’s Nightblade retirée du deck » propose « Annuler » pendant 6 s
    Quand j'appuie sur « Annuler »
    Alors la decklist et l'Aperçu sont ceux d'avant, panneau rouvert sur la carte

  Scénario: le pied suit le plan d'impression (Q1)
    Étant donné 22 cartes, 9 places par feuille, recto-verso
    Alors le pied dit « 22 cartes · 3 planches · 5 emplacements libres »
    Quand je retire une carte en 4 exemplaires
    Alors le pied dit « 18 cartes · 2 planches · 0 emplacement libre »

  Scénario: un jeton ouvert n'a pas ces commandes
    Étant donné un jeton ouvert dans le panneau
    Alors ni « Exemplaires » ni « Retirer du deck » ne sont affichés

  Scénario: téléphone (QB6, QB9)
    Étant donné l'Aperçu sur téléphone, Lightning Bolt ouvert sur l'exemplaire 2 / 4
    Alors la ligne « Exemplaires » est sous la rangée des exemplaires, compteur de 40
    Quand j'appuie sur « Retirer du deck »
    Alors la feuille se ferme et le message « Lightning Bolt retirée du deck » apparaît
```

## Tests requis

| Couche | Fichier | ACs |
|--------|---------|-----|
| domaine | `test/features/forge/domain/decklist_quantity_rewriter_test.dart` | AC-1, AC-10 |
| Cubit | `test/features/forge/presentation/cubit/forge_cubit_card_copies_test.dart` | AC-2 à AC-5, AC-9, AC-10 |
| desktop | `test/features/forge/presentation/card_copies_panel_test.dart` | AC-4 à AC-7, AC-11 |
| mobile | `test/features/forge/presentation/mobile/mobile_card_copies_test.dart` | AC-5, AC-8, AC-11 |
| captures | `tool/qa/ft134_quantites_captures_test.dart` | AC-12 |

## Matrice AC → BDD → unitaires → code → preuves

| AC | BDD | Tests | Code | Preuves |
|----|-----|-------|------|---------|
| AC-1 | domaine (5 scénarios) | rewriter (17) | `decklist_rewriter.dart` | tests verts ; essai web : « 3 Counterspell », ligne de Lightning Bolt retirée |
| AC-2, AC-3 | + / − | Cubit, desktop | `forge_cubit.dart`, panneau | tests verts ; essai web (Sol Ring 1 → 2 → 1) ; QB3 |
| AC-4 | retirer, annuler | Cubit, desktop, mobile | Cubit, `undo_banner` | tests verts ; essai web (retrait puis « Annuler », panneau rouvert) ; QB5, QB9 |
| AC-5 | pied | Cubit, desktop, mobile | Cubit, pied | tests verts ; essai web (7 → 8 cartes, 2 → 1 emplacement libre) |
| AC-6, AC-7 | QB1, jeton | desktop | `art_filters_bar`, `printings_panel` | captures QB1, QB1c, QB2, 1280, 800 |
| AC-8 | téléphone | mobile | `printings_sheet` | captures QB6, QB7, QB8, QB9 ; essai web étroit |
| AC-9 | — | Cubit (export, copie) | Cubit | tests verts ; accueil : decklist réécrite au retour |
| AC-10, AC-11 | — | rewriter, Cubit, widgets | — | tests verts (cinq jeux, anglais) |
| AC-12 | — | captures | `tool/qa/ft134_quantites_captures_test.dart` | `refs/quantites-choix-des-arts/qa/index.html` |
| AC-13 | — | — | — | essai réel de Matéo, GO le 2026-12-22 (« GO, clore ») après l'app macOS lancée depuis 0eeea8c ; plateformes essayées au-delà de macOS : inconnu |

## Réalisation (P5, 8afe48b)

- Domaine : `stepCardLine` et `removeCardLines` dans
  `decklist_rewriter.dart`. Seul le nombre de tête change (une ligne sans
  nombre en reçoit un) ; à 0 la ligne disparaît ; le retrait enlève toutes
  les lignes de la carte hors `// Jetons` ; les fins de ligne d'origine
  (LF, CRLF, U+2028, U+2029) sont gardées.
- Cubit : `stepCardCopies(groupId, delta)` et `removeCard(groupId)`.
  « + » ajoute l'art du dernier exemplaire et ouvre le nouveau ; « − »
  retire le dernier (Q2). Le retrait garde l'état précédent pour
  « Annuler » (`PreviewUndoKind.removed`) et écrit la section `// Jetons`
  quand le deck a des jetons et n'en avait pas (Q8).
  `PreviewState.fill` porte le plan réel (`PrintPlanner`), recalculé après
  chaque changement ; `canRemoveCard` protège la seule carte du deck (Q3).
- Desktop et web large : `CardCopiesControls` au bout de la ligne des
  filtres (`ArtFiltersBar.trailing`), compteur des jetons sorti en
  `CopiesStepper` partagé (`token_section.dart` l'utilise aussi). Seuils
  de Q7 sur la largeur du panneau : « Exemplaires » à partir de 900,
  corbeille seule sous 760.
- Téléphone et web étroit : ligne « Exemplaires » de la feuille
  (`printings_sheet.dart`), `CopiesStepper` tactile en 40, lien de 44,
  filets `bd` (au-dessus seulement sous la rangée des exemplaires).
- Pied et sous-titres : `previewFooterCount`,
  `mobilePreviewSheetSubtitle`, `mobilePreviewFreeFooter` (FR et EN) ; les
  anciens `modifiedLabel`, `mobilePreviewSubtitle` et
  `mobilePreviewFooter` ne servent plus que tant que `fill` est vide
  (avant le premier calcul).

## Journal de pivot

| Date | Avant | Après | Effet |
|------|-------|-------|-------|
| 2026-12-21 | « Exemplaires » en `fg2` (contrat) | `fg3` | Dans l'app `fg2` vaut `fg1` (F3EEE4) ; le gris de la maquette (A89F90) est `fg3`. |
| 2026-12-21 | Compteur mobile = `MobileTokenRow` | `CopiesStepper` tactile en 40 | Un seul compteur partagé pour desktop, téléphone et jetons. |
| 2026-12-21 | Libellé mobile toujours affiché | Masqué sous 380 de large | À 360 × 640, « Retirer du deck » aurait été coupé. |
| 2026-12-21 | Anciens tests : « 1 carte modifiée » au pied (FT-009 AC-2, FT-122 AC-8), aucun « Exemplaire » pour une carte seule (FT-122 AC-10) | Adaptés, commentés FT-134 | Q1 remplace la mention au pied ; « Exemplaires » est le libellé du compteur. |
| 2026-12-21 | Filtres actifs et Échap (FT-124 AC-5, AC-6) à 1280 | 1600 de large, filtres amenés à l'écran avant le toucher | Avec la police des tests (une lettre = 14 px), la ligne pleine fait défiler les filtres. |
| 2026-12-21 | Trois tests de la feuille FT-126 (AC-4, AC-8) en 390 × 844 | 390 × 960 | La ligne « Exemplaires » (61 de haut) pousse les catégories sous le bord. |

## Registre des dettes

| Dette | Origine | Traitement |
|-------|---------|------------|
| Le test « AC-7 Kill » (`process_upscale_runner_test`) échoue déjà sur `main` | constat FT-122, FT-131, FT-133 | hors chantier |

## Validation finale / preuves

P6 du 2026-12-21 :

- `flutter analyze` : 0 error, 0 warning ; 229 infos contre 224 sur
  `main` (9e5a787), les 5 de plus étant la dépréciation de
  `package:flutter/material.dart` par le SDK dans les nouveaux fichiers
  (même info que partout ailleurs).
- `flutter test` : `+3445: All tests passed!` (après 8afe48b). Le test
  « AC-7 Kill », instable sur `main`, est passé ce coup-ci. Les widgets
  touchés ensuite (`fg3`, libellé mobile) repassés : `+217: All tests
  passed!`.
- Tests de la spec : domaine 17, Cubit 19, panneau desktop 11, téléphone 6.
- Captures (AC-12) : `tool/qa/ft134_quantites_captures_test.dart`, 16
  images dans `refs/quantites-choix-des-arts/qa/app/` ; écrans QB de la
  maquette dans `qa/maquette/` (Chrome sans tête, cadre seul) ; page de
  comparaison `qa/index.html` (maquette à gauche, app à droite, avec les
  écarts expliqués).
- Essai web (`flutter build web --release --no-web-resources-cdn`, servi
  en local) avec Scryfall réel, decklist « 4 Lightning Bolt / 1 Sol Ring /
  2 Counterspell » :
  - pied « 7 cartes · 1 planche · 2 emplacements libres » ;
  - « + » sur Sol Ring : éventail, « Exemplaire 2 sur 2 », « Appliquer aux
    2 exemplaires », « 8 cartes · 1 planche · 1 emplacement libre » ;
  - « Retirer du deck » : message « Sol Ring retirée du deck · Annuler »,
    « 6 cartes · 1 planche · 3 emplacements libres » ; « Annuler » remet
    les deux exemplaires et rouvre le panneau ; « − » revient à 1, « − »
    grisé ;
  - « + » sur Counterspell puis retrait de Lightning Bolt, « Retour » :
    la decklist de l'accueil dit « 1 Sol Ring / 3 Counterspell » (2 lignes,
    4 cartes) et son aperçu suit ;
  - web étroit 390 × 844 : sous-titre « 4 cartes · 1 planche », pied
    « 5 emplacements libres », feuille de Sol Ring comme QB7, puis « + »
    comme QB8.
- Pas essayé : app macOS, simulateur iPhone, Windows, les quatre autres
  jeux avec leurs vraies sources (captures seulement), l'export ZIP en
  vrai (couvert par le test du Cubit).

### Tableau des verdicts QA

| Date | Verdict | Bloquants | Commit |
|------|---------|-----------|--------|
| 2026-12-21 | En attente de l'essai réel de Matéo (AC-13) | aucun | 0eeea8c [QA] |
| 2026-12-22 | **GO** — essai réel validé par Matéo (« GO, clore ») | aucun | 0eeea8c |

## Hors scope

- Ajouter une carte absente du deck (QC1) : évolution à part, page
  d'accueil.
- La variante A (QA1 à QA9).
- Les deux nombres « libres en recto / en recto-verso » (carte « Places
  libres »), sauf si Matéo choisit de l'intégrer (Q1).
- Les jetons (compteur FT-125 inchangé), les Réglages, le plan des
  planches (FT-132).

## Artefacts temporaires

- `plans/quantites-choix-des-arts/` (gitignored) si besoin.
