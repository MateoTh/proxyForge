# proxyforge — Langue des cartes (langue préférée + choix par carte)

Prompt à envoyer à Claude Design (2026-11-03). Maquette attendue : `refs/langue/`.

---

## Contexte — à respecter absolument

On **fait évoluer** l'application desktop proxyforge et sa version mobile,
dans le **même projet Claude Design** que `proxyforge.dc.html`, « Aperçu des
cartes », « Répartition des exemplaires », « Réglages v2 », « Rendu » et
`proxyforge-mobile.html`. Réutilise **exactement** les tokens (`--bg`, `--sf`,
`--sf2`, `--hl`, `--bd`, `--fg1…fg4`, `--pr`, `--prt`, `--prbg`, `--ok`,
`--wa`, `--er`) et les gabarits existants : boutons h 36/32 radius 8, tuiles
de carte 63:88 radius 8, badge quantité `×4` (mono 12, haut-droite), badge
double face 22 × 22 haut-gauche, point `--pr` « modifiée » près du code
d'extension, mono pour les codes et les nombres, corps 14 / libellés 13. Pas
de nouvelle couleur, pas de nouvelle typo. Fenêtre **960 × 680**, minimum
800 × 600, thèmes clair **et** sombre.

Rappel des écrans concernés :

- **Réglages** (panneau 480 px, onglets `Deck` · `Installation`, titres de
  groupe 11/600 majuscules `--fg4`, une note par groupe).
- **Aperçu** : grille, une tuile par ligne de decklist ; clic → **panneau
  ancré en bas** (h 316) avec la **bande horizontale** des impressions
  (vignette ~ 136 × 190, `OTJ 272` mono + année, artiste, étiquette de cadre
  spécial, badge « Sélectionnée ») ; en-tête avec le compteur « Appliquer à
  [n] sur N » de la répartition (FT-065). Cliquer une impression l'applique
  immédiatement et réécrit la ligne de decklist.
- **Mobile** : grille 2 colonnes, tuile radius 10, tap → **feuille** des
  impressions en bas d'écran ; écran Réglages en liste.

## Le problème

Toutes les cartes sortent en **anglais**. Beaucoup de joueurs veulent leurs
proxys en **français** (ou dans une autre langue), soit pour tout le deck,
soit pour quelques cartes. Scryfall connaît les impressions dans d'autres
langues, mais **pas pour toutes les cartes ni toutes les impressions**, et
leurs images sont **souvent en basse définition**.

## Règles métier (fixées, à ne pas rediscuter)

1. **Langue préférée** : un réglage (onglet `Deck`), « Anglais » par défaut.
   Il s'applique à toutes les cartes qui n'ont pas de langue choisie à la
   main.
2. **Choix par carte** dans l'Aperçu : pour l'impression sélectionnée, on
   choisit parmi **les langues qui existent pour cette impression** (et
   seulement celles-là). Un choix fait à la main l'emporte sur la langue
   préférée ; on peut revenir à « langue préférée ».
3. **Repli** : si l'impression n'existe pas dans la langue voulue, la carte
   **reste en anglais**, et ça doit se voir (tuile + raison). L'app ne change
   jamais d'impression (d'artwork) toute seule pour trouver la langue ; elle
   peut en revanche **indiquer** dans la bande quelles impressions existent
   dans la langue préférée.
4. **Basse définition** : une image Scryfall en basse définition est
   signalée (sur l'impression dans la bande et sur la tuile). Sur desktop
   l'upscale compense en partie ; sur mobile (pas d'upscale) l'avertissement
   doit être plus explicite. On ne bloque jamais le choix.
5. **Decklist** : une carte dans une autre langue que l'anglais porte un
   suffixe en fin de ligne : `1 Kambal, Profiteering Mayor (OTJ) 211 [fr]`.
   Le nom reste le nom **anglais** (c'est lui que Scryfall et Proxxied
   comprennent). Coller une decklist avec `[fr]` restaure le choix.
6. **Répartition** : chaque groupe d'une carte répartie a sa propre langue ;
   deux groupes fusionnent seulement s'ils ont la même impression **et** la
   même langue.
7. **Jetons** : Scryfall n'a pas de jetons en français ; ils restent en
   anglais quelle que soit la langue préférée. Le dire **une fois**, sans
   alarmer.
8. Changer la langue préférée met à jour toutes les cartes non choisies à la
   main, sans toucher aux autres. Une carte dont la langue a changé compte
   comme « modifiée » au pied de l'Aperçu.

## Ce qu'on attend de toi

L'interaction n'est pas tranchée. **Propose deux approches** pour le choix
par carte, maquette chacune de bout en bout, puis **dis laquelle tu
recommandes et pourquoi**. Pistes possibles, non exhaustives :

- **Puces de langue sous chaque impression** de la bande (`EN FR DE JA…`),
  la puce active en `--pr` ; cliquer une puce applique impression + langue
  d'un coup.
- **Sélecteur de langue dans l'en-tête du panneau** (à côté du compteur
  « Appliquer à ») : il filtre/marque la bande et s'applique à l'impression
  choisie.

Quelle que soit l'approche, il faut :

- voir **dans la grille** qu'une carte n'est pas en anglais (code langue
  mono discret près du code d'extension) et qu'une carte est **retombée en
  anglais** faute de traduction ;
- afficher le **nom imprimé** (« Kambal, maire profiteur ») là où c'est utile,
  sans perdre le nom anglais ;
- garder le geste d'aujourd'hui **en un clic** : cliquer une vignette
  applique l'impression dans la langue courante ;
- un **résumé** après changement de la langue préférée (p. ex. « 41 cartes
  en français, 6 restées en anglais »), avec un moyen de voir lesquelles.

## Écrans / états à maquetter (clair + sombre)

- **A. Réglages, onglet Deck** : nouveau groupe ou ligne « Langue des
  cartes » (liste des langues Scryfall : Anglais, Français, Allemand,
  Italien, Espagnol, Portugais, Japonais, Coréen, Russe, Chinois simplifié,
  Chinois traditionnel), avec sa note.
- **B. Aperçu après passage en Français** : grille mixte (cartes en `FR`,
  cartes retombées en anglais, jetons en anglais), pied avec le résumé.
- **C. Panneau d'impressions** d'une carte multilingue : choisir une autre
  langue pour l'impression sélectionnée ; impressions disponibles / non
  disponibles dans la langue préférée ; basse définition signalée.
- **D. Carte sans traduction** : panneau ouvert sur une carte qui n'existe
  qu'en anglais (p. ex. une promo), sans que ça ait l'air cassé.
- **E. Carte répartie** : deux groupes, un en `EN` et un en `FR`.
- **F. Retour à la langue préférée** pour une carte choisie à la main.
- **G. Mobile** (feuille des impressions + écran Réglages) : la même approche
  au tactile, sans survol. Au moins A, B et C.
- **H. Composants** : puce / sélecteur de langue, indicateur de langue sur la
  tuile, indicateur « retombée en anglais », avertissement basse définition
  (desktop et mobile), en clair et sombre.

## Copy

Français, sobre, style outil. Langues écrites en toutes lettres dans les
réglages (« Français »), en code court mono ailleurs (`FR`). Propose les
libellés (réglage, note, résumé, repli, basse définition, infobulles).
« Impression », « artwork », « exemplaire », « groupe » sont les mots de
l'utilisateur ; « Dos » = dos de carte, « Verso » = 2ᵉ face.

## Données d'exemple (réelles, Scryfall, 2026-11-03)

Decklist : `deck-test.txt` (82 lignes). En français :

| Ligne de decklist | Nom imprimé FR | Image FR |
|---|---|---|
| Kambal, Profiteering Mayor (OTJ) 211 | Kambal, maire profiteur | basse déf. |
| Skyclave Apparition (ZNR) 39 | Apparition du fort céleste | basse déf. |
| Lotho, Corrupt Shirriff (LTR) 213 | Lotho, shirriff corrompu | basse déf. |
| Nadier's Nightblade (CMR) 136 | Lamenuit de Nadier | basse déf. |
| Teysa, Opulent Oligarch (MKM) 234 | Teysa, oligarque opulente | basse déf. |
| Slaughter Specialist (PMID) 122p | — (pas de français) | — |

Panneau multilingue, `Swords to Plowshares` (nom FR « Retour au pays ») :

| Impression | Langues | Image hors anglais |
|---|---|---|
| FRC 37 | EN DE ES FR IT JA | haute déf. |
| MSC 143 | EN DE ES FR IT JA | haute déf. |
| SOC 179 | EN DE ES FR IT JA | haute déf. |
| MOC 211 | EN DE ES FR IT JA PT ZHS | basse déf. |
| LCC 137 | EN DE ES FR IT JA PT | basse déf. |
| CMM 841 | EN DE FR JA | basse déf. |
| DMR 31 | EN DE ES FR IT | basse déf. |

## Hors périmètre (ne pas dessiner)

Traduction des jetons, langue de l'interface de l'app, recherche par nom
traduit dans la decklist, tri / filtre de la grille, édition des quantités.

## Livrables

Les deux approches, chacune avec A à F en clair et sombre, plus G (mobile) et
H (composants) pour **l'approche recommandée**, et une courte note qui
justifie la recommandation. Même projet que `proxyforge.dc.html` pour
partager les tokens ; Material 3 sous-jacent, composants standards.
